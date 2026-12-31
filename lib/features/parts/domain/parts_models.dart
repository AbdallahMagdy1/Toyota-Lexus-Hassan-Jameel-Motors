import 'package:equatable/equatable.dart';
import '../../offers/domain/offer_time.dart' show parseRiyadhDate;

String? _s(dynamic v) => v?.toString();
double? _d(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v');
int? _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v');

/// One filter row (EpartFilterDto) — categories use id + parentId to form
/// the 3-level tree: main → sub(parentId=main) → subSub(parentId=sub).
/// Car lines (`groups`) carry [brandId]; trims (`models`, InvProductModel-
/// Types) carry [groupId], [modelCode] and [hasFitment].
final class PartsFilterItem extends Equatable {
  const PartsFilterItem({
    this.id,
    this.parentId,
    this.nameAr,
    this.nameEn,
    this.image,
    this.brandId,
    this.groupId,
    this.modelCode,
    this.hasFitment,
  });

  final String? id;
  final String? parentId;
  final String? nameAr;
  final String? nameEn;
  final String? image;
  final String? brandId;
  final String? groupId;
  final String? modelCode;

  /// The trim has parts linked to its model code (site_PartCompatiblity-
  /// Trans). Null from servers that don't send it yet.
  final bool? hasFitment;

  String name(String lang) =>
      ((lang == 'ar' ? nameAr : nameEn) ?? nameEn ?? nameAr ?? '').trim();

  factory PartsFilterItem.fromJson(Map<String, dynamic> j) => PartsFilterItem(
        id: _s(j['id']),
        parentId: _s(j['parentId']),
        nameAr: _s(j['nameAr']),
        nameEn: _s(j['nameEn']),
        image: _s(j['image']),
        brandId: _s(j['brandId']),
        groupId: _s(j['groupId']),
        modelCode: _s(j['modelCode']),
        hasFitment: j['hasFitment'] is bool ? j['hasFitment'] as bool : null,
      );

  @override
  List<Object?> get props => [id, parentId, groupId, modelCode];
}

final class PartsFilters extends Equatable {
  const PartsFilters({
    this.mainCategories = const [],
    this.subCategories = const [],
    this.years = const [],
    this.groups = const [],
    this.models = const [],
  });

  final List<PartsFilterItem> mainCategories;
  final List<PartsFilterItem> subCategories;
  final List<PartsFilterItem> years;

  /// The website's car picker: lines (InvProductGroups) and their trims.
  final List<PartsFilterItem> groups;
  final List<PartsFilterItem> models;

  List<PartsFilterItem> subsOf(String? mainId) => mainId == null
      ? const []
      : subCategories.where((c) => c.parentId == mainId).toList();

  factory PartsFilters.fromJson(Map<String, dynamic> j) {
    List<PartsFilterItem> parse(dynamic node) =>
        (node as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(PartsFilterItem.fromJson)
            .toList();
    return PartsFilters(
      mainCategories: parse(j['mainCategories']),
      subCategories: parse(j['subCategories']),
      years: parse(j['years']),
      groups: parse(j['groups']),
      models: parse(j['models']),
    );
  }

  @override
  List<Object?> get props =>
      [mainCategories, subCategories, years, groups, models];
}

/// One trim of a car line: a distinct model code the parts search filters on.
final class PartsTrim extends Equatable {
  const PartsTrim({required this.modelCode, this.nameAr, this.nameEn});

  final String modelCode;
  final String? nameAr;
  final String? nameEn;

  /// The trim's own words: the line name and a leading «Toyota» are
  /// dropped («URBAN CRUISER 1.5 SUV … GL» → «1.5 SUV … GL»); the model
  /// code when nothing is left.
  String label(String lang, String lineName) {
    var n = ((lang == 'ar' ? nameAr : nameEn) ?? nameEn ?? nameAr ?? '').trim();
    for (final prefix in ['toyota ', 'lexus ', '${lineName.toLowerCase()} ']) {
      if (n.toLowerCase().startsWith(prefix)) n = n.substring(prefix.length).trim();
    }
    return n.isEmpty ? modelCode : n;
  }

  @override
  List<Object?> get props => [modelCode];
}

/// A car line of the parts catalogue («URBAN CRUISER») with the trims that
/// have parts — the website's /parts car picker.
final class PartsCarLine extends Equatable {
  const PartsCarLine({
    required this.id,
    this.nameAr,
    this.nameEn,
    this.trims = const [],
  });

  final String id;
  final String? nameAr;
  final String? nameEn;
  final List<PartsTrim> trims;

  String name(String lang) =>
      ((lang == 'ar' ? nameAr : nameEn) ?? nameEn ?? nameAr ?? id).trim();

  /// The search scope with no trim picked: every trim's code, comma-joined
  /// («FG241,FG242») — exactly what the website sends.
  String get allCodes => trims.map((t) => t.modelCode).join(',');

  @override
  List<Object?> get props => [id, trims];
}

/// The brand's car lines that have parts, in catalogue order. A trim
/// counts when it has a model code and parts linked to it ([hasFitment]);
/// servers that don't send [hasFitment] yet keep every coded trim.
List<PartsCarLine> partsCarLines(PartsFilters f, int brandDbId) {
  final fitmentKnown = f.models.any((m) => m.hasFitment != null);
  final trims = <String, List<PartsTrim>>{};
  final seen = <String, Set<String>>{};
  for (final m in f.models) {
    final code = (m.modelCode ?? '').trim();
    final group = (m.groupId ?? '').trim();
    if (code.isEmpty || group.isEmpty) continue;
    if (fitmentKnown && m.hasFitment != true) continue;
    if (!seen.putIfAbsent(group, () => <String>{}).add(code)) continue;
    trims
        .putIfAbsent(group, () => [])
        .add(PartsTrim(modelCode: code, nameAr: m.nameAr, nameEn: m.nameEn));
  }
  return [
    for (final g in f.groups)
      if ((g.brandId ?? '').trim() == '$brandDbId' &&
          (trims[(g.id ?? '').trim()]?.isNotEmpty ?? false))
        PartsCarLine(
          id: g.id!.trim(),
          nameAr: g.nameAr,
          nameEn: g.nameEn,
          trims: trims[g.id!.trim()]!,
        ),
  ];
}

/// The catalogue line a garage car belongs to: by its model code first
/// (exact), then its product group, then its line name.
PartsCarLine? partsLineForCar(
  List<PartsCarLine> lines, {
  String? modelCode,
  String? productGroupId,
  String? groupEn,
  String? groupAr,
}) {
  String key(String? v) => (v ?? '').trim().toUpperCase();
  final code = key(modelCode);
  if (code.isNotEmpty) {
    for (final l in lines) {
      if (l.trims.any((t) => key(t.modelCode) == code)) return l;
    }
  }
  final group = key(productGroupId);
  if (group.isNotEmpty) {
    for (final l in lines) {
      if (key(l.id) == group) return l;
    }
  }
  final names = {key(groupEn), key(groupAr)}..remove('');
  if (names.isEmpty) return null;
  for (final l in lines) {
    if (names.contains(key(l.nameEn)) || names.contains(key(l.nameAr))) {
      return l;
    }
  }
  return null;
}

/// The model codes «parts for my car» searches, website-style: the car's
/// own code when it is a catalogue trim; otherwise its whole line (every
/// trim, as the website does with no trim picked) plus the car's code,
/// which may carry its own workshop-history parts. No line → the code.
String? partsCodesForCar(PartsCarLine? line, String? modelCode) {
  final code = (modelCode ?? '').trim();
  if (line == null) return code.isEmpty ? null : code;
  if (code.isNotEmpty &&
      line.trims.any((t) => t.modelCode.toUpperCase() == code.toUpperCase())) {
    return code;
  }
  return {if (code.isNotEmpty) code, ...line.trims.map((t) => t.modelCode)}
      .join(',');
}

/// One part card (EpartItemDto).
final class PartItem extends Equatable {
  const PartItem({
    this.guid,
    this.productId,
    this.productNo,
    this.descriptionAr,
    this.descriptionEn,
    this.salesPrice,
    this.salesPriceDiscount,
    this.totalQty,
    this.image,
    this.installable = false,
    this.installPrice,
    this.offerId,
    this.offerSlug,
    this.offerTitleAr,
    this.offerTitleEn,
    this.offerEndsAt,
    this.offerFreeInstall = false,
    this.leadDays,
  });

  /// Planned (FeatureFlags.partsCategoryCounts): days until the part is at
  /// the branch — 0 «استلام اليوم», N «خلال N أيام». Null = unknown.
  final int? leadDays;

  final String? guid;
  final String? productId;
  final String? productNo;
  final String? descriptionAr;
  final String? descriptionEn;
  final double? salesPrice;
  final double? salesPriceDiscount;
  final double? totalQty;
  final String? image;

  /// Planned (FeatureFlags.partInstallAddon): the part can be fitted at the
  /// customer's next service visit for [installPrice] riyals.
  final bool installable;
  final double? installPrice;

  /// Planned (FeatureFlags.partOffers): the offer running on this part.
  final String? offerId;

  /// The offer's /offers slug (opens the offer detail).
  final String? offerSlug;
  final String? offerTitleAr;
  final String? offerTitleEn;
  final DateTime? offerEndsAt;

  /// The offer includes free fitting.
  final bool offerFreeInstall;

  bool get canInstall => installable && (installPrice ?? 0) > 0;
  bool get hasOffer => (offerId ?? '').isNotEmpty;
  String offerTitle(String lang) =>
      (lang == 'ar' ? offerTitleAr : offerTitleEn) ??
      offerTitleAr ??
      offerTitleEn ??
      '';

  String name(String lang) =>
      (lang == 'ar' ? descriptionAr : descriptionEn) ??
      descriptionEn ??
      descriptionAr ??
      '';

  bool get inStock => (totalQty ?? 0) > 0;
  bool get hasDiscount =>
      (salesPriceDiscount ?? 0) > 0 &&
      (salesPriceDiscount ?? 0) < (salesPrice ?? 0);

  /// The price the customer pays.
  double? get effectivePrice => hasDiscount ? salesPriceDiscount : salesPrice;

  factory PartItem.fromJson(Map<String, dynamic> j) => PartItem(
        guid: _s(j['guid']),
        productId: _s(j['productId']),
        productNo: _s(j['productNo']),
        descriptionAr: _s(j['descriptionAr']),
        descriptionEn: _s(j['descriptionEn']),
        salesPrice: _d(j['salesPrice']),
        salesPriceDiscount: _d(j['salesPriceDiscount']),
        totalQty: _d(j['totalQty']),
        image: _s(j['image']),
        installable: j['installable'] == true,
        installPrice: _d(j['installPrice']),
        offerId: _s(j['offerId']),
        offerSlug: _s(j['offerSlug']),
        offerTitleAr: _s(j['offerTitleAr'] ?? j['offerTitle']),
        offerTitleEn: _s(j['offerTitleEn']),
        offerEndsAt: parseRiyadhDate(j['offerEndsAt']),
        offerFreeInstall: j['offerFreeInstall'] == true,
        leadDays: _i(j['leadDays']),
      );

  @override
  List<Object?> get props => [guid];
}

/// Dashboard "Parts Banners" hero slide (PartsBannerDto).
final class PartsBanner extends Equatable {
  const PartsBanner({
    this.guid,
    this.mediaType,
    this.mediaUrl,
    this.posterUrl,
    this.titleAr,
    this.titleEn,
    this.subtitleAr,
    this.subtitleEn,
    this.discountType,
    this.discountValue,
    this.couponCode,
    this.endsAt,
  });

  final String? guid;
  final String? mediaType; // image | video
  final String? mediaUrl;
  final String? posterUrl;
  final String? titleAr;
  final String? titleEn;
  final String? subtitleAr;
  final String? subtitleEn;
  final String? discountType; // P | AT | AP | D
  final double? discountValue;
  final String? couponCode;
  final DateTime? endsAt;

  String title(String lang) =>
      (lang == 'ar' ? titleAr : titleEn) ?? titleEn ?? titleAr ?? '';
  String subtitle(String lang) =>
      (lang == 'ar' ? subtitleAr : subtitleEn) ?? subtitleEn ?? subtitleAr ?? '';

  /// The website's discountBadge(): P→"{v}% OFF", AT/AP→amount off, D→bundle.
  String? badge(String lang) {
    final v = discountValue ?? 0;
    return switch (discountType) {
      'P' => lang == 'ar' ? 'خصم ${v.round()}%' : '${v.round()}% OFF',
      'AT' || 'AP' =>
        lang == 'ar' ? 'خصم ${v.round()}' : '${v.round()} OFF',
      'D' => lang == 'ar' ? 'اشترِ واحصل' : 'BUY & GET',
      _ => (couponCode ?? '').isNotEmpty ? couponCode : null,
    };
  }

  String? get imageUrl => mediaType == 'video' ? posterUrl : mediaUrl;

  factory PartsBanner.fromJson(Map<String, dynamic> j) => PartsBanner(
        guid: _s(j['guid']),
        mediaType: _s(j['mediaType']),
        mediaUrl: _s(j['mediaUrl']),
        posterUrl: _s(j['posterUrl']),
        titleAr: _s(j['titleAr']),
        titleEn: _s(j['titleEn']),
        subtitleAr: _s(j['subtitleAr']),
        subtitleEn: _s(j['subtitleEn']),
        discountType: _s(j['discountType']),
        discountValue: _d(j['discountValue']),
        couponCode: _s(j['couponCode']),
        endsAt: parseRiyadhDate(j['endsAt']),
      );

  @override
  List<Object?> get props => [guid];
}

final class PartsSearchResult extends Equatable {
  const PartsSearchResult({
    this.items = const [],
    this.totalCount = 0,
    this.categoryCounts = const {},
  });

  final List<PartItem> items;
  final int totalCount;

  /// Planned (FeatureFlags.partsCategoryCounts): parts per main and sub
  /// category id in the current scope (car / in-stock), ignoring the
  /// picked category. Accepts `{"12": 18}` or `[{"catId": "12", "count": 18}]`.
  final Map<String, int> categoryCounts;

  static Map<String, int> parseCounts(Object? v) {
    final out = <String, int>{};
    if (v is Map) {
      v.forEach((k, n) {
        final c = _i(n);
        if (c != null && c >= 0) out['$k'] = c;
      });
    } else if (v is List) {
      for (final r in v.whereType<Map<String, dynamic>>()) {
        final id = _s(r['catId'] ?? r['id']);
        final c = _i(r['count']);
        if (id != null && c != null && c >= 0) out[id] = c;
      }
    }
    return out;
  }

  factory PartsSearchResult.fromJson(Map<String, dynamic> j) =>
      PartsSearchResult(
        items: (j['items'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(PartItem.fromJson)
            .toList(),
        totalCount: _i(j['totalCount']) ?? 0,
        categoryCounts: parseCounts(j['categoryCounts']),
      );

  @override
  List<Object?> get props => [items, totalCount, categoryCounts];
}

/// Dashboard-managed parts-page hero (App Onboarding placement 'parts_hero').
final class PartsHero extends Equatable {
  const PartsHero({
    this.titleAr,
    this.titleEn,
    this.subtitleAr,
    this.subtitleEn,
    this.mediaType,
    this.mediaUrl,
  });

  final String? titleAr;
  final String? titleEn;
  final String? subtitleAr;
  final String? subtitleEn;
  final String? mediaType; // image | video
  final String? mediaUrl;

  String title(String lang) =>
      (lang == 'ar' ? titleAr : titleEn) ?? titleEn ?? titleAr ?? '';
  String subtitle(String lang) =>
      (lang == 'ar' ? subtitleAr : subtitleEn) ?? subtitleEn ?? subtitleAr ?? '';

  factory PartsHero.fromJson(Map<String, dynamic> j) => PartsHero(
        titleAr: _s(j['titleAr']),
        titleEn: _s(j['titleEn']),
        subtitleAr: _s(j['subtitleAr']),
        subtitleEn: _s(j['subtitleEn']),
        mediaType: _s(j['mediaType']),
        mediaUrl: _s(j['mediaUrl']),
      );

  @override
  List<Object?> get props =>
      [titleAr, titleEn, subtitleAr, subtitleEn, mediaType, mediaUrl];
}
