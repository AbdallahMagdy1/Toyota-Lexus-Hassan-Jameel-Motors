import '../../../shared/widgets/segment_style.dart';
import '../../../shared/layout/text_lines.dart';
import 'widgets/bank_logo.dart';
import 'widgets/down_payment_slider.dart';
import 'widgets/offer_rate_badge.dart';
import '../../../shared/motion/haptic_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;

import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/navigation/sheet_routes.dart';
import '../../../shared/widgets/app_dropdown.dart';
import '../../home/domain/home_models.dart';
import '../../home/presentation/widgets/home_bits.dart';
import '../../online_store/data/online_store_repository.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../../settings/bloc/theme_cubit.dart';
import '../bloc/finance_calc_cubit.dart';
import '../data/finance_repository.dart';
import '../domain/finance_models.dart';
import 'finance_lead_sheet.dart';
import '../../../shared/widgets/value_crossfade.dart';
import '../../../core/design/tokens.dart';

/// "احسب التمويل" — the website home-hero Finance tab as a bottom sheet:
/// two dropdowns (car → model), the price, then the per-bank benefit report.
void showFinanceCalcSheet(BuildContext context) {
  showHeroBottomSheet<void>(
    context,
    builder: (_) => BlocProvider(
      create: (_) => FinanceCalcCubit(
        sl<OnlineStoreRepository>(),
        FinanceRepository(sl<ApiClient>()),
      ),
      child: const _CalcView(),
    ),
  );
}

final class _CalcView extends StatelessWidget {
  const _CalcView();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final state = context.watch<FinanceCalcCubit>().state;
    final scheme = Theme.of(context).colorScheme;

    return Material(
      color: scheme.surface,
      child: SafeArea(
        top: false,
        child: switch (state.status) {
          FinanceCalcStatus.loading => const Center(
            child: CircularProgressIndicator(),
          ),
          FinanceCalcStatus.error => Center(child: Text(t.homeErrorRetry)),
          FinanceCalcStatus.ready => const _CalcBody(),
        },
      ),
    );
  }
}

final class _CalcBody extends StatelessWidget {
  const _CalcBody();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<FinanceCalcCubit>();
    final state = context.watch<FinanceCalcCubit>().state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final brandKey = context.select((ThemeCubit c) => c.state.brandKey);
    final wantedDbId = brandKey == 'lexus' ? '2' : '1';
    final scheme = Theme.of(context).colorScheme;

    final groups = state.groupsFor(wantedDbId);
    final trims = state.trimsFor(wantedDbId);
    final selected = state.selected(wantedDbId);
    final report = state.showReport
        ? state.report(wantedDbId)
        : const <BankEstimate>[];
    final best = report.firstOrNull;

    String groupLabel(OnlineVehicle v) =>
        '${(lang == 'ar' ? v.brandAr : v.brandEn) ?? v.brandEn ?? ''} '
        '${(lang == 'ar' ? v.groupAr : v.groupEn) ?? v.groupEn ?? ''} '
        '${v.year ?? ''}';
    String trimLabel(OnlineVehicle v) =>
        ((lang == 'ar' ? v.shortDescriptionAr : v.shortDescriptionEn) ??
                v.shortDescriptionEn ??
                v.shortDescriptionAr ??
                '')
            .trim();

    return ListView(
      padding: EdgeInsets.fromLTRB(
        context.rs(20),
        context.rs(10),
        context.rs(20),
        context.rs(28),
      ),
      children: [
        const Center(child: SheetHandle()),
        SizedBox(height: context.rs(14)),
        Text(
          t.ghCalcFinance,
          style: TextStyle(
            fontSize: context.rf(TypeScale.headline),
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: context.rs(4)),
        Text(
          t.finCalcSub,
          style: TextStyle(
            fontSize: context.rf(TypeScale.small),
            color: scheme.onSurfaceVariant,
          ),
        ),
        SizedBox(height: context.rs(18)),

        // ── Car / Model dropdowns (hero FinanceBar) ──
        AppDropdown<String>(
          label: t.homeSelectCar,
          value: state.groupKey,
          items: [
            for (final g in groups)
              AppDropdownItem(
                value: FinanceCalcState.keyOf(g),
                label: groupLabel(g),
              ),
          ],
          onChanged: cubit.selectGroup,
        ),
        SizedBox(height: context.rs(12)),
        AppDropdown<int>(
          label: t.homeSelectModel,
          value: trims.isEmpty ? null : (state.trimIndex ?? 0),
          items: [
            for (var i = 0; i < trims.length; i++)
              AppDropdownItem(
                value: i,
                label: trimLabel(trims[i]).isEmpty
                    ? trims[i].year ?? ''
                    : trimLabel(trims[i]),
              ),
          ],
          onChanged: cubit.selectTrim,
        ),
        SizedBox(height: context.rs(14)),

        if (selected != null)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                t.finCashPrice,
                style: TextStyle(
                  fontSize: context.rf(12.5),
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              PriceText(
                price: selected.minPrice,
                currency: '',
                contactForPrice: t.homeContactForPrice,
                fontSize: context.rf(TypeScale.title),
              ),
            ],
          ),
        SizedBox(height: context.rs(14)),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(44),
            textStyle: TextStyle(
              fontFamily: kAppFontFamily,
              fontSize: context.rf(TypeScale.body),
              fontWeight: FontWeight.w700,
            ),
          ),
          onPressed: selected == null || (selected.minPrice ?? 0) <= 0
              ? null
              : cubit.calculate,
          icon: const Icon(Icons.calculate_outlined),
          label: Text(t.finCalculate),
        ),

        // ── Benefit report (mockup FinanceCalc order: monthly hero card,
        // down payment, tenure segments, then the banks) ──
        if (state.showReport && report.isNotEmpty) ...[
          SizedBox(height: context.rs(22)),
          if (best != null)
            Semantics(
              container: true,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: context.rs(16),
                  vertical: context.rs(18),
                ),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    Text(
                      t.finMonthlyPayment,
                      style: TextStyle(
                        fontSize: context.rf(12.5),
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    SizedBox(height: context.rs(4)),
                    // Crossfades to the new monthly after a down-payment /
                    // tenure / car change.
                    FadeNumber(
                      value: best.estimate.monthly.roundToDouble(),
                      builder: (context, v) => PriceText(
                        price: v,
                        currency: '',
                        contactForPrice: '',
                        fontSize: context.rf(32),
                      ),
                    ),
                    SizedBox(height: context.rs(4)),
                    Text(
                      '${state.period} ${t.finMo} · '
                      '${best.bank.financeRate.toStringAsFixed(2)}% · '
                      '${best.bank.name(lang)}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    // the rate above is a bank offer for this car
                    if (best.bank.isCarOffer) ...[
                      SizedBox(height: context.rs(6)),
                      CarOfferChip(bank: best.bank),
                    ],
                  ],
                ),
              ),
            ),
          SizedBox(height: context.rs(18)),

          // Down payment: label + value row, then the slider (0–50 step 5).
          Row(
            children: [
              Expanded(
                child: Text(
                  t.finDownPct,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.label),
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              Text(
                state.downPct == null
                    ? t.finBankDefault
                    : best == null
                    ? '${state.downPct!.round()}%'
                    : '(${state.downPct!.round()}%)',
                style: TextStyle(
                  fontSize: context.rf(TypeScale.label),
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              if (state.downPct != null && best != null) ...[
                SizedBox(width: context.rs(6)),
                PriceText(
                  price: best.estimate.firstPay.roundToDouble(),
                  currency: '',
                  contactForPrice: '',
                  fontSize: context.rf(13.5),
                  color: scheme.onSurface,
                ),
              ],
            ],
          ),
          Directionality(
            textDirection: TextDirection.ltr,
            // MOTION_V49 #14: live % label above the thumb, 5 % detents,
            // one light selection haptic per detent.
            child: DownPaymentSlider(
              value: state.downPct ?? 0,
              color: scheme.primary,
              labelColor: scheme.onSurface,
              onChanged: (v) => cubit.setDownPct(v == 0 ? null : v),
            ),
          ),
          SizedBox(height: context.rs(8)),

          // Tenure as a segmented control (mockup), ≥44px segments.
          Text(
            t.finPeriodMonths,
            style: TextStyle(
              fontSize: context.rf(TypeScale.label),
              fontWeight: FontWeight.w700,
              color: scheme.onSurfaceVariant,
            ),
          ),
          SizedBox(height: context.rs(8)),
          _TenureSegments(
            values: const [12, 24, 36, 48, 60],
            selected: state.period,
            onSelected: cubit.selectPeriod,
          ),
          SizedBox(height: context.rs(18)),
          Text(
            t.finBestOffer,
            style: TextStyle(
              fontSize: context.rf(TypeScale.label),
              fontWeight: FontWeight.w700,
              color: scheme.onSurfaceVariant,
            ),
          ),
          SizedBox(height: context.rs(8)),

          // Best bank first (selected look), then the others.
          if (best != null)
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: context.rs(12),
                vertical: context.rs(10),
              ),
              decoration: BoxDecoration(
                borderRadius: Corners.media,
                border: Border.all(color: scheme.onSurface, width: 1.5),
              ),
              child: Row(
                children: [
                  BankLogo(
                    url: best.bank.logo,
                    name: best.bank.name(lang),
                    height: context.rs(32),
                    width: context.rs(50),
                    radius: 8,
                  ),
                  SizedBox(width: context.rs(10)),
                  Expanded(
                    child: Text(
                      best.bank.name(lang),
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.label),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.check_circle_rounded,
                    size: IconSizes.m,
                    color: scheme.onSurface,
                    semanticLabel: t.finBestOffer,
                  ),
                ],
              ),
            ),
          SizedBox(height: context.rs(12)),

          // Per-bank rows.
          for (final row in report.skip(1))
            Padding(
              padding: EdgeInsets.only(bottom: context.rs(8)),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: context.rs(12),
                  vertical: context.rs(10),
                ),
                decoration: BoxDecoration(
                  borderRadius: Corners.media,
                  border: Border.all(
                    color: scheme.outline.withValues(alpha: 0.6),
                  ),
                ),
                child: Row(
                  children: [
                    BankLogo(
                      url: row.bank.logo,
                      name: row.bank.name(lang),
                      height: context.rs(32),
                      width: context.rs(50),
                      radius: 8,
                    ),
                    SizedBox(width: context.rs(10)),
                    Expanded(
                      child: Text(
                        row.bank.name(lang),
                        maxLines: context.lines(1),
                        overflow: context.clip,
                        style: TextStyle(
                          fontSize: context.rf(11.5),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    PriceText(
                      price: row.estimate.monthly.roundToDouble(),
                      currency: '',
                      contactForPrice: '',
                      fontSize: context.rf(TypeScale.label),
                    ),
                  ],
                ),
              ),
            ),

          // Best-deal breakdown (cash / down / balloon / fees / total).
          if (best != null && selected != null) ...[
            SizedBox(height: context.rs(10)),
            Container(
              padding: EdgeInsets.all(context.rs(14)),
              decoration: BoxDecoration(
                borderRadius: Corners.tile,
                border: Border.all(
                  color: scheme.outline.withValues(alpha: 0.6),
                ),
              ),
              child: Column(
                children: [
                  for (final (label, value) in [
                    (t.finCashPrice, selected.minPrice ?? 0),
                    (t.finEstAdvance, best.estimate.firstPay),
                    (t.finEstFees, best.estimate.managementFees),
                    (t.finEstBalloon, best.estimate.lastPay),
                    (t.finEstTotal, best.estimate.total),
                  ])
                    Padding(
                      padding: EdgeInsets.only(bottom: context.rs(5)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: context.rf(11.5),
                              color: scheme.onSurface.withValues(alpha: 0.65),
                            ),
                          ),
                          PriceText(
                            price: value.roundToDouble(),
                            currency: '',
                            contactForPrice: '',
                            fontSize: context.rf(12.5),
                            color: scheme.onSurface,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(height: context.rs(8)),
            Text(
              t.finEstimateNote,
              style: TextStyle(
                fontSize: context.rf(11.5),
                color: scheme.onSurfaceVariant,
              ),
            ),
            SizedBox(height: context.rs(14)),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                textStyle: TextStyle(
                  fontFamily: kAppFontFamily,
                  fontSize: context.rf(TypeScale.body),
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: () => showFinanceLeadSheet(
                context,
                bank: best.bank,
                car: FinanceVehicle(
                  productId: selected.productId,
                  year: selected.year,
                  brandId: selected.brandId,
                  groupAr: selected.groupAr,
                  groupEn: selected.groupEn,
                  carGroupId: selected.carGroupId,
                  type: selected.type,
                  minPrice: selected.minPrice,
                  image: selected.image,
                ),
                custGroups: state.custGroups,
                initialPeriod: state.period,
              ),
              child: Text(t.finApply),
            ),
          ],
        ],
      ],
    );
  }
}

/// Tenure picker styled as the mockup's segmented control: a tinted track
/// with the selected month count raised on a surface pill.
final class _TenureSegments extends StatelessWidget {
  const _TenureSegments({
    required this.values,
    required this.selected,
    required this.onSelected,
  });

  final List<int> values;
  final int selected;
  final ValueChanged<int> onSelected;

  /// The shared segmented control (raised thumb + check + bold,
  /// `selected`), each count announced with its unit.
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return SegmentTrack(
      labels: [for (final v in values) '$v'],
      semanticsLabels: [for (final v in values) '$v ${t.finMo}'],
      selected: values.indexOf(selected),
      radius: Corners.media,
      hPadding: 4,
      onSelected: (i) {
        // MOTION_V49 #13: the term control fires selection.
        HapticTheme.fire(MotionEvent.trimOrTerm);
        onSelected(values[i]);
      },
    );
  }
}
