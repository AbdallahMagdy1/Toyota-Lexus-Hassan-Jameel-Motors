import 'package:equatable/equatable.dart';

/// One spare part in the parts cart — enough cached display data to render
/// offline; productId (fallback guid) + unit price + isStock are what the
/// website's checkout payload sends per line.
final class PartsCartItem extends Equatable {
  const PartsCartItem({
    required this.guid,
    this.productId,
    this.productNo,
    this.nameAr,
    this.nameEn,
    this.image,
    this.price,
    this.inStock = true,
    this.qty = 1,
    this.installWithService = false,
    this.installPrice,
    this.stockQty,
    this.leadDays,
  });

  /// Units in stock when the line was added (search `totalQty`), and the
  /// days to bring the rest (`leadDays`). Null = unknown (older carts).
  final int? stockQty;
  final int? leadDays;

  /// The most the line may hold: the stock, when it is known and there is
  /// no lead time for the rest. Null = no cap.
  int? get maxQty =>
      stockQty != null && stockQty! > 0 && leadDays == null ? stockQty : null;

  /// More than the stock is ordered and the rest comes in [leadDays].
  bool get partlyBackOrdered =>
      stockQty != null && leadDays != null && qty > stockQty!;

  /// [n] clamped to 1 … [maxQty].
  int clampQty(int n) {
    final cap = maxQty;
    if (n < 1) return 1;
    return cap != null && n > cap ? cap : n;
  }

  final String guid;
  final String? productId;
  final String? productNo;
  final String? nameAr;
  final String? nameEn;
  final String? image;
  final double? price;
  final bool inStock;
  final int qty;

  /// Planned (FeatureFlags.partInstallAddon): fit this part at the next
  /// service visit for [installPrice] per unit. Only ever true with the
  /// flag on; otherwise the item (and its JSON) is exactly as before.
  final bool installWithService;
  final double? installPrice;

  double get installTotal =>
      installWithService ? (installPrice ?? 0) * qty : 0;

  String name(String lang) =>
      (lang == 'ar' ? nameAr : nameEn) ?? nameEn ?? nameAr ?? '';

  double get lineTotal => (price ?? 0) * qty + installTotal;

  PartsCartItem copyWith({
    int? qty,
    bool? installWithService,
    double? installPrice,
  }) =>
      PartsCartItem(
        guid: guid,
        productId: productId,
        productNo: productNo,
        nameAr: nameAr,
        nameEn: nameEn,
        image: image,
        price: price,
        inStock: inStock,
        qty: qty ?? this.qty,
        installWithService: installWithService ?? this.installWithService,
        installPrice: installPrice ?? this.installPrice,
        stockQty: stockQty,
        leadDays: leadDays,
      );

  factory PartsCartItem.fromJson(Map<String, dynamic> j) => PartsCartItem(
        guid: j['guid'] as String? ?? '',
        productId: j['productId'] as String?,
        productNo: j['productNo'] as String?,
        nameAr: j['nameAr'] as String?,
        nameEn: j['nameEn'] as String?,
        image: j['image'] as String?,
        price: (j['price'] as num?)?.toDouble(),
        inStock: j['inStock'] != false,
        qty: (j['qty'] as num?)?.toInt() ?? 1,
        installWithService: j['installWithService'] == true,
        installPrice: (j['installPrice'] as num?)?.toDouble(),
        stockQty: (j['stockQty'] as num?)?.toInt(),
        leadDays: (j['leadDays'] as num?)?.toInt(),
      );

  Map<String, dynamic> toJson() => {
        'guid': guid,
        'productId': productId,
        'productNo': productNo,
        'nameAr': nameAr,
        'nameEn': nameEn,
        'image': image,
        'price': price,
        'inStock': inStock,
        'qty': qty,
        // Written only when chosen, so stored carts stay byte-identical.
        if (installWithService) 'installWithService': true,
        if (installWithService) 'installPrice': installPrice,
        // Written only when known, so older stored carts stay identical.
        if (stockQty != null) 'stockQty': stockQty,
        if (leadDays != null) 'leadDays': leadDays,
      };

  @override
  List<Object?> get props => [guid, qty, installWithService];
}
