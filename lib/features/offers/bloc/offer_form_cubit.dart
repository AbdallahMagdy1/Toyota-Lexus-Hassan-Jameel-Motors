import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/load_failure.dart';
import '../../../core/utils/in_flight.dart';
import '../../../core/config/feature_switches.dart';
import '../../account/domain/account_models.dart';
import '../../protection/domain/protection_models.dart' show MaintBranch;
import '../../auth/domain/app_user.dart';
import '../../finance/bloc/finance_lead_cubit.dart' show kFinanceDocKinds;
import '../../online_store/bloc/method_form_cubits.dart' show defaultCustGroup;
import '../../online_store/data/online_store_repository.dart';
import '../../online_store/domain/online_store_models.dart';
import '../../protection/data/protection_repository.dart';
import '../data/offers_repository.dart';
import '../domain/offer_models.dart';
import '../../../core/analytics/funnel_events.dart';

/// Which website dialog this form replicates.
enum OfferFormKind { reserve, contact, finance }

enum OfferFormPhase { editing, busy, done, failed }

final class OfferFormState extends Equatable {
  const OfferFormState({
    this.phase = OfferFormPhase.editing,
    this.packageId,
    this.period = 60,
    this.error,
    this.prefDate,
    this.prefTime,
    this.hours = const [],
    this.hoursLoading = false,
    this.hoursFailed = false,
    this.custGroups = const [],
    this.custGroupId = 'G4',
    this.needIdentity = true,
    this.year = '',
    this.workType = '',
    this.docs = const {},
    this.docNames = const {},
    this.accepted = false,
  });

  final OfferFormPhase phase;
  final int? packageId;
  final int period;
  final String? error;

  /// Preferred reservation slot — included in the staff email.
  final DateTime? prefDate;
  final String? prefTime;

  /// Available time slots for [prefDate] — the same maintenance
  /// GetAllAvailableHours source the booking flow's hour grid uses.
  final List<String> hours;
  final bool hoursLoading;

  /// The hours request failed (not "the day is full") → retry row.
  final bool hoursFailed;

  // ── Finance-dialog additions (website OfferFinanceDialog) ──
  /// "Buying as" (individuals/companies) — switches the ID ↔ CR label.
  final List<CustGroup> custGroups;
  final String custGroupId;
  final bool needIdentity;

  /// Manufacture year picked from the vehicle's fromYear..toYear range.
  final String year;

  /// Employment sector — '' unset | 'private' | 'governmental'.
  final String workType;

  /// Attached documents: kind -> base64 (no data-url prefix).
  final Map<String, String> docs;
  final Map<String, String> docNames;

  /// Privacy consent — gates the finance submit like the website.
  final bool accepted;

  OfferFormState copyWith({
    OfferFormPhase? phase,
    int? Function()? packageId,
    int? period,
    String? Function()? error,
    DateTime? Function()? prefDate,
    String? Function()? prefTime,
    List<String>? hours,
    bool? hoursLoading,
    bool? hoursFailed,
    List<CustGroup>? custGroups,
    String? custGroupId,
    bool? needIdentity,
    String? year,
    String? workType,
    Map<String, String>? docs,
    Map<String, String>? docNames,
    bool? accepted,
  }) =>
      OfferFormState(
        phase: phase ?? this.phase,
        packageId: packageId == null ? this.packageId : packageId(),
        period: period ?? this.period,
        error: error == null ? this.error : error(),
        prefDate: prefDate == null ? this.prefDate : prefDate(),
        prefTime: prefTime == null ? this.prefTime : prefTime(),
        hours: hours ?? this.hours,
        hoursLoading: hoursLoading ?? this.hoursLoading,
        hoursFailed: hoursFailed ?? this.hoursFailed,
        custGroups: custGroups ?? this.custGroups,
        custGroupId: custGroupId ?? this.custGroupId,
        needIdentity: needIdentity ?? this.needIdentity,
        year: year ?? this.year,
        workType: workType ?? this.workType,
        docs: docs ?? this.docs,
        docNames: docNames ?? this.docNames,
        accepted: accepted ?? this.accepted,
      );

  @override
  List<Object?> get props => [
        phase, packageId, period, error, prefDate, prefTime,
        hours, hoursLoading, hoursFailed,
        custGroups, custGroupId, needIdentity, year, workType,
        docs, docNames, accepted,
      ];
}

/// One cubit for the three offer application flows — the same three dialogs
/// the website opens from an offer detail page:
///  • maintenance offer  → POST /offers/reserve (name/phone/email + car info)
///  • plain vehicle offer → POST /online/contact-requests (callback lead)
///  • finance offer       → POST /online/finance-requests (source "Offer")
/// The app difference: only signed-in users reach this form, so identity
/// fields prefill from the account, and the car is always the supported
/// vehicle picked on the detail sheet's rail (no free car entry).
final class OfferFormCubit extends Cubit<OfferFormState> {
  OfferFormCubit({
    required this.kind,
    required this.detail,
    required this.vehicle,
    this.myCar,
    required OffersRepository offersRepo,
    required OnlineStoreRepository onlineRepo,
    required ProtectionRepository protectionRepo,
    required this.user,
    required String lang,
  })  : _offers = offersRepo,
        _online = onlineRepo,
        _protection = protectionRepo,
        super(OfferFormState(
          // The agreed buyer types until the server's load: the segmented
          // choice shows «فرد» picked from the first frame (never an empty
          // picker that reads as nothing chosen).
          custGroups: kind == OfferFormKind.finance
              ? OnlineStoreRepository.kDefaultCustGroups
              : const [],
          period: detail.defaultFinancePeriod ?? 60,
          packageId:
              detail.packages.isNotEmpty ? detail.packages.first.id : null,
        )) {
    name.text = user?.displayName(lang) ?? '';
    phone.text = displaySaPhone(user?.phone ?? '');
    email.text = user?.email ?? '';
    // The model year: the car's own year; a year range of one year is
    // that year (a wider range is picked from [reserveYears]).
    if ((vehicle?.year ?? '').isNotEmpty) {
      year.text = vehicle!.year!;
    } else if (manufactureYears.length == 1) {
      year.text = manufactureYears.single;
    }
    // "My car" (OfferMaintenance): prefill the same year / meter / VIN
    // fields from the garage car — the user can still edit them, and the
    // payload keys are unchanged.
    final mine = myCar;
    if (mine != null) {
      if ((mine.year ?? '').trim().isNotEmpty) year.text = mine.year!.trim();
      if ((mine.meterReading ?? 0) > 0) {
        meter.text = groupThousands('${mine.meterReading}');
      }
      if ((mine.vin ?? '').trim().isNotEmpty) vin.text = mine.vin!.trim();
    }
    if (kind == OfferFormKind.reserve && year.text.isNotEmpty) {
      emit(state.copyWith(year: year.text));
    }
    // Finance dialog: default manufacture year = newest of the supported
    // range (website years[0] ?? vehicle.year), and "Buying as" groups from
    // the shared form settings.
    // Board OfferReserve «الفرع» (FeatureFlags.offerRequestBranch): the
    // branch list loads only with the flag on.
    if (kind == OfferFormKind.contact && FeatureSwitches.offerRequestBranch) {
      // Background enrichment (flagged branch row): the request still
      // sends without a branch when the list can't load (r31 #28).
      _protection.branches().then((b) {
        if (isClosed) return;
        branches.value = b;
        branchId.value ??= b.firstOrNull?.id;
      });
    }
    if (kind == OfferFormKind.finance) {
      emit(state.copyWith(
          year: manufactureYears.firstOrNull ?? vehicle?.year ?? ''));
      // Background enrichment: the default buyer types stay when the
      // settings can't load (r31 #28).
      // The buyer type starts on «فرد» (G4) — the store forms' rule
      // ([defaultCustGroup]): the account's own group when it has one,
      // else the individual group, never simply the first one the server
      // lists (owner: it listed «شركات» first and the form opened on it).
      _online.formSettings().then((s) {
        if (isClosed || s.custGroups.isEmpty) return;
        final id = defaultCustGroup(s.custGroups, user?.custGroupId);
        final g = s.custGroups.where((g) => g.id == id).firstOrNull;
        emit(state.copyWith(
          custGroups: s.custGroups,
          custGroupId: id,
          needIdentity: g?.needIdentity ?? true,
        ));
      });
    }
  }

  final OfferFormKind kind;
  final OfferDetail detail;

  /// The supported vehicle chosen on the detail sheet's rail — the only car
  /// this request can be for. Null only when the offer lists no supported
  /// vehicles (those offers keep submitting without car identifiers).
  final OfferVehicle? vehicle;

  /// The garage car the request is for («لسيارتي»); null for «سيارة أخرى».
  final GarageCar? myCar;

  /// The «السيارة» row of the booking forms (boards OfferMaintForm /
  /// OfferReserve): the garage car's own line for «لسيارتي», else the
  /// eligible car picked on the offer page — model, trim when it adds
  /// something, year or range («كامري · GLE 2.5 · 2023–2026»). Empty when
  /// the offer names no car.
  String carLine(String lang) {
    final mine = myCar;
    if (mine != null) return mine.carLine(lang);
    final v = vehicle;
    // A year range stays whole («2023–2026»): a narrow row breaks before
    // it, never after its dash.
    return v == null
        ? ''
        : offerVehicleTitle(v, lang).replaceAll('–', '\u2060–\u2060');
  }

  /// The model years the maintenance booking offers in its «سنة الصنع»
  /// picker — the finance form's [manufactureYears] — when the request is
  /// for a year-range car whose year the app does not know (a garage car
  /// brings its own year). Empty → the year is already filled.
  List<String> get reserveYears {
    if ((myCar?.year ?? '').trim().isNotEmpty) return const [];
    final years = manufactureYears;
    return years.length > 1 ? years : const [];
  }

  /// The `service` of the days / hours requests (dashboard mig 1146): this
  /// offer's own booking hours («ساعات العمل والحجز» › «عروض الصيانة»). An
  /// offer without hours of its own follows the offers' common setting.
  String get hoursService => 'offer:${detail.offer.id}';

  final OffersRepository _offers;
  final OnlineStoreRepository _online;
  final ProtectionRepository _protection;
  final AppUser? user;

  final name = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  final identity = TextEditingController();
  final income = TextEditingController();
  final year = TextEditingController();
  final meter = TextEditingController();
  final vin = TextEditingController();
  final note = TextEditingController();
  final advance = TextEditingController();

  /// Board OfferReserve «الفرع» (FeatureFlags.offerRequestBranch): the
  /// branches and the pick; empty / null while the flag is off.
  final branches = ValueNotifier<List<MaintBranch>>(const []);
  final branchId = ValueNotifier<String?>(null);

  /// Website yearsFor(): every year in the supported vehicle's
  /// fromYear..toYear range, newest first; else the single `year`.
  List<String> get manufactureYears {
    final v = vehicle;
    if (v == null) return const [];
    final from = v.fromYear ?? 0;
    final to = v.toYear ?? 0;
    if (from > 1990 && to >= from) {
      return [for (var y = to; y >= from; y--) '$y'];
    }
    return (v.year ?? '').isEmpty ? const [] : [v.year!];
  }

  void selectPackage(int? id) => emit(state.copyWith(packageId: () => id));
  void selectPeriod(int p) => emit(state.copyWith(period: p));
  void setPrefTime(String? tm) => emit(state.copyWith(prefTime: () => tm));

  /// Date picked from the SHARED availability calendar → load that day's
  /// bookable time slots (maintenance GetAllAvailableHours cycle) and clear
  /// any previously chosen time, exactly like the booking flow.
  Future<void> pickPrefDate(DateTime d) async {
    emit(state.copyWith(
      prefDate: () => d,
      prefTime: () => null,
      hours: const [],
      hoursLoading: true,
      hoursFailed: false,
    ));
    try {
      final hours = await _protection.hours(d, service: hoursService);
      // Day A's late answer must not paint over day B's slots.
      if (isClosed || state.prefDate != d) return;
      emit(state.copyWith(hours: hours, hoursLoading: false));
    } on LoadFailure {
      if (isClosed || state.prefDate != d) return;
      emit(state.copyWith(hoursLoading: false, hoursFailed: true));
    }
  }
  /// The «سنة الصنع» pick (finance dropdown / booking picker). The booking
  /// sends the year field's text, so it follows the pick.
  void selectYear(String y) {
    year.text = y;
    emit(state.copyWith(year: y));
  }
  void setWorkType(String v) => emit(state.copyWith(workType: v));
  void setAccepted(bool v) => emit(state.copyWith(accepted: v));

  void selectCustGroup(String? id) {
    final g = state.custGroups.where((g) => g.id == id).firstOrNull;
    emit(state.copyWith(
      custGroupId: id ?? 'G4',
      needIdentity: g?.needIdentity ?? true,
    ));
  }

  void setDoc(String kind, String? base64, String? fileName) {
    final docs = Map<String, String>.from(state.docs);
    final names = Map<String, String>.from(state.docNames);
    if (base64 == null || base64.isEmpty) {
      docs.remove(kind);
      names.remove(kind);
    } else {
      docs[kind] = base64;
      names[kind] = fileName ?? kind;
    }
    emit(state.copyWith(docs: docs, docNames: names));
  }

  /// Absher/Yakeen autofill (website applyAbsher on the offer dialog).
  void applyAbsher({String? fullName, String? mobile9, String? identityNo}) {
    if ((fullName ?? '').trim().isNotEmpty) name.text = fullName!.trim();
    if ((mobile9 ?? '').trim().isNotEmpty) {
      phone.text = displaySaPhone('+966${mobile9!.trim()}');
    }
    if ((identityNo ?? '').trim().isNotEmpty) identity.text = identityNo!.trim();
  }

  /// Raw number for the API: display grouping («44,700») removed.
  String _digits(String raw) => raw.trim().replaceAll(RegExp(r'[,\s\u066C]'), '');

  String _fullPhone(String raw) {
    var p = raw.trim().replaceAll(RegExp(r'\s'), '');
    if (p.startsWith('+')) return p;
    if (p.startsWith('00')) return '+${p.substring(2)}';
    if (p.startsWith('0')) p = p.substring(1);
    return '+966$p';
  }

  bool _validate() {
    final okPhone =
        RegExp(r'^\+?\d{10,15}$').hasMatch(_fullPhone(phone.text));
    var ok = name.text.trim().isNotEmpty && okPhone;
    if (kind == OfferFormKind.finance) {
      ok = ok && (double.tryParse(_digits(income.text)) ?? 0) > 0;
    }
    if (!ok) emit(state.copyWith(error: () => 'invalid'));
    return ok;
  }

  /// Request number returned by the online-store endpoints (OfferSent).
  String? reference;

  /// The reservation GUID of a sent maintenance-offer booking: the done
  /// screen's «تابع حجزك» opens its tracking. Null for the other kinds, or
  /// when the server answered before the booking was saved.
  String? bookingGuid;

  /// One tap = one request ([InFlightLock]); a tap while one is in flight
  /// is ignored (false, nothing sent).
  final InFlightLock _submitLock = InFlightLock();

  Future<bool> submit(String lang) async =>
      await _submitLock.run(() => _submitOnce(lang)) ?? false;

  Future<bool> _submitOnce(String lang) async {
    if (!_validate()) return false;
    emit(state.copyWith(phase: OfferFormPhase.busy, error: () => null));

    final o = detail.offer;
    final v = vehicle;
    bool ok;
    switch (kind) {
      case OfferFormKind.reserve:
        // Website OfferReserveDialog payload verbatim: subject = title —
        // package, message packs the vehicle details. The car identity is the
        // rail-selected supported vehicle.
        final pkg = detail.packages
            .where((p) => p.id == state.packageId)
            .firstOrNull;
        final parts = <String>[
          if (v != null)
            'Model: ${v.nameEn ?? v.nameAr ?? ''} ${v.groupEn ?? ''}'.trim(),
          if (year.text.trim().isNotEmpty) 'Year: ${year.text.trim()}',
          if (meter.text.trim().isNotEmpty) 'Meter: ${_digits(meter.text)}',
          if (vin.text.trim().isNotEmpty) 'VIN: ${vin.text.trim()}',
          if (pkg != null) 'Package: ${pkg.titleEn ?? pkg.titleAr ?? ''}',
          if (note.text.trim().isNotEmpty) 'Note: ${note.text.trim()}',
        ];
        final reserved = await _offers.reserve({
          'offerId': o.id,
          'userId': user?.userId,
          'name': name.text.trim(),
          'email': email.text.trim().isEmpty ? null : email.text.trim(),
          'phone': _fullPhone(phone.text),
          'subject': pkg == null
              ? o.title(lang)
              : '${o.title(lang)} — ${pkg.title(lang)}',
          'message': parts.join(' | '),
          'preferredDate':
              state.prefDate?.toIso8601String().substring(0, 10),
          'preferredTime': state.prefTime,
          'vehicleLine': v == null
              ? null
              : ('${v.nameEn ?? v.nameAr ?? ''} ${v.groupEn ?? ''} ${v.year ?? ''}'
                          .trim() +
                      (vin.text.trim().isEmpty
                          ? ''
                          : ' — VIN ${vin.text.trim()}'))
                  .trim(),
        });
        ok = reserved.ok;
        bookingGuid = reserved.id;
      case OfferFormKind.contact:
        // Website OfferPurchaseDialog → contact request; note carries the
        // offer title so sales sees the source. Car identifiers come from
        // the selected supported vehicle (same payload keys as before).
        final res = await _online.submitContact({
          'name': name.text.trim(),
          'phone': _fullPhone(phone.text),
          'email': email.text.trim().isEmpty ? null : email.text.trim(),
          'quantity': 1,
          'brandID': v?.brandId,
          'productGroupID': v?.groupId,
          'productTypeID': v?.productTypeId,
          'modelYear': v?.year,
          'custGroupID': 'G4',
          // FeatureFlags.offerRequestBranch: absent while off.
          ...offerContactBranchFields(branchId.value),
          'note': [
            'Offer: ${o.titleEn ?? o.titleAr ?? o.id}',
            if (vin.text.trim().isNotEmpty) 'VIN: ${vin.text.trim()}',
            if (note.text.trim().isNotEmpty) note.text.trim(),
          ].join(' | '),
        });
        ok = res.ok;
        reference = res.reference;
      case OfferFormKind.finance:
        // Website OfferFinanceDialog payload, field-for-field: finance
        // request with source "Offer"; the bank is derived server-side from
        // the offer's BankGuid (no bankID is sent).
        final id = identity.text.trim();
        final res = await _online.submitFinance({
          'source': 'Offer',
          'offerID': o.id,
          'fullNameAr': name.text.trim(),
          'fullNameEn': name.text.trim(),
          'phoneNumber': _fullPhone(phone.text),
          'webUserID': user?.userId,
          'email': email.text.trim().isEmpty ? null : email.text.trim(),
          'custType': state.needIdentity ? 'G4' : 'G3',
          if (state.needIdentity)
            'identityNo': id.isEmpty ? null : id
          else
            'cn': id.isEmpty ? null : id,
          // Best available product handle for the chosen supported car.
          'productID': v?.productTypeId ?? v?.groupId,
          'modelYear': state.year.isNotEmpty
              ? state.year
              : (v?.year ?? (v?.fromYear == null ? null : '${v!.fromYear}')),
          'income': double.tryParse(_digits(income.text)),
          'firstPayment': double.tryParse(_digits(advance.text)),
          'period': state.period,
          'message': note.text.trim().isEmpty ? null : note.text.trim(),
          'workType': state.workType.isEmpty ? null : state.workType,
          for (final kind in kFinanceDocKinds)
            if ((state.docs[kind] ?? '').isNotEmpty) kind: state.docs[kind],
        });
        ok = res.ok;
        reference = res.reference;
    }

    FunnelEvents.offerRequest(
      id: o.id,
      kind: kind.name,
      type: o.typeNameEn,
      ok: ok,
    );
    if (isClosed) return ok;
    emit(state.copyWith(
        phase: ok ? OfferFormPhase.done : OfferFormPhase.failed));
    return ok;
  }

  @override
  Future<void> close() {
    for (final c in [
      name, phone, email, identity, income, year, meter, vin, note, advance,
    ]) {
      c.dispose();
    }
    branches.dispose();
    branchId.dispose();
    return super.close();
  }
}


/// The car-offer contact request's branch key: `{'branchId': id}` with
/// FeatureFlags.offerRequestBranch on and a branch picked, else nothing (the
/// payload stays byte-identical).
Map<String, dynamic> offerContactBranchFields(String? branchId) =>
    FeatureSwitches.offerRequestBranch && (branchId ?? '').isNotEmpty
    ? {'branchId': branchId}
    : const {};

/// «44700» → «44,700» (display only; the API gets the raw digits).
String groupThousands(String raw) {
  final d = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (d.isEmpty) return '';
  final b = StringBuffer();
  for (var i = 0; i < d.length; i++) {
    if (i > 0 && (d.length - i) % 3 == 0) b.write(',');
    b.write(d[i]);
  }
  return b.toString();
}

/// Saudi mobile for display: «+966500000000» → «+966 50 000 0000»
/// (the board's «+966 55 123 4567»). Anything else is returned as-is.
String displaySaPhone(String raw) {
  var d = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (d.startsWith('00966')) d = d.substring(5);
  if (d.startsWith('966')) d = d.substring(3);
  if (d.startsWith('0')) d = d.substring(1);
  if (d.length != 9) return raw.trim();
  return '+966 ${d.substring(0, 2)} ${d.substring(2, 5)} ${d.substring(5)}';
}
