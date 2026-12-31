import '../../../core/theme/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import '../../../l10n/app_localizations.dart';
import '../../../shared/share/platform_share.dart';
import 'finance_estimate_share.dart';
import '../../../shared/data/lowest_monthly.dart';
import '../../../shared/navigation/sheet_routes.dart';
import '../domain/finance_math.dart';
import '../domain/finance_models.dart';
import 'widgets/fin_kit.dart';
import 'widgets/bank_logo.dart';
import '../../../core/utils/bidi.dart' show ltrPercent;
import '../../../core/utils/digits.dart' show LatinDigitsFormatter;
import '../../../core/design/tokens.dart';

/// Board FinanceCalc — «احسب قسطك» for one car: the monthly estimate, a
/// down-payment slider (10–50%), the 36/48/60/72 term, the bank and the
/// final payment, all from the bank's own rates (computeFinance, no
/// network). [onApply] continues to the finance application with the
/// chosen bank/term; [onCallMe] (null hides the link) opens the advisor
/// callback form. With [quotes] (LowestMonthly — every bank that finances
/// the car, lowest monthly first) each bank uses its own list price and the
/// default is the lowest monthly's bank + term; «الأقل تكلفة إجمالية» shows
/// separately. Without, every bank prices [car] and starts at its rule term.
/// A car with no price ([car] minPrice null, no [quotes]) opens on a price
/// field, empty — the customer types the price from their quote and every
/// bank's monthly appears (nothing invented); [onApplyManual] then
/// continues with that price.
Future<void> showFinanceCarCalcSheet(
  BuildContext context, {
  required FinanceVehicle car,
  required List<FinanceBank> banks,
  required int bankIndex,
  required String lang,
  required void Function(FinanceBank bank, int period, double downPayment)
  onApply,
  void Function(FinanceBank bank, int period)? onCallMe,
  List<BankQuote>? quotes,
  void Function(FinanceBank bank, int period, double downPayment, double price)?
  onApplyManual,
}) {
  return showHeroBottomSheet<void>(
    context,
    heightFactor: 0.89,
    builder: (_) => FinanceCarCalcView(
      car: car,
      banks: banks,
      bankIndex: bankIndex,
      lang: lang,
      onApply: onApply,
      onCallMe: onCallMe,
      quotes: quotes,
      onApplyManual: onApplyManual,
    ),
  );
}

final class FinanceCarCalcView extends StatefulWidget {
  const FinanceCarCalcView({
    super.key,
    required this.car,
    required this.banks,
    required this.bankIndex,
    required this.lang,
    required this.onApply,
    this.onCallMe,
    this.quotes,
    this.onApplyManual,
  });

  final FinanceVehicle car;
  final List<FinanceBank> banks;
  final int bankIndex;
  final String lang;
  final void Function(FinanceBank bank, int period, double downPayment) onApply;
  final void Function(FinanceBank bank, int period)? onCallMe;

  /// LowestMonthly quotes (lowest monthly first); [bankIndex] then indexes
  /// these.
  final List<BankQuote>? quotes;

  /// Manual-price mode (a car with no price): «اطلب التمويل» with the
  /// typed price; null hides it there.
  final void Function(
    FinanceBank bank,
    int period,
    double downPayment,
    double price,
  )?
  onApplyManual;

  /// No price from the server and no quotes: the price is typed.
  bool get manualPrice => quotes == null && (car.minPrice ?? 0) <= 0;

  @override
  State<FinanceCarCalcView> createState() => _FinanceCarCalcViewState();
}

final class _FinanceCarCalcViewState extends State<FinanceCarCalcView> {
  static const _terms = [36, 48, 60, 72];

  /// Banks that can finance under the rule (a term ≥ 12 months): the
  /// quotes' banks, else [FinanceCarCalcView.banks] with a rule term.
  late final List<FinanceBank> _banks =
      widget.quotes?.map((q) => q.bank).toList() ?? _byLowestMonthly();

  /// Without quotes every bank prices the same car, so the order is the
  /// lowest monthly first on each bank's own down rate and rule term — the
  /// same order list mode gets from LowestMonthly (computeFinance is linear
  /// in the price, so a typed price keeps this order). Each bank is priced
  /// for this car (bank-offer rate, else base — the quotes already are).
  List<FinanceBank> _byLowestMonthly() {
    final p = (widget.car.minPrice ?? 0) > 0 ? widget.car.minPrice! : 100000.0;
    double m(FinanceBank b) => computeFinance(p, b, financeRuleTerm(b)!).monthly;
    return [
      for (final b in widget.banks)
        if (financeRuleTerm(b) != null) b.forCar(widget.car),
    ]..sort((a, b) => m(a).compareTo(m(b)));
  }
  late int _bank = _initialBank();
  late double _downPct = _defaultPct(bank);
  // Untouched → the bank's own down rate (computeFinance without a custom
  // first payment — the same figure the price lines show).
  bool _downTouched = false;
  bool _termTouched = false;
  late int _period = _defaultTerm(_bank);

  FinanceBank get bank => _banks[_bank];

  int _initialBank() {
    if (_banks.isEmpty) return 0;
    if (widget.quotes != null) {
      return widget.bankIndex.clamp(0, _banks.length - 1);
    }
    // A typed price: the lowest monthly (first), as list mode opens on.
    if (widget.manualPrice) return 0;
    final want = widget.banks.elementAtOrNull(widget.bankIndex);
    final i = want == null ? -1 : _banks.indexOf(want);
    return i < 0 ? 0 : i;
  }

  /// Manual-price mode: the typed price (null until typed).
  double? _manual;
  final _priceCtrl = TextEditingController();

  @override
  void dispose() {
    _priceCtrl.dispose();
    super.dispose();
  }

  double _priceOf(int i) => widget.manualPrice
      ? _manual ?? 0
      : widget.quotes?.elementAtOrNull(i)?.price ?? widget.car.minPrice ?? 0;

  double get _price => _priceOf(_bank);

  static double _defaultPct(FinanceBank b) => b.advancedPaymentRate;

  double get _minPct => bank.advancedPaymentRate < 10 ? 0 : 10;
  double get _maxPct =>
      bank.advancedPaymentRate > 50 ? bank.advancedPaymentRate.ceilToDouble() : 50;

  /// The board's 36/48/60/72 up to the bank's rule term, plus the rule
  /// term itself (no invented fallback).
  List<int> _termsFor(FinanceBank b) {
    final max = financeRuleTerm(b);
    if (max == null) return const [];
    return {..._terms.where((m) => m <= max), max}.toList()..sort();
  }

  int _defaultTerm(int i) {
    final q = widget.quotes?.elementAtOrNull(i);
    if (q != null) return q.term;
    final b = _banks.elementAtOrNull(i);
    return b == null ? 0 : financeRuleTerm(b) ?? 0;
  }

  /// Another bank: a term the user picked stays while valid; [resetTerm] (the
  /// «الأقل تكلفة إجمالية» row) takes that quote's own term.
  void _selectBank(int i, {bool resetTerm = false}) => setState(() {
    _bank = i;
    if (resetTerm || !_termTouched || !_termsFor(bank).contains(_period)) {
      _period = _defaultTerm(i);
    }
    if (!_downTouched) _downPct = _defaultPct(bank);
    _downPct = _downPct.clamp(_minPct, _maxPct);
  });

  String _rate(FinanceBank b) => ltrPercent(b.financeRate.toStringAsFixed(2));

  /// Bank [i]'s monthly for the current down payment and term (its own
  /// rule term when the picked one is not offered by it).
  double _monthlyOf(int i) {
    final b = _banks[i];
    final price = _priceOf(i);
    final terms = _termsFor(b);
    final term = terms.contains(_period) ? _period : _defaultTerm(i);
    return computeFinance(
      price,
      b,
      term,
      customFirstPay: _downTouched ? price * _downPct / 100 : null,
    ).monthly;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    if (_banks.isEmpty) {
      return Material(
        color: scheme.surface,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Text(
                t.lmNoBankForCar,
                textAlign: TextAlign.center,
                style: finCap(context),
              ),
            ),
          ),
        ),
      );
    }
    final price = _price;
    final est = computeFinance(
      price,
      bank,
      _period,
      customFirstPay: _downTouched ? price * _downPct / 100 : null,
    );
    final quotes = widget.quotes;
    final onCarPrice =
        widget.manualPrice ||
        (quotes?.elementAtOrNull(_bank)?.onCarPrice ?? false);
    final lowestTotal = quotes == null || quotes.length < 2
        ? null
        : LowestMonthlyResult(quotes).lowestTotal;
    final name = _shortName();
    final muted = scheme.onSurfaceVariant;
    final ready = !widget.manualPrice || _manual != null;

    return Material(
      color: scheme.surface,
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                children: [
                  // Board `.grab`.
                  Center(
                    child: Container(
                      width: 36,
                      height: 5,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: scheme.outlineVariant,
                        borderRadius: Corners.pill,
                      ),
                    ),
                  ),
                  // Board: «احسب قسطك» (t-head) over «<model trim> · <price>»
                  // on one line; the close disc opposite.
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                t.fhCalcTitle,
                                style: const TextStyle(
                                  fontSize: TypeScale.title,
                                  height: 1.35,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Row(
                              key: const ValueKey('fin-calc-car'),
                              children: [
                                Flexible(
                                  child: Text(
                                    name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: finCap(context),
                                  ),
                                ),
                                if (price > 0) ...[
                                  Text(' · ', style: finCap(context)),
                                  FinAmount(
                                    price,
                                    fontSize: TypeScale.small,
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: t.fhClose,
                        style: IconButton.styleFrom(
                          minimumSize: const Size.square(44),
                          backgroundColor: scheme.surfaceContainerHighest,
                          foregroundColor: scheme.onSurface,
                        ),
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.close_rounded, size: 22),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (widget.manualPrice) ...[
                    Text(t.fhCalcPriceLabel, style: finFieldLabel(context)),
                    const SizedBox(height: 6),
                    TextField(
                      key: const ValueKey('fin-calc-price'),
                      controller: _priceCtrl,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      inputFormatters: [
                        const LatinDigitsFormatter(),
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(8),
                      ],
                      style: const TextStyle(
                        fontSize: TypeScale.title,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: finInputDecoration(
                        context,
                        hint: t.fhCalcPriceHint,
                      ).copyWith(suffixText: t.currency),
                      onChanged: (v) => setState(() {
                        final p = double.tryParse(v);
                        _manual = p == null || p <= 0 ? null : p;
                      }),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (!ready)
                    Container(
                      key: const ValueKey('fin-calc-price-empty'),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: Corners.card,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.calculate_outlined,
                            size: IconSizes.m,
                            color: muted,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              t.fhCalcPriceEmpty,
                              style: TextStyle(
                                fontSize: TypeScale.body,
                                height: 1.4,
                                color: muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    // Board hero: «القسط الشهري مع <البنك>», the monthly, and
                    // «N شهرًا · الدفعة الأخيرة X» (the board's APR part is
                    // data-needs="apr": /online/banks sends no APR).
                    Column(
                      children: [
                        Text(
                          t.fhCalcMonthlyWith(bank.name(widget.lang)),
                          textAlign: TextAlign.center,
                          style: finCap(context),
                        ),
                        Semantics(
                          liveRegion: true,
                          child: FinAmount(
                            est.monthly,
                            fontSize: TypeScale.display,
                            height: 1.35,
                          ),
                        ),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '${t.lmTermMonths(_period)} · ${t.fhCalcLast} ',
                              style: finCap(context),
                            ),
                            FinAmount(est.lastPay, fontSize: TypeScale.small),
                          ],
                        ),
                        // The bank lists no price for the car (or the price
                        // was typed): the figure is on the car's price.
                        if (onCarPrice)
                          Text(
                            t.lmCarPriceNote,
                            key: const ValueKey('fin-calc-car-price-note'),
                            textAlign: TextAlign.center,
                            style: finCap(context),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Board: «الدفعة الأولى N%» and the amount opposite.
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${t.fhCalcDown} ${_downPct.round()}%',
                            style: TextStyle(
                              fontSize: TypeScale.body,
                              color: muted,
                            ),
                          ),
                        ),
                        FinAmount(est.firstPay, fontSize: TypeScale.body),
                      ],
                    ),
                    // Board slider: a 4px line track, the brand fill up to a
                    // 24px surface thumb with a soft shadow.
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 4,
                        activeTrackColor: scheme.primary,
                        inactiveTrackColor: scheme.outlineVariant,
                        tickMarkShape: SliderTickMarkShape.noTickMark,
                        thumbColor: AppPalette.of(context).sliderThumb,
                        thumbShape: const FinThumbShape(),
                        overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 22,
                        ),
                        showValueIndicator: ShowValueIndicator.never,
                        padding: EdgeInsets.zero,
                      ),
                      child: SizedBox(
                        height: 44,
                        child: Slider(
                          value: _downPct.clamp(_minPct, _maxPct),
                          min: _minPct,
                          max: _maxPct,
                          divisions: (_maxPct - _minPct).round(),
                          semanticFormatterCallback: (v) => '${v.round()}%',
                          label: '${_downPct.round()}%',
                          onChanged: (v) => setState(() {
                            _downPct = v;
                            _downTouched = true;
                          }),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Board `.seg`: the terms, full width (its label is the
                    // group's semantics).
                    FinSeg<int>(
                      label: t.fhCalcPeriod,
                      values: _termsFor(bank),
                      labelOf: (m) => '$m',
                      selected: _period,
                      onChanged: (m) => setState(() {
                        _period = m;
                        _termTouched = true;
                      }),
                    ),
                    const SizedBox(height: 14),
                    // Board FinanceCalc: «اختر البنك» — every bank that
                    // finances the car, its fixed margin and ITS monthly for
                    // this down payment and term, lowest monthly first and
                    // badged; tap to pick.
                    Text(
                      t.fwChooseBank,
                      style: const TextStyle(
                        fontSize: TypeScale.body,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _BankList(
                      lang: widget.lang,
                      banks: _banks,
                      selected: _bank,
                      monthlyOf: _monthlyOf,
                      rateOf: _rate,
                      onSelect: _selectBank,
                    ),
                    if (lowestTotal != null &&
                        quotes!.indexOf(lowestTotal) != 0) ...[
                      const SizedBox(height: 8),
                      // LowestMonthly: the lowest monthly is not always the
                      // cheapest overall — the lowest total shows on its own.
                      Semantics(
                        button: true,
                        child: InkWell(
                          borderRadius: Corners.control,
                          onTap: () => _selectBank(
                            quotes.indexOf(lowestTotal),
                            resetTerm: true,
                          ),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 44),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${t.lmLowestTotal} · '
                                    '${lowestTotal.bank.name(widget.lang)} · '
                                    '${t.lmTermMonths(lowestTotal.term)}',
                                    style: finCap(context),
                                  ),
                                ),
                                FinAmount(
                                  lowestTotal.total,
                                  fontSize: TypeScale.small,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Text(t.fhCalcNote, style: finCap(context)),
                    // Share the estimate (car, bank, term, down, monthly,
                    // «تقديري») with family — it often comes back as a lead.
                    Center(
                      child: Builder(
                        builder: (button) => TextButton.icon(
                          key: const ValueKey('fin-share-estimate'),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(
                              TapTarget.min,
                              TapTarget.min,
                            ),
                            foregroundColor: scheme.onSurface,
                          ),
                          onPressed: () => shareText(
                            button,
                            title: t.fhCalcTitle,
                            text: financeEstimateShareText(
                              t,
                              carName: name,
                              price: price,
                              bankName: bank.name(widget.lang),
                              est: est,
                            ),
                          ),
                          icon: const Icon(
                            Icons.ios_share_rounded,
                            size: IconSizes.m,
                          ),
                          label: Text(t.hShareEstimate),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            // Board: the CTA bar pinned under a hairline — «اطلب التمويل من
            // <البنك>» and the advisor link.
            if (ready || widget.onCallMe != null)
              DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: scheme.outlineVariant)),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (ready && !widget.manualPrice)
                        FinPrimaryButton(
                          label: t.fhStartWithBank(bank.name(widget.lang)),
                          onPressed: () =>
                              widget.onApply(bank, _period, est.firstPay),
                        )
                      else if (ready && widget.onApplyManual != null)
                        FinPrimaryButton(
                          label: t.fhStartWithBank(bank.name(widget.lang)),
                          onPressed: () => widget.onApplyManual!(
                            bank,
                            _period,
                            est.firstPay,
                            price,
                          ),
                        ),
                      if (widget.onCallMe != null)
                        Center(
                          child: TextButton(
                            style: TextButton.styleFrom(
                              minimumSize: const Size(44, 44),
                              foregroundColor: scheme.onSurface,
                              textStyle: const TextStyle(
                                fontFamily: kAppFontFamily,
                                fontSize: TypeScale.body,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onPressed: () => widget.onCallMe!(bank, _period),
                            child: Text(t.fhCalcAdvisor),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Board caption: the model and trim only — the model name, then the
  /// list description without the brand and model words it repeats (the
  /// caller cuts it to one line).
  String _shortName() {
    final c = widget.car;
    final group = c.group(widget.lang).trim();
    final drop = {
      ...group.split(RegExp(r'\s+')),
      ...?c.brandAr?.split(RegExp(r'\s+')),
      ...?c.brandEn?.split(RegExp(r'\s+')),
      'تويوتا', 'لكزس', 'Toyota', 'Lexus', 'TOYOTA', 'LEXUS',
    }.where((w) => w.isNotEmpty).toSet();
    final trim = c
        .description(widget.lang)
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty && !drop.contains(w))
        .join(' ');
    return [group, trim].where((s) => s.isNotEmpty).join(' ');
  }
}


/// Board FinanceCalc «اختر البنك»: one card, a row per bank (radio, logo,
/// name, «هامش ثابت X%», its monthly «/شهريًا»), «الأقل قسطًا» on the
/// lowest monthly.
final class _BankList extends StatelessWidget {
  const _BankList({
    required this.lang,
    required this.banks,
    required this.selected,
    required this.monthlyOf,
    required this.rateOf,
    required this.onSelect,
  });

  final String lang;
  final List<FinanceBank> banks;
  final int selected;
  final double Function(int i) monthlyOf;
  final String Function(FinanceBank b) rateOf;
  final void Function(int i) onSelect;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final monthly = [for (var i = 0; i < banks.length; i++) monthlyOf(i)];
    var lowest = 0;
    for (var i = 1; i < monthly.length; i++) {
      if (monthly[i] > 0 && monthly[i] < monthly[lowest]) lowest = i;
    }
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: Corners.card,
      ),
      child: Column(
        children: [
          for (var i = 0; i < banks.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: scheme.outlineVariant,
              ),
            Semantics(
              button: true,
              selected: i == selected,
              child: InkWell(
                key: ValueKey('fin-calc-bank-$i'),
                borderRadius: Corners.card,
                onTap: () => onSelect(i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        i == selected
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: IconSizes.m,
                        color: i == selected
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 10),
                      BankLogo(
                        url: banks[i].logo,
                        name: banks[i].name(lang),
                        height: 36,
                        width: 52,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 2,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  banks[i].name(lang),
                                  style: const TextStyle(
                                    fontSize: TypeScale.body,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (i == lowest && banks.length > 1)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    // Board: the brand tint, ink text.
                                    decoration: BoxDecoration(
                                      color: Color.alphaBlend(
                                        scheme.primary.withValues(alpha: 0.12),
                                        scheme.surface,
                                      ),
                                      borderRadius: Corners.pill,
                                    ),
                                    child: Text(
                                      t.lmSortLowestMonthly,
                                      style: TextStyle(
                                        fontSize: TypeScale.small,
                                        fontWeight: FontWeight.w700,
                                        color: scheme.onSurface,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            Text(
                              t.fhCalcFixedMargin(rateOf(banks[i])),
                              style: finCap(context),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          FinAmount(monthly[i], fontSize: TypeScale.body),
                          Text(t.carCardPerMonth, style: finCap(context)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
