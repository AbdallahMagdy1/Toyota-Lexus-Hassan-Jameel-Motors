export '../../../shared/absher/absher_autofill.dart' show AbsherAutofillButton;
import '../../../shared/layout/text_lines.dart';
import '../../../shared/absher/absher_autofill.dart' show AbsherAutofillButton;
import 'widgets/bank_logo.dart';
import '../../../core/utils/motion.dart';
import 'package:flutter/material.dart';
import '../../../shared/widgets/board_checkbox.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import '../../../shared/navigation/sheet_exit.dart';

import '../../../app/router/routes.dart';
import '../../../core/di/injector.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/navigation/sheet_routes.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../guest_home/presentation/guest_home_view.dart'
    show showLoginPrompt;
import '../../home/presentation/widgets/home_bits.dart';
import '../../online_store/data/online_store_repository.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../bloc/finance_lead_cubit.dart';
import '../domain/finance_models.dart';
import 'finance_docs_section.dart';
import 'finance_wizard_page.dart';
import '../../../shared/motion/check_draw.dart';

import '../../../shared/widgets/brand_logo.dart';
import '../../../shared/widgets/copyable_value.dart';
import '../../../core/design/tokens.dart';

/// Opens the finance application — the website FinanceRequestModal as a
/// mobile sheet: live installment panel, Absher autofill, documents upload.
/// Applying is a registered-only action in the app: guests get the prompt.
void showFinanceLeadSheet(
  BuildContext context, {
  required FinanceBank bank,
  required FinanceVehicle car,
  required List<FinanceCustGroup> custGroups,
  int? initialPeriod,
  List<FinanceBank>? banks,
  double? initialAdvance,
}) {
  final auth = sl<AuthBloc>().state;
  if (auth.status != AuthStatus.authenticated) {
    showLoginPrompt(context);
    return;
  }
  final lang = sl<LocaleCubit>().state.languageCode;
  final width = MediaQuery.sizeOf(context).width;
  FinanceLeadCubit create() {
    final c = FinanceLeadCubit(
      bank: bank,
      car: car,
      banks: banks,
      onlineRepo: sl<OnlineStoreRepository>(),
      user: auth.user,
      lang: lang,
      custGroups: custGroups,
      initialPeriod: initialPeriod,
    );
    if ((initialAdvance ?? 0) > 0) {
      c.advanceCtrl.text = initialAdvance!.round().toString();
    }
    return c;
  }

  // The board's full-page wizard (FinBank → FinSent). Phones and folds
  // cover the whole screen; iPad keeps the side rail (nested navigator)
  // and the page lays itself out in two panes (board iPad_FinWork).
  final expanded = windowSizeClassFor(width) >= WindowSizeClass.expanded;
  Navigator.of(context, rootNavigator: !expanded).push(
    MaterialPageRoute<void>(
      builder: (_) => BlocProvider(
        create: (_) => create(),
        child: const FinanceWizardPage(),
      ),
    ),
  );
}

/// The application as the mockup's 4-step wizard (FinBank → FinPersonal →
/// FinWork → documents). Steps are UI only: the cubit, its validation and
/// the submitted payload are unchanged.
final class _LeadView extends StatefulWidget {
  const _LeadView();

  @override
  State<_LeadView> createState() => _LeadViewState();
}

final class _LeadViewState extends State<_LeadView> {
  static const _steps = 4;
  int _step = 0;
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _go(int step) {
    setState(() => _step = step.clamp(0, _steps - 1));
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.watch<FinanceLeadCubit>();
    final state = cubit.state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;

    if (state.phase == FinanceLeadPhase.done) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Finance request sent: check draws once (+ success haptic).
            const Center(child: CheckDraw(size: 52)),
            const SizedBox(height: 14),
            Text(
              t.finReqSent,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15.5,
                height: 1.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            if ((state.reference ?? '').isNotEmpty) ...[
              const SizedBox(height: 6),
              CopyableValue(
                label: t.cpyFinanceReqNo,
                value: state.reference!,
                showLabel: false,
                textAlign: TextAlign.center,
                leading: '${t.finReqRef} ·',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w400,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 18),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
                shape: const StadiumBorder(),
              ),
              onPressed: () {
                // Over the offer sheet too: leave both, then go.
                goFromSheet(context, Routes.financeRequests);
              },
              icon: const Icon(Icons.track_changes_rounded, size: 18),
              label: Text(t.finTrackCta),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(t.commonDone),
            ),
          ],
        ),
      );
    }

    final est = cubit.estimate;
    // Website order: 24 / 36 / 48 / 60, capped by the bank's max period.
    final periods = [
      24,
      36,
      48,
      60,
    ].where((p) => p <= cubit.bank.maxFinancePeriod).toList();

    final stepLabels = [
      t.finStepBank,
      t.finStepPersonal,
      t.finStepWork,
      t.finStepDocs,
    ];
    final last = _step == _steps - 1;
    final wide = context.sizeClass >= WindowSizeClass.expanded;
    final sections = <List<Widget>>[
      // 1 · Bank: the car + bank chosen in the calculator, the live
      // installment panel and the tenure. (Wide: the car and bank already
      // head the page and the side card, so the summary row is dropped.)
      [
        if (!wide) ...[
          Row(
            children: [
              Container(
                width: context.rs(42),
                height: context.rs(42),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: Corners.media,
                ),
                child: BrandMark(color: scheme.primary, size: 22),
              ),
              SizedBox(width: context.rs(10)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      // "Finance request" (finReqTitle is the requests list).
                      t.finApplyTitle,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.title),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${cubit.car.group(lang)} ${cubit.car.year ?? ''} · ${cubit.bank.name(lang)}',
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.caption),
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              BankLogo(
                url: cubit.bank.logo,
                name: cubit.bank.name(lang),
                height: context.rs(38),
                width: context.rs(58),
              ),
            ],
          ),
          const SizedBox(height: 14),
        ],
        // ── Installment panel: monthly hero + 4 stat tiles + period chips
        Container(
          padding: EdgeInsets.all(context.rs(15)),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: scheme.primary.withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t.finMonthly,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.caption),
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  PriceText(
                    price: est.monthly.roundToDouble(),
                    currency: '',
                    contactForPrice: '',
                    fontSize: context.rf(26),
                  ),
                  SizedBox(width: context.rs(4)),
                  Padding(
                    padding: EdgeInsets.only(bottom: context.rs(4)),
                    child: Text(
                      t.finPerMonth,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.caption),
                        color: scheme.onSurface.withValues(alpha: 0.55),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: context.rs(12)),
              Row(
                children: [
                  _Stat(label: t.finEstAdvance, value: est.firstPay),
                  SizedBox(width: context.rs(8)),
                  _Stat(label: t.finLastPay, value: est.lastPay),
                ],
              ),
              SizedBox(height: context.rs(8)),
              Row(
                children: [
                  _Stat(label: t.finFinalPrice, value: est.total),
                  SizedBox(width: context.rs(8)),
                  _Stat(label: t.finCashPrice, value: cubit.price),
                ],
              ),
              SizedBox(height: context.rs(12)),
              Text(
                t.finPeriodTitle,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.caption),
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              SizedBox(height: context.rs(7)),
              Row(
                children: [
                  for (final p in periods) ...[
                    Expanded(
                      child: Semantics(
                        button: true,
                        child: GestureDetector(
                          onTap: () => cubit.selectPeriod(p),
                          child: AnimatedContainer(
                            duration: context.motion(
                              const Duration(milliseconds: 180),
                            ),
                            padding: EdgeInsets.symmetric(
                              vertical: context.rs(9),
                            ),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: state.period == p
                                  ? scheme.primary
                                  : scheme.surface,
                              borderRadius: Corners.control,
                              border: Border.all(
                                color: state.period == p
                                    ? scheme.primary
                                    : scheme.outline.withValues(alpha: 0.6),
                              ),
                            ),
                            child: Text(
                              '$p',
                              style: TextStyle(
                                fontSize: context.rf(TypeScale.label),
                                fontWeight: FontWeight.w700,
                                color: state.period == p
                                    ? scheme.onPrimary
                                    : scheme.onSurface.withValues(alpha: 0.7),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (p != periods.last) SizedBox(width: context.rs(7)),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
      // 2 · Your details (Absher autofill + identity, name, mobile, email).
      [
        // ── تعبئة البيانات من أبشر ──
        AbsherAutofillButton(onFilled: cubit.applyAbsher),
        const SizedBox(height: 14),

        // Website FinanceRequestModal: NO "Buying as" selector — applicants
        // are individuals (identity number).
        _Field(
          controller: cubit.identity,
          label: t.formIdentity,
          keyboard: TextInputType.number,
          ltr: true,
        ),
        const SizedBox(height: 12),
        _Field(
          autofillHints: const [AutofillHints.name],
          controller: cubit.name,
          label: t.finFullName,
        ),
        const SizedBox(height: 12),
        _Field(
          autofillHints: const [AutofillHints.telephoneNumber],
          controller: cubit.phone,
          label: t.formPhone,
          keyboard: TextInputType.phone,
          ltr: true,
        ),
        const SizedBox(height: 12),
        _Field(
          autofillHints: const [AutofillHints.email],
          controller: cubit.email,
          label: t.formEmailOptional,
          keyboard: TextInputType.emailAddress,
          ltr: true,
        ),
        const SizedBox(height: 12),
      ],
      // 3 · Work & income.
      [
        _Field(
          controller: cubit.income,
          label: t.finIncome,
          keyboard: TextInputType.number,
        ),
        const SizedBox(height: 12),
        _Field(
          controller: cubit.advanceCtrl,
          label: t.finFirstPayOptional,
          keyboard: TextInputType.number,
          // Website placeholder: the bank's minimum advance payment.
          hint: formatPrice(est.minFirstPay),
        ),
        const SizedBox(height: 12),
        _Field(controller: cubit.note, label: t.finNotes, maxLines: 2),
        const SizedBox(height: 16),
      ],
      // 4 · Documents and consent; submit lives in the action bar.
      [
        // ── المستندات المطلوبة (website FinanceDocUploads) ──
        FinanceDocsSection(
          needIdentity: true,
          sector: state.workType,
          onSector: cubit.setWorkType,
          docs: state.docs,
          docNames: state.docNames,
          onDoc: cubit.setDoc,
        ),
        const SizedBox(height: 12),

        // Privacy consent — gates submit like the website PrivacyConsent.
        Row(
          children: [
            SizedBox(
              width: 32,
              child: BoardCheckbox(
                value: state.accepted,
                onChanged: (v) => cubit.setAccepted(v ?? false),
              ),
            ),
            Expanded(
              child: Text(
                t.cmpConsent,
                style: TextStyle(
                  fontSize: context.rf(10.5),
                  height: 1.45,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        if (state.phase == FinanceLeadPhase.failed || state.error)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              state.error ? t.formCheckFields : t.offersSubmitFailed,
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.error, fontSize: context.rf(TypeScale.small)),
            ),
          ),
      ],
    ];

    // Mockup iPad_FinWork: on expanded widths the same steps sit in a
    // two-pane layout — step list + selected bank on the start side, the
    // step's fields in a card with "Previous" / "Next" on the other.
    if (wide) {
      return _WideLead(
        step: _step,
        labels: stepLabels,
        onStep: _go,
        scroll: _scroll,
        section: sections[_step],
        action: last
            ? FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(220, 50),
                  textStyle: TextStyle(
                    fontFamily: kAppFontFamily,
                    fontSize: context.rf(TypeScale.bodyLarge),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed:
                    state.phase == FinanceLeadPhase.busy || !state.accepted
                    ? null
                    : () => context.read<FinanceLeadCubit>().submit(),
                child: state.phase == FinanceLeadPhase.busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      )
                    : Text(t.finSendReq),
              )
            : FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(220, 50),
                  textStyle: TextStyle(
                    fontFamily: kAppFontFamily,
                    fontSize: context.rf(TypeScale.bodyLarge),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: () => _go(_step + 1),
                child: Text(t.finNextStep(stepLabels[_step + 1])),
              ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: SheetHandle()),
                const SizedBox(height: 10),
                _StepHeader(
                  step: _step,
                  total: _steps,
                  label: stepLabels[_step],
                  onBack: _step == 0 ? null : () => _go(_step - 1),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: sections[_step],
              ),
            ),
          ),
          // Sticky action bar (mockup): "Next: <step>" / send request.
          DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surface,
              border: Border(
                top: BorderSide(color: scheme.outlineVariant, width: 0.5),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                child: last
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FilledButton(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(44),
                              textStyle: TextStyle(
                                fontFamily: kAppFontFamily,
                                fontSize: context.rf(TypeScale.body),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onPressed:
                                state.phase == FinanceLeadPhase.busy ||
                                    !state.accepted
                                ? null
                                : () =>
                                      context.read<FinanceLeadCubit>().submit(),
                            child: state.phase == FinanceLeadPhase.busy
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                    ),
                                  )
                                : Text(t.finSendReq),
                          ),
                        ],
                      )
                    : FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                          textStyle: TextStyle(
                            fontFamily: kAppFontFamily,
                            fontSize: context.rf(TypeScale.bodyLarge),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: () => _go(_step + 1),
                        child: Text(t.finNextStep(stepLabels[_step + 1])),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Expanded-width wizard (mockup iPad_FinWork). Same steps, same cubit:
/// only the arrangement changes.
final class _WideLead extends StatelessWidget {
  const _WideLead({
    required this.step,
    required this.labels,
    required this.onStep,
    required this.scroll,
    required this.section,
    required this.action,
  });

  final int step;
  final List<String> labels;
  final ValueChanged<int> onStep;
  final ScrollController scroll;
  final List<Widget> section;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final cubit = context.watch<FinanceLeadCubit>();
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final car = cubit.car;
    final bank = cubit.bank;
    final est = cubit.estimate;
    // Tall enough to work in, never taller than the window allows.
    final height =
        (MediaQuery.sizeOf(context).height -
                MediaQuery.paddingOf(context).top -
                48)
            .clamp(420.0, 860.0)
            .toDouble();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 10, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: SheetHandle()),
              const SizedBox(height: 8),
              // Header across both panes: title + the car and its price.
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            t.finApplyTitle,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                        ),
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '${car.group(lang)} ${car.year ?? ''}'
                                    .trim(),
                              ),
                              if (cubit.price > 0) ...[
                                const TextSpan(text: ' · '),
                                riyalAmountSpan(formatPrice(cubit.price)),
                              ],
                            ],
                          ),
                          style: TextStyle(
                            fontSize: TypeScale.label,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
                    style: IconButton.styleFrom(
                      backgroundColor: scheme.surface,
                      minimumSize: const Size(44, 44),
                    ),
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close_rounded, size: IconSizes.m),
                  ),
                ],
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
                              step: step,
                              labels: labels,
                              onStep: onStep,
                            ),
                            const SizedBox(height: 12),
                            // Selected bank (mockup): logo plate, name, the
                            // live estimate and rate; "Change" returns to
                            // the bank list this sheet was opened from.
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: softCardDecoration(context),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.finSelectedBank,
                                    style: TextStyle(
                                      fontSize: TypeScale.small,
                                      color: scheme.onSurfaceVariant,
                                    ),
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
                                        ),
                                        onPressed: () =>
                                            Navigator.of(context).maybePop(),
                                        child: Text(t.finChangeBank),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text.rich(
                                    finEstimateSpan(
                                      t,
                                      est.monthly,
                                      bank.financeRate,
                                      fontSize: TypeScale.small,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                    style: TextStyle(
                                      fontSize: TypeScale.small,
                                      height: 1.5,
                                      color: scheme.onSurfaceVariant,
                                    ),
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
                        clipBehavior: Clip.antiAlias,
                        decoration: softCardDecoration(context),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: SingleChildScrollView(
                                controller: scroll,
                                padding: const EdgeInsets.fromLTRB(
                                  24,
                                  22,
                                  24,
                                  16,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: section,
                                ),
                              ),
                            ),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                border: Border(
                                  top: BorderSide(color: scheme.outline),
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  24,
                                  14,
                                  24,
                                  16,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        t.finStepOf(
                                          step + 1,
                                          labels.length,
                                          labels[step],
                                        ),
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                    if (step > 0) ...[
                                      OutlinedButton(
                                        style: OutlinedButton.styleFrom(
                                          minimumSize: const Size(120, 50),
                                          foregroundColor: scheme.onSurface,
                                          side: BorderSide(
                                            color: scheme.outline,
                                          ),
                                        ),
                                        onPressed: () => onStep(step - 1),
                                        child: Text(t.finPrevious),
                                      ),
                                      const SizedBox(width: 12),
                                    ],
                                    action,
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
    );
  }
}

/// Vertical step list (mockup iPad_FinWork): done = ink dot with a check
/// and an ink rail, current = ring + bold, upcoming = muted ring. Done and
/// current steps can be revisited; the state is also in the label for
/// screen readers, never colour alone.
final class FinanceStepList extends StatelessWidget {
  const FinanceStepList({
    super.key,
    required this.step,
    required this.labels,
    required this.onStep,
  });

  final int step;
  final List<String> labels;
  final ValueChanged<int> onStep;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: softCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, label) in labels.indexed)
            Semantics(
              button: i < step,
              selected: i == step,
              label:
                  '${t.finStepOf(i + 1, labels.length, label)}'
                  '${i < step ? ' · ${t.finStepDone}' : ''}',
              excludeSemantics: true,
              child: InkWell(
                borderRadius: Corners.control,
                onTap: i < step ? () => onStep(i) : null,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 16,
                          height: 48,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Rail to the next step.
                              if (i < labels.length - 1)
                                PositionedDirectional(
                                  top: 31,
                                  bottom: -1,
                                  start: 7,
                                  child: Container(
                                    width: 2,
                                    color: i < step
                                        ? scheme.onSurface
                                        : scheme.outline,
                                  ),
                                ),
                              if (i > 0)
                                PositionedDirectional(
                                  top: -1,
                                  bottom: 31,
                                  start: 7,
                                  child: Container(
                                    width: 2,
                                    color: i <= step
                                        ? scheme.onSurface
                                        : scheme.outline,
                                  ),
                                ),
                              Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: i < step
                                      ? scheme.onSurface
                                      : Theme.of(
                                          context,
                                        ).scaffoldBackgroundColor,
                                  border: i < step
                                      ? null
                                      : Border.all(
                                          color: i == step
                                              ? scheme.onSurface
                                              : scheme.onSurfaceVariant
                                                    .withValues(alpha: 0.6),
                                          width: i == step ? 2 : 1.5,
                                        ),
                                ),
                                child: i < step
                                    ? Icon(
                                        Icons.check_rounded,
                                        size: 11,
                                        color: scheme.surface,
                                      )
                                    : null,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            label,
                            style: TextStyle(
                              fontSize: TypeScale.body,
                              fontWeight: i == step
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: i > step
                                  ? scheme.onSurfaceVariant
                                  : scheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// "Step N of 4: label" card with four progress bars and a back control.
final class _StepHeader extends StatelessWidget {
  const _StepHeader({
    required this.step,
    required this.total,
    required this.label,
    this.onBack,
  });

  final int step;
  final int total;
  final String label;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        if (onBack != null) ...[
          IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            style: IconButton.styleFrom(
              backgroundColor: scheme.surfaceContainerHighest,
              minimumSize: const Size(44, 44),
            ),
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: Corners.tile,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Row(
                    children: [
                      for (var i = 0; i < total; i++) ...[
                        Expanded(
                          child: Container(
                            height: 4,
                            decoration: BoxDecoration(
                              color: i <= step
                                  ? scheme.onSurface
                                  : scheme.outlineVariant,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        if (i != total - 1) const SizedBox(width: 6),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  t.finStepOf(step + 1, total, label),
                  style: TextStyle(
                    fontSize: context.rf(12.5),
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

final class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: context.rs(11),
          vertical: context.rs(9),
        ),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: context.lines(1),
              overflow: context.clip,
              style: TextStyle(
                fontSize: context.rf(TypeScale.micro),
                color: scheme.onSurfaceVariant,
              ),
            ),
            SizedBox(height: context.rs(2)),
            PriceText(
              price: value.roundToDouble(),
              currency: '',
              contactForPrice: '',
              fontSize: context.rf(13.5),
              color: scheme.onSurface,
            ),
          ],
        ),
      ),
    );
  }
}

/* ───────────────────── Absher autofill (two-step OTP) ───────────────────── */

// AbsherAutofillButton + the Absher sheet moved to
// lib/shared/absher/absher_autofill.dart (re-exported above).

final class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    this.autofillHints,
    required this.label,
    this.keyboard,
    this.maxLines = 1,
    this.ltr = false,
    this.hint,
  });

  final TextEditingController controller;
  final Iterable<String>? autofillHints;
  final String label;
  final TextInputType? keyboard;
  final int maxLines;
  final bool ltr;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return TextField(
      autofillHints: autofillHints,
      controller: controller,
      keyboardType: keyboard,
      maxLines: maxLines,
      textDirection: ltr ? TextDirection.ltr : null,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: OutlineInputBorder(borderRadius: Corners.media),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
    );
  }
}

/// The application wizard body, for widget tests that provide their own
/// [FinanceLeadCubit] (the real entry point needs a signed-in session).
@visibleForTesting
Widget financeLeadViewForTest() => const _LeadView();
