import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../core/di/injector.dart';
import '../../core/network/api_client.dart';
import '../../features/finance/data/finance_repository.dart';
import '../../features/finance/domain/finance_models.dart';
import '../../features/home/data/home_repository.dart';
import '../../features/home/domain/home_models.dart';
import '../../features/offers/data/offers_repository.dart';
import '../../features/offers/domain/offer_models.dart';

/// Per-car signals shared by the car cards and the two detail pages:
/// which active offers cover a car and a model's online stock (the monthly
/// instalment is LowestMonthly — lowest_monthly.dart). Each source is the existing GET (offers +
/// supported-map, finance banks, the home feed), fetched once per session
/// window and shared by every card — never one request per card.

/// ERP brand id of a brand key («lexus» → '2', else Toyota '1').
String brandDbIdOf(String brandKey) => brandKey == 'lexus' ? '2' : '1';

/// An offer is live at [now]: started (or no start) and not yet ended.
bool offerIsActive(SiteOffer o, DateTime now) =>
    (o.startDate == null || !o.startDate!.isAfter(now)) &&
    (o.endDate == null || o.endDate!.isAfter(now));

/// The offers API's «المركبات» type: offers on buying a car (sales and
/// finance). Maintenance (3), parts (4) and services (5) are not.
const kVehicleOfferTypeId = 2;

/// Whether [o] is an offer on BUYING a car — the only kind a car being
/// sold may show (owner: service offers on a car read as if they came
/// with it). An offer with no type is ambiguous and never shown on a car;
/// the server should send its category (VERIFY.md, server items).
bool isPurchaseOffer(SiteOffer o) => o.typeId == kVehicleOfferTypeId;

/// Active, brand-scoped offers on buying a car ([isPurchaseOffer]) whose
/// supported-car rows cover it.
/// Model + year: a product-type row (the ERP type is one model year) must
/// equal the car's type; a car-group row covers the whole model; a row with
/// neither is brand-wide. Offers outside [brandDbId] never apply.
List<SiteOffer> offersForCar({
  required List<Map<String, dynamic>> rows,
  required List<SiteOffer> offers,
  required String brandDbId,
  required DateTime now,
  String? type,
  String? groupId,
  String? carBrandId,
  String? year,
}) {
  String f(Map<String, dynamic> r, String a, String b) =>
      '${r[a] ?? r[b] ?? ''}'.trim();
  final t = (type ?? '').trim();
  final g = (groupId ?? '').trim();
  final b = (carBrandId ?? brandDbId).trim();
  final ids = <int>{};
  for (final r in rows) {
    final id = int.tryParse(f(r, 'offerId', 'OfferId'));
    if (id == null) continue;
    final rt = f(r, 'productTypeId', 'ProductTypeId');
    final rg = f(r, 'groupId', 'GroupId');
    final rb = f(r, 'brandId', 'BrandId');
    final hit = rt.isNotEmpty
        ? rt == t
        : rg.isNotEmpty
        ? rg == g
        : rb.isNotEmpty && rb == b;
    // The map's model-year range (App_Offers_GetSupportedCars fromYear /
    // toYear): a row for 2025 never covers a 2026 car.
    if (hit && _inYears(r, year)) ids.add(id);
  }
  final out =
      offers
          .where(
            (o) =>
                ids.contains(o.id) &&
                isPurchaseOffer(o) &&
                offerIsActive(o, now) &&
                o.visibleForBrand(brandDbId),
          )
          .toList()
        ..sort(
          (a, c) => (a.endDate ?? DateTime(9999)).compareTo(
            c.endDate ?? DateTime(9999),
          ),
        );
  return out;
}

bool _inYears(Map<String, dynamic> r, String? year) {
  final y = int.tryParse((year ?? '').trim());
  if (y == null) return true;
  final from = int.tryParse('${r['fromYear'] ?? r['FromYear'] ?? ''}'.trim());
  final to = int.tryParse('${r['toYear'] ?? r['ToYear'] ?? ''}'.trim());
  return (from == null || y >= from) && (to == null || y <= to);
}

/// Purchase offers ([isPurchaseOffer]) that the supported-cars map ties to
/// no car at all: brand-wide sales / finance offers (a bank's rates). A
/// car page lists them apart as «عروض تمويل وشراء عامة», never as offers
/// on that model.
List<SiteOffer> generalPurchaseOffers({
  required List<Map<String, dynamic>> rows,
  required List<SiteOffer> offers,
  required String brandDbId,
  required DateTime now,
}) {
  final mapped = <int>{
    for (final r in rows) ?int.tryParse('${r['offerId'] ?? r['OfferId'] ?? ''}'),
  };
  return [
    for (final o in offers)
      if (isPurchaseOffer(o) &&
          !mapped.contains(o.id) &&
          offerIsActive(o, now) &&
          o.visibleForBrand(brandDbId))
        o,
  ];
}

/// Offer saving in SAR (incl. VAT) when the API sends both prices.
double? offerSaving(SiteOffer o) {
  final b = o.priceBefore, a = o.priceAfter;
  if (b == null || a == null || b <= a) return null;
  return b - a;
}

/// Online cars of a catalogue model: same car group, and the same model
/// year when both sides carry one.
List<OnlineVehicle> onlineStockOf(
  SliderVehicle model,
  List<OnlineVehicle> online,
) {
  final g = (model.carGroupId ?? '').trim();
  if (g.isEmpty) return const [];
  final y = (model.year ?? '').trim();
  return online.where((v) {
    if ((v.carGroupId ?? '').trim() != g) return false;
    final vy = (v.year ?? '').trim();
    return y.isEmpty || vy.isEmpty || vy == y;
  }).toList();
}

/// The catalogue model an online car belongs to (same group, same year
/// first), or null.
SliderVehicle? modelOfOnline(OnlineVehicle car, List<SliderVehicle> models) {
  final g = (car.carGroupId ?? '').trim();
  if (g.isEmpty) return null;
  final same = models.where((m) => (m.carGroupId ?? '').trim() == g).toList();
  if (same.isEmpty) return null;
  final y = (car.year ?? '').trim();
  return same.firstWhere(
    (m) => (m.year ?? '').trim() == y,
    orElse: () => same.first,
  );
}

/* ───────────── session caches (one request per source) ───────────── */

const _ttl = Duration(minutes: 10);

final class _Cached<T> {
  _Cached(this.at, this.value);
  final DateTime at;
  final Future<T> value;
}

_Cached<(List<Map<String, dynamic>>, List<SiteOffer>)>? _offers;
_Cached<List<FinanceBank>>? _banks;

/// Tests: forget the session caches (each test runs in its own zone).
@visibleForTesting
void debugResetCarSignals() {
  _offers = null;
  _banks = null;
}

/// Supported-map rows + the offers list (same GETs as /offers).
Future<(List<Map<String, dynamic>>, List<SiteOffer>)> carOffersData() {
  final c = _offers;
  if (c != null && DateTime.now().difference(c.at) < _ttl) return c.value;
  final repo = OffersRepository(sl<ApiClient>());
  final f = Future.wait([repo.supportedMap(), repo.all()]).then((r) {
    final rows = r[0] as List<Map<String, dynamic>>;
    final (offers, _) = r[1] as (List<SiteOffer>, List<OfferType>);
    if (rows.isEmpty && offers.isEmpty) _offers = null; // retry next time
    return (rows, offers);
  });
  _offers = _Cached(DateTime.now(), f);
  return f;
}

/// The finance banks (same GET as /finance).
Future<List<FinanceBank>> carFinanceBanks() {
  final c = _banks;
  if (c != null && DateTime.now().difference(c.at) < _ttl) return c.value;
  final f = FinanceRepository(sl<ApiClient>()).banks().then((b) {
    if (b.isEmpty) _banks = null;
    return b;
  });
  _banks = _Cached(DateTime.now(), f);
  return f;
}

/// The brand's home feed (stale-while-revalidate cached by the repository).
Future<HomeFeed?> carFeed(String brandKey) =>
    sl<HomeRepository>().fetch(brandKey);

/* ───────────── buying a stock car online (car pages) ───────────── */

/// The cash price (incl. VAT) of a stock car the customer can buy online:
/// the same figure the checkout charges (order summary).
///
/// SERVER RULE — online cars always show their price: the website backend
/// sets `ShowPric = true, // online cars always show the price`
/// (OnlineService.cs:135). The `showPric:false` the app sees comes from the
/// catalogue view `Site_GetVehiclesOnlineEn` and applies to showroom
/// catalogue trims only. So an online unit (or the closest one) shows its
/// `minPrice`; a catalogue trim with no online unit honours `showPric`.
/// Null only when the API sends no price — never estimated.
double? onlineUnitPrice(OnlineVehicle v) =>
    (v.minPrice ?? 0) > 0 ? v.minPrice : null;

/// An ERP exterior code without leading zeros («089» ≡ «89»).
String paintCode(String? code) {
  final c = (code ?? '').trim().toUpperCase();
  final t = c.replaceFirst(RegExp('^0+'), '');
  return t.isEmpty ? c : t;
}

/// Whether online car [v] is the catalogue trim [trimSlug] (the online
/// car's slug is its trim's slug, case aside).
bool isOnlineTrim(OnlineVehicle v, String? trimSlug) {
  final s = (trimSlug ?? '').trim().toLowerCase();
  return s.isNotEmpty && (v.slug ?? '').trim().toLowerCase() == s;
}

/// The online unit a model page sells for the chosen trim and colour.
/// [exactTrim] / [exactColor] say whether it matches, so the page can say
/// «متوفرة باللون …» when it falls back to the closest unit.
typedef OnlineMatch = ({
  OnlineVehicle car,
  CarColor? color,
  bool exactTrim,
  bool exactColor,
});

/// The closest online unit in [stock] to [trimSlug] + [exteriorCode]:
/// same trim and colour; else same trim, any colour; else any trim in that
/// colour; else the first unit. Cheapest wins a tie. Null → no stock.
OnlineMatch? closestOnlineUnit(
  List<OnlineVehicle> stock, {
  String? trimSlug,
  String? exteriorCode,
}) {
  if (stock.isEmpty) return null;
  final want = paintCode(exteriorCode);
  CarColor? colorOf(OnlineVehicle v) {
    if (want.isEmpty) return null;
    for (final c in v.uniqueColors) {
      if (paintCode(c.exteriorCode) == want) return c;
    }
    return null;
  }

  final sorted = [...stock]
    ..sort(
      (a, b) => (onlineUnitPrice(a) ?? double.infinity).compareTo(
        onlineUnitPrice(b) ?? double.infinity,
      ),
    );
  final noTrim = (trimSlug ?? '').trim().isEmpty;
  OnlineMatch? pick(bool Function(OnlineVehicle) trim, bool paint) {
    for (final v in sorted) {
      if (!trim(v)) continue;
      final c = colorOf(v);
      if (paint && c == null) continue;
      return (
        car: v,
        color: c ?? (v.uniqueColors.isEmpty ? null : v.uniqueColors.first),
        exactTrim: noTrim || isOnlineTrim(v, trimSlug),
        exactColor: want.isEmpty || c != null,
      );
    }
    return null;
  }

  bool sameTrim(OnlineVehicle v) => noTrim || isOnlineTrim(v, trimSlug);
  return pick(sameTrim, true) ??
      pick(sameTrim, false) ??
      pick((_) => true, true) ??
      pick((_) => true, false);
}

/// The lowest online price of trim [trimSlug] in [stock], or null when it
/// has no online unit with a price.
double? onlineTrimPrice(List<OnlineVehicle> stock, String? trimSlug) {
  double? best;
  for (final v in stock) {
    if (!isOnlineTrim(v, trimSlug)) continue;
    final p = onlineUnitPrice(v);
    if (p != null && (best == null || p < best)) best = p;
  }
  return best;
}

/// The online stock last fetched (home feed / online list), so a model
/// card can price itself from it synchronously — the same units the model
/// page reads. Empty until a feed lands (cards then keep their listed /
/// on-request price).
abstract final class OnlineStockIndex {
  static List<OnlineVehicle> _all = const [];

  static List<OnlineVehicle> get all => _all;

  static void remember(List<OnlineVehicle> v) {
    if (v.isNotEmpty) _all = List.unmodifiable(v);
  }

  @visibleForTesting
  static void reset() => _all = const [];
}

/// The price a car card shows for a catalogue model — ONE rule with the
/// model page (and the server rule at [onlineUnitPrice]): with online units, the unit [closestOnlineUnit] picks for
/// no particular trim / colour (the cheapest) and its [onlineUnitPrice];
/// without, the listed price when the model shows one, else null («السعر
/// عند الطلب»).
({double? price, OnlineVehicle? unit}) modelCardPrice(
  SliderVehicle v, [
  List<OnlineVehicle>? online,
]) {
  final stock = onlineStockOf(v, online ?? OnlineStockIndex.all);
  final unit = closestOnlineUnit(stock)?.car;
  if (unit != null) return (price: onlineUnitPrice(unit), unit: unit);
  return (
    price: v.showPrice && (v.minPrice ?? 0) > 0 ? v.minPrice : null,
    unit: null,
  );
}
