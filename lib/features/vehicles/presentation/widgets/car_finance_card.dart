import 'package:flutter/material.dart';
import '../../../finance/presentation/widgets/fin_kit.dart' show FinThumbShape;
import '../../../finance/presentation/widgets/offer_rate_badge.dart' show CarOfferChip;

import '../../../../core/analytics/analytics.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/bidi.dart' show ltrPercent;
import '../../../../core/utils/responsive.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/data/lowest_monthly.dart';
import '../../../../shared/widgets/price_pair.dart';
import '../../../../shared/widgets/price_text.dart';
import '../../../../core/theme/theme_factory.dart' show kAppFontFamily;
import '../../../finance/domain/finance_math.dart';
import '../../../finance/domain/finance_models.dart' show FinanceBank;

/// Boards OnlineCar / ModelDetail_Stock `.cfg-fin`: the inline finance
/// calculator after the full specs. Everything comes from the banks the app
/// already fetches (LowestMonthly — every bank that finances the car, each
/// with its own list price and rates) and computeFinance:
///  · the lowest monthly for the chosen down payment and term, «/شهريًا»;
///  · «قارن N بنوك» (N = the banks that really finance the car) → the
///    «احسب قسطك» sheet with every bank;
///  · «أفضل بنك لك: البنك · نسبة هامشه» (financeRate);
///  · «الدفعة الأولى» amount · % and its slider (the calculator sheet's
///    range: 10–50 %, or from 0 when the bank asks less than 10 %);
///  · «المدة» in years: 3 / 4 / 5 / 6 up to the longest bank term;
///  · «تقدير مبدئي…».
/// A bank that lists no price for the car is quoted on the car's own
/// price with its general settings; when the figure shown is such a quote,
/// «قسط تقديري حسب سعر السيارة وإعدادات البنك» sits under it.
/// No price at all (e.g. «السعر عند الطلب»): the general calculator —
/// «احسب قسطك الشهري», the bank count, «أدخل السعر واحسب» → the sheet on an
/// empty price field. No bank with a term → nothing is drawn.
final class CarFinanceCard extends StatelessWidget {
  const CarFinanceCard({super.key, required this.finance, this.lowest});

  /// The car as the bank price lists know it (with the page's price).
  final FinanceCarKey? finance;

  /// A precomputed LowestMonthly (the online car's); null → resolved here.
  final LowestMonthlyResult? lowest;

  @override
  Widget build(BuildContext context) {
    if (lowest != null) return _CarFinanceBody(r: lowest!);
    if (finance == null) return const SizedBox.shrink();
    return LowestMonthlyBuilder(
      builder: (context, s) {
        final r = s?.of(finance!);
        if (r != null) return _CarFinanceBody(r: r);
        final banks = [
          for (final b in s?.banks ?? const <FinanceBank>[])
            if (financeRuleTerm(b) != null) b,
        ];
        if ((finance!.price ?? 0) > 0 || banks.isEmpty) {
          return const SizedBox.shrink();
        }
        return _CarFinanceManual(car: finance!, banks: banks);
      },
    );
  }
}

/// No price from the server: the general calculator's entry (the price is
/// typed in the sheet — never prefilled).
final class _CarFinanceManual extends StatelessWidget {
  const _CarFinanceManual({required this.car, required this.banks});

  final FinanceCarKey car;
  final List<FinanceBank> banks;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: const ValueKey('car-finance-manual'),
      padding: EdgeInsets.all(context.rs(Space.l)),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: Corners.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.calculate_outlined,
                size: IconSizes.m,
                color: scheme.onSurface,
              ),
              SizedBox(width: context.rs(Space.s)),
              Expanded(
                child: Text(
                  t.cfNoPriceTitle,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.title),
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: context.rs(Space.xs)),
          Text(
            t.cfNoPriceBody(banks.length),
            style: TextStyle(
              fontSize: context.rf(TypeScale.small),
              height: 1.4,
              color: scheme.onSurfaceVariant,
            ),
          ),
          SizedBox(height: context.rs(Space.m)),
          OutlinedButton(
            key: const ValueKey('car-finance-manual-open'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(TapTarget.min),
              foregroundColor: scheme.onSurface,
              backgroundColor: scheme.surface,
              side: BorderSide(color: scheme.outlineVariant),
              shape: const RoundedRectangleBorder(
                borderRadius: Corners.control,
              ),
              padding: EdgeInsets.symmetric(
                horizontal: context.rs(Space.m),
                vertical: context.rs(Space.s),
              ),
              textStyle: TextStyle(
                fontFamily: kAppFontFamily,
                fontSize: context.rf(TypeScale.body),
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: () {
              Analytics.track('finance_calc_open', {
                'source': 'car_inline_no_price',
              });
              openManualFinanceCalc(context, car: car, banks: banks);
            },
            child: Text(t.cfNoPriceCta, textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }
}

final class _CarFinanceBody extends StatefulWidget {
  const _CarFinanceBody({required this.r});

  final LowestMonthlyResult r;

  @override
  State<_CarFinanceBody> createState() => _CarFinanceBodyState();
}

final class _CarFinanceBodyState extends State<_CarFinanceBody> {
  static const _terms = [36, 48, 60, 72];

  late double _downPct = widget.r.downPct;
  bool _downTouched = false;
  late int _term = _defaultTerm();

  @override
  void didUpdateWidget(covariant _CarFinanceBody old) {
    super.didUpdateWidget(old);
    if (!identical(old.r, widget.r)) {
      if (!_downTouched) _downPct = widget.r.downPct;
      if (!_termOptions.contains(_term)) _term = _defaultTerm();
    }
  }

  /// The year steps up to the longest term a bank offers for this car.
  List<int> get _termOptions {
    var max = 0;
    for (final q in widget.r.quotes) {
      if (q.term > max) max = q.term;
    }
    return [
      for (final m in _terms)
        if (m <= max) m,
    ];
  }

  int _defaultTerm() {
    final o = _termOptions;
    final t = widget.r.term;
    if (o.isEmpty || o.contains(t)) return t;
    return o.lastWhere((m) => m <= t, orElse: () => o.first);
  }

  double get _minPct => widget.r.bank.advancedPaymentRate < 10 ? 0 : 10;
  double get _maxPct => widget.r.bank.advancedPaymentRate > 50
      ? widget.r.bank.advancedPaymentRate.ceilToDouble()
      : 50;

  /// The lowest monthly among the banks that offer [_term], with the
  /// chosen down payment (untouched → each bank's own down rate).
  ({BankQuote q, FinanceEstimate est}) _best() {
    ({BankQuote q, FinanceEstimate est})? out;
    for (final q in widget.r.quotes) {
      final max = financeRuleTerm(q.bank) ?? q.term;
      if (_term > max) continue;
      final est = computeFinance(
        q.price,
        q.bank,
        _term,
        customFirstPay: _downTouched ? q.price * _downPct / 100 : null,
      );
      if (est.monthly <= 0) continue;
      if (out == null || est.monthly < out.est.monthly) out = (q: q, est: est);
    }
    return out ??
        (
          q: widget.r.best,
          est: computeFinance(
            widget.r.best.price,
            widget.r.bank,
            widget.r.term,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final muted = scheme.onSurfaceVariant;
    final link = AppPalette.of(context).link;
    final best = _best();
    final pct = _downTouched ? _downPct : best.q.bank.advancedPaymentRate;
    final options = _termOptions;
    final small = TextStyle(
      fontSize: context.rf(TypeScale.small),
      color: muted,
    );
    final label = TextStyle(
      fontSize: context.rf(TypeScale.label),
      fontWeight: FontWeight.w700,
      color: scheme.onSurface,
    );
    return Container(
      key: const ValueKey('car-finance-card'),
      padding: EdgeInsets.all(context.rs(Space.l)),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: Corners.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            // Large text: the link drops under the figure (never clipped).
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: context.rs(Space.s),
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: 4,
                  children: [
                    PriceText(
                      price: best.est.monthly.roundToDouble(),
                      currency: t.currency,
                      contactForPrice: '',
                      fontSize: context.rf(TypeScale.priceLarge),
                      color: scheme.onSurface,
                    ),
                    Text(t.carCardPerMonth, style: small),
                  ],
                ),
                Semantics(
                  button: true,
                  child: InkWell(
                    key: const ValueKey('car-finance-compare'),
                    borderRadius: Corners.control,
                    onTap: () {
                      Analytics.track('finance_calc_open', {
                        'source': 'car_inline',
                        'term': _term,
                      });
                      openLowestMonthlyCalc(context, widget.r);
                    },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: TapTarget.min,
                      ),
                      // Large text at 320: the link takes its own line
                      // (the Wrap) and, past the line, breaks — never
                      // clipped.
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              t.cfCompareBanks(widget.r.bankCount),
                              style: TextStyle(
                                fontSize: context.rf(TypeScale.body),
                                fontWeight: FontWeight.w700,
                                color: link,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: IconSizes.s,
                            color: link,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (best.q.onCarPrice)
            Padding(
              padding: EdgeInsets.only(bottom: context.rs(Space.xs)),
              child: Text(
                t.lmCarPriceNote,
                key: const ValueKey('car-finance-car-price-note'),
                style: small,
              ),
            ),
          Row(
            children: [
              Icon(
                Icons.account_balance_outlined,
                size: IconSizes.s,
                color: muted,
              ),
              SizedBox(width: context.rs(Space.xs)),
              Flexible(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '${t.cfBestBank} '),
                      TextSpan(
                        text: best.q.bank.name(lang),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      TextSpan(
                        text:
                            ' · ${t.cfRate(ltrPercent(best.q.bank.financeRate.toStringAsFixed(2)))}',
                      ),
                    ],
                  ),
                  style: small,
                ),
              ),
            ],
          ),
          // the best bank's rate above is its offer rate for this car
          if (best.q.bank.isCarOffer) ...[
            SizedBox(height: context.rs(Space.xs)),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: CarOfferChip(bank: best.q.bank),
            ),
          ],
          SizedBox(height: context.rs(Space.m)),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: context.rs(Space.s),
            children: [
              Text(t.fhCalcDown, style: label),
              Text.rich(
                TextSpan(
                  children: [
                    riyalSpan(
                      fontSize: context.rf(TypeScale.label),
                      color: scheme.onSurface,
                    ),
                    TextSpan(
                      text: formatPrice(best.est.firstPay.roundToDouble()),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    TextSpan(text: ' · ${ltrPercent('${pct.round()}')}'),
                  ],
                ),
                style: TextStyle(
                  fontSize: context.rf(TypeScale.label),
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              activeTrackColor: scheme.primary,
              inactiveTrackColor: scheme.outlineVariant,
              tickMarkShape: SliderTickMarkShape.noTickMark,
              thumbColor: AppPalette.of(context).sliderThumb,
              thumbShape: const FinThumbShape(),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 22),
              showValueIndicator: ShowValueIndicator.never,
              padding: EdgeInsets.zero,
            ),
            child: SizedBox(
              height: TapTarget.min,
              child: Slider(
                key: const ValueKey('car-finance-down'),
                value: pct.clamp(_minPct, _maxPct),
                min: _minPct,
                max: _maxPct,
                divisions: (_maxPct - _minPct).round(),
                semanticFormatterCallback: (v) => '${v.round()}%',
                onChanged: (v) => setState(() {
                  _downPct = v;
                  _downTouched = true;
                }),
              ),
            ),
          ),
          if (options.length > 1) ...[
            SizedBox(height: context.rs(Space.xs)),
            Row(
              children: [
                Text(t.cfTerm, style: label),
                SizedBox(width: context.rs(Space.m)),
                Expanded(
                  child: Semantics(
                    container: true,
                    label: t.cfTerm,
                    // Equal thirds; a label that needs more (large text)
                    // widens its button and the row wraps — never clipped.
                    child: LayoutBuilder(
                      builder: (context, box) {
                        final gap = context.rs(Space.s);
                        final min =
                            (box.maxWidth - gap * (options.length - 1)) /
                            options.length;
                        return Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: [
                            for (final m in options)
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  minWidth: min.floorToDouble(),
                                  maxWidth: box.maxWidth,
                                ),
                                child: _TermButton(
                                  label: t.cfYears(m ~/ 12),
                                  selected: m == _term,
                                  onTap: () => setState(() => _term = m),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ],
          SizedBox(height: context.rs(Space.m)),
          Text(t.fhCalcNote, style: small.copyWith(height: 1.4)),
        ],
      ),
    );
  }
}

/// Board `.cfg-seg button`: 44 high, radius 12; the chosen one inverts to
/// ink.
final class _TermButton extends StatelessWidget {
  const _TermButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: selected ? scheme.onSurface : scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: Corners.control,
          side: selected
              ? BorderSide.none
              : BorderSide(color: scheme.outlineVariant),
        ),
        child: InkWell(
          borderRadius: Corners.control,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: TapTarget.min),
            padding: EdgeInsets.symmetric(horizontal: context.rs(Space.m)),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.body),
                  fontWeight: FontWeight.w700,
                  color: selected ? scheme.surface : scheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
