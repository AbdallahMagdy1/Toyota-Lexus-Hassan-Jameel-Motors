import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/in_flight.dart';

import '../../../shared/widgets/ltr_input.dart'
    show GroupedDigitsController, ungroupDigits;
import '../../auth/domain/app_user.dart';
import '../../online_store/data/online_store_repository.dart';
import '../domain/finance_math.dart';
import '../domain/finance_models.dart';
import '../../../shared/data/lowest_monthly.dart' show financeRuleTerm;
import '../../../core/analytics/funnel_events.dart';

enum FinanceLeadPhase { editing, busy, done, failed }

/// Website FinanceDocUploads keys — sent verbatim in the submit payload.
const kFinanceDocKinds = [
  'identityImage',
  'license',
  'salaryDefinitionLetter',
  'insurance',
  'accountStatement',
];

final class FinanceLeadState extends Equatable {
  const FinanceLeadState({
    this.phase = FinanceLeadPhase.editing,
    this.period = 60,
    this.advance,
    this.error = false,
    this.workType = '',
    this.docs = const {},
    this.docNames = const {},
    this.accepted = false,
    this.reference,
    this.bankIndex = 0,
  });

  final FinanceLeadPhase phase;
  final int period;

  /// Optional down-payment override (null = bank's own advance rate).
  final double? advance;
  final bool error;

  /// جهة العمل — '' unset | 'private' | 'governmental' (website FinanceSector;
  /// unset by default, tap again to deselect).
  final String workType;

  /// Attached documents: kind -> base64 (no data-url prefix).
  final Map<String, String> docs;
  final Map<String, String> docNames;

  /// Privacy consent — the website's PrivacyConsent gate on submit.
  final bool accepted;

  /// Ticket number returned by the backend on success.
  final String? reference;

  /// Index into [FinanceLeadCubit.banks] (the FinBank step's choice).
  final int bankIndex;

  FinanceLeadState copyWith({
    FinanceLeadPhase? phase,
    int? period,
    double? Function()? advance,
    bool? error,
    String? workType,
    Map<String, String>? docs,
    Map<String, String>? docNames,
    bool? accepted,
    String? Function()? reference,
    int? bankIndex,
  }) => FinanceLeadState(
    phase: phase ?? this.phase,
    period: period ?? this.period,
    advance: advance == null ? this.advance : advance(),
    error: error ?? this.error,
    workType: workType ?? this.workType,
    docs: docs ?? this.docs,
    docNames: docNames ?? this.docNames,
    accepted: accepted ?? this.accepted,
    reference: reference == null ? this.reference : reference(),
    bankIndex: bankIndex ?? this.bankIndex,
  );

  @override
  List<Object?> get props => [
    phase,
    period,
    advance,
    error,
    workType,
    docs,
    docNames,
    accepted,
    reference,
    bankIndex,
  ];
}

/// The website's FinanceRequestModal: a live computeFinance estimate next to
/// a lead form, POSTing /online/finance-requests with source "FinancePage".
/// The bank FK travels via offerID (the bank's finance record), exactly like
/// the website. NOTE: the website removed the "Buying as" selector here —
/// finance-page applicants are always individuals (custType G4, national ID).
final class FinanceLeadCubit extends Cubit<FinanceLeadState> {
  FinanceLeadCubit({
    required FinanceBank bank,
    required this.car,
    List<FinanceBank>? banks,
    required OnlineStoreRepository onlineRepo,
    required this.user,
    required String lang,
    required this.custGroups,
    int? initialPeriod,
  }) : // every bank priced for THIS car (bank-offer rate, else base)
       banks = [
         for (final b in (banks == null || banks.isEmpty) ? [bank] : banks)
           b.forCar(car),
       ],
       _online = onlineRepo,
       super(
         FinanceLeadState(
           // LowestMonthly preselect: the caller's term, else the bank's
           // rule term (max ≥ 12, else default ≥ 12).
           period:
               initialPeriod ??
               financeRuleTerm(bank) ??
               bank.defaultFinancePeriod,
           bankIndex: banks == null
               ? 0
               : banks.indexWhere((b) => b == bank).clamp(0, banks.length),
         ),
       ) {
    name.text = user?.displayName(lang) ?? '';
    phone.text = user?.phone ?? '';
    email.text = user?.email ?? '';
    advanceCtrl.addListener(() {
      final v = double.tryParse(advanceCtrl.text.trim());
      emit(state.copyWith(advance: () => (v ?? 0) > 0 ? v : null));
    });
  }

  /// Banks the FinBank step offers (the hub's lineup), each priced for [car];
  /// defaults to the one bank the wizard was opened with.
  final List<FinanceBank> banks;

  /// The chosen bank — its offerId is what the payload carries.
  FinanceBank get bank => banks[state.bankIndex.clamp(0, banks.length - 1)];
  final FinanceVehicle car;
  final OnlineStoreRepository _online;
  final AppUser? user;
  final List<FinanceCustGroup> custGroups;

  final name = TextEditingController();
  // «50 987 6543» / «14,500» however the value arrives (typed, prefilled,
  // Absher); the payload strips the separators as before.
  final phone = GroupedDigitsController.saudiNational();
  final email = TextEditingController();
  final identity = TextEditingController();
  final income = GroupedDigitsController.thousands();
  final advanceCtrl = TextEditingController();
  final note = TextEditingController();

  double get price => car.minPrice ?? 0;

  FinanceEstimate get estimate => computeFinance(
    price,
    bank,
    state.period > bank.maxFinancePeriod ? bank.maxFinancePeriod : state.period,
    customFirstPay: state.advance,
  );

  void selectPeriod(int p) => emit(state.copyWith(period: p));

  /// FinBank step: pick another bank; the term is capped to its maximum.
  void selectBank(int index) {
    if (index < 0 || index >= banks.length) return;
    final b = banks[index];
    emit(
      state.copyWith(
        bankIndex: index,
        period: state.period > b.maxFinancePeriod ? b.maxFinancePeriod : null,
      ),
    );
  }

  /// Monthly estimate for [b] with the current term and down payment.
  FinanceEstimate estimateFor(FinanceBank b) => computeFinance(
    price,
    b,
    state.period > b.maxFinancePeriod ? b.maxFinancePeriod : state.period,
    customFirstPay: state.advance,
  );

  void setWorkType(String v) => emit(state.copyWith(workType: v));

  void setAccepted(bool v) => emit(state.copyWith(accepted: v));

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

  /// Absher/Yakeen autofill applied to the form (website applyAbsher).
  void applyAbsher({String? fullName, String? mobile9, String? identityNo}) {
    if ((fullName ?? '').trim().isNotEmpty) name.text = fullName!.trim();
    // Local 9 digits; _fullPhone adds +966 for the payload (unchanged), and
    // the phone wizard shows them beside its fixed «+966» prefix.
    if ((mobile9 ?? '').trim().isNotEmpty) {
      phone.text = mobile9!.trim();
    }
    if ((identityNo ?? '').trim().isNotEmpty) {
      identity.text = identityNo!.trim();
    }
  }

  String _fullPhone(String raw) {
    var p = raw.trim().replaceAll(RegExp(r'\s'), '');
    if (p.startsWith('+')) return p;
    if (p.startsWith('00')) return '+${p.substring(2)}';
    if (p.startsWith('0')) p = p.substring(1);
    return '+966$p';
  }

  /// [extras] carries the board-only answers (FeatureFlags
  /// .financeExtendedApplication); null leaves the payload byte-for-byte as
  /// before.
  /// One tap = one finance request ([InFlightLock]).
  final InFlightLock _submitLock = InFlightLock();

  Future<bool> submit({Map<String, dynamic>? extras}) async =>
      await _submitLock.run(() => _submitOnce(extras: extras)) ?? false;

  Future<bool> _submitOnce({Map<String, dynamic>? extras}) async {
    // Website handleSubmit gates: name, phone (\+?\d{10,15}) and net income.
    final ok =
        name.text.trim().isNotEmpty &&
        RegExp(r'^\+?\d{10,15}$').hasMatch(_fullPhone(phone.text)) &&
        (double.tryParse(ungroupDigits(income.text)) ?? 0) > 0;
    if (!ok) {
      emit(state.copyWith(error: true));
      return false;
    }
    emit(state.copyWith(phase: FinanceLeadPhase.busy, error: false));
    final est = estimate;
    final res = await _online.submitFinance({
      'fullNameAr': name.text.trim(),
      'fullNameEn': name.text.trim(),
      'phoneNumber': _fullPhone(phone.text),
      'webUserID': user?.userId,
      'email': email.text.trim().isEmpty ? null : email.text.trim(),
      // Website: applicants here are individuals — custType fixed G4,
      // the number is always an identity number (never a CR).
      'custType': 'G4',
      'identityNo': identity.text.trim().isEmpty ? null : identity.text.trim(),
      'productID': car.productId,
      'colorID': car.colorId,
      'colorGroup': car.colorGroupId,
      'modelYear': car.year,
      'offerID': bank.offerId,
      'source': 'FinancePage',
      // FinWork groups the salary («14,500»): send the digits.
      'income': double.tryParse(ungroupDigits(income.text)),
      'monthlyAmount': est.monthly.roundToDouble(),
      'firstPayment': est.firstPay.roundToDouble(),
      'period': est.period,
      'message': note.text.trim().isEmpty ? null : note.text.trim(),
      // Website FinanceDocUploads payload: جهة العمل (only when picked)
      // + base64 documents.
      'workType': state.workType.isEmpty ? null : state.workType,
      for (final kind in kFinanceDocKinds)
        if ((state.docs[kind] ?? '').isNotEmpty) kind: state.docs[kind],
      'applicationExtras': ?extras,
    });
    FunnelEvents.financeApplySubmit(
      ok: res.ok,
      source: 'finance',
      bank: bank.nameEn,
      model: car.groupEn,
    );
    if (isClosed) return res.ok;
    emit(
      state.copyWith(
        phase: res.ok ? FinanceLeadPhase.done : FinanceLeadPhase.failed,
        reference: () => res.reference,
      ),
    );
    return res.ok;
  }

  @override
  Future<void> close() {
    for (final c in [name, phone, email, identity, income, advanceCtrl, note]) {
      c.dispose();
    }
    return super.close();
  }
}
