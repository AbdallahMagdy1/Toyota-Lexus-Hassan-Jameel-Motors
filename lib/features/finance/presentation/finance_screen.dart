import '../../../shared/layout/text_lines.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/config/feature_flags.dart';
import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/motion.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/data/lowest_monthly.dart';
import '../../../shared/layout/wide_split.dart';
import '../../../shared/widgets/back_header.dart';
import '../../../shared/widgets/segment_style.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/app_media.dart';
import '../../../shared/widgets/price_pair.dart' show PricePair;
import '../../../core/format/app_numbers.dart' show formatPrice;
import '../../home/domain/home_models.dart' show OnlineVehicle;
import '../../online_store/data/online_store_repository.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../../settings/bloc/theme_cubit.dart';
import '../bloc/finance_cubit.dart';
import '../data/finance_repository.dart';
import '../domain/finance_math.dart';
import '../domain/finance_models.dart';
import 'finance_callback_screen.dart';
import 'finance_car_calc_sheet.dart';
import 'finance_lead_sheet.dart';
import 'widgets/bank_logo.dart';
import '../../../core/theme/app_palette.dart';
import 'widgets/fin_kit.dart';
import 'widgets/offer_rate_badge.dart';
import '../../../core/utils/bidi.dart' show ltrPercent;
import '../../../core/design/tokens.dart';

/// The finance hub (board FinanceHub): bank cards with their fixed rate,
/// quick chips, the bank-priced car list with a live monthly estimate
/// (tap → «احسب قسطك»), «ابدأ طلب التمويل», the advisor callback (behind
/// FeatureFlags.financeCallback) and the finance-requests link.
final class FinanceScreen extends StatelessWidget {
  const FinanceScreen({super.key, this.repository});

  /// Injected in tests; defaults to the live API.
  final FinanceRepository? repository;

  @override
  Widget build(BuildContext context) {
    String? brandKey;
    try {
      brandKey = context.read<ThemeCubit>().state.brandKey;
    } catch (_) {
      brandKey = LowestMonthly.debugBrandKey;
    }
    return BlocProvider(
      create: (_) => FinanceCubit(
        repository ?? FinanceRepository(sl<ApiClient>()),
        brandKey: brandKey,
        brandStock: () async {
          try {
            return await sl<OnlineStoreRepository>().vehicles();
          } catch (_) {
            return const <OnlineVehicle>[];
          }
        },
      ),
      child: const _FinanceView(),
    );
  }
}

final class _FinanceView extends StatelessWidget {
  const _FinanceView();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final state = context.watch<FinanceCubit>().state;
    final cubit = context.read<FinanceCubit>();

    return Column(
      children: [
        SafeArea(bottom: false, child: BackHeader(title: t.ghSvcFinance)),
        Expanded(
          child: switch (state.status) {
            FinanceStatus.loading => SkeletonList(
              itemCount: 4,
              itemHeight: context.rs(120),
            ),
            FinanceStatus.error => AppErrorState(
              title: t.stateErrorTitle,
              message: t.stateErrorBody,
              retryLabel: t.stateRetry,
              onRetry: cubit.load,
            ),
            FinanceStatus.ready => const _Body(),
          },
        ),
      ],
    );
  }
}

final class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final state = context.watch<FinanceCubit>().state;
    final cubit = context.read<FinanceCubit>();
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final brandKey = context.select((ThemeCubit c) => c.state.brandKey);
    final wantedDbId = brandKey == 'lexus' ? '2' : '1';
    final scheme = Theme.of(context).colorScheme;
    final bank = state.activeBank!;
    // The bank's rule term caps the slider term (no invented fallback; a
    // bank without a term ≥ 12 prices nothing).
    final cap = financeRuleTerm(bank);
    final period = cap == null ? state.period : state.period.clamp(1, cap);
    // «الأقل قسطاً» (default): each car at its LowestMonthly — the figure
    // the cards, car pages and the calculator default show.
    final lowest = state.lowestMode ? state.lowest : null;
    LowestMonthlyResult? lowestOf(FinanceVehicle v) =>
        lowest?.of(FinanceCarKey.finance(v));

    double? monthlyOf(FinanceVehicle v) {
      if (lowest != null) return lowestOf(v)?.monthly;
      final p = v.minPrice ?? 0;
      // the selected bank at THIS car's rate (bank offer, else base)
      return p > 0 && cap != null
          ? computeFinance(p, bank.forCar(v), period).monthly
          : null;
    }

    final all = state.visible(wantedDbId);
    final hasHybrid = all.any((v) => v.hybird);
    final cars = switch (state.quick) {
      FinanceQuick.all => all,
      FinanceQuick.under2000 => withinMonthly(
        all,
        monthlyOf,
        kFinanceQuickMonthlyCap,
      ),
      FinanceQuick.hybrid => all.where((v) => v.hybird).toList(),
    };
    final custGroups = state.filters.custGroups;

    void apply(
      FinanceVehicle car,
      FinanceBank b,
      int months, [
      double? downPayment,
    ]) => showFinanceLeadSheet(
      context,
      bank: b.forCar(car),
      car: car,
      banks: state.banks,
      custGroups: custGroups,
      initialPeriod: months,
      initialAdvance: downPayment,
    );

    void callMe({FinanceVehicle? car, FinanceBank? b, int? months}) {
      final bk = b ?? bank;
      final m = months ?? period;
      final price = car?.minPrice ?? 0;
      openFinanceCallback(
        context,
        about: car == null
            ? null
            : (
                carName: _carName(car, lang),
                bankName: bk.name(lang),
                period: m,
                monthly: price > 0
                    ? computeFinance(price, bk.forCar(car), m).monthly
                    : null,
                carSlug: car.slug,
                productId: car.productId,
                bankPriceListTypeId: bk.priceListTypeId,
              ),
        onFullApplication: cars.isEmpty && car == null
            ? null
            : () {
                Navigator.of(context).maybePop();
                apply(car ?? cars.first, bk, m);
              },
      );
    }

    void openCalc(FinanceVehicle car) {
      final r = lowest == null ? null : lowestOf(car);
      // each bank priced for this car (the lowest quotes already are)
      showFinanceCarCalcSheet(
        context,
        car: r?.best.car ?? car,
        banks: r == null
            ? [for (final b in state.banks) b.forCar(car)]
            : [for (final q in r.quotes) q.bank],
        bankIndex: r == null ? state.activeBankIndex : 0,
        quotes: r?.quotes,
        lang: lang,
        onApply: (b, m, down) {
          Navigator.of(context).maybePop();
          final q = r?.quotes.where((q) => q.bank == b).firstOrNull;
          apply(q?.car ?? car, b, m, down);
        },
        onCallMe: FeatureFlags.financeCallback
            ? (b, m) {
                Navigator.of(context).maybePop();
                callMe(car: car, b: b, months: m);
              }
            : null,
      );
    }

    const gap = SizedBox(height: 14);
    // Board FinanceBudget: «احسب القسط» | «ميزانيتي الشهرية» on top.
    final modeSeg = Align(
      alignment: AlignmentDirectional.centerStart,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          IntrinsicWidth(
            child: _Chip(
              selected: !state.budgetView,
              onTap: () => cubit.setBudgetView(false),
              child: Text(t.fbModeCalc),
            ),
          ),
          IntrinsicWidth(
            child: _Chip(
              selected: state.budgetView,
              onTap: () {
                // The budget reads every bank (LowestMonthly), like «الأقل قسطاً».
                cubit.selectLowest();
                cubit.setBudgetView(true);
              },
              child: Text(t.fbModeBudget),
            ),
          ),
        ],
      ),
    );
    // Every priced car has a monthly (a bank without the car quotes it on
    // the car's own price); only a brand with no priced car at all has no
    // budget mode — the hub's own empty state stands.
    final canBudget = all.any((v) => monthlyOf(v) != null);
    if (state.budgetView && canBudget) {
      return _BudgetView(
        seg: modeSeg,
        cars: all,
        monthlyOf: monthlyOf,
        lowestOf: lowestOf,
        bankName: bank.name(lang),
        downPct: bank.advancedPaymentRate,
        period: period,
        lang: lang,
        onOpen: openCalc,
      );
    }
    final controls = <Widget>[
      if (canBudget) ...[modeSeg, gap],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            t.fhSubtitle,
            style: TextStyle(
              fontSize: TypeScale.label,
              height: 1.5,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        gap,
        // ── Banks (board: 132-wide cards, logo plate, fixed annual rate) ──
        Semantics(
          label: t.fhCalcBank,
          container: true,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (state.lowest != null &&
                    state.lowest!.lineups.values.any((l) => l.isNotEmpty)) ...[
                  _LowestCard(
                    banks: state.banks.length,
                    selected: state.lowestMode,
                    onTap: cubit.selectLowest,
                  ),
                  const SizedBox(width: 10),
                ],
                for (var i = 0; i < state.banks.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  _BankCard(
                    bank: state.banks[i],
                    lang: lang,
                    selected: !state.lowestMode && i == state.activeBankIndex,
                    onTap: () => cubit.selectBank(i),
                  ),
                ],
              ],
            ),
          ),
        ),
        gap,
        // ── Quick chips ── (a brand with no priced car: none — «قسط أقل من
        // 2,000» would only empty an empty list)
        if (canBudget)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: [
              _Chip(
                selected: state.quick == FinanceQuick.all,
                onTap: () => cubit.setQuick(FinanceQuick.all),
                child: Text(t.fhAllCars),
              ),
              const SizedBox(width: 8),
              _Chip(
                selected: state.quick == FinanceQuick.under2000,
                onTap: () => cubit.setQuick(FinanceQuick.under2000),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${t.fhUnderMonthly} '),
                    FinAmount(
                      kFinanceQuickMonthlyCap,
                      fontSize: TypeScale.body,
                      color: state.quick == FinanceQuick.under2000
                          ? SegmentStyle.onPill(context)
                          : scheme.onSurface,
                    ),
                  ],
                ),
              ),
              if (hasHybrid) ...[
                const SizedBox(width: 8),
                _Chip(
                  selected: state.quick == FinanceQuick.hybrid,
                  onTap: () => cubit.setQuick(FinanceQuick.hybrid),
                  child: Text(t.fhHybrid),
                ),
              ],
            ],
          ),
        ),
    ];
    final carList = <Widget>[
        // ── Cars: monthly per the active bank ──
        if (state.vehiclesLoading)
          SkeletonList(itemCount: 3, itemHeight: context.rs(64))
        else if (cars.isEmpty)
          AppEmptyState(
            icon: const Icon(Icons.search_off_rounded),
            // No filter to blame when the brand has no priced car.
            title: canBudget ? t.finNoCars : t.finNoPricedCars,
            compact: true,
          )
        else
          DecoratedBox(
            decoration: finCard(context),
            child: ClipRRect(
              borderRadius: Corners.card,
              child: Column(
                children: [
                  for (var i = 0; i < cars.length; i++)
                    _CarRow(
                      car: cars[i],
                      name: _carName(cars[i], lang),
                      downPct: bank.advancedPaymentRate,
                      period: period,
                      lowest: lowest == null ? null : lowestOf(cars[i]),
                      // the bank the row's monthly comes from, priced for
                      // the car → «عرض x% · حتى …» when an offer covers it
                      pricedBank: lowest == null
                          ? bank.forCar(cars[i])
                          : lowestOf(cars[i])?.bank,
                      lang: lang,
                      monthly: monthlyOf(cars[i]),
                      divider: i > 0,
                      onTap: () => openCalc(cars[i]),
                    ),
                ],
              ),
            ),
          ),
    ];
    final actions = <Widget>[
        FinPrimaryButton(
          label: t.fhStart,
          onPressed: cars.isEmpty
              ? null
              : () {
                  // Lowest mode: the first car's LowestMonthly preselect.
                  final r = lowest == null ? null : lowestOf(cars.first);
                  if (r != null) {
                    apply(r.best.car, r.bank, r.term);
                  } else {
                    apply(cars.first, bank, period);
                  }
                },
        ),
        if (FeatureFlags.financeCallback) ...[
          gap,
          _LinkCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            leading: Icon(
              Icons.phone_outlined,
              size: IconSizes.l,
              color: scheme.primary,
            ),
            onTap: () => callMe(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.fhCallMeTitle,
                  style: const TextStyle(
                    fontSize: TypeScale.label,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(t.fhCallMeBody, style: finCap(context)),
              ],
            ),
          ),
        ],
        gap,
        _LinkCard(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          leading: Icon(
            Icons.description_outlined,
            size: IconSizes.l,
            color: scheme.onSurfaceVariant,
          ),
          onTap: () => context.push(Routes.financeRequests),
          child: Text(t.finReqTitle, style: const TextStyle(fontSize: TypeScale.bodyLarge)),
        ),
    ];
    // Wide windows: the bank, filters and actions at the start, the cars
    // with their monthly beside them; narrower, the board's one column.
    return WideSplit(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 130),
      start: [...controls, gap, ...actions],
      end: carList,
      single: [...controls, gap, ...carList, gap, ...actions],
    );
  }
}

/// Board FinanceBudget «ميزانيتي الشهرية»: «كم تريد أن تدفع شهريًا؟», the
/// monthly with its slider (bounds = the lowest and highest monthly of the
/// cars listed, rounded to 100), the terms line, «N سيارات ضمن ميزانيتك»
/// and the cars whose monthly fits — the «قسط أقل من» chip's filter
/// ([withinMonthly]) at the chosen figure.
final class _BudgetView extends StatelessWidget {
  const _BudgetView({
    required this.seg,
    required this.cars,
    required this.monthlyOf,
    required this.lowestOf,
    required this.bankName,
    required this.downPct,
    required this.period,
    required this.lang,
    required this.onOpen,
  });

  final Widget seg;
  final List<FinanceVehicle> cars;
  final double? Function(FinanceVehicle) monthlyOf;
  final LowestMonthlyResult? Function(FinanceVehicle) lowestOf;
  final String bankName;
  final double downPct;
  final int period;
  final String lang;
  final void Function(FinanceVehicle) onOpen;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final cubit = context.read<FinanceCubit>();
    final state = context.watch<FinanceCubit>().state;
    final bounds = monthlyBudgetBounds(cars.map(monthlyOf));
    final want = state.monthlyBudget ?? kFinanceQuickMonthlyCap;
    // One figure only (no slider): the budget starts at it, rounded up.
    final only = cars
        .map(monthlyOf)
        .whereType<double>()
        .fold<double>(0, (a, b) => b > a ? b : a);
    final budget = bounds != null
        ? want.clamp(bounds.$1, bounds.$2).toDouble()
        : (only > want ? (only / 100).ceilToDouble() * 100 : want);
    final fit = withinMonthly(cars, monthlyOf, budget)
      ..sort((a, b) => (monthlyOf(a) ?? 0).compareTo(monthlyOf(b) ?? 0));
    // The terms the figures use: the first car's LowestMonthly quote, else
    // the active bank's.
    final r = fit.isEmpty ? null : lowestOf(fit.first);
    final terms = [
      t.lmDownPct(ltrPercent('${(r?.downPct ?? downPct).round()}')),
      t.lmTermMonths(r?.term ?? period),
      // The banks that finance the listed car (LowestMonthly quotes).
      if (r != null) t.lmLowestAmong(r.bankCount) else t.lmWithBank(bankName),
      t.fbEstimate,
    ].join(' · ');
    final muted = scheme.onSurfaceVariant;
    const gap = SizedBox(height: 14);
    final card = DecoratedBox(
      decoration: finCard(context),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t.fbQuestion, style: finCap(context)),
            const SizedBox(height: 6),
            Semantics(
              liveRegion: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  FinAmount(budget, fontSize: TypeScale.priceLarge),
                  const SizedBox(width: 4),
                  Text(
                    t.carCardPerMonth,
                    style: TextStyle(fontSize: TypeScale.small, color: muted),
                  ),
                ],
              ),
            ),
            if (bounds != null)
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 4,
                  activeTrackColor: scheme.primary,
                  inactiveTrackColor: scheme.outlineVariant,
                  tickMarkShape: SliderTickMarkShape.noTickMark,
                  // Board FinanceBudget: the white disc, as FinanceCalc.
                  thumbColor: AppPalette.of(context).sliderThumb,
                  thumbShape: const FinThumbShape(),
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: 22,
                  ),
                  showValueIndicator: ShowValueIndicator.never,
                  padding: EdgeInsets.zero,
                ),
                child: SizedBox(
                  height: TapTarget.min,
                  child: Slider(
                    key: const ValueKey('fin-budget-slider'),
                    value: budget,
                    min: bounds.$1,
                    max: bounds.$2,
                    divisions: ((bounds.$2 - bounds.$1) / 100).round(),
                    semanticFormatterCallback: (v) => formatPrice(v),
                    onChanged: cubit.setMonthlyBudget,
                  ),
                ),
              ),
            Text(terms, style: finCap(context)),
          ],
        ),
      ),
    );
    final head = Row(
      children: [
        Expanded(
          child: Text(
            t.fbCarsWithin(fit.length),
            style: const TextStyle(
              fontSize: TypeScale.bodyLarge,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Text(
          t.fbInStore,
          style: TextStyle(
            fontSize: TypeScale.label,
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
          ),
        ),
      ],
    );
    final list = <Widget>[
      head,
      const SizedBox(height: 10),
      for (final c in fit) ...[
        _BudgetCarCard(
          car: c,
          lang: lang,
          lowest: lowestOf(c),
          onTap: () => onOpen(c),
        ),
        const SizedBox(height: 10),
      ],
      Text(t.fbNote, style: finCap(context)),
    ];
    return WideSplit(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 130),
      start: [seg, gap, card],
      end: list,
      single: [seg, gap, card, const SizedBox(height: 22), ...list],
    );
  }
}

/// A store car in the budget list: the name · trim · year, the monthly in
/// ink and «أو ﷼ X كاش · شامل الضريبة» (PricePair, monthly first), the car
/// on its stage at the start (board FinanceBudget `.car-row`).
final class _BudgetCarCard extends StatelessWidget {
  const _BudgetCarCard({
    required this.car,
    required this.lang,
    required this.lowest,
    required this.onTap,
  });

  final FinanceVehicle car;
  final String lang;
  final LowestMonthlyResult? lowest;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // «كامري هايبرد · E 2.5 · 2025»: the trim is the description past the
    // model name the row already leads with.
    final name = _carName(car, lang);
    final desc = car.description(lang).trim();
    final trim = desc.startsWith(name)
        ? desc.substring(name.length).trim()
        : desc;
    final meta = [
      if (trim != name) trim,
      (car.year ?? '').trim(),
    ].where((x) => x.isNotEmpty).join(' · ');
    return Semantics(
      button: true,
      child: Material(
        color: scheme.surface,
        borderRadius: Corners.card,
        child: InkWell(
          borderRadius: Corners.card,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Container(
                  width: 112,
                  height: 84,
                  padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
                  decoration: BoxDecoration(
                    gradient: photoStageGradient(context),
                    borderRadius: Corners.media,
                  ),
                  child: AppMedia(
                    kind: MediaKind.carThumb,
                    url: car.image,
                    decodeWidth: 112,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (meta.isNotEmpty)
                              TextSpan(
                                text: ' · $meta',
                                style: TextStyle(
                                  fontSize: TypeScale.small,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                        style: const TextStyle(fontSize: TypeScale.body),
                      ),
                      const SizedBox(height: 2),
                      PricePair(
                        price: car.minPrice,
                        car: FinanceCarKey.finance(car),
                        lowest: lowest,
                        compact: true,
                        showFrom: false,
                        monthlyFirst: true,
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
}

String _carName(FinanceVehicle car, String lang) =>
    car.group(lang).isNotEmpty ? car.group(lang) : car.description(lang);

final class _BankCard extends StatelessWidget {
  const _BankCard({
    required this.bank,
    required this.lang,
    required this.selected,
    required this.onTap,
  });

  final FinanceBank bank;
  final String lang;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: context.motion(const Duration(milliseconds: 200)),
          width: 132,
          padding: const EdgeInsets.all(12),
          foregroundDecoration: selected
              ? BoxDecoration(
                  borderRadius: Corners.card,
                  border: Border.all(color: scheme.primary, width: 2),
                )
              : null,
          decoration: finCard(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // BankLogo draws the board's white 96×40 plate itself.
              BankLogo(
                url: bank.logo,
                name: bank.name(lang),
                height: 40,
                width: 96,
              ),
              const SizedBox(height: 10),
              Text(
                bank.name(lang),
                maxLines: context.lines(1),
                overflow: context.clip,
                style: const TextStyle(
                  fontSize: TypeScale.label,
                  height: 1.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (bank.financeRate > 0) ...[
                const SizedBox(height: 4),
                // the bank's BASE rate; offer cars show their own rate
                Text(
                  t.fhFixedRate(ltrPercent(bank.financeRate.toStringAsFixed(2))),
                  style: finCap(context),
                ),
              ],
              if (bank.hasActiveOffer) ...[
                const SizedBox(height: 6),
                BankOfferBadge(bank: bank),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// «الأقل قسطاً» — the first bank-strip card: every bank's lineup, each car
/// at its LowestMonthly (the app-wide rule).
final class _LowestCard extends StatelessWidget {
  const _LowestCard({
    required this.banks,
    required this.selected,
    required this.onTap,
  });

  final int banks;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: context.motion(const Duration(milliseconds: 200)),
          width: 132,
          padding: const EdgeInsets.all(12),
          foregroundDecoration: selected
              ? BoxDecoration(
                  borderRadius: Corners.card,
                  border: Border.all(color: scheme.primary, width: 2),
                )
              : null,
          decoration: finCard(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 40,
                child: Icon(
                  Icons.trending_down_rounded,
                  size: IconSizes.l,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(height: 10),
              // Wraps at a word («Lowest / monthly»), never «…».
              WordSafeText(
                t.lmSortLowestMonthly,
                maxLines: context.lines(2),
                style: const TextStyle(
                  fontSize: TypeScale.label,
                  height: 1.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(t.lmBanksCount(banks), style: finCap(context)),
            ],
          ),
        ),
      ),
    );
  }
}

final class _Chip extends StatelessWidget {
  const _Chip({
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // The shared choice chip look ([SegmentOption]): the raised
    // [SegmentStyle.thumb] pill with a check and a bold label when picked,
    // the systemFill chip otherwise; `selected` semantics.
    final ink = selected ? SegmentStyle.onPill(context) : scheme.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: context.motion(const Duration(milliseconds: 160)),
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: selected
              ? SegmentStyle.thumb(context, radius: Corners.pill)
              : SegmentStyle.chipOff(context),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[SegmentCheck(color: ink), const SizedBox(width: 4)],
              DefaultTextStyle.merge(
                style: TextStyle(
                  fontSize: TypeScale.body,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: ink,
                ),
                child: child,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _CarRow extends StatelessWidget {
  const _CarRow({
    required this.car,
    required this.name,
    required this.downPct,
    required this.period,
    required this.monthly,
    required this.divider,
    required this.onTap,
    required this.lang,
    this.lowest,
    this.pricedBank,
  });

  final FinanceVehicle car;
  final String name;
  final double downPct;
  final int period;
  final double? monthly;
  final String lang;

  /// The bank [monthly] is computed with, priced for [car] (offer chip).
  final FinanceBank? pricedBank;

  /// «الأقل قسطاً» mode: the car's LowestMonthly (its bank + term caption).
  final LowestMonthlyResult? lowest;
  final bool divider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: divider
              ? BoxDecoration(
                  border: BorderDirectional(
                    top: BorderSide(color: scheme.outlineVariant),
                  ),
                )
              : null,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: TypeScale.bodyLarge,
                        height: 1.65,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    // The priced car's colour (FinanceVehicleDto), when sent.
                    if (car.colorName(lang).isNotEmpty)
                      Text(car.colorName(lang), style: finCap(context)),
                    Text(
                      lowest != null
                          ? [
                              lowest!.bank.name(lang),
                              t.fhRowTerms(
                                lowest!.downPct.round().toString(),
                                lowest!.term.toString(),
                              ),
                            ].where((s) => s.isNotEmpty).join(' · ')
                          : t.fhRowTerms(
                              downPct.round().toString(),
                              period.toString(),
                            ),
                      style: finCap(context),
                    ),
                    if (monthly != null && (pricedBank?.isCarOffer ?? false)) ...[
                      const SizedBox(height: 4),
                      CarOfferChip(bank: pricedBank!),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (monthly != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    FinAmount(monthly!),
                    Text(t.fhPerMonth, style: finCap(context)),
                  ],
                )
              else
                Text(t.homeContactForPrice, style: finCap(context)),
              const SizedBox(width: 12),
              Icon(
                // Forward chevron: auto-mirrors to «‹» in RTL.
                Icons.chevron_right_rounded,
                size: 22,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _LinkCard extends StatelessWidget {
  const _LinkCard({
    required this.leading,
    required this.child,
    required this.onTap,
    required this.padding,
  });

  final Widget leading;
  final Widget child;
  final VoidCallback onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: Ink(
          decoration: finCard(context),
          child: InkWell(
            borderRadius: Corners.card,
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 52),
              padding: padding,
              child: Row(
                children: [
                  leading,
                  const SizedBox(width: 12),
                  Expanded(child: child),
                  Icon(
                    // Forward chevron: auto-mirrors to «‹» in RTL.
                    Icons.chevron_right_rounded,
                    size: 22,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
