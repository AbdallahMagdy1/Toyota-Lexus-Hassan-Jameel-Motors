import 'package:flutter/foundation.dart';

import '../../core/di/injector.dart';
import '../../core/utils/localized_media.dart';
import '../../core/network/api_client.dart';
import '../../features/cart/domain/cart_item.dart';
import '../../features/finance/data/finance_repository.dart';
import '../../features/finance/domain/finance_math.dart';
import '../../features/finance/domain/finance_models.dart';
import '../../features/home/domain/home_models.dart';
import 'car_signals.dart' show brandDbIdOf, carFinanceBanks;

/// The ONE «أو من X/شهرياً» rule — every car price in the app (cards, model
/// and car pages, trims, compare, offers, cart, purchase steps, the finance
/// hub rows + calculator default, the finance-lead preselect, the store's
/// monthly filter / sort) reads the lowest expected monthly instalment from
/// here. Per bank:
///  1. its own price list (vehiclesByBank(priceListTypeId)) is looked up
///     for the car — matched productId → slug + year → type;
///  2. price = the bank's list price (more accurate, [QuotePriceSource
///     .bankList]); a bank whose list has no priced row for the car is NOT
///     dropped (owner 11-03): it is quoted on the car's own price from the
///     server — the price the car page shows — with the bank's general
///     settings ([QuotePriceSource.carPrice]); no price at all → skipped;
///  3. term = maxFinancePeriod ≥ 12, else defaultFinancePeriod ≥ 12, else
///     the bank is skipped (no invented term);
///  4. a bank whose minSalary is above the user's known salary is skipped;
///  5. computeFinance with the bank's down %, balloon %, management fees
///     (+ VAT) — monthly = (financed + profit − lastPay) / (period − 1) —
///     at the CAR's rate: a running bank offer covering the car gives its
///     offer rate, every other car the bank's base rate (bank.forCar, the
///     website's per-car rule, mig 376/380). The quote carries that priced
///     bank, so the calculator / lead form show and use the same rate.
/// Lowest monthly wins; a tie goes to the lower total. Data: the existing
/// finance GETs only (banks + each bank's price list), once per brand per
/// session window.

/// Where a quote's price comes from.
enum QuotePriceSource {
  /// The bank's own price list carries the car with a price.
  bankList,

  /// The bank lists no price for the car: the car's own server price with
  /// the bank's general settings (an estimate, labelled as such).
  carPrice,
}

/// Identity of a car as the bank price lists know it.
@immutable
final class FinanceCarKey {
  const FinanceCarKey({
    this.productId,
    this.slug,
    this.year,
    this.type,
    this.price,
    this.self,
  });

  /// Online-store car (or a car page).
  factory FinanceCarKey.online(OnlineVehicle v) => FinanceCarKey(
    productId: v.productId,
    slug: v.slug,
    year: v.year,
    type: v.type,
    price: v.showPrice ? v.minPrice : null,
    self: FinanceVehicle(
      slug: v.slug,
      productId: v.productId,
      year: v.year,
      brandAr: v.brandAr,
      brandEn: v.brandEn,
      brandId: v.brandId,
      groupAr: v.groupAr,
      groupEn: v.groupEn,
      carGroupId: v.carGroupId,
      descriptionAr: v.shortDescriptionAr ?? v.descriptionAr,
      descriptionEn: v.shortDescriptionEn,
      type: v.type,
      minPrice: v.showPrice ? v.minPrice : null,
      image: v.image,
      hybird: v.hybrid,
    ),
  );

  /// Catalogue model (its «from» trim).
  factory FinanceCarKey.model(SliderVehicle v) => FinanceCarKey(
    productId: v.productId,
    slug: v.slug,
    year: v.year,
    type: v.type,
    price: v.showPrice ? v.minPrice : null,
    self: FinanceVehicle(
      slug: v.slug,
      productId: v.productId,
      year: v.year,
      brandEn: v.brandEn,
      brandId: v.brandId,
      groupAr: v.groupAr,
      groupEn: v.groupEn,
      carGroupId: v.carGroupId,
      descriptionAr: v.descriptionAr,
      descriptionEn: v.descriptionEn,
      type: v.type,
      minPrice: v.showPrice ? v.minPrice : null,
      // A blank Arabic photo («») falls back to the English one.
      image: pickLocalizedMedia(v.imageAr, v.imageEn, 'ar'),
      category: v.category,
      hybird: v.hybrid,
    ),
  );

  /// A bank price-list row (finance hub).
  factory FinanceCarKey.finance(FinanceVehicle v) => FinanceCarKey(
    productId: v.productId,
    slug: v.slug,
    year: v.year,
    type: v.type,
    price: v.minPrice,
    self: v,
  );

  /// A car in the cart.
  factory FinanceCarKey.cart(CartItem i) => FinanceCarKey(
    productId: i.productId,
    slug: i.slug,
    year: i.year,
    type: i.modelTypeId,
    price: i.price,
  );

  final String? productId;
  final String? slug;
  final String? year;
  final String? type;

  /// The car's own price incl. VAT (used when a bank lists none).
  final double? price;

  /// The car's own descriptive row (names, brand, image) for a bank that
  /// does not list it; identity only — not part of ==.
  final FinanceVehicle? self;

  FinanceCarKey withPrice(double? p) => FinanceCarKey(
    productId: productId,
    slug: slug,
    year: year,
    type: type,
    price: p,
    self: self,
  );

  /// The row a car-price quote carries (the calculator / lead form car).
  FinanceVehicle fallbackRow(double? p, FinanceVehicle? listed) {
    final r = listed ?? self;
    return FinanceVehicle(
      slug: r?.slug ?? slug,
      productId: r?.productId ?? productId,
      year: r?.year ?? year,
      brandAr: r?.brandAr,
      brandEn: r?.brandEn,
      brandId: r?.brandId,
      groupAr: r?.groupAr,
      groupEn: r?.groupEn,
      carGroupId: r?.carGroupId,
      descriptionAr: r?.descriptionAr,
      descriptionEn: r?.descriptionEn,
      type: r?.type ?? type,
      colorId: r?.colorId,
      colorGroupId: r?.colorGroupId,
      minPrice: p,
      image: r?.image,
      category: r?.category,
      hybird: r?.hybird ?? false,
      colorNameAr: r?.colorNameAr,
      colorNameEn: r?.colorNameEn,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is FinanceCarKey &&
      other.productId == productId &&
      other.slug == slug &&
      other.year == year &&
      other.type == type &&
      other.price == price;

  @override
  int get hashCode => Object.hash(productId, slug, year, type, price);
}

/// The rule's term for [b]: its max term, else its default, each only when
/// ≥ 12 months; null → the bank is skipped.
int? financeRuleTerm(FinanceBank b) => b.maxFinancePeriod >= 12
    ? b.maxFinancePeriod
    : b.defaultFinancePeriod >= 12
    ? b.defaultFinancePeriod
    : null;

String _n(String? s) => (s ?? '').trim();

/// [car]'s row in one bank's price list — productId first, then slug +
/// year, then the ERP product type (cheapest such row); null when the
/// bank doesn't list the car.
FinanceVehicle? matchBankRow(FinanceCarKey car, List<FinanceVehicle> rows) {
  final pid = _n(car.productId);
  if (pid.isNotEmpty) {
    for (final r in rows) {
      if (_n(r.productId) == pid) return r;
    }
  }
  final slug = _n(car.slug);
  final year = _n(car.year);
  if (slug.isNotEmpty) {
    for (final r in rows) {
      if (_n(r.slug) != slug) continue;
      final ry = _n(r.year);
      if (year.isEmpty || ry.isEmpty || ry == year) return r;
    }
  }
  final type = _n(car.type);
  if (type.isNotEmpty) {
    FinanceVehicle? best;
    for (final r in rows) {
      if (_n(r.type) != type) continue;
      if (best == null ||
          (r.minPrice ?? double.infinity) <
              (best.minPrice ?? double.infinity)) {
        best = r;
      }
    }
    return best;
  }
  return null;
}

/// One bank's quote for one car under the rule.
@immutable
final class BankQuote {
  const BankQuote({
    required this.bank,
    required this.row,
    required this.price,
    required this.term,
    required this.estimate,
    this.priceSource = QuotePriceSource.bankList,
  });

  final FinanceBank bank;

  /// The bank's list price, or the car's own price (estimate).
  final QuotePriceSource priceSource;

  /// Quoted on the car's own price with the bank's general settings.
  bool get onCarPrice => priceSource == QuotePriceSource.carPrice;

  /// The bank's price-list row for the car (what the finance forms carry);
  /// a car-price quote: the car's own row at its price.
  final FinanceVehicle row;

  /// The price financed (bank list price, else the car's own).
  final double price;
  final int term;
  final FinanceEstimate estimate;

  double get monthly => estimate.monthly;
  double get total => estimate.total;

  /// The row with [price] — the car the calculator / lead form get.
  FinanceVehicle get car => row.minPrice == price
      ? row
      : FinanceVehicle(
          slug: row.slug,
          productId: row.productId,
          year: row.year,
          brandAr: row.brandAr,
          brandEn: row.brandEn,
          brandId: row.brandId,
          groupAr: row.groupAr,
          groupEn: row.groupEn,
          carGroupId: row.carGroupId,
          descriptionAr: row.descriptionAr,
          descriptionEn: row.descriptionEn,
          type: row.type,
          colorId: row.colorId,
          colorGroupId: row.colorGroupId,
          minPrice: price,
          image: row.image,
          category: row.category,
          hybird: row.hybird,
        );
}

/// Lowest monthly first; equal monthly (to the halala) → lower total.
int compareQuotes(BankQuote a, BankQuote b) {
  final m = (a.monthly * 100).round().compareTo((b.monthly * 100).round());
  return m != 0 ? m : a.total.compareTo(b.total);
}

/// The result every price surface shows.
@immutable
final class LowestMonthlyResult {
  LowestMonthlyResult(List<BankQuote> quotes)
    : assert(quotes.isNotEmpty),
      quotes = List.unmodifiable(quotes);

  /// Every bank that finances the car, lowest monthly first.
  final List<BankQuote> quotes;

  BankQuote get best => quotes.first;
  double get monthly => best.monthly;
  FinanceBank get bank => best.bank;
  int get term => best.term;
  double get downPct => best.bank.advancedPaymentRate;
  double get balloonPct => best.bank.lastPaymentRate;
  int get bankCount => quotes.length;

  /// The figure shown (the best quote) is on the car's own price, not a
  /// bank list price: the surfaces add «تقديري حسب سعر السيارة…».
  bool get onCarPrice => best.onCarPrice;

  /// «الأقل تكلفة إجمالية» — may be another bank than the lowest monthly.
  BankQuote get lowestTotal {
    var out = quotes.first;
    for (final q in quotes.skip(1)) {
      final c = (q.total * 100).round().compareTo((out.total * 100).round());
      if (c < 0 || (c == 0 && q.monthly < out.monthly)) out = q;
    }
    return out;
  }
}

/// The service: banks + each bank's (brand-scoped) price list.
final class LowestMonthly {
  LowestMonthly({
    required List<FinanceBank> banks,
    required Map<String, List<FinanceVehicle>> lineups,
  }) : banks = List.unmodifiable(banks),
       lineups = Map.unmodifiable(lineups);

  final List<FinanceBank> banks;

  /// priceListTypeId → that bank's price list.
  final Map<String, List<FinanceVehicle>> lineups;

  /// Every eligible bank's quote for [car], lowest monthly first.
  /// [salary]: the user's net salary when known (minSalary filter).
  List<BankQuote> quotes(FinanceCarKey car, {double? salary}) {
    final out = <BankQuote>[];
    for (final bank in banks) {
      final list =
          lineups[_n(bank.priceListTypeId)] ?? const <FinanceVehicle>[];
      final listed = list.isEmpty ? null : matchBankRow(car, list);
      final onList = (listed?.minPrice ?? 0) > 0;
      final price = onList ? listed!.minPrice! : (car.price ?? 0);
      if (price <= 0) continue;
      final row = onList ? listed! : car.fallbackRow(price, listed);
      // the bank priced for THIS car (offer rate, else base)
      final b = bank.forCar(row);
      final term = financeRuleTerm(b);
      if (term == null) continue;
      if (salary != null &&
          salary > 0 &&
          b.minSalary > 0 &&
          salary < b.minSalary) {
        continue;
      }
      final est = computeFinance(price, b, term);
      if (est.monthly <= 0) continue;
      out.add(
        BankQuote(
          bank: b,
          row: row,
          price: price,
          term: term,
          estimate: est,
          priceSource: onList
              ? QuotePriceSource.bankList
              : QuotePriceSource.carPrice,
        ),
      );
    }
    out.sort(compareQuotes);
    return out;
  }

  final _memo = <(FinanceCarKey, double?), LowestMonthlyResult?>{};

  /// The lowest monthly for [car]; null when no bank can quote it (no bank
  /// with a term, or no price — neither a list price nor the car's own).
  LowestMonthlyResult? of(FinanceCarKey car, {double? salary}) =>
      _memo.putIfAbsent((car, salary), () {
        final q = quotes(car, salary: salary);
        return q.isEmpty ? null : LowestMonthlyResult(q);
      });

  /// One row per car across every bank's list (the hub's «الأقل قسطاً»
  /// lineup): first listing wins, keyed productId, else slug + year.
  List<FinanceVehicle> unionLineup() {
    final seen = <String>{};
    final out = <FinanceVehicle>[];
    for (final b in banks) {
      for (final r in lineups[_n(b.priceListTypeId)] ?? const []) {
        final k = _n(r.productId).isNotEmpty
            ? 'p:${_n(r.productId)}'
            : 's:${_n(r.slug)}|${_n(r.year)}';
        if (seen.add(k)) out.add(r);
      }
    }
    return out;
  }

  /// Builds the service from the existing finance GETs: [banks] (fetched
  /// when null) + each bank's price list, scoped to [brandDbId].
  static Future<LowestMonthly> fetch(
    FinanceRepository repo, {
    List<FinanceBank>? banks,
    String? brandDbId,
  }) async {
    final bs = banks ?? await repo.banks();
    final ids = {
      for (final b in bs)
        if (_n(b.priceListTypeId).isNotEmpty) _n(b.priceListTypeId),
    }.toList();
    final lists = await Future.wait(ids.map(repo.vehiclesByBank));
    final lineups = <String, List<FinanceVehicle>>{};
    for (var i = 0; i < ids.length; i++) {
      lineups[ids[i]] = [
        for (final r in lists[i])
          if (brandDbId == null ||
              _n(r.brandId).isEmpty ||
              _n(r.brandId) == brandDbId)
            r,
      ];
    }
    return LowestMonthly(banks: bs, lineups: lineups);
  }

  /* ───────────── session cache (per brand) ───────────── */

  static const _ttl = Duration(minutes: 10);
  static final _cache =
      <String, ({DateTime at, Future<LowestMonthly> value})>{};
  static final _ready = <String, LowestMonthly>{};

  /// Tests / previews only: the brand used when no ThemeCubit is in scope.
  static String? debugBrandKey;

  /// The brand's service, loaded once per session window and shared by
  /// every surface. [repository] / [banks] let a screen that already has
  /// them (the finance hub) reuse its own calls.
  static Future<LowestMonthly> load(
    String brandKey, {
    FinanceRepository? repository,
    List<FinanceBank>? banks,
  }) {
    final c = _cache[brandKey];
    if (c != null && DateTime.now().difference(c.at) < _ttl) return c.value;
    final repo = repository ?? FinanceRepository(sl<ApiClient>());
    // The bank list: the caller's, else the cards' shared session GET.
    final bankList = banks != null
        ? Future.value(banks)
        : repository == null
        ? carFinanceBanks()
        : repo.banks();
    final f = bankList
        .then(
          (bs) => fetch(repo, banks: bs, brandDbId: brandDbIdOf(brandKey)),
        )
        .then((s) {
          // Banks without a list for the brand still quote on the car's
          // own price: only no banks at all is a failed load.
          if (s.banks.isEmpty) {
            _cache.remove(brandKey); // retry next time
          } else {
            _ready[brandKey] = s;
          }
          return s;
        });
    _cache[brandKey] = (at: DateTime.now(), value: f);
    f.catchError((Object _) {
      _cache.remove(brandKey);
      return LowestMonthly(banks: const [], lineups: const {});
    });
    return f;
  }

  /// The brand's service when already loaded (sync first paint), else null.
  static LowestMonthly? cached(String brandKey) => _ready[brandKey];

  /// Tests: seed (or clear with null) a brand's service.
  @visibleForTesting
  static void debugSeed(String brandKey, LowestMonthly? service) {
    if (service == null) {
      _cache.remove(brandKey);
      _ready.remove(brandKey);
      return;
    }
    _ready[brandKey] = service;
    _cache[brandKey] = (
      at: DateTime.now().add(const Duration(days: 365)),
      value: Future.value(service),
    );
  }
}

/// API cross-check (car page): a bank offer's own monthly must match the
/// rule within 1 SAR; otherwise the rule's figure stands and the mismatch
/// is logged. Returns true when they agree (or nothing to compare).
bool apiMonthlyAgrees({
  required double? apiMonthly,
  required int? apiTerm,
  required BankQuote quote,
  String? bankId,
}) {
  if (apiMonthly == null || apiMonthly <= 0) return true;
  if (apiTerm != null && apiTerm != quote.term) return true;
  final ok = (apiMonthly - quote.monthly).abs() <= 1;
  if (!ok) {
    debugPrint(
      'LowestMonthly: API monthly $apiMonthly ≠ computeFinance '
      '${quote.monthly.toStringAsFixed(2)} (bank ${bankId ?? quote.bank.bankId}'
      ', ${quote.term}m) — showing computeFinance',
    );
  }
  return ok;
}
