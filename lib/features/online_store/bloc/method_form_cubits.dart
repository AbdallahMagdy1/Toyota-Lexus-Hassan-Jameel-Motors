import 'dart:async';
import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/analytics/analytics.dart';
import '../../../core/geo/nearest_city.dart';
import '../../../core/utils/in_flight.dart';
import '../../../shared/widgets/ltr_input.dart' show GroupedDigitsController;
import '../../auth/domain/app_user.dart';
import '../../home/domain/home_models.dart';
import '../data/online_store_repository.dart';
import '../domain/online_store_models.dart';
import '../domain/pending_car_order.dart';
import '../../../shared/payments/payment_callbacks.dart';

/// Shared bits for the three purchase forms — validation rules are a 1:1
/// port of the website's OnlineConfirm.tsx.

bool _phone9(String v) => RegExp(r'^\d{9}$').hasMatch(_ungroup(v));
bool _identity10(String v) => RegExp(r'^\d{10}$').hasMatch(v.trim());
bool _email(String v) => RegExp(r'^\S+@\S+\.\S+$').hasMatch(v.trim());
String _fullPhone(String v) => '+966${_ungroup(v)}';

/// The mobile fields show «50 987 6543» (BuyReserve / BuyCallback boards);
/// validation and payloads use the bare digits as before.
String _ungroup(String v) => v.replaceAll(' ', '').trim();

/// The account's city when the form offers it, else the form default.
String? _prefillCity(AppUser? u, FormSettings settings) {
  final c = u?.cityId;
  if (c == null || c.isEmpty) return null;
  return settings.cities.any((x) => x.id == c) ? c : null;
}

/// A purchase form that can take the purchase settings (cities, buyer
/// types) when they arrive AFTER it opened, and default its city from the
/// phone's location. The car sheet loads the settings in the background;
/// a form opened before they landed used to keep empty city / buyer-type
/// pickers until the customer went back and re-entered (2026-11-14).
abstract interface class LateFormSettings {
  /// Bumped when [useSettings] swaps settings in: the form re-reads them.
  /// A `ValueNotifier`, not `ValueListenable`: the cubits declare it untyped
  /// (`final settingsVersion = ValueNotifier<int>(0)`), which infers this
  /// type, and they bump and dispose it.
  ValueNotifier<int> get settingsVersion;

  /// Takes [s] when it differs from what the form has (keeps the buyer's
  /// own picks when still offered).
  void useSettings(FormSettings s);

  /// Defaults the city to the one nearest the phone — only when neither the
  /// customer nor their account chose one (website nearestCity.ts).
  Future<void> suggestCity(String brand);
}

/// The buyer type + city an open form keeps once [s] arrives: its current
/// picks when [s] still offers them, else the usual defaults.
({String custGroupId, String? cityId}) _settle(
        FormSettings s, AppUser? u, String group, String? city) =>
    (
      custGroupId: s.custGroups.any((g) => g.id == group)
          ? group
          : defaultCustGroup(s.custGroups, u?.custGroupId),
      cityId: city != null && s.cities.any((c) => c.id == city)
          ? city
          : (_prefillCity(u, s) ?? _defaultCity(s)),
    );

/// The city when nothing better is known: the website's default (Dammam),
/// else the first offered one.
String? _defaultCity(FormSettings s) => defaultCityId(s.cities.map((c) => c.id));

/// The website's two steps (OnlineConfirm): an instant guess from the IP,
/// then the device's position (the one-time location prompt). Each result
/// is applied unless [chosen] (the customer picked a city meanwhile).
Future<void> _suggestCity(String brand, FormSettings s,
    {required bool Function() chosen, required void Function(String) apply}) async {
  final ids = [for (final c in s.cities) if (c.id != null) c.id!];
  if (ids.isEmpty) return;
  final guess = await detectCityId(brand, ids);
  if (guess != null && !chosen()) apply(guess);
  final exact = await detectCityIdByDevice(ids);
  if (exact != null && !chosen()) apply(exact);
}

String? _prefillPhone(AppUser? u) {
  final p = u?.phone?.replaceFirst('+966', '').replaceFirst(RegExp(r'^0'), '');
  return p != null && RegExp(r'^\d{9}$').hasMatch(p) ? p : null;
}

/* ─────────────────────────── Contact (callback) ─────────────────────────── */

final class ContactFormState extends Equatable {
  const ContactFormState({
    this.custGroupId = 'G4',
    this.cityId,
    this.quantity = 1,
    this.busy = false,
    this.errors = const {},
    this.serverError,
  });

  final String custGroupId;
  final String? cityId;
  final int quantity;
  final bool busy;
  final Map<String, String> errors;
  final String? serverError;

  ContactFormState copyWith({
    String? custGroupId,
    String? cityId,
    int? quantity,
    bool? busy,
    Map<String, String>? errors,
    String? serverError,
    bool clearServerError = false,
  }) =>
      ContactFormState(
        custGroupId: custGroupId ?? this.custGroupId,
        cityId: cityId ?? this.cityId,
        quantity: quantity ?? this.quantity,
        busy: busy ?? this.busy,
        errors: errors ?? this.errors,
        serverError: clearServerError ? null : (serverError ?? this.serverError),
      );

  @override
  List<Object?> get props => [custGroupId, cityId, quantity, busy, errors, serverError];
}

final class ContactFormCubit extends Cubit<ContactFormState>
    implements LateFormSettings {
  /// Shared by every submit of this form: a pay and a plain request
  /// never run together either.
  final InFlightLock _lock = InFlightLock();

  ContactFormCubit(this._repo, this.vehicle, this.settings,
      {required this.lang, AppUser? user, CarColor? color})
      : _color = color,
        _user = user,
        super(ContactFormState(
          custGroupId: defaultCustGroup(settings.custGroups, user?.custGroupId),
          cityId: _prefillCity(user, settings) ??
              _defaultCity(settings),
        )) {
    if (user != null) {
      name.text = user.displayName(lang);
      email.text = user.email ?? '';
      emailFromProfile = _email(email.text);
      final p = _prefillPhone(user);
      if (p != null) phone.text = p;
      final idNo = (user.identity ?? '').trim();
      if (RegExp(r'^\d{10}$').hasMatch(idNo)) identity.text = idNo;
    }
  }

  final OnlineStoreRepository _repo;
  final OnlineVehicle vehicle;
  FormSettings settings;
  final String lang;
  final CarColor? _color;
  final AppUser? _user;

  @override
  final settingsVersion = ValueNotifier<int>(0);
  bool _cityChosen = false;

  @override
  void useSettings(FormSettings s) {
    if (isClosed || s == settings) return;
    settings = s;
    final next = _settle(s, _user, state.custGroupId, state.cityId);
    emit(state.copyWith(custGroupId: next.custGroupId, cityId: next.cityId));
    settingsVersion.value++;
  }

  @override
  Future<void> suggestCity(String brand) async {
    if (_cityChosen || _prefillCity(_user, settings) != null) return;
    await _suggestCity(brand, settings,
        chosen: () => isClosed || _cityChosen,
        apply: (id) => emit(state.copyWith(cityId: id)));
  }

  /// The signed-in account already has a valid email (BuyCallback board:
  /// the form then hides the email field; it is still sent).
  bool emailFromProfile = false;

  final name = TextEditingController();
  final phone = GroupedDigitsController.saudiNational();
  final email = TextEditingController();
  final identity = TextEditingController();
  final note = TextEditingController();

  CustGroup? get custGroup => settings.custGroups
      .where((g) => g.id == state.custGroupId)
      .firstOrNull;
  bool get needIdentity => custGroup?.needIdentity ?? true;

  void setCustGroup(String id) => emit(state.copyWith(custGroupId: id));
  void setCity(String? id) {
    _cityChosen = true;
    emit(state.copyWith(cityId: id));
  }

  void setQuantity(int q) => emit(state.copyWith(quantity: q.clamp(1, 20)));

  /// Absher/Yakeen autofill (website applyAbsher on the callback form).
  void applyAbsher({String? fullName, String? mobile9, String? identityNo}) {
    if ((fullName ?? '').trim().isNotEmpty) name.text = fullName!.trim();
    final m = (mobile9 ?? '').replaceAll(RegExp(r'\D'), '');
    if (m.isNotEmpty) phone.text = m.length > 9 ? m.substring(m.length - 9) : m;
    if ((identityNo ?? '').trim().isNotEmpty) identity.text = identityNo!.trim();
  }

  /// Website `valid` (OnlineConfirm L1211): name≥2, phone 9 digits, email
  /// required, city, identity 10 digits, quantity ≥ 1.
  bool _validate() {
    final e = <String, String>{};
    if (name.text.trim().length < 2) e['name'] = 'required';
    if (!_phone9(phone.text)) e['phone'] = 'phone';
    if (!_email(email.text)) e['email'] = 'email';
    if (state.cityId == null) e['city'] = 'required';
    if (!_identity10(identity.text)) e['identity'] = 'identity';
    emit(state.copyWith(errors: e, clearServerError: true));
    return e.isEmpty;
  }

  /// One tap = one request (see [InFlightLock]).
  Future<SubmissionResult?> submit() =>
      _lock.run<SubmissionResult?>(_submitOnce);

  Future<SubmissionResult?> _submitOnce() async {
    if (!_validate()) return null;
    emit(state.copyWith(busy: true));
    final city = settings.cities.where((c) => c.id == state.cityId).firstOrNull;
    final res = await _repo.submitContact({
      'name': name.text.trim(),
      'phone': _fullPhone(phone.text),
      'email': email.text.trim(),
      'address': city?.name(lang) ?? state.cityId,
      'quantity': state.quantity,
      'colorID': _color?.colorId,
      'brandID': vehicle.brandId,
      'productGroupID': vehicle.carGroupId,
      'productTypeID': vehicle.type,
      'modelYear': vehicle.year,
      'custGroupID': state.custGroupId,
      'addtionalNo': identity.text.trim(), // (sic) — backend DTO spelling
      'note': note.text.trim().isEmpty ? null : note.text.trim(),
    });
    Analytics.track('quote_request', {
      'model': vehicle.groupEn,
      'year': vehicle.year,
      'result': res.ok ? 'ok' : 'failed',
    });
    if (isClosed) return null;
    emit(state.copyWith(busy: false, serverError: res.ok ? null : res.error ?? 'failed'));
    return res.ok ? res : null;
  }

  @override
  Future<void> close() {
    for (final c in [name, phone, email, identity, note]) {
      c.dispose();
    }
    settingsVersion.dispose();
    return super.close();
  }
}

/* ───────────────────────── Quick reservation ───────────────────────── */

final class ReserveFormState extends Equatable {
  const ReserveFormState({
    this.custGroupId = 'G4',
    this.cityId,
    this.busy = false,
    this.errors = const {},
    this.serverError,
    this.pendingOrder,
  });

  final String custGroupId;
  final String? cityId;
  final bool busy;
  final Map<String, String> errors;
  final String? serverError;

  /// Orders_PendingPay: an unpaid earlier order for this same stock car.
  /// When set, paying resumes it instead of creating a new order.
  final PendingCarOrder? pendingOrder;

  ReserveFormState copyWith({
    String? custGroupId,
    String? cityId,
    bool? busy,
    Map<String, String>? errors,
    String? serverError,
    bool clearServerError = false,
    PendingCarOrder? pendingOrder,
  }) =>
      ReserveFormState(
        custGroupId: custGroupId ?? this.custGroupId,
        cityId: cityId ?? this.cityId,
        busy: busy ?? this.busy,
        errors: errors ?? this.errors,
        serverError: clearServerError ? null : (serverError ?? this.serverError),
        pendingOrder: pendingOrder ?? this.pendingOrder,
      );

  @override
  List<Object?> get props =>
      [custGroupId, cityId, busy, errors, serverError, pendingOrder];
}

final class ReserveFormCubit extends Cubit<ReserveFormState>
    implements LateFormSettings {
  /// Shared by every submit of this form: a pay and a plain request
  /// never run together either.
  final InFlightLock _lock = InFlightLock();

  ReserveFormCubit(this._repo, this.vehicle, this.settings,
      {required this.lang,
      required this.downPayment,
      String? sn,
      ValueGetter<String?>? snOf,
      AppUser? user,
      CarColor? color,
      bool lookUpPending = true,
      ValueGetter<bool>? termsAccepted})
      : _sn = sn,
        _snOf = snOf,
        _user = user,
        _color = color,
        _termsAccepted = termsAccepted,
        super(ReserveFormState(
          custGroupId: defaultCustGroup(settings.custGroups, user?.custGroupId),
          cityId: _prefillCity(user, settings) ??
              _defaultCity(settings),
        )) {
    if (user != null) {
      name.text = user.displayName(lang);
      email.text = user.email ?? '';
      final p = _prefillPhone(user);
      if (p != null) phone.text = p;
      final idNo = (user.identity ?? '').trim();
      if (RegExp(r'^\d{10}$').hasMatch(idNo)) identity.text = idNo;
    }
    if (lookUpPending) unawaited(findPendingOrder());
    Analytics.track('reserve_start', {
      'model': vehicle.groupEn,
      'year': vehicle.year,
      'guest': isGuest,
    });
  }

  /// Orders_PendingPay: looks for an unpaid earlier order for this stock
  /// car (signed-in buyer with an SN only) and keeps it in the state.
  Future<PendingCarOrder?> findPendingOrder() async {
    final user = _user;
    final s = (sn ?? '').trim();
    if (user == null || s.isEmpty) return null;
    if (state.pendingOrder != null) return state.pendingOrder;
    final found = await _repo.pendingCarOrder(userId: user.userId, sn: s);
    if (found != null && !isClosed) emit(state.copyWith(pendingOrder: found));
    return found;
  }

  /// «أكمل الدفع»: the existing unpaid order for this car, or a new
  /// down-payment order when none is pending. Never creates a second
  /// order for a car that already has one awaiting payment.
  /// The buyer's acceptance of the booking terms (step 2 of the wizard).
  /// Every payment path — the CTA, the pending-order banner, the deposit
  /// step — is gated here, not only in the UI. Null = no gate (legacy
  /// callers that accepted on an earlier page).
  final ValueGetter<bool>? _termsAccepted;

  bool get termsAccepted => _termsAccepted?.call() ?? true;

  Future<Map<String, dynamic>?> resumeOrPay() =>
      _lock.run<Map<String, dynamic>?>(() async {
        if (!termsAccepted) return null;
        final pending = await findPendingOrder();
        if (isClosed) return null;
        if (pending != null) return pending.toPaymentResult();
        return _payAndReserveOnce();
      });

  final OnlineStoreRepository _repo;
  final OnlineVehicle vehicle;
  FormSettings settings;
  final String lang;
  final double downPayment;

  /// The stock car's VIN, read LIVE ([snOf], the sheet's stock detail): the
  /// form can open before that detail lands, and a snapshot taken then was
  /// empty, which sent «ادفع وأكّد» to the no-payment reservation request
  /// (Site_Online_CreateReservation → "Transaction count after EXECUTE…",
  /// 2026-11-14) instead of the deposit payment.
  String? get sn {
    final live = _snOf?.call();
    return (live ?? '').trim().isNotEmpty ? live : _sn;
  }

  final String? _sn;
  final ValueGetter<String?>? _snOf;
  final AppUser? _user;
  final CarColor? _color;

  @override
  final settingsVersion = ValueNotifier<int>(0);
  bool _cityChosen = false;

  @override
  void useSettings(FormSettings s) {
    if (isClosed || s == settings) return;
    settings = s;
    final next = _settle(s, _user, state.custGroupId, state.cityId);
    emit(state.copyWith(custGroupId: next.custGroupId, cityId: next.cityId));
    settingsVersion.value++;
  }

  @override
  Future<void> suggestCity(String brand) async {
    if (_cityChosen || _prefillCity(_user, settings) != null) return;
    await _suggestCity(brand, settings,
        chosen: () => isClosed || _cityChosen,
        apply: (id) => emit(state.copyWith(cityId: id)));
  }

  final name = TextEditingController();
  final phone = GroupedDigitsController.saudiNational();
  final email = TextEditingController();
  final identity = TextEditingController();

  bool get needIdentity => settings.custGroups
          .where((g) => g.id == state.custGroupId)
          .firstOrNull
          ?.needIdentity ??
      true;

  /// BuyReserve → BuyDeposit step (details validated, now paying).
  final paying = ValueNotifier<bool>(false);

  /// Validates the details step (BuyReserve «متابعة إلى الدفع»).
  bool validate() => _validate();

  /// No signed-in buyer — the guest reservation (BuyReserve board).
  bool get isGuest => _user == null;

  /// Absher/Yakeen autofill (BuyReserve "fill from Absher").
  void applyAbsher({String? fullName, String? mobile9, String? identityNo}) {
    if ((fullName ?? '').trim().isNotEmpty) name.text = fullName!.trim();
    final m = (mobile9 ?? '').replaceAll(RegExp(r'\D'), '');
    if (m.isNotEmpty) phone.text = m.length > 9 ? m.substring(m.length - 9) : m;
    if ((identityNo ?? '').trim().isNotEmpty) identity.text = identityNo!.trim();
  }

  void setCustGroup(String id) => emit(state.copyWith(custGroupId: id));
  void setCity(String? id) {
    _cityChosen = true;
    emit(state.copyWith(cityId: id));
  }

  /// Website ReserveForm validation: name≥2, phone 9 digits, city, identity.
  bool _validate() {
    final e = <String, String>{};
    if (name.text.trim().length < 2) e['name'] = 'required';
    if (!_phone9(phone.text)) e['phone'] = 'phone';
    if (state.cityId == null) e['city'] = 'required';
    if (!_identity10(identity.text)) e['identity'] = 'identity';
    emit(state.copyWith(errors: e, clearServerError: true));
    return e.isEmpty;
  }

  /// The old store's BUY cycle, faithful to the website's OnlineConfirm:
  /// down-payment reservation via Site_Reservation_Car_Payment. Returns the
  /// raw result map on success (urlPayment / sadadNumber / orderId).
  /// The CTA's spinner while the form waits on something (e.g. the VIN).
  void setWaiting(bool waiting) => emit(state.copyWith(busy: waiting));

  /// Shows [message] under the form (e.g. the car can't be reserved online).
  void failWith(String message) =>
      emit(state.copyWith(busy: false, serverError: message));

  /// One tap = one request (see [InFlightLock]).
  Future<Map<String, dynamic>?> payAndReserve() =>
      _lock.run<Map<String, dynamic>?>(_payAndReserveOnce);

  Future<Map<String, dynamic>?> _payAndReserveOnce() async {
    if (!_validate()) return null;
    emit(state.copyWith(busy: true));
    final body = <String, dynamic>{
      'userId': '${_user?.userId ?? ''}',
      'productId': vehicle.productId,
      'sn': sn,
      'year': vehicle.year,
      'modelName': vehicle.groupEn,
      'city': state.cityId,
      'paymentAmount': downPayment,
      'miniDownPayment': downPayment,
      'finalTotal': vehicle.minPrice ?? 0,
      'notificationWhatsApp': 0,
      'lang': lang,
      // No query of its own: the server appends «?OrderGUID=…».
      'callbackUrl': PaymentCallbacks.of(lang).deposit,
    };
    // Signed-in buyers keep the existing call byte-for-byte; a guest
    // (FeatureFlags.guestReservation) goes to the planned guest endpoint.
    final res = isGuest
        ? await _repo.guestReservationPay({
            ...body,
            'name': name.text.trim(),
            'phone': _fullPhone(phone.text),
            'identityNo': identity.text.trim(),
            'email': email.text.trim().isEmpty ? null : email.text.trim(),
            'custGroupID': state.custGroupId,
          })
        : await _repo.reservationPay(body);
    final reached = res != null;
    if (isClosed) return null;
    final url = '${res?['urlPayment'] ?? ''}';
    final sadad = '${res?['sadadNumber'] ?? ''}';
    final status = '${res?['status'] ?? ''}'.toLowerCase();
    final msg = '${res?['messageError'] ?? ''}';
    // URL / Sadad WIN over messageError (legacy SP quirk, like the website).
    final ok = res != null &&
        ((url.isNotEmpty && url != 'null') ||
            (sadad.isNotEmpty && sadad != 'null') ||
            status == 'success');
    Analytics.track('reserve_submit', {
      'kind': 'deposit',
      'result': ok ? 'ok' : (reached ? 'rejected' : 'failed'),
      'guest': isGuest,
    });
    emit(state.copyWith(
        busy: false,
        serverError:
            ok ? null : (msg.isNotEmpty && msg != 'null' ? msg : 'failed')));
    return ok ? res : null;
  }

  /// One tap = one request (see [InFlightLock]).
  Future<SubmissionResult?> submit() =>
      _lock.run<SubmissionResult?>(_submitOnce);

  Future<SubmissionResult?> _submitOnce() async {
    if (!termsAccepted) return null;
    if (!_validate()) return null;
    emit(state.copyWith(busy: true));
    final res = await _repo.submitReservation({
      'name': name.text.trim(),
      'phone': _fullPhone(phone.text),
      'email': email.text.trim().isEmpty ? null : email.text.trim(),
      'city': state.cityId,
      'custGroupID': state.custGroupId,
      if (needIdentity)
        'identityNo': identity.text.trim()
      else ...{
        'identityNo': identity.text.trim(),
        'commercialIdentity': identity.text.trim(),
      },
      'productID': vehicle.productId,
      'colorID': _color?.colorId,
      'productTypeID': vehicle.type,
      'modelYear': vehicle.year,
      'paymentAmount': downPayment,
      'paymentPlatform': 'MobileApp',
    });
    Analytics.track('reserve_submit', {
      'kind': 'request',
      'result': res.ok ? 'ok' : 'failed',
    });
    if (isClosed) return null;
    emit(state.copyWith(busy: false, serverError: res.ok ? null : res.error ?? 'failed'));
    return res.ok ? res : null;
  }

  @override
  Future<void> close() {
    paying.dispose();
    settingsVersion.dispose();
    for (final c in [name, phone, email, identity]) {
      c.dispose();
    }
    return super.close();
  }
}

/* ─────────────────────────── Finance request ─────────────────────────── */

final class FinanceFormState extends Equatable {
  const FinanceFormState({
    this.step = 0,
    this.custGroupId = 'G4',
    this.cityId,
    this.gender = 1,
    this.whatsapp = true,
    this.workType,
    this.salaryBankId,
    this.q1 = -1,
    this.q2 = -1,
    this.q3 = -1,
    this.q4 = -1,
    this.financeBankId,
    this.docs = const {},
    this.busy = false,
    this.errors = const {},
    this.serverError,
  });

  final int step; // 0 personal | 1 work | 2 documents
  final String custGroupId;
  final String? cityId;
  final int gender; // 1 male, 2 female
  final bool whatsapp;
  final String? workType; // private | governmental
  final String? salaryBankId;
  final int q1, q2, q3, q4; // -1 unanswered, 0 no, 1 yes
  final String? financeBankId; // the Pick-a-bank selection
  final Map<String, String> docs; // key → base64
  final bool busy;
  final Map<String, String> errors;
  final String? serverError;

  FinanceFormState copyWith({
    int? step,
    String? custGroupId,
    String? cityId,
    int? gender,
    bool? whatsapp,
    String? workType,
    String? salaryBankId,
    int? q1,
    int? q2,
    int? q3,
    int? q4,
    String? financeBankId,
    Map<String, String>? docs,
    bool? busy,
    Map<String, String>? errors,
    String? serverError,
    bool clearServerError = false,
  }) =>
      FinanceFormState(
        step: step ?? this.step,
        custGroupId: custGroupId ?? this.custGroupId,
        cityId: cityId ?? this.cityId,
        gender: gender ?? this.gender,
        whatsapp: whatsapp ?? this.whatsapp,
        workType: workType ?? this.workType,
        salaryBankId: salaryBankId ?? this.salaryBankId,
        q1: q1 ?? this.q1,
        q2: q2 ?? this.q2,
        q3: q3 ?? this.q3,
        q4: q4 ?? this.q4,
        financeBankId: financeBankId ?? this.financeBankId,
        docs: docs ?? this.docs,
        busy: busy ?? this.busy,
        errors: errors ?? this.errors,
        serverError: clearServerError ? null : (serverError ?? this.serverError),
      );

  @override
  List<Object?> get props => [
        step, custGroupId, cityId, gender, whatsapp, workType, salaryBankId,
        q1, q2, q3, q4, financeBankId, docs, busy, errors, serverError,
      ];
}

final class FinanceFormCubit extends Cubit<FinanceFormState>
    implements LateFormSettings {
  /// Shared by every submit of this form: a pay and a plain request
  /// never run together either.
  final InFlightLock _lock = InFlightLock();

  FinanceFormCubit(this._repo, this.vehicle, this.settings,
      {required this.lang,
      this.user,
      CarColor? color,
      String? initialBankId})
      : _color = color,
        super(FinanceFormState(
          custGroupId: defaultCustGroup(settings.custGroups, user?.custGroupId),
          cityId: _prefillCity(user, settings) ??
              _defaultCity(settings),
          financeBankId: initialBankId,
        )) {
    if (user != null) {
      final u = user!;
      fullNameEn.text = [u.firstNameEn, u.lastNameEn].whereType<String>().join(' ').trim();
      fullNameAr.text = [u.firstNameAr, u.lastNameAr].whereType<String>().join(' ').trim();
      email.text = u.email ?? '';
      final p = _prefillPhone(u);
      if (p != null) phone.text = p;
      final idNo = (user?.identity ?? '').trim();
      if (RegExp(r'^\d{10}$').hasMatch(idNo)) identity.text = idNo;
    }
    period.text = '60'; // website default
  }

  final OnlineStoreRepository _repo;
  final OnlineVehicle vehicle;
  FormSettings settings;
  final String lang;
  final AppUser? user;
  final CarColor? _color;

  @override
  final settingsVersion = ValueNotifier<int>(0);
  bool _cityChosen = false;

  @override
  void useSettings(FormSettings s) {
    if (isClosed || s == settings) return;
    settings = s;
    final next = _settle(s, user, state.custGroupId, state.cityId);
    emit(state.copyWith(custGroupId: next.custGroupId, cityId: next.cityId));
    settingsVersion.value++;
  }

  @override
  Future<void> suggestCity(String brand) async {
    if (_cityChosen || _prefillCity(user, settings) != null) return;
    await _suggestCity(brand, settings,
        chosen: () => isClosed || _cityChosen,
        apply: (id) => emit(state.copyWith(cityId: id)));
  }

  // Personal
  final fullNameAr = TextEditingController();
  final fullNameEn = TextEditingController();
  final phone = GroupedDigitsController.saudiNational();
  final email = TextEditingController();
  final identity = TextEditingController();
  // Work
  final job = TextEditingController();
  final income = TextEditingController();
  final firstPayment = TextEditingController();
  final monthlyAmount = TextEditingController();
  final period = TextEditingController();
  final violations = TextEditingController();
  final obligations = TextEditingController();
  final message = TextEditingController();

  bool get needIdentity => settings.custGroups
          .where((g) => g.id == state.custGroupId)
          .firstOrNull
          ?.needIdentity ??
      true;

  void setCustGroup(String id) => emit(state.copyWith(custGroupId: id));
  void setCity(String? id) {
    _cityChosen = true;
    emit(state.copyWith(cityId: id));
  }

  void setGender(int g) => emit(state.copyWith(gender: g));
  void setWhatsapp(bool v) => emit(state.copyWith(whatsapp: v));
  void setWorkType(String v) => emit(state.copyWith(workType: v));
  void setSalaryBank(String? id) => emit(state.copyWith(salaryBankId: id));
  void setQuestion(int index, int value) => emit(switch (index) {
        1 => state.copyWith(q1: value),
        2 => state.copyWith(q2: value),
        3 => state.copyWith(q3: value),
        _ => state.copyWith(q4: value),
      });
  void setFinanceBank(String? id) => emit(state.copyWith(financeBankId: id));

  /// Absher/Yakeen autofill (website applyAbsher on the personal step).
  void applyAbsher({String? fullName, String? mobile9, String? identityNo}) {
    if ((fullName ?? '').trim().isNotEmpty) fullNameAr.text = fullName!.trim();
    final m = (mobile9 ?? '').replaceAll(RegExp(r'\D'), '');
    if (m.isNotEmpty) phone.text = m.length > 9 ? m.substring(m.length - 9) : m;
    if ((identityNo ?? '').trim().isNotEmpty) identity.text = identityNo!.trim();
  }

  /// Pick an image OR a PDF, 4MB cap — the website FileField accepts
  /// `image/*,application/pdf` with the same size limit.
  Future<void> pickDoc(String key) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp', 'heic', 'pdf'],
      withData: true,
    );
    final bytes = result?.files.firstOrNull?.bytes;
    if (bytes == null || isClosed) return;
    if (bytes.lengthInBytes > 4 * 1024 * 1024) {
      emit(state.copyWith(errors: {...state.errors, key: 'tooBig'}));
      return;
    }
    final docs = Map<String, String>.from(state.docs)..[key] = base64Encode(bytes);
    final errors = Map<String, String>.from(state.errors)..remove(key);
    emit(state.copyWith(docs: docs, errors: errors));
  }

  void removeDoc(String key) {
    final docs = Map<String, String>.from(state.docs)..remove(key);
    emit(state.copyWith(docs: docs));
  }

  /// Step validations — website personalValid / workValid / docsValid.
  bool _validateStep(int step) {
    final e = <String, String>{};
    switch (step) {
      case 0:
        if (fullNameEn.text.trim().length < 2 && fullNameAr.text.trim().length < 2) {
          e['fullName'] = 'required';
        }
        if (!_phone9(phone.text)) e['phone'] = 'phone';
        if (!_identity10(identity.text)) e['identity'] = 'identity';
        if (state.cityId == null) e['city'] = 'required';
      case 1:
        if (job.text.trim().length < 2) e['job'] = 'required';
        if ((double.tryParse(income.text.trim()) ?? 0) <= 0) e['income'] = 'required';
        if (state.workType == null) e['workType'] = 'required';
        if (state.salaryBankId == null) e['salaryBank'] = 'required';
        if (state.q1 < 0 || state.q2 < 0 || state.q3 < 0 || state.q4 < 0) {
          e['questions'] = 'required';
        }
      case 2:
        // Website docsValid: the financing entity is OPTIONAL — only the
        // documents are required.
        for (final k in requiredDocKeys) {
          if (!state.docs.containsKey(k)) e[k] = 'required';
        }
    }
    emit(state.copyWith(errors: e, clearServerError: true));
    return e.isEmpty;
  }

  /// Salary letter only for individuals (G4), like the website.
  List<String> get requiredDocKeys => [
        'identityImage',
        'license',
        'insurance',
        'accountStatement',
        if (state.custGroupId == 'G4') 'salaryDefinitionLetter',
      ];

  void next() {
    if (_validateStep(state.step)) emit(state.copyWith(step: state.step + 1));
  }

  void back() => emit(state.copyWith(step: (state.step - 1).clamp(0, 2)));
  void goToStep(int s) {
    if (s < state.step) emit(state.copyWith(step: s));
  }

  /// One tap = one request (see [InFlightLock]).
  Future<SubmissionResult?> submit() =>
      _lock.run<SubmissionResult?>(_submitOnce);

  Future<SubmissionResult?> _submitOnce() async {
    if (!_validateStep(2)) return null;
    emit(state.copyWith(busy: true));
    final res = await _repo.submitFinance({
      'fullNameAr': fullNameAr.text.trim(),
      'fullNameEn': fullNameEn.text.trim(),
      'phoneNumber': _fullPhone(phone.text),
      'webUserID': user?.userId,
      'email': email.text.trim().isEmpty ? null : email.text.trim(),
      'custType': state.custGroupId,
      if (needIdentity)
        'identityNo': identity.text.trim()
      else
        'cn': identity.text.trim(),
      'productID': vehicle.productId,
      'colorID': _color?.colorId,
      'colorGroup': vehicle.carGroupId,
      'modelYear': vehicle.year,
      'bankID': state.financeBankId,
      'source': 'OnlineStore',
      'job': job.text.trim(),
      'income': double.tryParse(income.text.trim()),
      'monthlyAmount': double.tryParse(monthlyAmount.text.trim()),
      'firstPayment': double.tryParse(firstPayment.text.trim()),
      'period': int.tryParse(period.text.trim()) ?? 60,
      'gender': state.gender,
      'city': state.cityId,
      'message': message.text.trim().isEmpty ? null : message.text.trim(),
      'workType': state.workType,
      'salaryTransfer': state.salaryBankId,
      'notificationWhatsApp': state.whatsapp ? 1 : 0,
      'questions1': state.q1,
      'questions2': state.q2,
      'questions3': state.q3,
      'questions4': state.q4,
      // Website: violations only when q2=yes, obligations only when q4=yes.
      'violations': state.q2 == 1 ? (double.tryParse(violations.text.trim()) ?? 0) : 0,
      'obligations': state.q4 == 1 ? (double.tryParse(obligations.text.trim()) ?? 0) : 0,
      'identityImage': state.docs['identityImage'],
      'license': state.docs['license'],
      'insurance': state.docs['insurance'],
      'accountStatement': state.docs['accountStatement'],
      'salaryDefinitionLetter': state.docs['salaryDefinitionLetter'],
    });
    if (isClosed) return null;
    emit(state.copyWith(busy: false, serverError: res.ok ? null : res.error ?? 'failed'));
    return res.ok ? res : null;
  }

  @override
  Future<void> close() {
    for (final c in [
      fullNameAr, fullNameEn, phone, email, identity, job, income,
      firstPayment, monthlyAmount, period, violations, obligations, message,
    ]) {
      c.dispose();
    }
    settingsVersion.dispose();
    return super.close();
  }
}

/// Individual first: G4 when the API lists it, else the first group that
/// asks for a national ID — never a company type by accident (the API's
/// first row is a company group).
/// The buyer type a form starts on: the profile's صفة الحساب when it is one
/// of the offered types (BUYER_TYPES_SPEC), else فرد (G4). The user can still
/// switch it on the form.
String defaultCustGroup(List<CustGroup> groups, [String? profileGroup]) =>
    groups.where((g) => g.id == profileGroup).firstOrNull?.id ??
    groups.where((g) => g.id == 'G4').firstOrNull?.id ??
    groups.where((g) => g.needIdentity).firstOrNull?.id ??
    groups.firstOrNull?.id ??
    'G4';
