import '../../../shared/layout/text_lines.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import '../../../shared/widgets/form_draft_scope.dart';
import '../../../shared/widgets/board_checkbox.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/theme/app_palette.dart' show AppPalette;
import '../../../core/config/feature_flags.dart';
import '../../../core/theme/theme_factory.dart' show kAppFontFamily, lineStrongOf;
import '../../../core/utils/motion.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/back_header.dart';
import '../../../shared/widgets/snack_clearance.dart';
import '../../content/contact_screen.dart';
import '../../home/presentation/widgets/home_bits.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../bloc/finance_lead_cubit.dart';
import '../domain/finance_models.dart';
import 'finance_car_calc_sheet.dart';
import 'finance_lead_sheet.dart' show AbsherAutofillButton, FinanceStepList;
import 'widgets/bank_logo.dart';
import 'widgets/fin_kit.dart';
import 'widgets/offer_rate_badge.dart';
import '../../../shared/widgets/car_image_fallback.dart';
import '../../../core/utils/bidi.dart' show ltrPercent;
import '../../../shared/widgets/ltr_input.dart'
    show ThousandsFormatter, ltrValueAlign, ungroupDigits;
import '../../../shared/widgets/copyable_value.dart';
import '../../../shared/widgets/app_media.dart';
import '../../../core/design/tokens.dart';
import '../../../core/utils/digits.dart';
import '../../../shared/uploads/doc_picker.dart';

/// The finance application on phones as the board's full-page wizard
/// (FinBank → FinPersonal → FinWork → FinDocs → FinSent). Same
/// [FinanceLeadCubit], same validation, same payload; the board-only
/// answers are behind [FeatureFlags.financeExtendedApplication].
final class FinanceWizardPage extends StatefulWidget {
  const FinanceWizardPage({super.key, this.initialStep = 0});

  /// Preview/test hook: open on a later step.
  final int initialStep;

  @override
  State<FinanceWizardPage> createState() => _FinanceWizardPageState();
}

final class _FinanceWizardPageState extends State<FinanceWizardPage> {
  static const _steps = 4;
  late int _step = widget.initialStep.clamp(0, _steps - 1);
  final _scroll = ScrollController();

  // Board-only answers (sent only with the flag on).
  final _nameEn = TextEditingController();
  final _city = TextEditingController();
  final _job = TextEditingController();
  final _fines = TextEditingController();
  final _obligations = TextEditingController();
  var _company = false;
  var _female = false;
  var _whatsapp = true;
  int? _salaryBank;
  final _answers = <String, bool>{
    'simahDefaults': false,
    'trafficFines': false,
    'mortgage': false,
    'otherObligations': false,
  };

  // Inline step validation (the cubit re-checks on submit).
  String? _nameErr, _phoneErr, _incomeErr;

  @override
  void initState() {
    super.initState();
    // Show the local 9-digit mobile beside the fixed +966 prefix; the
    // cubit's _fullPhone turns it back into +966… for the payload.
    final c = context.read<FinanceLeadCubit>().phone;
    var p = c.text.replaceAll(RegExp(r'\s'), '');
    if (p.startsWith('+966')) p = p.substring(4);
    if (p.startsWith('00966')) p = p.substring(5);
    if (p.startsWith('0')) p = p.substring(1);
    c.text = p;
  }

  @override
  void dispose() {
    for (final c in [_nameEn, _city, _job, _fines, _obligations]) {
      c.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  void _go(int step) {
    setState(() => _step = step.clamp(0, _steps - 1));
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  bool _validate(AppLocalizations t, FinanceLeadCubit cubit) {
    if (_step == 1) {
      final phone = cubit.phone.text.replaceAll(RegExp(r'\s'), '');
      setState(() {
        _nameErr = cubit.name.text.trim().isEmpty ? t.fwNameError : null;
        _phoneErr = RegExp(r'^\d{9,12}$').hasMatch(phone)
            ? null
            : t.fwPhoneError;
      });
      return _nameErr == null && _phoneErr == null;
    }
    if (_step == 2) {
      final ok = (double.tryParse(ungroupDigits(cubit.income.text)) ?? 0) > 0;
      setState(() => _incomeErr = ok ? null : t.fwIncomeError);
      return ok;
    }
    return true;
  }

  Map<String, dynamic>? _extras(FinanceLeadCubit cubit) {
    if (!FeatureFlags.financeExtendedApplication) return null;
    return {
      'customerType': _company ? 'business' : 'individual',
      'fullNameEn': _nameEn.text.trim(),
      'gender': _female ? 'female' : 'male',
      'city': _city.text.trim(),
      'whatsappUpdates': _whatsapp,
      'jobTitle': _job.text.trim(),
      'salaryBank': _salaryBank == null
          ? null
          : cubit.banks[_salaryBank!].bankId ??
                cubit.banks[_salaryBank!].priceListTypeId,
      ..._answers,
      if (_obligations.text.trim().isNotEmpty)
        'monthlyObligations': double.tryParse(ungroupDigits(_obligations.text)),
      if (_answers['trafficFines'] == true)
        'trafficFinesAmount': double.tryParse(_fines.text.trim()),
    };
  }

  void _back() {
    if (_step == 0) {
      Navigator.of(context).maybePop();
    } else {
      _go(_step - 1);
    }
  }

  /// r31 #34: the unsent application's local draft (ID and salary stay in
  /// the keychain); dropped once the application is sent.
  final _draft = GlobalKey<FormDraftScopeState>();
  bool _draftSent = false;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<FinanceLeadCubit>();
    final done = context.select(
      (FinanceLeadCubit c) => c.state.phase == FinanceLeadPhase.done,
    );
    if (done && !_draftSent) {
      _draftSent = true;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _draft.currentState?.sent(),
      );
    }
    final car = cubit.car;
    return FormDraftScope(
      key: _draft,
      form: 'finance:${car.productId ?? ''}:${car.year ?? ''}',
      fields: () => {
        'name': cubit.name,
        'phone': cubit.phone,
        'email': cubit.email,
        'identity': cubit.identity,
        'income': cubit.income,
        'advance': cubit.advanceCtrl,
        'note': cubit.note,
        'nameEn': _nameEn,
        'city': _city,
        'job': _job,
        'fines': _fines,
        'obligations': _obligations,
      },
      child: Builder(builder: _page),
    );
  }

  Widget _page(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.watch<FinanceLeadCubit>();
    final state = cubit.state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;
    final labels = [
      t.finStepBank,
      t.finStepPersonal,
      t.finStepWork,
      t.finStepDocs,
    ];
    final done = state.phase == FinanceLeadPhase.done;

    final body = done
        ? _SentBody._build(context, cubit, lang)
        : [
            // r31 #34: «تابع من حيث توقفت» over whichever step is open.
            const DraftResumeSlot(
              padding: EdgeInsets.only(bottom: Space.m),
            ),
            ...switch (_step) {
              0 => [_BankStep(cubit: cubit, lang: lang)],
              1 => _personal(context, t, cubit),
              2 => _work(context, t, cubit, lang),
              // Phone: the consent sits in the sticky footer by the submit
              // button (in the list it was half under the bar at rest).
              _ => [
                _DocsStep(
                  cubit: cubit,
                  consentInList: MediaQuery.sizeOf(context).width >= 840,
                ),
              ],
            },
          ];

    final docRows = _DocsStep.rowsFor(t, state.workType);
    final attached = docRows
        .where((r) => (state.docs[r.$1] ?? '').isNotEmpty)
        .length;

    // iPad / wide (board iPad_FinWork): header across, a 280pt side column
    // (step list + chosen bank) and the step in a card with its footer.
    if (MediaQuery.sizeOf(context).width >= 840 && !done) {
      return _wide(context, t, cubit, lang, labels, body);
    }

    return PopScope(
      canPop: _step == 0 || done,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(_step - 1);
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Column(
          children: [
            if (!done)
              SafeArea(
                bottom: false,
                child: BackHeader(
                  title: t.finApplyTitle,
                  onBack: _back,
                  trailing: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Tooltip(
                      message: t.fwHelp,
                      child: Material(
                        color: scheme.surface,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  const Scaffold(body: ContactScreen()),
                            ),
                          ),
                          child: const SizedBox(
                            width: 44,
                            height: 44,
                            child: Icon(Icons.phone_outlined, size: IconSizes.m),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              )
            else
              const SafeArea(bottom: false, child: SizedBox(height: 46)),
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                children: [
                  if (!done) ...[
                    _Progress(step: _step, total: _steps, label: labels[_step]),
                    const SizedBox(height: 14),
                  ],
                  ...body,
                ],
              ),
            ),
            // Board `.sticky`; toasts float above it (AbsherFilled).
            StickyFooterClearance(
              child: DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.surface.withValues(alpha: 0.86),
                border: Border(top: BorderSide(color: scheme.outlineVariant)),
              ),
              child: SafeArea(
                top: false,
                minimum: const EdgeInsets.only(bottom: 34),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!done && _step == 3) ...[
                        _FinConsentRow(cubit: cubit),
                        const SizedBox(height: 4),
                        Text(
                          t.fwAttachedCount('$attached', '${docRows.length}'),
                          textAlign: TextAlign.center,
                          style: finCap(context),
                        ),
                        const SizedBox(height: 8),
                        if (state.phase == FinanceLeadPhase.failed ||
                            state.error)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              state.error
                                  ? t.formCheckFields
                                  : t.offersSubmitFailed,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: scheme.error,
                                fontSize: TypeScale.label,
                              ),
                            ),
                          ),
                      ],
                      FinPrimaryButton(
                        label: done
                            ? t.fwTrack
                            : _step == 3
                            ? t.fwSend
                            : t.finNextStep(labels[_step + 1]),
                        busy: state.phase == FinanceLeadPhase.busy,
                        onPressed: done
                            ? () {
                                Navigator.of(context).pop();
                                context.go(Routes.financeRequests);
                              }
                            : _step == 3
                            ? (state.accepted
                                  ? () => cubit.submit(extras: _extras(cubit))
                                  : null)
                            : () {
                                if (_validate(t, cubit)) _go(_step + 1);
                              },
                      ),
                    ],
                  ),
                ),
              ),
            ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _wide(
    BuildContext context,
    AppLocalizations t,
    FinanceLeadCubit cubit,
    String lang,
    List<String> labels,
    List<Widget> body,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final state = cubit.state;
    final est = cubit.estimate;
    final bank = cubit.bank;
    final car = cubit.car;
    final last = _step == _steps - 1;
    final sideLabels = [
      t.finStepBank,
      t.fwStepPersonalFull,
      t.finStepWork,
      t.finStepDocs,
      t.fwStepSend,
    ];
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(_step - 1);
      },
      child: Material(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // A minimum, not a fixed, height: the title + subtitle grow
                // at large text (iPad_FinWork overflowed at 2×).
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).backButtonTooltip,
                        style: IconButton.styleFrom(
                          backgroundColor: scheme.surface,
                          minimumSize: const Size.square(44),
                        ),
                        onPressed: _back,
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                t.finApplyTitle,
                                style: const TextStyle(
                                  fontSize: 24,
                                  height: 1.15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  '${car.group(lang)} · ',
                                  style: finCap(context),
                                ),
                                if (cubit.price > 0)
                                  FinAmount(
                                    cubit.price,
                                    fontSize: TypeScale.small,
                                    color: scheme.onSurfaceVariant,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 280,
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              FinanceStepList(
                                step: _step,
                                labels: sideLabels,
                                onStep: _go,
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: finCard(context),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      t.finSelectedBank,
                                      style: finCap(context),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        BankLogo(
                                          url: bank.logo,
                                          name: bank.name(lang),
                                          height: 40,
                                          width: 72,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            bank.name(lang),
                                            style: const TextStyle(
                                              fontSize: TypeScale.bodyLarge,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        TextButton(
                                          style: TextButton.styleFrom(
                                            minimumSize: const Size(44, 44),
                                            // Links are ink.
                                            foregroundColor:
                                                AppPalette.of(context).link,
                                          ),
                                          onPressed: () => _go(0),
                                          child: Text(t.mbChange),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text.rich(
                                      finEstimateSpan(
                                        t,
                                        est.monthly,
                                        bank.financeRate,
                                        fontSize:
                                            finCap(context).fontSize ?? 12,
                                        color: finCap(context).color,
                                      ),
                                      style: finCap(context),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Container(
                          decoration: finCard(context),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: ListView(
                                  controller: _scroll,
                                  padding: const EdgeInsets.fromLTRB(
                                    24,
                                    22,
                                    24,
                                    22,
                                  ),
                                  children: body,
                                ),
                              ),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  border: Border(
                                    top: BorderSide(
                                      color: scheme.outlineVariant,
                                    ),
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    24,
                                    14,
                                    24,
                                    18,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          state.error
                                              ? t.formCheckFields
                                              : t.fwPrivacyNote,
                                          style: state.error
                                              ? TextStyle(
                                                  fontSize: TypeScale.small,
                                                  color: scheme.error,
                                                )
                                              : finCap(context),
                                        ),
                                      ),
                                      if (_step > 0) ...[
                                        OutlinedButton(
                                          style: OutlinedButton.styleFrom(
                                            minimumSize: const Size(120, 52),
                                            foregroundColor: scheme.onSurface,
                                            side: BorderSide(
                                              color: scheme.outlineVariant,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  Corners.control,
                                            ),
                                            textStyle: const TextStyle(
                                              fontFamily: kAppFontFamily,
                                              fontSize: TypeScale.title,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          onPressed: () => _go(_step - 1),
                                          child: Text(t.finPrevious),
                                        ),
                                        const SizedBox(width: 12),
                                      ],
                                      SizedBox(
                                        width: 220,
                                        child: FinPrimaryButton(
                                          label: last
                                              ? t.fwSend
                                              : t.finNextStep(
                                                  labels[_step + 1],
                                                ),
                                          busy:
                                              state.phase ==
                                              FinanceLeadPhase.busy,
                                          onPressed: last
                                              ? (state.accepted
                                                    ? () => cubit.submit(
                                                        extras: _extras(cubit),
                                                      )
                                                    : null)
                                              : () {
                                                  if (_validate(t, cubit)) {
                                                    _go(_step + 1);
                                                  }
                                                },
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── FinPersonal ──
  List<Widget> _personal(
    BuildContext context,
    AppLocalizations t,
    FinanceLeadCubit cubit,
  ) {
    const gap = SizedBox(height: 14);
    final ext = FeatureFlags.financeExtendedApplication;
    return [
      _AbsherCard(onFilled: cubit.applyAbsher),
      gap,
      if (ext) ...[
        FinFieldLabel(t.fwCustType),
        FinSeg<bool>(
          label: t.fwCustType,
          values: const [false, true],
          labelOf: (c) => c ? t.fwCompany : t.fwIndividual,
          selected: _company,
          onChanged: (c) => setState(() => _company = c),
        ),
        gap,
      ],
      FinFieldLabel(t.fwNameAr),
      TextField(
        controller: cubit.name,
        autofillHints: const [AutofillHints.name],
        textInputAction: TextInputAction.next,
        style: const TextStyle(fontSize: TypeScale.title),
        decoration: finInputDecoration(context).copyWith(errorText: _nameErr),
      ),
      if (ext) ...[
        gap,
        FinFieldLabel(t.fwNameEn),
        Directionality(
          textDirection: TextDirection.ltr,
          child: TextField(
            controller: _nameEn,
            // Board: Latin values on the start edge (right in Arabic).
            textAlign: ltrValueAlign(context),
            style: const TextStyle(fontSize: TypeScale.title),
            decoration: finInputDecoration(context),
          ),
        ),
      ],
      gap,
      FinFieldLabel(t.formPhone),
      _PhoneField(controller: cubit.phone, error: _phoneErr),
      gap,
      // A company applies with its commercial registration, not a person's ID.
      FinFieldLabel(ext && _company ? t.formCN : t.fwNationalId),
      Directionality(
        textDirection: TextDirection.ltr,
        child: TextField(
          controller: cubit.identity,
          textAlign: ltrValueAlign(context),
          keyboardType: TextInputType.number,
          inputFormatters: [
            const LatinDigitsFormatter(),
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(10),
          ],
          style: const TextStyle(fontSize: TypeScale.title),
          decoration: finInputDecoration(context),
        ),
      ),
      if (ext) ...[
        gap,
        FinFieldLabel(t.fwGender),
        FinSeg<bool>(
          label: t.fwGender,
          values: const [false, true],
          labelOf: (f) => f ? t.fwFemale : t.fwMale,
          selected: _female,
          onChanged: (f) => setState(() => _female = f),
        ),
        gap,
        FinFieldLabel(t.fwCity),
        TextField(
          controller: _city,
          style: const TextStyle(fontSize: TypeScale.title),
          decoration: finInputDecoration(context),
        ),
        const SizedBox(height: 4),
        MergeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      t.fwWhatsapp,
                      style: const TextStyle(fontSize: TypeScale.bodyLarge),
                    ),
                  ),
                ),
                Directionality(
  // Board `.toggle`: ON = knob on the physical right, in Arabic too.
  textDirection: TextDirection.ltr,
  child: Switch.adaptive(
                  value: _whatsapp,
                  onChanged: (v) => setState(() => _whatsapp = v),
                ),
),
              ],
            ),
          ),
        ),
      ],
    ];
  }

  // ── FinWork ──
  List<Widget> _work(
    BuildContext context,
    AppLocalizations t,
    FinanceLeadCubit cubit,
    String lang,
  ) {
    const gap = SizedBox(height: 14);
    final ext = FeatureFlags.financeExtendedApplication;
    final state = cubit.state;
    // iPad (board iPad_FinWork): fields in two columns, salary bank beside
    // monthly obligations, the questions as plain rows without a heading.
    final wide = MediaQuery.sizeOf(context).width >= 840;
    Widget pair(Widget a, Widget b) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: a),
        SizedBox(width: wide ? 24 : 8),
        Expanded(child: b),
      ],
    );
    final salaryBank = FinSelectField<int>(
      label: t.fwSalaryBank,
      value: _salaryBank,
      options: [for (var i = 0; i < cubit.banks.length; i++) i],
      labelOf: (i) => cubit.banks[i].name(lang),
      onChanged: (i) => setState(() => _salaryBank = i),
    );
    final obligations = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FinFieldLabel(t.fwMonthlyObligations),
        TextField(
          controller: _obligations,
          keyboardType: TextInputType.number,
          inputFormatters: const [ThousandsFormatter()],
          style: const TextStyle(fontSize: TypeScale.title),
          decoration: finInputDecoration(
            context,
          ).copyWith(suffixIcon: _RiyalSuffix()),
        ),
      ],
    );
    final salary = TextField(
      controller: cubit.income,
      keyboardType: TextInputType.number,
      // FinWork board «14,500»; the cubit sends the plain digits.
      inputFormatters: const [ThousandsFormatter()],
      style: const TextStyle(fontSize: TypeScale.title),
      decoration: finInputDecoration(
        context,
      ).copyWith(errorText: _incomeErr, suffixIcon: _RiyalSuffix()),
    );
    return [
      FinFieldLabel(t.finWorkSector),
      FinSeg<String>(
        label: t.finWorkSector,
        values: const ['private', 'governmental'],
        labelOf: (v) => v == 'private' ? t.finPrivate : t.finGov,
        // Unset ('' — the website default) shows no thumb.
        selected: state.workType,
        onChanged: cubit.setWorkType,
      ),
      gap,
      if (ext)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FinFieldLabel(t.fwJobTitle),
                  TextField(
                    controller: _job,
                    style: const TextStyle(fontSize: TypeScale.title),
                    decoration: finInputDecoration(context),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [FinFieldLabel(t.fwNetSalary), salary],
              ),
            ),
          ],
        )
      else ...[
        FinFieldLabel(t.fwNetSalary),
        salary,
      ],
      if (ext && wide) ...[gap, pair(salaryBank, obligations)],
      if (ext && !wide) ...[
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Semantics(
            header: true,
            child: Text(
              t.fwQuestionsTitle,
              style: const TextStyle(fontSize: TypeScale.title, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        gap,
      ],
      if (ext) ...[
        if (wide) gap,
        Container(
          padding: wide
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 14),
          decoration: wide ? null : finCard(context),
          child: Column(
            children: [
              for (final (i, (key, q)) in [
                ('simahDefaults', t.fwQSimah),
                ('trafficFines', t.fwQFines),
                ('mortgage', t.fwQMortgage),
                ('otherObligations', t.fwQOther),
              ].indexed)
                Container(
                  padding: EdgeInsets.symmetric(vertical: wide ? 8 : 10),
                  decoration: i < 3 || wide
                      ? BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: Theme.of(
                                context,
                              ).colorScheme.outlineVariant,
                            ),
                          ),
                        )
                      : null,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              q,
                              style: const TextStyle(fontSize: TypeScale.label),
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: wide ? 140 : 132,
                            child: FinSeg<bool>(
                              label: q,
                              values: const [false, true],
                              labelOf: (v) => v ? t.fwYes : t.fwNo,
                              selected: _answers[key]!,
                              onChanged: (v) =>
                                  setState(() => _answers[key] = v),
                            ),
                          ),
                        ],
                      ),
                      // iPad board: no amount row under the question.
                      if (key == 'trafficFines' && _answers[key]! && !wide) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                t.fwFinesAmount,
                                style: TextStyle(
                                  fontSize: TypeScale.label,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 150,
                              child: TextField(
                                controller: _fines,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  const LatinDigitsFormatter(),
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: finInputDecoration(context)
                                    .copyWith(
                                      isDense: true,
                                      suffixIcon: _RiyalSuffix(),
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (!wide) ...[gap, salaryBank],
      ],
    ];
  }
}

/// «قسط تقديري 1,922 ⃁ شهريًا · نسبة 3.49%» (iPad_FinWork bank card):
/// the monthly amount followed by the riyal glyph, never «ر.س».
TextSpan finEstimateSpan(
  AppLocalizations t,
  double monthly,
  double rate, {
  required double fontSize,
  Color? color,
}) {
  const mark = '\u0001';
  final line = t.finEstimateLine(
    mark,
    // LTR isolate: «3.49%» kept in order inside Arabic text.
    '\u2066${rate.toStringAsFixed(2)}%\u2069',
  );
  final i = line.indexOf(mark);
  final amount = formatPrice(monthly.roundToDouble());
  if (i < 0) return TextSpan(text: line);
  return TextSpan(
    children: [
      // No-break space: the amount and its riyal glyph never split.
      TextSpan(text: '${line.substring(0, i)}$amount\u00A0'),
      riyalSpan(fontSize: fontSize, color: color),
      TextSpan(text: line.substring(i + mark.length).trimLeft()),
    ],
  );
}

final class _RiyalSuffix extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(end: 12),
    child: Align(
      widthFactor: 1,
      child: Text.rich(
        riyalSpan(
          fontSize: TypeScale.headline,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ),
  );
}

/// Board progress card: 4 bars (done = ink) + «الخطوة n من 4: …».
final class _Progress extends StatelessWidget {
  const _Progress({
    required this.step,
    required this.total,
    required this.label,
  });

  final int step;
  final int total;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: finCard(context),
      child: Semantics(
        label: t.finStepOf(step + 1, total, label),
        value: '${step + 1}/$total',
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  for (var i = 0; i < total; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    Expanded(
                      child: AnimatedContainer(
                        duration: context.motion(
                          const Duration(milliseconds: 220),
                        ),
                        height: 4,
                        decoration: BoxDecoration(
                          color: i <= step
                              ? scheme.onSurface
                              : scheme.outlineVariant,
                          borderRadius: Corners.pill,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Text(t.finStepOf(step + 1, total, label), style: finCap(context)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Board car card: 72×46 thumb, name, «year · price».
final class _CarCard extends StatelessWidget {
  const _CarCard({required this.car, required this.lang, this.caption});

  final FinanceVehicle car;
  final String lang;
  final Widget? caption;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final price = car.minPrice ?? 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: finCard(context),
      child: Row(
        children: [
          Container(
            width: 72,
            height: 46,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: Corners.thumb,
            ),
            clipBehavior: Clip.antiAlias,
            // FinBank / FinSent boards: the sedan art without a photo.
            child: (car.image ?? '').isEmpty
                ? const CarImageFallback(stage: false)
                : AppMedia(kind: MediaKind.carThumb, url: car.image, decodeWidth: 72),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  car.group(lang).isNotEmpty
                      ? car.group(lang)
                      : car.description(lang),
                  maxLines: context.lines(2),
                  overflow: context.clip,
                  style: const TextStyle(
                    fontSize: TypeScale.label,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                caption ??
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if ((car.year ?? '').isNotEmpty)
                          Text('${car.year} · ', style: finCap(context)),
                        if (price > 0)
                          FinAmount(
                            price,
                            fontSize: TypeScale.small,
                            color: scheme.onSurfaceVariant,
                          ),
                      ],
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── FinBank ──
final class _BankStep extends StatelessWidget {
  const _BankStep({required this.cubit, required this.lang});

  final FinanceLeadCubit cubit;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final est = cubit.estimate;
    final price = cubit.price;
    final pct = price > 0 ? (est.firstPay / price * 100).round() : 0;
    final monthlies = [
      for (final b in cubit.banks) cubit.estimateFor(b).monthly,
    ];
    final lowest = monthlies.isEmpty
        ? -1
        : monthlies.indexOf(monthlies.reduce((a, b) => a < b ? a : b));

    Widget tile(String label, double v) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: Corners.media,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: finCap(context)),
            const SizedBox(height: 4),
            FinAmount(v, fontSize: TypeScale.subtitle),
          ],
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CarCard(car: cubit.car, lang: lang),
        const SizedBox(height: 14),
        Row(
          children: [
            tile(t.fwDownPct('$pct'), est.firstPay),
            const SizedBox(width: 8),
            tile(t.fhCalcLast, est.lastPay),
          ],
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          // Large text: the link under the heading (side by side both split
          // into columns of one word per line).
          child: Flex(
            direction: context.largeText ? Axis.vertical : Axis.horizontal,
            crossAxisAlignment: context.largeText
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              expandedUnless(
                context.largeText,
                Semantics(
                  header: true,
                  child: Text(
                    t.fwChooseBank,
                    style: const TextStyle(
                      fontSize: TypeScale.title,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              // r31 #40: the link wraps beside the title at large text.
              _flexibleUnless(
                context.largeText,
                TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  // Links are ink.
                  foregroundColor: AppPalette.of(context).link,
                  textStyle: const TextStyle(
                    fontFamily: kAppFontFamily,
                    fontSize: TypeScale.body,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: () => showFinanceCarCalcSheet(
                  context,
                  car: cubit.car,
                  banks: cubit.banks,
                  bankIndex: cubit.state.bankIndex,
                  lang: lang,
                  onApply: (b, months, down) {
                    Navigator.of(context).maybePop();
                    cubit.selectBank(cubit.banks.indexOf(b));
                    cubit.selectPeriod(months);
                    cubit.advanceCtrl.text = down.round().toString();
                  },
                ),
                child: ButtonText(t.fwEditPayments, textAlign: TextAlign.center),
              ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < cubit.banks.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _BankOption(
            bank: cubit.banks[i],
            lang: lang,
            monthly: monthlies[i],
            months: cubit.state.period > cubit.banks[i].maxFinancePeriod
                ? cubit.banks[i].maxFinancePeriod
                : cubit.state.period,
            lowest: cubit.banks.length > 1 && i == lowest,
            selected: i == cubit.state.bankIndex,
            onTap: () => cubit.selectBank(i),
          ),
        ],
        const SizedBox(height: 14),
        Text(t.fwEstimateNote, style: finCap(context)),
      ],
    );
  }
}

final class _BankOption extends StatelessWidget {
  const _BankOption({
    required this.bank,
    required this.lang,
    required this.monthly,
    required this.months,
    required this.lowest,
    required this.selected,
    required this.onTap,
  });

  final FinanceBank bank;
  final String lang;
  final double monthly;
  final int months;
  final bool lowest;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    // Radio: filled brand disc with a check, or a hollow ring.
    final radio = Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? scheme.primary : null,
                  border: selected
                      ? null
                      : Border.all(color: lineStrongOf(Theme.of(context).colorScheme), width: 1.5),
                ),
                child: selected
                    ? Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: scheme.onPrimary,
                      )
                    : null,
              );
    final logo = BankLogo(
                url: bank.logo,
                name: bank.name(lang),
                height: 36,
                width: 64,
              );
    final info = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Board: the «أقل قسط» pill sits right beside the
                    // name; with large text it takes the next line
                    // (never squeezed).
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          bank.name(lang),
                          style: const TextStyle(
                            fontSize: TypeScale.bodyLarge,
                            height: 1.65,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (lowest) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.onSurface,
                              borderRadius: Corners.pill,
                            ),
                            child: Text(
                              t.fwLowest,
                              style: TextStyle(
                                fontSize: TypeScale.small,
                                height: 1.3,
                                fontWeight: FontWeight.w700,
                                color: Theme.of(
                                  context,
                                ).scaffoldBackgroundColor,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      t.fwBankTerms(
                        ltrPercent(bank.financeRate.toStringAsFixed(2)),
                        '$months',
                      ),
                      style: finCap(context),
                    ),
                    // this bank's rate for the car is a bank offer
                    if (bank.isCarOffer) ...[
                      const SizedBox(height: 4),
                      CarOfferChip(bank: bank),
                    ],
                  ],
                );
    final amount = Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  FinAmount(monthly),
                  Text(t.fhPerMonth, style: finCap(context)),
                ],
              );
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: context.motion(const Duration(milliseconds: 180)),
          padding: const EdgeInsets.all(14),
          decoration: finCard(context),
          foregroundDecoration: selected
              ? BoxDecoration(
                  borderRadius: Corners.card,
                  border: Border.all(color: scheme.primary, width: 2),
                )
              : null,
          // Large text: the radio, logo and monthly amount on top, the
          // bank's name and terms under them across the card (beside the
          // logo and amount the name broke into letters at 2× on 320).
          child: context.largeText
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        radio,
                        const SizedBox(width: 12),
                        logo,
                        const Spacer(),
                        amount,
                      ],
                    ),
                    const SizedBox(height: 8),
                    info,
                  ],
                )
              : Row(
            children: [
              radio,
              const SizedBox(width: 12),
              logo,
              const SizedBox(width: 12),
              Expanded(child: info),
              const SizedBox(width: 8),
              amount,
            ],
          ),
        ),
      ),
    );
  }
}

/// Board Absher row card (FinPersonal): icon, title, what it fills,
/// chevron — opens the existing two-step Absher sheet.
final class _AbsherCard extends StatelessWidget {
  const _AbsherCard({required this.onFilled});

  final void Function({String? fullName, String? mobile9, String? identityNo})
  onFilled;

  @override
  Widget build(BuildContext context) => AbsherAutofillButton(
    onFilled: onFilled,
    title: AppLocalizations.of(context).fwAbsher,
    dense: true,
  );
}

final class _PhoneField extends StatelessWidget {
  const _PhoneField({required this.controller, this.error});

  final TextEditingController controller;
  final String? error;

  // Board FinPersonal: «+966 | 50 987 6543» on the start edge.
  @override
  Widget build(BuildContext context) =>
      FinPhoneInput(controller: controller, errorText: error, maxDigits: 12);
}

// ── FinDocs ──
final class _DocsStep extends StatelessWidget {
  const _DocsStep({required this.cubit, this.consentInList = true});

  final FinanceLeadCubit cubit;

  /// Whether the consent row ends the list (wide); else the footer has it.
  final bool consentInList;

  /// The website's document kinds (payload keys unchanged); GOSI only for
  /// the private sector, as before.
  static List<(String, String)> rowsFor(AppLocalizations t, String sector) => [
    ('identityImage', t.finIdDoc),
    ('license', t.finLicenseDoc),
    if (sector != 'governmental') ('insurance', t.fwDocGosi),
    ('accountStatement', t.fwDocStatement),
    ('salaryDefinitionLetter', t.finSalaryDoc),
  ];

  /// Camera / photos (resized to fit 4 MB) or a file — [pickDocument].
  Future<void> _pick(BuildContext context, String kind) async {
    final doc = await pickDocument(context);
    if (doc == null) return;
    cubit.setDoc(kind, base64Encode(doc.bytes), doc.name);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final state = cubit.state;
    final rows = rowsFor(t, state.workType);
    String size(String b64) =>
        '${(b64.length * 3 / 4 / (1024 * 1024)).toStringAsFixed(1)} MB';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  t.fwDocsTitle,
                  style: const TextStyle(
                    fontSize: TypeScale.title,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Semantics(
                container: true,
                child: Text(t.fwDocsHint, style: finCap(context)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        DecoratedBox(
          decoration: finCard(context),
          child: Column(
            children: [
              for (final (i, (kind, label)) in rows.indexed)
                // One node per document row (screen readers step row by row).
                Semantics(
                  container: true,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 64),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: i > 0
                        ? BoxDecoration(
                            border: Border(
                              top: BorderSide(color: scheme.outlineVariant),
                            ),
                          )
                        : null,
                    child: Row(
                      children: [
                        _DocMark(done: (state.docs[kind] ?? '').isNotEmpty),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(label, style: const TextStyle(fontSize: TypeScale.bodyLarge)),
                              // Large text: «إرفاق» under the name, which
                              // keeps the row's width at the reader's size.
                              if (context.largeText)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Semantics(
                          label: (state.docs[kind] ?? '').isNotEmpty
                              ? t.fwChangeDoc(label)
                              : t.fwAttachDoc(label),
                          button: true,
                          excludeSemantics: true,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(44, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              foregroundColor: scheme.onSurface,
                              side: BorderSide(color: scheme.outlineVariant),
                              shape: RoundedRectangleBorder(
                                borderRadius: Corners.control,
                              ),
                              textStyle: const TextStyle(
                                fontFamily: kAppFontFamily,
                                fontSize: TypeScale.bodyLarge,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onPressed: () => _pick(context, kind),
                            child: Text(
                              (state.docs[kind] ?? '').isNotEmpty
                                  ? t.mbChange
                                  : t.fwAttach,
                            ),
                          ),
                        ),
                                ),
                              if ((state.docs[kind] ?? '').isNotEmpty)
                                Text(
                                  '${state.docNames[kind] ?? kind} · ${size(state.docs[kind]!)}',
                                  maxLines: context.lines(1),
                                  overflow: context.clip,
                                  textDirection: TextDirection.ltr,
                                  style: finCap(context),
                                ),
                            ],
                          ),
                        ),
                        if (!context.largeText) ...[
                          const SizedBox(width: 8),
                        Semantics(
                          label: (state.docs[kind] ?? '').isNotEmpty
                              ? t.fwChangeDoc(label)
                              : t.fwAttachDoc(label),
                          button: true,
                          excludeSemantics: true,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(44, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              foregroundColor: scheme.onSurface,
                              side: BorderSide(color: scheme.outlineVariant),
                              shape: RoundedRectangleBorder(
                                borderRadius: Corners.control,
                              ),
                              textStyle: const TextStyle(
                                fontFamily: kAppFontFamily,
                                fontSize: TypeScale.bodyLarge,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onPressed: () => _pick(context, kind),
                            child: Text(
                              (state.docs[kind] ?? '').isNotEmpty
                                  ? t.mbChange
                                  : t.fwAttach,
                            ),
                          ),
                        ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        FinFieldLabel(t.fwNote),
        TextField(
          controller: cubit.note,
          maxLines: null,
          style: const TextStyle(fontSize: TypeScale.title),
          decoration: finInputDecoration(context, hint: t.fwNoteHint),
        ),
        if (consentInList) ...[
          const SizedBox(height: 14),
          _FinConsentRow(cubit: cubit),
        ],
      ],
    );
  }
}

/// «أوافق على مشاركة بياناتي…»: the docs step's consent checkbox.
final class _FinConsentRow extends StatelessWidget {
  const _FinConsentRow({required this.cubit});

  final FinanceLeadCubit cubit;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final accepted = context.select((FinanceLeadCubit c) => c.state.accepted);
    return MergeSemantics(
      child: InkWell(
        onTap: () => cubit.setAccepted(!accepted),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            children: [
              BoardCheckbox(
                value: accepted,
                onChanged: (v) => cubit.setAccepted(v ?? false),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  t.fwConsent,
                  style: const TextStyle(fontSize: TypeScale.label),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _DocMark extends StatelessWidget {
  const _DocMark({required this.done});
  final bool done;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? scheme.onSurface : null,
        border: done
            ? null
            : Border.all(color: lineStrongOf(Theme.of(context).colorScheme), width: 1.5),
      ),
      child: Icon(
        done ? Icons.check_rounded : Icons.upload_file_outlined,
        size: 14,
        color: done
            ? Theme.of(context).scaffoldBackgroundColor
            : scheme.onSurfaceVariant,
      ),
    );
  }
}

// ── FinSent ──
final class _SentBody {
  // A list builder (not a widget) so the page ListView keeps one scroll.
  static List<Widget> _build(
    BuildContext context,
    FinanceLeadCubit cubit,
    String lang,
  ) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final ref = cubit.state.reference ?? '';
    Widget stepRow(Widget mark, String title, String sub) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        mark,
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: TypeScale.label,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(sub, style: finCap(context)),
            ],
          ),
        ),
      ],
    );
    Widget num(int n, {bool current = false}) => Container(
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: current ? scheme.primary : null,
        border: current
            ? null
            : Border.all(color: lineStrongOf(Theme.of(context).colorScheme), width: 1.5),
      ),
      child: Text(
        '$n',
        style: TextStyle(
          fontSize: TypeScale.label,
          fontWeight: FontWeight.w700,
          color: current ? scheme.onPrimary : scheme.onSurface,
        ),
      ),
    );
    return [
      const SizedBox(height: 44),
      Center(
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: scheme.onSurface,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.check_rounded,
            size: 28,
            color: Theme.of(context).scaffoldBackgroundColor,
          ),
        ),
      ),
      const SizedBox(height: 16),
      Semantics(
        header: true,
        liveRegion: true,
        child: Text(
          t.fwSentTitle,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: TypeScale.display, fontWeight: FontWeight.w700),
        ),
      ),
      const SizedBox(height: 4),
      if (ref.isEmpty)
        Text(
          t.fwSentNoRef,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: TypeScale.label, color: scheme.onSurfaceVariant),
        )
      else
        CopyableValue(
          label: t.cpyFinanceReqNo,
          value: ref,
          display: t.fwSentRef(ref),
          showLabel: false,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: TypeScale.label,
            fontWeight: FontWeight.w400,
            color: scheme.onSurfaceVariant,
          ),
        ),
      const SizedBox(height: 16),
      _CarCard(
        car: cubit.car,
        lang: lang,
        caption: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('${cubit.bank.name(lang)} · ', style: finCap(context)),
            FinAmount(
              cubit.estimate.monthly,
              fontSize: TypeScale.small,
              color: scheme.onSurfaceVariant,
            ),
            Text(' ${t.fhLeadEstimate}', style: finCap(context)),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Semantics(
          header: true,
          child: Text(
            t.fwWhatNext,
            style: const TextStyle(fontSize: TypeScale.title, fontWeight: FontWeight.w700),
          ),
        ),
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: finCard(context),
        child: Column(
          children: [
            stepRow(
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: scheme.onSurface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_rounded,
                  size: 14,
                  color: Theme.of(context).scaffoldBackgroundColor,
                ),
              ),
              t.fwT1,
              t.fwToday,
            ),
            const SizedBox(height: 14),
            stepRow(num(2, current: true), t.fwT2, t.fwT2s),
            const SizedBox(height: 14),
            stepRow(num(3), t.fwT3, t.fwT3s),
            const SizedBox(height: 14),
            stepRow(num(4), t.fwT4, t.fwT4s),
          ],
        ),
      ),
    ];
  }
}

/// [child] as a [Flexible] cell of a row, or as itself in a column.
Widget _flexibleUnless(bool stacked, Widget child) =>
    stacked ? child : Flexible(child: child);
