/// Planned parts-home extras for the signed-in customer's car (boards Parts
/// / iPad_Parts): the due maintenance kit (FeatureFlags.partsMaintenanceKit)
/// and the running offer on the car's parts (FeatureFlags.partOffers).
/// Contract: docs/integration/parts_maintenance_kit.md.
library;

import 'package:equatable/equatable.dart';
import '../../offers/domain/offer_time.dart' show parseRiyadhDate, riyadhDaysUntil;

String? _s(dynamic v) {
  final s = v?.toString().trim();
  return s == null || s.isEmpty || s == 'null' ? null : s;
}

double? _d(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v');
int? _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v');

String _pick(String lang, String? ar, String? en) =>
    (lang == 'ar' ? ar : en) ?? en ?? ar ?? '';

/// One part of the kit, priced at its in-kit unit price.
final class PartsKitItem extends Equatable {
  const PartsKitItem({
    required this.productId,
    this.productNo,
    this.descriptionAr,
    this.descriptionEn,
    this.qty = 1,
    required this.price,
    this.isStock = true,
    this.image,
  });

  static PartsKitItem? fromJson(Map<String, dynamic> j) {
    final id = _s(j['productId']);
    final price = _d(j['price']);
    if (id == null || price == null || price < 0) return null;
    return PartsKitItem(
      productId: id,
      productNo: _s(j['productNo']),
      descriptionAr: _s(j['descriptionAr']),
      descriptionEn: _s(j['descriptionEn']),
      qty: (_i(j['qty']) ?? 1).clamp(1, 99),
      price: price,
      isStock: j['isStock'] != false,
      image: _s(j['image']),
    );
  }

  final String productId;
  final String? productNo;
  final String? descriptionAr;
  final String? descriptionEn;
  final int qty;

  /// In-kit unit price (SAR, VAT incl.).
  final double price;
  final bool isStock;
  final String? image;

  String name(String lang) => _pick(lang, descriptionAr, descriptionEn);

  @override
  List<Object?> get props => [productId, productNo, qty, price, isStock];
}

/// «مستحق لصيانة 45,000 كم · طقم الصيانة الأصلي · زيت 0W-20 وثلاثة فلاتر ·
/// ⃀ 520 (612)».
final class PartsMaintenanceKit extends Equatable {
  const PartsMaintenanceKit({
    required this.km,
    this.titleAr,
    this.titleEn,
    this.summaryAr,
    this.summaryEn,
    required this.price,
    this.priceBefore,
    this.items = const [],
    this.offerSlug,
  });

  /// Null when the payload cannot be shown honestly (no km, no price, no
  /// items).
  static PartsMaintenanceKit? fromJson(Object? j) {
    if (j is! Map<String, dynamic>) return null;
    final km = _i(j['km']);
    final price = _d(j['price']);
    final items = [
      for (final r in (j['items'] as List<dynamic>? ?? const []))
        if (r is Map<String, dynamic>) PartsKitItem.fromJson(r),
    ].whereType<PartsKitItem>().toList();
    if (km == null || km <= 0 || price == null || price <= 0 || items.isEmpty) {
      return null;
    }
    final before = _d(j['priceBefore']);
    return PartsMaintenanceKit(
      km: km,
      titleAr: _s(j['titleAr']),
      titleEn: _s(j['titleEn']),
      summaryAr: _s(j['summaryAr']),
      summaryEn: _s(j['summaryEn']),
      price: price,
      priceBefore: before != null && before > price ? before : null,
      items: items,
      offerSlug: _s(j['offerSlug']),
    );
  }

  /// The service the kit belongs to («صيانة 45,000 كم»).
  final int km;
  final String? titleAr;
  final String? titleEn;
  final String? summaryAr;
  final String? summaryEn;

  /// Kit total (SAR, VAT incl.); [priceBefore] only when higher.
  final double price;
  final double? priceBefore;
  final List<PartsKitItem> items;

  /// The parts-kit offer behind the price (OfferDetail), when any.
  final String? offerSlug;

  String title(String lang) => _pick(lang, titleAr, titleEn);
  String summary(String lang) => _pick(lang, summaryAr, summaryEn);

  /// Sum of the lines as they land in the cart.
  double get itemsTotal =>
      items.fold(0, (sum, i) => sum + i.price * i.qty);

  @override
  List<Object?> get props => [km, price, priceBefore, items, offerSlug];
}

/// «عرض على قطع سيارتك · 20% على فحمات وأقراص الفرامل · يشمل كامري 2024 ·
/// التركيب مجاني · متبقٍ 5 أيام».
final class PartsCarOffer extends Equatable {
  const PartsCarOffer({
    required this.slug,
    this.titleAr,
    this.titleEn,
    this.carNameAr,
    this.carNameEn,
    this.freeInstall = false,
    this.endsAt,
  });

  static PartsCarOffer? fromJson(Object? j) {
    if (j is! Map<String, dynamic>) return null;
    final slug = _s(j['offerSlug']) ?? _s(j['offerId']);
    final o = PartsCarOffer(
      slug: slug ?? '',
      titleAr: _s(j['titleAr']),
      titleEn: _s(j['titleEn']),
      carNameAr: _s(j['carNameAr']),
      carNameEn: _s(j['carNameEn']),
      freeInstall: j['freeInstall'] == true,
      endsAt: parseRiyadhDate(j['endsAt']),
    );
    return slug == null || o.title('ar').isEmpty ? null : o;
  }

  final String slug;
  final String? titleAr;
  final String? titleEn;
  final String? carNameAr;
  final String? carNameEn;
  final bool freeInstall;
  final DateTime? endsAt;

  String title(String lang) => _pick(lang, titleAr, titleEn);
  String carName(String lang) => _pick(lang, carNameAr, carNameEn);

  /// Whole days left (calendar days), null without an end date.
  int? daysLeft(DateTime now) =>
      endsAt == null ? null : riyadhDaysUntil(endsAt!, now).clamp(0, 9999);

  @override
  List<Object?> get props => [slug, titleAr, titleEn, freeInstall, endsAt];
}

/// `GET /api/app/parts/home-extras` response.
final class PartsHomeExtras extends Equatable {
  const PartsHomeExtras({this.kit, this.carOffer});

  factory PartsHomeExtras.fromJson(Map<String, dynamic> j) => PartsHomeExtras(
    kit: PartsMaintenanceKit.fromJson(j['maintenanceKit']),
    carOffer: PartsCarOffer.fromJson(j['carOffer']),
  );

  final PartsMaintenanceKit? kit;
  final PartsCarOffer? carOffer;

  @override
  List<Object?> get props => [kit, carOffer];
}
