import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/design/tokens.dart';
import '../../core/di/injector.dart';
import '../../core/network/api_client.dart';
import '../../core/utils/bidi.dart' show ltrPercent;
import '../../core/utils/responsive.dart';
import '../../features/finance/data/finance_repository.dart';
import '../../features/finance/domain/finance_models.dart';
import '../../features/finance/presentation/finance_car_calc_sheet.dart';
import '../../features/finance/presentation/finance_lead_sheet.dart';
import '../../features/home/presentation/widgets/home_bits.dart'
    show PriceText, formatPrice, riyalSpan;
import '../../features/settings/bloc/theme_cubit.dart';
import '../../l10n/app_localizations.dart';
import '../data/car_signals.dart' show carOffersData;
import '../data/lowest_monthly.dart';
import '../navigation/sheet_routes.dart';

/// Resolves the active brand's [LowestMonthly] (null while loading, on a
/// failed fetch, or with no injector / ThemeCubit — tests, previews).
final class LowestMonthlyBuilder extends StatefulWidget {
  const LowestMonthlyBuilder({super.key, required this.builder, this.brandKey});

  final Widget Function(BuildContext context, LowestMonthly? service) builder;

  /// Overrides the ThemeCubit brand.
  final String? brandKey;

  @override
  State<LowestMonthlyBuilder> createState() => _LowestMonthlyBuilderState();
}

final class _LowestMonthlyBuilderState extends State<LowestMonthlyBuilder> {
  String? _brand;
  LowestMonthly? _service;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    String? brand = widget.brandKey;
    if (brand == null) {
      try {
        brand = context.read<ThemeCubit>().state.brandKey;
      } catch (_) {
        brand = LowestMonthly.debugBrandKey;
      }
    }
    if (brand == null || brand == _brand) return;
    _brand = brand;
    _service = LowestMonthly.cached(brand);
    if (_service != null) return;
    final want = brand;
    try {
      LowestMonthly.load(want)
          .then((s) {
            if (!mounted || _brand != want || s.banks.isEmpty) return;
            setState(() => _service = s);
          })
          .catchError((Object _) {});
    } catch (_) {
      // No injector here: no monthly line.
    }
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _service);
}

String _pct(double v) =>
    ltrPercent(v % 1 == 0 ? '${v.toInt()}' : v.toStringAsFixed(2));

/// «أقل قسط بين N بنوك · مصرف … · 72 شهرًا · دفعة أولى 15% · دفعة أخيرة
/// 30% · قسط تقديري يحدده البنك»; one bank → «مع مصرف …» (no "lowest");
/// a car-price quote ends «قسط تقديري حسب سعر السيارة وإعدادات البنك».
String lowestMonthlyDetails(
  AppLocalizations t,
  LowestMonthlyResult r,
  String lang,
) {
  final bank = r.bank.name(lang);
  return [
    if (r.bankCount > 1) ...[
      t.lmLowestAmong(r.bankCount),
      if (bank.isNotEmpty) bank,
    ] else if (bank.isNotEmpty)
      t.lmWithBank(bank),
    t.lmTermMonths(r.term),
    t.lmDownPct(_pct(r.downPct)),
    if (r.balloonPct > 0) t.lmBalloonPct(_pct(r.balloonPct)),
    // A bank that lists no price for the car: its figure is on the car's
    // own price with the bank's general settings — said so.
    r.onCarPrice ? t.lmCarPriceNote : t.lmEstimateNote,
  ].join(' · ');
}

/// The finance-lead preselect for a LowestMonthly result: its bank, its
/// list-priced car, its term; the other financing banks after it.
({FinanceBank bank, FinanceVehicle car, int period, List<FinanceBank> banks})
financeLeadPreselect(LowestMonthlyResult r) => (
  bank: r.bank,
  car: r.best.car,
  period: r.term,
  banks: [for (final q in r.quotes) q.bank],
);

/// The finance application preselected per [r] (or [bank] / [period] /
/// [downPayment] chosen in the calculator).
Future<void> openFinanceLeadFor(
  BuildContext context,
  LowestMonthlyResult r, {
  FinanceBank? bank,
  int? period,
  double? downPayment,
}) async {
  final pre = financeLeadPreselect(r);
  final q = bank == null
      ? r.best
      : r.quotes.firstWhere((q) => q.bank == bank, orElse: () => r.best);
  var groups = FinanceRepository.kDefaultCustGroups;
  try {
    groups = (await FinanceRepository(sl<ApiClient>()).filters()).custGroups;
  } catch (_) {
    // Offline / no injector: the default applicant types.
  }
  if (!context.mounted) return;
  showFinanceLeadSheet(
    context,
    bank: q.bank,
    car: q.car,
    banks: pre.banks,
    custGroups: groups,
    initialPeriod: period ?? q.term,
    initialAdvance: downPayment,
  );
}

/// «احسب قسطك» prefilled with [r]'s bank and term (every financing bank
/// listed with its own price; «الأقل تكلفة إجمالية» beside).
Future<void> openLowestMonthlyCalc(
  BuildContext context,
  LowestMonthlyResult r,
) {
  final lang = Localizations.localeOf(context).languageCode;
  return showFinanceCarCalcSheet(
    context,
    car: r.best.car,
    banks: [for (final q in r.quotes) q.bank],
    bankIndex: 0,
    lang: lang,
    quotes: r.quotes,
    onApply: (bank, months, down) {
      Navigator.of(context, rootNavigator: true).maybePop();
      openFinanceLeadFor(
        context,
        r,
        bank: bank,
        period: months,
        downPayment: down,
      );
    },
  );
}

/// A car with no price (owner 11-03): the «احسب قسطك» sheet on a price
/// field the customer fills from their quote — every bank with a term, its
/// general settings; nothing is prefilled or invented. «اطلب التمويل»
/// carries the typed price.
Future<void> openManualFinanceCalc(
  BuildContext context, {
  required FinanceCarKey car,
  required List<FinanceBank> banks,
}) {
  final lang = Localizations.localeOf(context).languageCode;
  return showFinanceCarCalcSheet(
    context,
    car: car.fallbackRow(null, null),
    banks: banks,
    bankIndex: 0,
    lang: lang,
    onApply: (_, _, _) {},
    onApplyManual: (bank, months, down, price) async {
      Navigator.of(context, rootNavigator: true).maybePop();
      var groups = FinanceRepository.kDefaultCustGroups;
      try {
        groups = (await FinanceRepository(
          sl<ApiClient>(),
        ).filters()).custGroups;
      } catch (_) {
        // Offline / no injector: the default applicant types.
      }
      if (!context.mounted) return;
      showFinanceLeadSheet(
        context,
        bank: bank,
        car: car.fallbackRow(price, null),
        banks: [
          for (final b in banks)
            if (financeRuleTerm(b) != null) b,
        ],
        custGroups: groups,
        initialPeriod: months,
        initialAdvance: down,
      );
    },
  );
}

/// The «أو من Y/شهرياً» info sheet: how the figure is made + «احسب قسطك».
Future<void> showLowestMonthlyInfo(
  BuildContext context,
  LowestMonthlyResult r,
) {
  final t = AppLocalizations.of(context);
  final lang = Localizations.localeOf(context).languageCode;
  return showAppModalSheet<void>(
    context,
    builder: (sheet) {
      final scheme = Theme.of(sheet).colorScheme;
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SheetHandle(),
              Semantics(
                header: true,
                child: Text(
                  t.lmInfoTitle,
                  style: const TextStyle(
                    fontSize: TypeScale.title,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _MonthlyAmount(monthly: r.monthly.roundToDouble(), fontSize: TypeScale.priceLarge),
              const SizedBox(height: 8),
              Text(
                lowestMonthlyDetails(t, r, lang),
                style: TextStyle(
                  fontSize: TypeScale.label,
                  height: 1.6,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () {
                  Navigator.of(sheet).maybePop();
                  openLowestMonthlyCalc(context, r);
                },
                child: Text(t.fhCalcTitle),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// «﷼ 1,890/شهريًا» as one LTR amount + the per-month suffix.
final class _MonthlyAmount extends StatelessWidget {
  const _MonthlyAmount({required this.monthly, required this.fontSize});

  final double monthly;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 2,
      children: [
        PriceText(
          price: monthly,
          currency: t.currency,
          contactForPrice: '',
          fontSize: fontSize,
        ),
        Text(t.carCardPerMonth, style: TextStyle(fontSize: fontSize * 0.6)),
      ],
    );
  }
}

/// THE car price line, everywhere a car price shows: «يبدأ من X» +
/// «شامل الضريبة» + «أو من Y/شهرياً» (LowestMonthly). Interactive: the
/// monthly line opens the calculator prefilled with that bank/term and ⓘ
/// the details; [compact] (cards / rows inside a tappable parent) only
/// displays. 0 banks → no monthly line; no price → contact-for-price.
final class PricePair extends StatelessWidget {
  const PricePair({
    super.key,
    required this.price,
    this.car,
    this.lowest,
    this.compact = false,
    this.showVat = true,
    this.showFrom = true,
    this.showPrice = true,
    this.interactive,
    this.priceSize,
    this.contactLabel,
    this.brandKey,
    this.monthlyFirst = false,
    this.metaSize,
  });

  /// Monthly line only (the price shows elsewhere on the surface).
  const PricePair.monthly({
    super.key,
    required this.car,
    this.lowest,
    this.compact = true,
    this.interactive,
    this.brandKey,
  }) : price = null,
       showVat = false,
       showFrom = false,
       showPrice = false,
       priceSize = null,
       contactLabel = null,
       monthlyFirst = false,
       metaSize = null;

  /// Cash price incl. VAT; null / 0 → [contactLabel].
  final double? price;

  /// The car the bank price lists are matched on (its price defaults to
  /// [price]); null → no monthly line.
  final FinanceCarKey? car;

  /// Precomputed result (tests / a surface that already resolved it).
  final LowestMonthlyResult? lowest;
  final bool compact;
  final bool showVat;
  final bool showFrom;
  final bool showPrice;

  /// Null → !compact.
  final bool? interactive;
  final double? priceSize;

  /// Contact-for-price text (default «تواصل لمعرفة السعر»).
  final String? contactLabel;
  final String? brandKey;

  /// Board car cards (StoreOnline / GuestHome / StoreModels): the lowest
  /// monthly leads in ink («﷼ 1,922 /شهريًا») and the cash price follows
  /// small («أو ﷼ 129,900 كاش · شامل الضريبة»). Without a monthly figure
  /// the cash price leads as usual. Display only.
  final bool monthlyFirst;

  /// The meta lines' size («يبدأ من», «شامل الضريبة», the monthly words);
  /// null → 11 compact / 12. Car cards pass the page meta size (12) so a
  /// shown price adds no type size of its own.
  final double? metaSize;

  @override
  Widget build(BuildContext context) {
    if (lowest != null || car == null) return _build(context, lowest);
    return LowestMonthlyBuilder(
      brandKey: brandKey,
      builder: (context, s) {
        final key = car!.price == null ? car!.withPrice(price) : car!;
        return _build(context, s?.of(key));
      },
    );
  }

  Widget _build(BuildContext context, LowestMonthlyResult? r) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    final hasPrice = (price ?? 0) > 0;
    final small = metaSize ?? (compact ? context.rf(11) : context.rf(12));
    final tap = interactive ?? !compact;

    if (monthlyFirst && showPrice && hasPrice && r != null) {
      return _monthlyFirst(context, r, small);
    }
    final children = <Widget>[];
    if (showPrice) {
      if (!hasPrice) {
        children.add(
          Text(
            contactLabel ?? t.homeContactForPrice,
            style: TextStyle(
              fontSize: priceSize ?? context.rf(compact ? 13 : 15),
              fontWeight: FontWeight.w700,
              color: muted,
            ),
          ),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: children,
        );
      }
      children.add(
        MergeSemantics(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            children: [
              if (showFrom)
                Text(
                  t.storeFrom,
                  style: TextStyle(fontSize: small, color: muted),
                ),
              // The price's own size is the line's size (not the inherited
              // body size) — one type size per shown price.
              DefaultTextStyle.merge(
                style: TextStyle(
                  fontSize: priceSize ?? context.rf(compact ? 13.5 : 22),
                ),
                child: PriceText(
                  price: price,
                  currency: t.currency,
                  contactForPrice: t.homeContactForPrice,
                  fontSize: priceSize ?? context.rf(compact ? 13.5 : 22),
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      );
      if (showVat) {
        children.add(
          Text(
            t.trlVatIncluded,
            style: TextStyle(
              fontSize: metaSize ?? small - 0.5,
              color: muted,
            ),
          ),
        );
      }
    }
    if (r != null) {
      final accent = scheme.primary;
      final line = MergeSemantics(
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 3,
          children: [
            Text(
              showPrice ? t.carCardOrFrom : t.favFrom,
              style: TextStyle(fontSize: small, color: accent),
            ),
            PriceText(
              price: r.monthly.roundToDouble(),
              currency: t.currency,
              contactForPrice: '',
              fontSize: small + 0.5,
              color: accent,
            ),
            Text(
              t.carCardPerMonth,
              style: TextStyle(fontSize: small, color: accent),
            ),
            if (r.bankCount == 1 && !compact)
              Text(
                t.lmWithBank(
                  r.bank.name(Localizations.localeOf(context).languageCode),
                ),
                style: TextStyle(fontSize: small, color: muted),
              ),
          ],
        ),
      );
      if (!tap) {
        children.add(line);
      } else {
        children.add(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Semantics(
                  button: true,
                  hint: t.fhCalcTitle,
                  child: InkWell(
                    borderRadius: Corners.badge,
                    onTap: () => openLowestMonthlyCalc(context, r),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        widthFactor: 1,
                        child: line,
                      ),
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: t.lmInfoHint,
                style: IconButton.styleFrom(minimumSize: const Size.square(44)),
                onPressed: () => showLowestMonthlyInfo(context, r),
                icon: Icon(
                  Icons.info_outline_rounded,
                  size: IconSizes.m,
                  color: muted,
                ),
              ),
            ],
          ),
        );
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }
}

extension on PricePair {
  Widget _monthlyFirst(
    BuildContext context,
    LowestMonthlyResult r,
    double small,
  ) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        MergeSemantics(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 2,
            children: [
              PriceText(
                price: r.monthly.roundToDouble(),
                currency: t.currency,
                contactForPrice: '',
                fontSize: priceSize ?? context.rf(TypeScale.price),
                color: scheme.onSurface,
              ),
              Text(
                t.carCardPerMonth,
                style: TextStyle(
                  fontSize: small,
                  fontWeight: FontWeight.w700,
                  color: muted,
                ),
              ),
            ],
          ),
        ),
        MergeSemantics(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 3,
            children: [
              Text(t.authOr, style: TextStyle(fontSize: small - 0.5, color: muted)),
              PriceText(
                price: price,
                currency: t.currency,
                contactForPrice: t.homeContactForPrice,
                fontSize: small - 0.5,
                color: muted,
              ),
              Text(
                '${t.mbuyCash} · ${t.trlVatIncluded}',
                style: TextStyle(fontSize: small - 0.5, color: muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Trim delta vs the base trim: «+﷼ X · +﷼ Y/شهر» (the monthly part only
/// when both trims have a LowestMonthly figure); the base trim itself
/// reads «الفئة الأساسية».
final class PriceDelta extends StatelessWidget {
  const PriceDelta({
    super.key,
    required this.base,
    required this.car,
    this.brandKey,
    this.fontSize,
  });

  final FinanceCarKey base;
  final FinanceCarKey car;
  final String? brandKey;
  final double? fontSize;

  @override
  Widget build(BuildContext context) => LowestMonthlyBuilder(
    brandKey: brandKey,
    builder: (context, s) => trimDeltaText(
      context,
      base: base,
      car: car,
      baseResult: s?.of(base),
      carResult: s?.of(car),
      fontSize: fontSize,
    ),
  );
}

/// [car] − [base]: (price delta, monthly delta or null).
({double price, double? monthly})? trimDelta({
  required FinanceCarKey base,
  required FinanceCarKey car,
  LowestMonthlyResult? baseResult,
  LowestMonthlyResult? carResult,
}) {
  final bp = base.price ?? 0, cp = car.price ?? 0;
  if (bp <= 0 || cp <= 0) return null;
  return (
    price: cp - bp,
    monthly: baseResult == null || carResult == null
        ? null
        : carResult.monthly - baseResult.monthly,
  );
}

Widget trimDeltaText(
  BuildContext context, {
  required FinanceCarKey base,
  required FinanceCarKey car,
  LowestMonthlyResult? baseResult,
  LowestMonthlyResult? carResult,
  double? fontSize,
}) {
  final t = AppLocalizations.of(context);
  final muted = Theme.of(context).colorScheme.onSurfaceVariant;
  final size = fontSize ?? context.rf(10.5);
  final style = TextStyle(fontSize: size, color: muted, height: 1.4);
  final d = trimDelta(
    base: base,
    car: car,
    baseResult: baseResult,
    carResult: carResult,
  );
  if (d == null) return const SizedBox.shrink();
  if (base == car || d.price.abs() < 1) {
    return Text(t.lmBaseTrim, style: style);
  }
  String sign(double v) => v < 0 ? '−' : '+';
  return Text.rich(
    TextSpan(
      children: [
        TextSpan(text: sign(d.price)),
        riyalSpan(fontSize: size, color: muted),
        TextSpan(text: formatPrice(d.price.abs().roundToDouble())),
        if (d.monthly != null && d.monthly!.abs() >= 1) ...[
          TextSpan(text: ' · ${sign(d.monthly!)}'),
          riyalSpan(fontSize: size, color: muted),
          TextSpan(
            text: '${formatPrice(d.monthly!.abs().roundToDouble())}${t.lmPerMonthShort}',
          ),
        ],
      ],
    ),
    style: style,
    textDirection: TextDirection.ltr,
  );
}

/// Purchase steps: «تفضّل التقسيط؟ من Y/شهرياً · N بنوك» → the calculator.
/// Hidden when no bank finances the car.
final class InstalmentPrompt extends StatelessWidget {
  const InstalmentPrompt({
    super.key,
    required this.car,
    this.lowest,
    this.brandKey,
  });

  final FinanceCarKey car;
  final LowestMonthlyResult? lowest;
  final String? brandKey;

  @override
  Widget build(BuildContext context) {
    if (lowest != null) return _build(context, lowest!);
    return LowestMonthlyBuilder(
      brandKey: brandKey,
      builder: (context, s) {
        final r = s?.of(car);
        return r == null ? const SizedBox.shrink() : _build(context, r);
      },
    );
  }

  Widget _build(BuildContext context, LowestMonthlyResult r) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final cap = TextStyle(
      fontSize: context.rf(TypeScale.small),
      color: scheme.onSurfaceVariant,
    );
    return Semantics(
      button: true,
      child: Material(
        color: scheme.surface,
        borderRadius: Corners.tile,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openLowestMonthlyCalc(context, r),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: context.rs(14),
                vertical: context.rs(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.account_balance_outlined,
                    size: IconSizes.m,
                    color: scheme.onSurfaceVariant,
                  ),
                  SizedBox(width: context.rs(12)),
                  Expanded(
                    child: MergeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.lmPreferInstalments,
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.body),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 3,
                            children: [
                              Text(t.favFrom, style: cap),
                              PriceText(
                                price: r.monthly.roundToDouble(),
                                currency: t.currency,
                                contactForPrice: '',
                                fontSize: context.rf(TypeScale.label),
                                color: scheme.onSurface,
                              ),
                              Text(
                                '${t.carCardPerMonth} · '
                                '${t.lmBanksCount(r.bankCount)}',
                                style: cap,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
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

/// Car offers list: «من Y/شهرياً» for the cars an offer covers by model
/// year (its supported-map productTypeId rows — the same rows the card
/// «عرض» chip reads); the lowest of them. Nothing without such a row or a
/// bank that lists the car.
final class OfferMonthlyLine extends StatefulWidget {
  const OfferMonthlyLine({super.key, required this.offerId, this.brandKey});

  final int offerId;
  final String? brandKey;

  @override
  State<OfferMonthlyLine> createState() => _OfferMonthlyLineState();
}

final class _OfferMonthlyLineState extends State<OfferMonthlyLine> {
  List<FinanceCarKey> _cars = const [];

  @override
  void initState() {
    super.initState();
    try {
      carOffersData()
          .then((r) {
            final types = <String>{};
            for (final row in r.$1) {
              final id = int.tryParse('${row['offerId'] ?? row['OfferId']}');
              if (id != widget.offerId) continue;
              final ty = '${row['productTypeId'] ?? row['ProductTypeId'] ?? ''}'
                  .trim();
              if (ty.isNotEmpty) types.add(ty);
            }
            if (!mounted || types.isEmpty) return;
            setState(
              () => _cars = [for (final ty in types) FinanceCarKey(type: ty)],
            );
          })
          .catchError((Object _) {});
    } catch (_) {
      // No injector here: no monthly line.
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cars.isEmpty) return const SizedBox.shrink();
    return LowestMonthlyBuilder(
      brandKey: widget.brandKey,
      builder: (context, s) {
        LowestMonthlyResult? best;
        for (final c in _cars) {
          final r = s?.of(c);
          if (r != null && (best == null || compareQuotes(r.best, best.best) < 0)) {
            best = r;
          }
        }
        return best == null
            ? const SizedBox.shrink()
            : PricePair.monthly(car: null, lowest: best);
      },
    );
  }
}
