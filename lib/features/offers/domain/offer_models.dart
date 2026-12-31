import '../../../core/utils/bidi.dart' show ltrIsolate;
import '../../../core/utils/localized_media.dart';
import '../../../core/utils/media_url.dart' show distinctMediaUrls;
import 'package:equatable/equatable.dart';

import '../../../core/brand/brand_scope.dart' show brandOfText, fitsBrand;
import '../../parts/domain/parts_kit.dart' show PartsKitItem;
import 'offer_time.dart';

String? _s(dynamic v) => v?.toString();
int? _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v');
double? _d(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v');
/// Offer dates are Saudi wall-clock times (see [parseRiyadhDate]).
DateTime? _dt(dynamic v) => parseRiyadhDate(v);

/// One offer row — wire-identical to the website's OfferDto
/// (GET /api/offers/all → offers[]). Bilingual in one row.
final class SiteOffer extends Equatable {
  const SiteOffer({
    required this.id,
    this.guid,
    this.titleAr,
    this.titleEn,
    this.excerptAr,
    this.excerptEn,
    this.slugAr,
    this.slugEn,
    this.typeId,
    this.typeNameAr,
    this.typeNameEn,
    this.startDate,
    this.endDate,
    this.totalDays,
    this.imageAr,
    this.imageEn,
    this.allowInstallments = false,
    this.brandList,
    this.priceFrom,
    this.priceBefore,
    this.priceAfter,
    this.discountPercent,
    this.bankNameAr,
    this.bankNameEn,
    this.bankLogo,
    this.financeRate,
    this.maxFinancePeriod,
    this.minDownPaymentPct,
    this.monthlyFrom,
    this.monthlyCarAr,
    this.monthlyCarEn,
  });

  /// Planned finance-offer list fields (FeatureFlags.offerExtraCategories;
  /// board Offers «عروض التمويل»): bank, annual rate, max term, minimum
  /// down payment and the monthly instalment «قسط كامري من ⃀ 1,890».
  final String? bankNameAr;
  final String? bankNameEn;
  final String? bankLogo;
  final double? financeRate;
  final int? maxFinancePeriod;
  final double? minDownPaymentPct;
  final double? monthlyFrom;
  final String? monthlyCarAr;
  final String? monthlyCarEn;

  String bankName(String lang) =>
      ((lang == 'ar' ? bankNameAr : bankNameEn) ?? bankNameEn ?? bankNameAr ?? '')
          .trim();
  String monthlyCar(String lang) =>
      ((lang == 'ar' ? monthlyCarAr : monthlyCarEn) ??
              monthlyCarEn ??
              monthlyCarAr ??
              '')
          .trim();

  /// Planned (FeatureFlags.offerPrices): «25% خصم» on protection / parts
  /// offer rows that carry no price.
  final double? discountPercent;

  /// Planned list prices (FeatureFlags.offerPrices; SAR incl. VAT): car
  /// offers «يبدأ من ⃀ 129,900», service offers the struck old price and
  /// the offer price («700 → 560»). Null until the offers API sends them.
  final double? priceFrom;
  final double? priceBefore;
  final double? priceAfter;

  final int id;
  final String? guid;
  final String? titleAr;
  final String? titleEn;
  final String? excerptAr;
  final String? excerptEn;
  final String? slugAr;
  final String? slugEn;
  final int? typeId;
  final String? typeNameAr;
  final String? typeNameEn;
  final DateTime? startDate;
  final DateTime? endDate;
  final int? totalDays;
  final String? imageAr;
  final String? imageEn;
  final bool allowInstallments;

  /// Comma-joined brand ids from siteOfferSupportedCars — empty = all brands.
  final String? brandList;

  /// Runs of spaces in the data («عرض  (تبديل زيت الجير)») collapse.
  String title(String lang) =>
      ((lang == 'ar' ? titleAr : titleEn) ?? titleEn ?? titleAr ?? '')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
  String excerpt(String lang) =>
      (lang == 'ar' ? excerptAr : excerptEn) ?? excerptEn ?? excerptAr ?? '';
  String typeName(String lang) =>
      (lang == 'ar' ? typeNameAr : typeNameEn) ?? typeNameEn ?? typeNameAr ?? '';
  String? image(String lang) =>
      pickLocalizedMedia(imageAr, imageEn, lang);

  /// The other language's artwork (load-error fallback), or null.
  String? imageAlt(String lang) =>
      otherLocalizedMedia(imageAr, imageEn, lang);
  String? get slug => slugEn ?? slugAr;

  /// Started and not ended at [now] (Riyadh dates). Lists and the detail
  /// sheet never show — or let the user request — an offer outside it.
  bool isLiveAt(DateTime now) => isOfferLive(startDate, endDate, now);

  /// The website's client-side visibility rule: an offer with no supported-car
  /// rows is cross-brand; otherwise its brandList must contain the wanted id.
  bool visibleForBrand(String? wantedDbId) {
    if (wantedDbId == null) return true;
    final ids = (brandList ?? '')
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (ids.isNotEmpty) return ids.contains(wantedDbId);
    // No supported-car rows: cross-brand unless the title names the other
    // brand (owner R9: no Toyota offer in the Lexus app and vice versa).
    final named = brandOfText('${titleEn ?? ''} ${titleAr ?? ''}');
    return named == null || named == (wantedDbId == '2' ? 'lexus' : 'toyota');
  }

  factory SiteOffer.fromJson(Map<String, dynamic> j) => SiteOffer(
        id: _i(j['id']) ?? 0,
        guid: _s(j['guid']),
        titleAr: _s(j['titleAr']),
        titleEn: _s(j['titleEn']),
        excerptAr: _s(j['excerptAr']),
        excerptEn: _s(j['excerptEn']),
        slugAr: _s(j['slugAr']),
        slugEn: _s(j['slugEn']),
        typeId: _i(j['typeId']),
        typeNameAr: _s(j['typeNameAr']),
        typeNameEn: _s(j['typeNameEn']),
        startDate: _dt(j['startDate']),
        endDate: _dt(j['endDate']),
        totalDays: _i(j['totalDays']),
        imageAr: _s(j['imageAr']),
        imageEn: _s(j['imageEn']),
        allowInstallments: j['allowInstallments'] == true,
        brandList: _s(j['brandList']),
        priceFrom: _d(j['priceFrom']),
        priceBefore: _d(j['priceBefore']),
        priceAfter: _d(j['priceAfter']),
        discountPercent: _d(j['discountPercent']),
        bankNameAr: _s(j['bankNameAr']),
        bankNameEn: _s(j['bankNameEn']),
        bankLogo: _s(j['bankLogo']),
        financeRate: _d(j['financeRate']),
        maxFinancePeriod: _i(j['maxFinancePeriod']),
        minDownPaymentPct: _d(j['minDownPaymentPct']),
        monthlyFrom: _d(j['monthlyFrom']),
        monthlyCarAr: _s(j['monthlyCarAr']),
        monthlyCarEn: _s(j['monthlyCarEn']),
      );

  @override
  List<Object?> get props => [id];
}

/// What an offer type is for — the board's chip set (Offers: الكل ·
/// السيارات · الصيانة · التمويل · الحماية · قطع الغيار).
enum OfferKind { cars, maintenance, finance, protection, parts, other }

/// `code` wins (planned, FeatureFlags.offerExtraCategories); else the known
/// website type ids 2 / 3 / 4.
OfferKind offerKindOf(int? typeId, String? code) {
  switch ((code ?? '').trim().toLowerCase()) {
    case 'cars' || 'car' || 'vehicles' || 'vehicle':
      return OfferKind.cars;
    case 'maintenance' || 'service':
      return OfferKind.maintenance;
    case 'finance' || 'financing':
      return OfferKind.finance;
    case 'protection':
      return OfferKind.protection;
    case 'parts' || 'spareparts':
      return OfferKind.parts;
  }
  return switch (typeId) {
    2 => OfferKind.cars,
    3 => OfferKind.maintenance,
    4 => OfferKind.parts,
    _ => OfferKind.other,
  };
}

/// Offer type catalog row (drives section order, like the website).
final class OfferType extends Equatable {
  const OfferType({required this.id, this.nameAr, this.nameEn, this.code});

  final int id;
  final String? nameAr;
  final String? nameEn;

  /// Planned (FeatureFlags.offerExtraCategories): the type's kind —
  /// `cars` | `maintenance` | `finance` | `protection` | `parts`.
  final String? code;

  OfferKind get kind => offerKindOf(id, code);

  String name(String lang) =>
      (lang == 'ar' ? nameAr : nameEn) ?? nameEn ?? nameAr ?? '';

  factory OfferType.fromJson(Map<String, dynamic> j) =>
      OfferType(
        id: _i(j['id']) ?? 0,
        nameAr: _s(j['nameAr']),
        nameEn: _s(j['nameEn']),
        code: _s(j['code']),
      );

  @override
  List<Object?> get props => [id];
}

final class OfferPackage extends Equatable {
  const OfferPackage({
    required this.id,
    this.titleAr,
    this.titleEn,
    this.descriptionAr,
    this.descriptionEn,
    this.price,
    this.priceBefore,
  });

  final int id;
  final String? titleAr;
  final String? titleEn;
  final String? descriptionAr;
  final String? descriptionEn;
  final double? price;

  /// This package's own list price before the offer, read only when the
  /// API sends it (never the offer-level priceBefore: comparing that to a
  /// package price is not a truthful saving). Kept only when > [price].
  final double? priceBefore;

  /// Whether the struck price + «وفّر» saving are truthful for this package.
  bool get hasSaving =>
      (price ?? 0) > 0 && priceBefore != null && priceBefore! > price!;

  String title(String lang) =>
      (lang == 'ar' ? titleAr : titleEn) ?? titleEn ?? titleAr ?? '';
  String description(String lang) =>
      (lang == 'ar' ? descriptionAr : descriptionEn) ?? descriptionEn ?? descriptionAr ?? '';

  factory OfferPackage.fromJson(Map<String, dynamic> j) => OfferPackage(
        id: _i(j['id']) ?? 0,
        titleAr: _s(j['titleAr']),
        titleEn: _s(j['titleEn']),
        descriptionAr: _s(j['descriptionAr']),
        descriptionEn: _s(j['descriptionEn']),
        price: _d(j['price']),
        priceBefore: _d(j['priceBefore']),
      );

  @override
  List<Object?> get props => [id];
}

final class OfferVehicle extends Equatable {
  const OfferVehicle({
    this.nameAr,
    this.nameEn,
    this.brandId,
    this.groupEn,
    this.groupId,
    this.year,
    this.slug,
    this.fromYear,
    this.toYear,
    this.packageId,
    this.productTypeId,
    this.image,
    this.petrol,
    this.hp,
    this.cylinders,
    this.seatsNumber,
    this.groupAr,
    this.catalogModelAr,
  });

  final String? nameAr;
  final String? nameEn;
  final String? brandId;
  final String? groupEn;

  /// Planned (FeatureFlags.offerRequestBranch): the Arabic model name
  /// («كامري هايبرد») for the OfferReserve «السيارة» row.
  final String? groupAr;

  /// The model's Arabic name from the site's model catalogue («إي إس»),
  /// set by [withCatalogArabicNames] (Lexus sends a Latin `groupAr`): one
  /// more name the row's own name may merely repeat ([offerVehicleTrim]).
  /// Client-side only; never sent.
  final String? catalogModelAr;

  /// «السيارة» row value: «كامري هايبرد 2025» with [groupAr] (when [arabic]),
  /// else the Latin group as before.
  String carLabel({bool arabic = false}) {
    final ar = (groupAr ?? '').trim();
    final g = arabic && ar.isNotEmpty ? ar : (groupEn ?? '');
    return '$g ${year ?? ''}'.trim();
  }
  final String? groupId;
  final String? year;
  final String? slug;
  final int? fromYear;
  final int? toYear;
  final int? packageId;
  final String? productTypeId;
  final String? image;
  // Spec chips on the dialogs' car card (website VehicleSummary).
  final String? petrol;
  final String? hp;
  final String? cylinders;
  final String? seatsNumber;

  String name(String lang) =>
      (lang == 'ar' ? nameAr : nameEn) ?? nameEn ?? nameAr ?? '';

  /// True when there is no Arabic model name (missing or Latin «Aurion»).
  bool get lacksArabicName => !_arabicLetters.hasMatch(nameAr ?? '');

  /// This row with the catalogue's Arabic model name [value] — as its
  /// Arabic name (it had only a Latin one) and as [catalogModelAr].
  OfferVehicle withNameAr(String value) => OfferVehicle(
        catalogModelAr: value,
        nameAr: value,
        nameEn: nameEn,
        brandId: brandId,
        groupEn: groupEn,
        groupId: groupId,
        year: year,
        slug: slug,
        fromYear: fromYear,
        toYear: toYear,
        packageId: packageId,
        productTypeId: productTypeId,
        image: image,
        petrol: petrol,
        hp: hp,
        cylinders: cylinders,
        seatsNumber: seatsNumber,
        groupAr: groupAr,
      );

  factory OfferVehicle.fromJson(Map<String, dynamic> j) => OfferVehicle(
        groupAr: _s(j['groupAr']),
        nameAr: _s(j['nameAr']),
        nameEn: _s(j['nameEn']),
        brandId: _s(j['brandId']),
        groupEn: _s(j['groupEn']),
        groupId: _s(j['groupId']),
        year: _s(j['year']),
        slug: _s(j['slug']),
        fromYear: _i(j['fromYear']),
        toYear: _i(j['toYear']),
        packageId: _i(j['packageId']),
        productTypeId: _s(j['productTypeId']),
        image: _s(j['image']),
        petrol: _s(j['petrol']),
        hp: _s(j['hp']),
        cylinders: _s(j['cylinders']),
        seatsNumber: _s(j['seatsNumber']),
      );

  /// Two rows are the same eligible car only when model, type / trim,
  /// years and package all match: distinct trims of one model and year
  /// (owner: «سيارة أخرى» listed one of them) are never equal.
  @override
  List<Object?> get props => [
    slug,
    packageId,
    year,
    fromYear,
    toYear,
    productTypeId,
    groupId,
    brandId,
    nameEn,
    nameAr,
  ];
}

final RegExp _arabicLetters = RegExp(r'[\u0600-\u06FF]');

/// Arabic model names for offer vehicles that only carry a Latin one
/// («Aurion 2017» in the Arabic UI): the site's model catalogue
/// (/maintenance/settings groups) has the Arabic name («اوريون») — matched
/// by group id, else by the English model name within the same brand.
/// Vehicles that already have an Arabic name, or no catalogue match, are
/// returned unchanged.
List<OfferVehicle> withCatalogArabicNames(
  List<OfferVehicle> vehicles,
  List<({String? id, String? brandId, String? nameAr, String? nameEn})> groups,
) {
  String key(String? s) => (s ?? '').trim().toLowerCase();
  String? arabicFor(OfferVehicle v) {
    bool usable(String? n) => _arabicLetters.hasMatch(n ?? '');
    final gid = key(v.groupId);
    if (gid.isNotEmpty) {
      for (final g in groups) {
        if (key(g.id) == gid && usable(g.nameAr)) return g.nameAr!.trim();
      }
    }
    final names = {key(v.groupEn), key(v.nameEn)}..remove('');
    for (final g in groups) {
      final sameBrand = (v.brandId ?? '').isEmpty ||
          (g.brandId ?? '').isEmpty ||
          v.brandId == g.brandId;
      if (sameBrand && names.contains(key(g.nameEn)) && usable(g.nameAr)) {
        return g.nameAr!.trim();
      }
    }
    return null;
  }

  return [
    for (final v in vehicles)
      if (v.lacksArabicName)
        switch (arabicFor(v)) {
          final String ar => v.withNameAr(ar),
          null => v,
        }
      else
        v,
  ];
}

/// Planned (FeatureFlags.offerPartsKit): a parts-kit offer's kit on
/// `GET /api/app/offers/{slug}` (board OfferDetail) — the kit lines at
/// their list prices, the kit price after the offer, the code the cart
/// applies, pickup time and the branches it covers. Contract:
/// docs/integration/offer_prices_and_kit.md.
final class OfferPartsKit extends Equatable {
  const OfferPartsKit({
    required this.items,
    required this.price,
    this.priceBefore,
    this.couponCode,
    this.pickupHours,
    this.branchesAr = const [],
    this.branchesEn = const [],
  });

  static OfferPartsKit? fromJson(Object? j) {
    if (j is! Map<String, dynamic>) return null;
    final items = [
      for (final r in (j['items'] as List<dynamic>? ?? const []))
        if (r is Map<String, dynamic>) PartsKitItem.fromJson(r),
    ].whereType<PartsKitItem>().toList();
    final price = _d(j['price']);
    if (items.isEmpty || price == null || price <= 0) return null;
    final before = _d(j['priceBefore']);
    List<String> names(Object? v) => [
      for (final x in (v as List<dynamic>? ?? const []))
        if ('$x'.trim().isNotEmpty && x != null) '$x'.trim(),
    ];
    final code = _s(j['couponCode'])?.trim();
    return OfferPartsKit(
      items: items,
      price: price,
      priceBefore: before != null && before > price ? before : null,
      couponCode: code == null || code.isEmpty ? null : code,
      pickupHours: _i(j['pickupHours']),
      branchesAr: names(j['branchesAr']),
      branchesEn: names(j['branchesEn']),
    );
  }

  final List<PartsKitItem> items;

  /// Kit price after the offer, and the list total before it (SAR, VAT).
  final double price;
  final double? priceBefore;

  /// Applied automatically in the parts cart («يُطبَّق تلقائيًا في السلة»).
  final String? couponCode;

  /// Ready for pickup after this many hours («ساعتان للاستلام»).
  final int? pickupHours;
  final List<String> branchesAr;
  final List<String> branchesEn;

  /// Parts in the kit, counting quantities («4 قطع»).
  int get pieceCount => items.fold(0, (n, i) => n + i.qty);

  List<String> branches(String lang) =>
      lang == 'ar' && branchesAr.isNotEmpty
          ? branchesAr
          : (branchesEn.isNotEmpty ? branchesEn : branchesAr);

  @override
  List<Object?> get props => [items, price, priceBefore, couponCode];
}

/// Full offer detail (GET /api/app/offers/{slug}) — description, terms,
/// packages, supported vehicles and the bank finance block for finance offers.
final class OfferDetail extends Equatable {
  const OfferDetail({
    required this.offer,
    this.descriptionAr,
    this.descriptionEn,
    this.termsAr,
    this.termsEn,
    this.bannerAr,
    this.bannerEn,
    this.reservationOnly = false,
    this.bankGuid,
    this.bankNameAr,
    this.bankNameEn,
    this.bankLogo,
    this.financeRate,
    this.defaultFinancePeriod,
    this.maxFinancePeriod,
    this.advancedPaymentRate,
    this.lastPaymentRate,
    this.managementFees,
    this.packages = const [],
    this.supportedVehicles = const [],
    this.partsKit,
  });

  /// Planned (FeatureFlags.offerPartsKit); null until the API sends it.
  final OfferPartsKit? partsKit;

  final SiteOffer offer;
  final String? descriptionAr;
  final String? descriptionEn;
  final String? termsAr;
  final String? termsEn;
  final String? bannerAr;
  final String? bannerEn;
  final bool reservationOnly;
  final String? bankGuid;
  final String? bankNameAr;
  final String? bankNameEn;
  final String? bankLogo;
  final double? financeRate;
  final int? defaultFinancePeriod;
  final int? maxFinancePeriod;

  /// The bank's website calculator inputs (percentages, as FinanceBankDto)
  /// when the offer detail sends them; null otherwise (read-only, optional).
  final double? advancedPaymentRate;
  final double? lastPaymentRate;
  final double? managementFees;
  final List<OfferPackage> packages;
  final List<OfferVehicle> supportedVehicles;

  String description(String lang) =>
      (lang == 'ar' ? descriptionAr : descriptionEn) ?? descriptionEn ?? descriptionAr ?? '';
  String terms(String lang) =>
      (lang == 'ar' ? termsAr : termsEn) ?? termsEn ?? termsAr ?? '';
  String bankName(String lang) =>
      (lang == 'ar' ? bankNameAr : bankNameEn) ?? bankNameEn ?? bankNameAr ?? '';

  /// Hero candidates in the website's order: banner first, then card image.
  /// Blank values («» from the ERP) are skipped, not returned.
  String? banner(String lang) =>
      pickLocalizedMedia(
        pickLocalizedMedia(bannerAr, offer.imageAr, 'ar'),
        pickLocalizedMedia(bannerEn, offer.imageEn, 'ar'),
        lang,
      );

  /// Owner W11: every distinct offer image for the detail gallery — the
  /// banner then the card image in the UI language; the other language's
  /// artwork only when this language has none (no duplicate campaigns).
  List<String> gallery(String lang) {
    // The same picture under another spelling (host case, query string,
    // %-escapes, the optimizer form) counts once ([mediaIdentity]); the
    // gallery also drops the same artwork uploaded twice by content.
    List<String> pick(List<String?> c) => distinctMediaUrls(c);

    final ar = pick([bannerAr, offer.imageAr]);
    final en = pick([bannerEn, offer.imageEn]);
    final mine = lang == 'ar' ? ar : en;
    return mine.isNotEmpty ? mine : (lang == 'ar' ? en : ar);
  }

  /// Packages for display: API order, priced ones first and those without
  /// a price (shown as «تواصل لمعرفة السعر») last — stable otherwise.
  List<OfferPackage> get orderedPackages => [
        ...packages.where((p) => (p.price ?? 0) > 0),
        ...packages.where((p) => (p.price ?? 0) <= 0),
      ];

  /// Lowest package price when packages are priced differently (the
  /// price depends on the package / model): «يبدأ من ⃀ X». Null when one
  /// price (or none) applies.
  double? get packagesFromPrice {
    final prices = {
      for (final p in packages)
        if ((p.price ?? 0) > 0) p.price!,
    };
    if (prices.length < 2) return null;
    return prices.reduce((a, b) => a < b ? a : b);
  }

  bool get isVehicleOffer => offer.typeId == 2;
  bool get isMaintenanceOffer => offer.typeId == 3;
  bool get isFinanceOffer => isVehicleOffer && (bankGuid ?? '').isNotEmpty;

  factory OfferDetail.fromJson(Map<String, dynamic> j) => OfferDetail(
        offer: SiteOffer.fromJson(j),
        descriptionAr: _s(j['descriptionAr']),
        descriptionEn: _s(j['descriptionEn']),
        termsAr: _s(j['termsAr']),
        termsEn: _s(j['termsEn']),
        bannerAr: _s(j['bannerAr']),
        bannerEn: _s(j['bannerEn']),
        reservationOnly: j['reservationOnly'] == true,
        bankGuid: _s(j['bankGuid']),
        bankNameAr: _s(j['bankNameAr']),
        bankNameEn: _s(j['bankNameEn']),
        bankLogo: _s(j['bankLogo']),
        financeRate: _d(j['financeRate']),
        defaultFinancePeriod: _i(j['defaultFinancePeriod']),
        maxFinancePeriod: _i(j['maxFinancePeriod']),
        advancedPaymentRate: _d(j['advancedPaymentRate']),
        lastPaymentRate: _d(j['lastPaymentRate']),
        managementFees: _d(j['managementFees']),
        packages: (j['packages'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(OfferPackage.fromJson)
            .toList(),
        supportedVehicles: (j['supportedVehicles'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(OfferVehicle.fromJson)
            .toList(),
        partsKit: OfferPartsKit.fromJson(j['partsKit']),
      );

  OfferDetail withVehicles(List<OfferVehicle> vehicles) => OfferDetail(
        offer: offer,
        descriptionAr: descriptionAr,
        descriptionEn: descriptionEn,
        termsAr: termsAr,
        termsEn: termsEn,
        bannerAr: bannerAr,
        bannerEn: bannerEn,
        reservationOnly: reservationOnly,
        bankGuid: bankGuid,
        bankNameAr: bankNameAr,
        bankNameEn: bankNameEn,
        bankLogo: bankLogo,
        financeRate: financeRate,
        defaultFinancePeriod: defaultFinancePeriod,
        maxFinancePeriod: maxFinancePeriod,
        advancedPaymentRate: advancedPaymentRate,
        lastPaymentRate: lastPaymentRate,
        managementFees: managementFees,
        packages: packages,
        supportedVehicles: vehicles,
        partsKit: partsKit,
      );

  @override
  List<Object?> get props => [offer, supportedVehicles];
}


/// Owner W11: the offer's eligible cars as the user should see them —
/// brand-scoped (a row naming the other brand is dropped; unknown rows
/// stay, see brand_scope.dart), deduped only when truly identical
/// ([offerVehicleIdentity]: same model · type / trim · years · package),
/// grouped by model with the user's garage models first, then models with
/// the newest year first; inside a model, newest year first.
List<OfferVehicle> arrangeOfferVehicles(
  List<OfferVehicle> vehicles, {
  required String brandKey,
  Iterable<String> garageGroupIds = const [],
}) {
  final garage = {
    for (final g in garageGroupIds)
      if (g.trim().isNotEmpty) g.trim(),
  };
  final index = <String, (String, int)>{}; // identity → (model, position)
  final groups = <String, List<OfferVehicle>>{};
  for (final v in vehicles) {
    if (!fitsBrand(offerVehicleBrand(v), brandKey)) continue;
    final model = offerVehicleModelKey(v);
    final key = offerVehicleIdentity(v);
    final at = index[key];
    if (at != null) {
      // The same car listed twice: keep the copy that has a photo.
      final list = groups[at.$1]!;
      if ((list[at.$2].image ?? '').isEmpty && (v.image ?? '').isNotEmpty) {
        list[at.$2] = v;
      }
      continue;
    }
    final list = groups[model] ??= [];
    index[key] = (model, list.length);
    list.add(v);
  }
  for (final list in groups.values) {
    // Stable: trims of one year keep the payload's order.
    _stableSort(
        list, (a, b) => offerVehicleYear(b).compareTo(offerVehicleYear(a)));
  }
  bool inGarage(List<OfferVehicle> l) =>
      l.any((v) => garage.contains((v.groupId ?? '').trim()));
  final keys = groups.keys.toList();
  _stableSort(keys, (a, b) {
    final ga = inGarage(groups[a]!), gb = inGarage(groups[b]!);
    if (ga != gb) return ga ? -1 : 1;
    final ya = offerVehicleYear(groups[a]!.first);
    final yb = offerVehicleYear(groups[b]!.first);
    if (ya != yb) return yb.compareTo(ya);
    return 0; // stable: the payload's model order
  });
  return [for (final k in keys) ...groups[k]!];
}

/// Sorts [list] in place by [compare], ties keeping their order.
void _stableSort<T>(List<T> list, int Function(T a, T b) compare) {
  final indexed = [for (final (i, e) in list.indexed) (i, e)];
  indexed.sort((a, b) {
    final c = compare(a.$2, b.$2);
    return c != 0 ? c : a.$1.compareTo(b.$1);
  });
  for (final (i, (_, e)) in indexed.indexed) {
    list[i] = e;
  }
}

/// The brand an offer vehicle row belongs to: brandId 1 / 2, else the
/// brand its names spell («Lexus ES»); null when it can't be told.
String? offerVehicleBrand(OfferVehicle v) {
  final id = (v.brandId ?? '').trim();
  if (id == '1') return 'toyota';
  if (id == '2') return 'lexus';
  for (final t in [v.groupEn, v.nameEn, v.groupAr, v.nameAr, v.slug]) {
    final b = brandOfText(t);
    if (b != null) return b;
  }
  return null;
}

/// What makes two eligible-car rows the same car: model, type / trim
/// (productTypeId, else slug, else the trim name), model year or year
/// range, and package. Anything that differs keeps both rows selectable.
String offerVehicleIdentity(OfferVehicle v) {
  String n(String? s) => (s ?? '').trim().toLowerCase();
  final type = n(v.productTypeId).isNotEmpty
      ? 't:${n(v.productTypeId)}'
      : n(v.slug).isNotEmpty
      ? 's:${n(v.slug)}'
      : 'n:${n(v.nameEn)}|${n(v.nameAr)}';
  final years = n(v.year).isNotEmpty
      ? n(v.year)
      : '${v.fromYear ?? ''}-${v.toYear ?? ''}';
  return '${offerVehicleModelKey(v)}|$type|$years|${v.packageId ?? ''}';
}

/// The model years a row covers for display: its year, else the range
/// («2018–2026», LTR-isolated), else ''.
String offerVehicleYears(OfferVehicle v) {
  final y = (v.year ?? '').trim();
  if (y.isNotEmpty) return y;
  final from = v.fromYear ?? 0, to = v.toYear ?? 0;
  // An LTR isolate: «2018–2026» never flips to «2026–2018» in Arabic
  // (when a narrow card must wrap it, it breaks after the dash only).
  if (from > 1990 && to > from) return ltrIsolate('$from–$to');
  if (from > 1990) return '$from';
  if (to > 1990) return '$to';
  return '';
}

/// The trim / type name of a row when it says more than its model name
/// («كامري GLE 2.5» under «كامري»); '' when it only repeats the model in
/// any script — the Arabic or the Latin model name, the catalogue's Arabic
/// one («إي إس» under «ES»), with or without the year. A name in the
/// reader's language that only repeats the model gives way to the other
/// language's name when that one names the trim.
String offerVehicleTrim(OfferVehicle v, String lang) {
  String clean(String? s) => (s ?? '')
      .replaceAll(RegExp('[\u2066-\u2069\u200E\u200F]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  String key(String s) => clean(s).toLowerCase();
  final models = {
    key(v.groupAr ?? ''),
    key(v.groupEn ?? ''),
    key(v.catalogModelAr ?? ''),
  }..remove('');
  // The name without its model years («ES 2025» → «es»).
  String bare(String s) => key(
    s.replaceAll(RegExp(r'(19|20)\d{2}(\s*[–-]\s*(19|20)\d{2})?'), ''),
  ).replaceAll(RegExp(r'^[\s·–-]+|[\s·–-]+$'), '');
  bool repeats(String name) {
    if (name.isEmpty) return true;
    final b = bare(name);
    return b.isEmpty || models.contains(key(name)) || models.contains(b);
  }

  // «كامري GLE 2.5» under the card title «كامري 2025» reads «GLE 2.5»:
  // a leading model name is dropped when a trim name (a letter) follows —
  // «ES 250 …» keeps its model, the number is the trim's own name.
  String dropModel(String name) {
    final lower = name.toLowerCase();
    for (final m in models) {
      if (m.isEmpty || !lower.startsWith('$m ')) continue;
      final rest = name.substring(m.length).trim();
      if (rest.isNotEmpty && !RegExp(r'^\d').hasMatch(rest)) return rest;
    }
    return name;
  }

  final ar = lang == 'ar';
  final own = clean(ar ? v.nameAr : v.nameEn);
  final other = clean(ar ? v.nameEn : v.nameAr);
  if (own.isNotEmpty && !repeats(own)) {
    // The other language's name is the bare model: this one is that
    // model in the other script («إي إس» beside nameEn «ES»).
    if (other.isNotEmpty && repeats(other)) return '';
    return dropModel(own);
  }
  // This language's name is missing, or only the model: the other
  // language's name, when it names the trim — it mentions the model and
  // says more («ES 250 Premium» under a catalogue «إي إس»). A bare model
  // in the other script («إي إس» beside «ES») is not a trim.
  if (other.isNotEmpty &&
      !repeats(other) &&
      (own.isEmpty || models.any((m) => key(other).contains(m)))) {
    return dropModel(other);
  }
  return '';
}

/// One line naming an eligible car apart from its siblings — model, trim
/// when it adds something, years: «كامري · GLE 2.5 · 2025».
String offerVehicleTitle(OfferVehicle v, String lang) {
  final ar = (v.groupAr ?? '').trim();
  final en = (v.groupEn ?? '').trim();
  final model = lang == 'ar' && ar.isNotEmpty
      ? ar
      : en.isNotEmpty
      ? en
      : (ar.isNotEmpty ? ar : v.name(lang).trim());
  final trim = offerVehicleTrim(v, lang);
  final years = offerVehicleYears(v);
  return [
    model,
    if (trim.isNotEmpty && trim != model) trim,
    if (years.isNotEmpty && !trim.contains(years)) years,
  ].join(' · ');
}

/// Model identity of an offer vehicle (group id, else the model name).
String offerVehicleModelKey(OfferVehicle v) {
  final g = (v.groupId ?? '').trim();
  if (g.isNotEmpty) return 'g:$g';
  return 'n:${(v.groupEn ?? v.nameEn ?? v.groupAr ?? v.nameAr ?? '').trim().toLowerCase()}';
}

/// The vehicle's model year for ordering (year, else the range end).
int offerVehicleYear(OfferVehicle v) =>
    int.tryParse((v.year ?? '').trim()) ?? v.toYear ?? v.fromYear ?? 0;

/// One garage car as the offer page matches it: its model group, model
/// year and product type (trim) id.
typedef OfferGarageCar = ({String groupId, String? year, String? typeId});

/// Whether eligible row [v] is the user's own [car] — the «سياراتي» tag:
/// the same model group, the car's year equal to the row's year or inside
/// its range, and the same trim when both name one. A sibling trim or
/// another year of the same model is not the user's car.
bool offerVehicleCoversCar(OfferVehicle v, OfferGarageCar car) {
  if ((v.groupId ?? '').trim() != car.groupId.trim() || car.groupId.isEmpty) {
    return false;
  }
  final type = (v.productTypeId ?? '').trim();
  final carType = (car.typeId ?? '').trim();
  if (type.isNotEmpty && carType.isNotEmpty && type != carType) return false;
  final year = int.tryParse((car.year ?? '').trim());
  if (year == null) return false;
  final own = int.tryParse((v.year ?? '').trim());
  if (own != null) return own == year;
  final from = v.fromYear ?? 0, to = v.toYear ?? 0;
  if (from > 1990 && to >= from) return year >= from && year <= to;
  if (from > 1990) return year == from;
  if (to > 1990) return year == to;
  return false;
}

/// The rows of [vehicles] that carry «سياراتي»: per garage car, the rows
/// that are that car ([offerVehicleCoversCar]) — only the most specific
/// ones, so a row for its exact year / trim wins over a year range that
/// merely includes it. Returned as [offerVehicleIdentity] keys.
Set<String> offerGarageRows(
  List<OfferVehicle> vehicles,
  List<OfferGarageCar> cars,
) {
  int rank(OfferVehicle v, OfferGarageCar c) {
    var r = 0;
    if ((v.year ?? '').trim().isNotEmpty) r += 2;
    if ((v.productTypeId ?? '').trim().isNotEmpty &&
        (v.productTypeId ?? '').trim() == (c.typeId ?? '').trim()) {
      r += 4;
    }
    return r;
  }

  final out = <String>{};
  for (final c in cars) {
    final hits = [for (final v in vehicles) if (offerVehicleCoversCar(v, c)) v];
    if (hits.isEmpty) continue;
    final best = hits.map((v) => rank(v, c)).reduce((a, b) => a > b ? a : b);
    out.addAll([
      for (final v in hits)
        if (rank(v, c) == best) offerVehicleIdentity(v),
    ]);
  }
  return out;
}
