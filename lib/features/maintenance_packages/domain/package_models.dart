/// Models for the standalone periodic-maintenance packages page (board
/// Packages). The schedule itself comes from the existing
/// `/maintenance/periodic` dataset; [PackageQuote] (tiers, prices, per-item
/// replace/inspect tags) is the planned endpoint behind
/// `FeatureFlags.maintenancePackageTiers` — contract in
/// docs/integration/workshop_tracking_and_packages.md.
library;

import 'package:equatable/equatable.dart';

import '../../../core/format/app_numbers.dart' show groupDigits;

String? _s(dynamic v) => v == null ? null : '$v';
double? _d(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v');
int? _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v');

String _pick(String lang, String? ar, String? en) =>
    (lang == 'ar' ? ar : en) ?? en ?? ar ?? '';

/// "45,000 كم" / "45000" / "45.000 KM" → 45000; null when the tab is not a
/// mileage (SUPRA / GR86 tabs are model names).
int? kmOfLabel(String label) {
  final digits = label.replaceAll(RegExp(r'[^0-9٠-٩]'), '');
  if (digits.isEmpty) return null;
  const ar = '٠١٢٣٤٥٦٧٨٩';
  final ascii = digits.split('').map((c) {
    final i = ar.indexOf(c);
    return i >= 0 ? '$i' : c;
  }).join();
  return int.tryParse(ascii);
}

/// "45000" → "45,000".
String groupKm(int km) => groupDigits('$km');

enum ItemAction {
  replace,
  inspect,
  none;

  static ItemAction parse(dynamic v) => switch ('$v'.toLowerCase()) {
    'replace' || 'change' => ItemAction.replace,
    'inspect' || 'check' => ItemAction.inspect,
    _ => ItemAction.none,
  };
}

/// One line of the package with its replace / inspect tag.
final class PackageItem extends Equatable {
  const PackageItem({this.nameAr, this.nameEn, this.action = ItemAction.none});

  factory PackageItem.fromJson(Map<String, dynamic> j) => PackageItem(
    nameAr: _s(j['nameAr']),
    nameEn: _s(j['nameEn']),
    action: ItemAction.parse(j['action']),
  );

  final String? nameAr;
  final String? nameEn;
  final ItemAction action;

  String name(String lang) => _pick(lang, nameAr, nameEn);

  @override
  List<Object?> get props => [nameAr, nameEn, action];
}

/// Basic («أساسية») or extended («شاملة») tier with its VAT-inclusive price.
final class PackageTier extends Equatable {
  const PackageTier({
    required this.code,
    this.nameAr,
    this.nameEn,
    this.definiteAr,
    this.definiteEn,
    this.descAr,
    this.descEn,
    this.price,
  });

  factory PackageTier.fromJson(Map<String, dynamic> j) => PackageTier(
    code: _s(j['code']) ?? '',
    nameAr: _s(j['nameAr']),
    nameEn: _s(j['nameEn']),
    definiteAr: _s(j['definiteAr']),
    definiteEn: _s(j['definiteEn']),
    descAr: _s(j['descAr']),
    descEn: _s(j['descEn']),
    price: _d(j['price']),
  );

  /// `basic` | `extended`.
  final String code;
  final String? nameAr;
  final String? nameEn;

  /// The name inside the CTA («احجز الباقة الأساسية»).
  final String? definiteAr;
  final String? definiteEn;
  final String? descAr;
  final String? descEn;
  final double? price;

  String name(String lang) => _pick(lang, nameAr, nameEn);
  String definite(String lang) {
    final d = _pick(lang, definiteAr, definiteEn);
    return d.isEmpty ? name(lang) : d;
  }

  String desc(String lang) => _pick(lang, descAr, descEn);

  @override
  List<Object?> get props => [code, nameAr, nameEn, price];
}

/// GET /api/app/maintenance/packages?modelCode=&km= (planned).
final class PackageQuote extends Equatable {
  const PackageQuote({
    required this.km,
    this.durationAr,
    this.durationEn,
    this.items = const [],
    this.tiers = const [],
  });

  factory PackageQuote.fromJson(Map<String, dynamic> j) => PackageQuote(
    km: _i(j['km']) ?? 0,
    durationAr: _s(j['durationAr']),
    durationEn: _s(j['durationEn']),
    items: [
      for (final i in (j['items'] as List? ?? const []))
        if (i is Map<String, dynamic>) PackageItem.fromJson(i),
    ],
    tiers: [
      for (final t in (j['tiers'] as List? ?? const []))
        if (t is Map<String, dynamic>) PackageTier.fromJson(t),
    ],
  );

  final int km;

  /// «ساعتان تقريبًا · قطع أصلية».
  final String? durationAr;
  final String? durationEn;
  final List<PackageItem> items;
  final List<PackageTier> tiers;

  String duration(String lang) => _pick(lang, durationAr, durationEn);

  @override
  List<Object?> get props => [km, durationAr, durationEn, items, tiers];
}
