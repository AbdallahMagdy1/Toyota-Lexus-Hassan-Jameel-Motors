import 'package:equatable/equatable.dart';

import '../../home/domain/home_models.dart' show arabicModelName;

String? _s(dynamic v) => v?.toString();
int? _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v');
double? _d(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v');

/// One running bank-offer car row (GET /api/app/finance/offer-rates, mig 380):
/// cars of [brandId] + [groupId] (model years [fromYear]..[toYear], null =
/// open; [productTypeId] null = every trim) are financed at [rate] by the
/// bank [bankGuid] until [endAt] (inclusive).
final class FinanceOfferRule extends Equatable {
  const FinanceOfferRule({
    required this.bankGuid,
    required this.offerId,
    required this.brandId,
    required this.groupId,
    required this.rate,
    this.supportId = 0,
    this.productTypeId,
    this.fromYear,
    this.toYear,
    this.endAt,
    this.offerNameAr,
    this.offerNameEn,
  });

  final String bankGuid;
  final int offerId;
  final int supportId;
  final String brandId;
  final String groupId;
  final String? productTypeId;
  final int? fromYear;
  final int? toYear;
  final double rate;

  /// yyyy-MM-dd, the last day of the offer.
  final String? endAt;
  final String? offerNameAr;
  final String? offerNameEn;

  /// Same match as dbo.Site_Finance_CarRate: brand + group equal, the year
  /// inside the range (an unknown car year matches any), the trim equal
  /// when the row names one (an unknown car trim matches any).
  bool matches(String brand, String group, int? year, String? type) {
    if (brandId != brand || groupId != group) return false;
    if (year != null) {
      if (fromYear != null && year < fromYear!) return false;
      if (toYear != null && year > toYear!) return false;
    }
    if (productTypeId != null && type != null && productTypeId != type) {
      return false;
    }
    return true;
  }

  static FinanceOfferRule? fromJson(Map<String, dynamic> j) {
    final bank = _s(j['bankGuid'])?.trim().toLowerCase();
    final brand = _s(j['brandId'])?.trim();
    final group = _s(j['groupId'])?.trim();
    final rate = _d(j['rate']);
    if (bank == null || brand == null || group == null) return null;
    if (rate == null || rate <= 0) return null;
    final type = _s(j['productTypeId'])?.trim();
    return FinanceOfferRule(
      bankGuid: bank,
      offerId: _i(j['offerId']) ?? 0,
      supportId: _i(j['supportId']) ?? 0,
      brandId: brand,
      groupId: group,
      productTypeId: (type == null || type.isEmpty) ? null : type,
      fromYear: _i(j['fromYear']),
      toYear: _i(j['toYear']),
      rate: rate,
      endAt: _s(j['endAt']),
      offerNameAr: _s(j['offerNameAr']),
      offerNameEn: _s(j['offerNameEn']),
    );
  }

  @override
  List<Object?> get props => [bankGuid, offerId, supportId];
}

/// The bank-offer rule (mig 376, the website's Site_Finance_CarRate): among
/// [rules] matching the car, inside one offer the trim-specific row wins over
/// a group-wide row, then the lower rate; across offers the lower rate wins
/// (then the later end, then the newer offer). Null = no offer for this car.
FinanceOfferRule? bestOfferRule(
  List<FinanceOfferRule> rules, {
  String? brandId,
  String? groupId,
  int? year,
  String? type,
}) {
  final brand = (brandId ?? '').trim();
  final group = (groupId ?? '').trim();
  if (brand.isEmpty || group.isEmpty || rules.isEmpty) return null;
  final t = (type ?? '').trim();
  final trim = t.isEmpty ? null : t;
  final perOffer = <int, FinanceOfferRule>{};
  for (final r in rules) {
    if (!r.matches(brand, group, year, trim)) continue;
    final cur = perOffer[r.offerId];
    if (cur == null) {
      perOffer[r.offerId] = r;
      continue;
    }
    final rTyped = r.productTypeId != null, cTyped = cur.productTypeId != null;
    if (rTyped != cTyped) {
      if (rTyped) perOffer[r.offerId] = r;
    } else if (r.rate < cur.rate ||
        (r.rate == cur.rate && r.supportId < cur.supportId)) {
      perOffer[r.offerId] = r;
    }
  }
  FinanceOfferRule? best;
  for (final r in perOffer.values) {
    if (best == null ||
        r.rate < best.rate ||
        (r.rate == best.rate &&
            ((r.endAt ?? '').compareTo(best.endAt ?? '') > 0 ||
                ((r.endAt ?? '') == (best.endAt ?? '') &&
                    r.offerId > best.offerId)))) {
      best = r;
    }
  }
  return best;
}

/// The lowest / highest rate of the running offer [offerId] over its car
/// rows (e.g. 3.3 – 3.8); null when the offer has no running rows.
({double min, double max})? offerRateRange(
  Iterable<FinanceOfferRule> rules,
  int offerId,
) {
  double? lo, hi;
  for (final r in rules) {
    if (r.offerId != offerId) continue;
    if (lo == null || r.rate < lo) lo = r.rate;
    if (hi == null || r.rate > hi) hi = r.rate;
  }
  return lo == null ? null : (min: lo, max: hi!);
}

/// A bank + its calculator settings (FinanceBankDto — rates are percentages,
/// e.g. 8.00 means 8%).
///
/// Bank offers (mig 376/380, same rule as the website): [financeRate] from
/// the API is the bank's BASE rate. A running bank offer finances selected
/// cars at their own rate — [offerRules] (attached by FinanceRepository.banks)
/// and [forCar] give the bank priced for one car: its offer rate while the
/// offer runs, else the base. After the offer's end date the API stops
/// sending the row, so the base rate comes back by itself.
final class FinanceBank extends Equatable {
  const FinanceBank({
    this.guid,
    this.offerId,
    this.priceListTypeId,
    this.bankId,
    this.nameAr,
    this.nameEn,
    this.logo,
    this.advancedPaymentRate = 0,
    this.managementFees = 0,
    this.lastPaymentRate = 0,
    this.financeRate = 0,
    this.financePeriod = 60,
    this.maxFinancePeriod = 60,
    this.defaultFinancePeriod = 60,
    this.minSalary = 0,
    this.baseFinanceRate,
    this.hasActiveOffer = false,
    this.promoMinRate,
    this.promoMaxRate,
    this.promoEndAt,
    this.promoNameAr,
    this.promoNameEn,
    this.offerRules = const [],
    this.carOffer,
  });

  /// The bank's base rate (API baseFinanceRate, else financeRate as sent).
  final double? baseFinanceRate;

  /// The bank runs an offer on selected cars: «عروض من [promoMinRate]% على
  /// سيارات مختارة حتى [promoEndAt]».
  final bool hasActiveOffer;
  final double? promoMinRate;
  final double? promoMaxRate;

  /// yyyy-MM-dd, the end of the offer behind [promoMinRate].
  final String? promoEndAt;
  final String? promoNameAr;
  final String? promoNameEn;

  /// This bank's running offer car rows (FinanceRepository.banks attaches
  /// them from /api/app/finance/offer-rates).
  final List<FinanceOfferRule> offerRules;

  /// Set on a bank priced for one car ([forCar]) when an offer covers it:
  /// [financeRate] is then the offer rate.
  final FinanceOfferRule? carOffer;

  /// This copy's rate comes from a bank offer for the car.
  bool get isCarOffer => carOffer != null;

  /// The base rate whatever this copy is priced for.
  double get baseRate => baseFinanceRate ?? financeRate;

  final String? guid;
  final int? offerId;
  final String? priceListTypeId;
  final String? bankId;
  final String? nameAr;
  final String? nameEn;
  final String? logo;
  final double advancedPaymentRate;
  final double managementFees;
  final double lastPaymentRate;
  final double financeRate;
  final int financePeriod;
  final int maxFinancePeriod;
  final int defaultFinancePeriod;
  final double minSalary;

  String name(String lang) =>
      (lang == 'ar' ? nameAr : nameEn) ?? nameEn ?? nameAr ?? '';

  factory FinanceBank.fromJson(Map<String, dynamic> j) => FinanceBank(
    guid: _s(j['guid']),
    offerId: _i(j['offerId']),
    priceListTypeId: _s(j['priceListTypeId']),
    bankId: _s(j['bankId']),
    nameAr: _s(j['nameAr']),
    nameEn: _s(j['nameEn']),
    logo: _s(j['logo']),
    advancedPaymentRate: _d(j['advancedPaymentRate']) ?? 0,
    managementFees: _d(j['managementFees']) ?? 0,
    lastPaymentRate: _d(j['lastPaymentRate']) ?? 0,
    financeRate: _d(j['financeRate']) ?? 0,
    financePeriod: _i(j['financePeriod']) ?? 60,
    maxFinancePeriod: _i(j['maxFinancePeriod']) ?? 60,
    defaultFinancePeriod: _i(j['defaultFinancePeriod']) ?? 60,
    minSalary: _d(j['minSalary']) ?? 0,
    baseFinanceRate: _d(j['baseFinanceRate']),
    hasActiveOffer: j['hasActiveOffer'] == true,
    promoMinRate: _d(j['promoMinRate']),
    promoMaxRate: _d(j['promoMaxRate']),
    promoEndAt: _s(j['promoEndAt']),
    promoNameAr: _s(j['promoNameAr']),
    promoNameEn: _s(j['promoNameEn']),
  );

  FinanceBank _copy({
    double? financeRate,
    List<FinanceOfferRule>? offerRules,
    FinanceOfferRule? carOffer,
    bool clearCarOffer = false,
  }) => FinanceBank(
    guid: guid,
    offerId: offerId,
    priceListTypeId: priceListTypeId,
    bankId: bankId,
    nameAr: nameAr,
    nameEn: nameEn,
    logo: logo,
    advancedPaymentRate: advancedPaymentRate,
    managementFees: managementFees,
    lastPaymentRate: lastPaymentRate,
    financeRate: financeRate ?? this.financeRate,
    financePeriod: financePeriod,
    maxFinancePeriod: maxFinancePeriod,
    defaultFinancePeriod: defaultFinancePeriod,
    minSalary: minSalary,
    baseFinanceRate: baseFinanceRate,
    hasActiveOffer: hasActiveOffer,
    promoMinRate: promoMinRate,
    promoMaxRate: promoMaxRate,
    promoEndAt: promoEndAt,
    promoNameAr: promoNameAr,
    promoNameEn: promoNameEn,
    offerRules: offerRules ?? this.offerRules,
    carOffer: clearCarOffer ? null : (carOffer ?? this.carOffer),
  );

  /// This bank with its running offer rows (keeps only rows of this bank).
  FinanceBank withOfferRules(List<FinanceOfferRule> all) {
    final g = (guid ?? '').trim().toLowerCase();
    return _copy(
      offerRules: g.isEmpty
          ? const []
          : [
              for (final r in all)
                if (r.bankGuid == g) r,
            ],
    );
  }

  /// This bank priced for one car (brand / group / model year / trim): the
  /// offer rate of the matching offer row, else the base rate.
  FinanceBank forCarIds({
    String? brandId,
    String? groupId,
    String? year,
    String? type,
  }) {
    final rule = bestOfferRule(
      offerRules,
      brandId: brandId,
      groupId: groupId,
      year: int.tryParse((year ?? '').trim()),
      type: type,
    );
    return rule == null
        ? (carOffer == null ? this : _copy(financeRate: baseRate, clearCarOffer: true))
        : _copy(financeRate: rule.rate, carOffer: rule);
  }

  /// This bank priced for [car] ([forCarIds] with the car's ids); a null
  /// car = the bank at its base rate.
  FinanceBank forCar(FinanceVehicle? car) => car == null
      ? forCarIds()
      : forCarIds(
          brandId: car.brandId,
          groupId: car.carGroupId,
          year: car.year,
          type: car.type,
        );

  @override
  List<Object?> get props => [guid, priceListTypeId, financeRate, carOffer];
}

/// One car in a bank's priced lineup (FinanceVehicleDto).
final class FinanceVehicle extends Equatable {
  const FinanceVehicle({
    this.slug,
    this.productId,
    this.year,
    this.brandAr,
    this.brandEn,
    this.brandId,
    this.groupAr,
    this.groupEn,
    this.carGroupId,
    this.descriptionAr,
    this.descriptionEn,
    this.type,
    this.colorId,
    this.colorGroupId,
    this.minPrice,
    this.image,
    this.category,
    this.hybird = false,
    this.colorNameAr,
    this.colorNameEn,
  });

  /// FinanceVehicleDto.colorNameAr/En — the priced car's colour («أبيض
  /// لؤلؤي»), shown on the lineup row; empty when the server sends none.
  final String? colorNameAr;
  final String? colorNameEn;

  String colorName(String lang) =>
      ((lang == 'ar' ? colorNameAr : colorNameEn) ??
              colorNameEn ??
              colorNameAr ??
              '')
          .trim();

  final String? slug;
  final String? productId;
  final String? year;
  final String? brandAr;
  final String? brandEn;
  final String? brandId;
  final String? groupAr;
  final String? groupEn;
  final String? carGroupId;
  final String? descriptionAr;
  final String? descriptionEn;
  final String? type; // productTypeID
  final String? colorId; // website payload colorID
  final String? colorGroupId; // website payload colorGroup
  final double? minPrice;
  final String? image;
  final String? category; // SEDAN / SUV / MVP / COUPES / COMMERCIAL
  final bool hybird;

  /// Arabic: the group name, else (Latin group names from the server —
  /// «Camry», «YARIS») the model name inside the Arabic product line, as
  /// the online store cards name the same car (arabicModelName).
  String group(String lang) {
    if (lang == 'ar') {
      final g = (groupAr ?? '').trim();
      if (RegExp(r'[\u0600-\u06FF]').hasMatch(g)) return g;
      final derived = arabicModelName(descriptionAr, brandAr, hybrid: hybird);
      if (derived.isNotEmpty) return derived;
    }
    return (lang == 'ar' ? groupAr : groupEn) ?? groupEn ?? groupAr ?? '';
  }

  String description(String lang) =>
      (lang == 'ar' ? descriptionAr : descriptionEn) ??
      descriptionEn ??
      descriptionAr ??
      '';

  factory FinanceVehicle.fromJson(Map<String, dynamic> j) => FinanceVehicle(
    slug: _s(j['slug']),
    productId: _s(j['productId']),
    year: _s(j['year']),
    brandAr: _s(j['brandAr']),
    brandEn: _s(j['brandEn']),
    brandId: _s(j['brandId']),
    groupAr: _s(j['groupAr']),
    groupEn: _s(j['groupEn']),
    carGroupId: _s(j['carGroupId']),
    descriptionAr: _s(j['descriptionAr']),
    descriptionEn: _s(j['descriptionEn']),
    type: _s(j['type']),
    colorId: _s(j['colorId']),
    colorGroupId: _s(j['colorGroupId']),
    minPrice: _d(j['minPrice']),
    image: _s(j['image']),
    category: _s(j['category']),
    hybird: j['hybird'] == true,
    colorNameAr: _s(j['colorNameAr']),
    colorNameEn: _s(j['colorNameEn']),
  );

  @override
  List<Object?> get props => [slug, productId];
}

/// Customer account type (custGroups result set) — G4 individuals need an
/// identity number, G3 companies a commercial register.
final class FinanceCustGroup extends Equatable {
  const FinanceCustGroup({
    this.id,
    this.needIdentity = true,
    this.nameAr,
    this.nameEn,
  });

  final String? id;
  final bool needIdentity;
  final String? nameAr;
  final String? nameEn;

  String name(String lang) =>
      (lang == 'ar' ? nameAr : nameEn) ?? nameEn ?? nameAr ?? '';

  factory FinanceCustGroup.fromJson(Map<String, dynamic> j) => FinanceCustGroup(
    id: _s(j['id']),
    needIdentity: j['needIdentity'] == true,
    nameAr: _s(j['nameAr']),
    nameEn: _s(j['nameEn']),
  );

  @override
  List<Object?> get props => [id];
}

/// GET /api/app/finance/filters — only the sets the mobile page uses.
final class FinanceFilters extends Equatable {
  const FinanceFilters({this.groups = const [], this.custGroups = const []});

  final List<FinanceFilterGroup> groups;
  final List<FinanceCustGroup> custGroups;

  factory FinanceFilters.fromJson(Map<String, dynamic> j) {
    List<T> parse<T>(dynamic node, T Function(Map<String, dynamic>) f) =>
        (node as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(f)
            .toList();
    return FinanceFilters(
      groups: parse(j['groups'], FinanceFilterGroup.fromJson),
      custGroups: parse(j['custGroups'], FinanceCustGroup.fromJson),
    );
  }

  @override
  List<Object?> get props => [groups, custGroups];
}

final class FinanceFilterGroup extends Equatable {
  const FinanceFilterGroup({
    this.id,
    this.year,
    this.nameAr,
    this.nameEn,
    this.brandId,
  });

  final String? id;
  final String? year;
  final String? nameAr;
  final String? nameEn;
  final String? brandId;

  String name(String lang) =>
      (lang == 'ar' ? nameAr : nameEn) ?? nameEn ?? nameAr ?? '';

  factory FinanceFilterGroup.fromJson(Map<String, dynamic> j) =>
      FinanceFilterGroup(
        id: _s(j['id']),
        year: _s(j['year']),
        nameAr: _s(j['nameAr']),
        nameEn: _s(j['nameEn']),
        brandId: _s(j['brandId']),
      );

  @override
  List<Object?> get props => [id, year];
}

/// Preferred call-back window on the advisor callback form.
enum CallbackTime { morning, evening }

/// Body of the PLANNED `POST /api/app/finance/callback` (FinanceLead board).
final class FinanceCallbackRequest extends Equatable {
  const FinanceCallbackRequest({
    required this.name,
    required this.phone,
    required this.time,
    this.carSlug,
    this.productId,
    this.bankPriceListTypeId,
    this.period,
    this.monthlyEstimate,
  });

  final String name;

  /// Local Saudi mobile, 9 digits starting with 5 (sent as +9665…).
  final String phone;
  final CallbackTime time;
  final String? carSlug;
  final String? productId;
  final String? bankPriceListTypeId;
  final int? period;
  final double? monthlyEstimate;

  Map<String, dynamic> toJson() => {
    'name': name,
    'phone': '+966$phone',
    'preferredTime': time.name,
    if (carSlug != null) 'carSlug': carSlug,
    if (productId != null) 'productId': productId,
    if (bankPriceListTypeId != null) 'bank': bankPriceListTypeId,
    if (period != null) 'period': period,
    if (monthlyEstimate != null)
      'monthlyEstimate': monthlyEstimate!.roundToDouble(),
  };

  @override
  List<Object?> get props => [
    name,
    phone,
    time,
    carSlug,
    productId,
    bankPriceListTypeId,
    period,
  ];
}
