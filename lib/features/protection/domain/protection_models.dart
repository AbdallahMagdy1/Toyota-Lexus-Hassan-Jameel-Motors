import 'package:equatable/equatable.dart';

/// Display names collapse double spaces from the data («كامري  جي إل»).
String _clean(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();

String? _s(dynamic v) => v?.toString();
double? _d(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v');
int? _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v');

/// Site group row from /maintenance/settings (MaintenanceGroupDto).
final class MaintGroup extends Equatable {
  const MaintGroup({
    this.id,
    this.brandId,
    this.year,
    this.nameAr,
    this.nameEn,
  });

  final String? id;
  final String? brandId;
  final String? year;
  final String? nameAr;
  final String? nameEn;

  String name(String lang) => _clean(
    (lang == 'ar' ? nameAr : nameEn) ?? nameEn ?? nameAr ?? '',
  );

  factory MaintGroup.fromJson(Map<String, dynamic> j) => MaintGroup(
    id: _s(j['id']),
    brandId: _s(j['brandId']),
    year: _s(j['year']),
    nameAr: _s(j['nameAr']),
    nameEn: _s(j['nameEn']),
  );

  @override
  List<Object?> get props => [id, year];
}

/// Trim/model row (MaintenanceProductModelDto) — id is the productTypeID the
/// protection catalog resolves on; carCategory is the join key the website
/// prefers when deduping.
final class MaintModel extends Equatable {
  const MaintModel({
    this.id,
    this.groupId,
    this.year,
    this.modelCode,
    this.nameAr,
    this.nameEn,
    this.vehicleType,
    this.carCategory,
  });

  final String? id;
  final String? groupId;
  final String? year;
  final String? modelCode;
  final String? nameAr;
  final String? nameEn;
  final String? vehicleType;
  final String? carCategory;

  String name(String lang) => _clean(
    (lang == 'ar' ? nameAr : nameEn) ?? nameEn ?? nameAr ?? '',
  );

  factory MaintModel.fromJson(Map<String, dynamic> j) => MaintModel(
    id: _s(j['id']),
    groupId: _s(j['groupId']),
    year: _s(j['year']),
    modelCode: _s(j['modelCode']),
    nameAr: _s(j['nameAr']),
    nameEn: _s(j['nameEn']),
    vehicleType: _s(j['vehicleType']),
    carCategory: _s(j['carCategory']),
  );

  @override
  List<Object?> get props => [id, groupId, year];
}

/// A protection/polishing package (ProtectionServiceDto). Tier: 4=Diamond,
/// 3=Platinum, 2=Gold, 1=Silver, 0=plain service row.
final class ProtectionPackage extends Equatable {
  const ProtectionPackage({
    this.id,
    this.guid,
    this.nameAr,
    this.nameEn,
    this.descriptionAr,
    this.descriptionEn,
    this.price,
    this.tier = 0,
    this.headlineAr,
    this.headlineEn,
    this.summaryAr,
    this.summaryEn,
    this.thickness,
    this.installAr,
    this.installEn,
  });

  final String? id;
  final String? guid;
  final String? nameAr;
  final String? nameEn;
  final String? descriptionAr;
  final String? descriptionEn;
  final double? price;
  final int tier;

  /// PLANNED fields (board ProtectionDetail; docs/integration/
  /// fid_fin.md): marketing headline + one-paragraph summary, film
  /// thickness («8.5 mil») and install duration («يوم واحد»). Null today →
  /// the detail sheet keeps its current title and tiles.
  final String? headlineAr;
  final String? headlineEn;
  final String? summaryAr;
  final String? summaryEn;
  final String? thickness;
  final String? installAr;
  final String? installEn;

  String? headline(String lang) =>
      (lang == 'ar' ? headlineAr : headlineEn) ?? headlineEn ?? headlineAr;
  String? summary(String lang) =>
      (lang == 'ar' ? summaryAr : summaryEn) ?? summaryEn ?? summaryAr;
  String? install(String lang) =>
      (lang == 'ar' ? installAr : installEn) ?? installEn ?? installAr;

  String name(String lang) => _clean(
    (lang == 'ar' ? nameAr : nameEn) ?? nameEn ?? nameAr ?? '',
  );
  String description(String lang) =>
      (lang == 'ar' ? descriptionAr : descriptionEn) ??
      descriptionEn ??
      descriptionAr ??
      '';

  factory ProtectionPackage.fromJson(Map<String, dynamic> j) =>
      ProtectionPackage(
        id: _s(j['id']),
        guid: _s(j['guid']),
        nameAr: _s(j['nameAr']),
        nameEn: _s(j['nameEn']),
        descriptionAr: _s(j['descriptionAr']),
        descriptionEn: _s(j['descriptionEn']),
        price: _d(j['price']),
        tier: _i(j['tier']) ?? 0,
        headlineAr: _s(j['headlineAr']),
        headlineEn: _s(j['headlineEn']),
        summaryAr: _s(j['summaryAr']),
        summaryEn: _s(j['summaryEn']),
        thickness: _s(j['thickness']),
        installAr: _s(j['installDurationAr']),
        installEn: _s(j['installDurationEn']),
      );

  @override
  List<Object?> get props => [id, guid];
}

/// GET /maintenance/protection-by-model result.
final class ProtectionResult extends Equatable {
  const ProtectionResult({this.resolvedBucket, this.services = const []});

  final String? resolvedBucket;
  final List<ProtectionPackage> services;

  factory ProtectionResult.fromJson(Map<String, dynamic> j) => ProtectionResult(
    resolvedBucket: _s(j['resolvedBucket']),
    services: (j['services'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(ProtectionPackage.fromJson)
        .toList(),
  );

  @override
  List<Object?> get props => [resolvedBucket, services];
}

final class MaintBranch extends Equatable {
  const MaintBranch({
    this.id,
    this.nameAr,
    this.nameEn,
    this.cityAr,
    this.cityEn,
    this.address,
    this.telephone,
  });

  final String? id;
  final String? nameAr;
  final String? nameEn;
  final String? cityAr;
  final String? cityEn;

  /// MaintenanceBranchDto contact columns (Site_Maintenance_GetBranches):
  /// free text from the dashboard, each hidden when empty.
  final String? address;
  final String? telephone;

  static String _t(String? v) {
    final s = (v ?? '').trim();
    return s.toLowerCase() == 'null' ? '' : s;
  }

  String get addressText => _t(address);
  String get phoneText => _t(telephone);

  String name(String lang) => _clean(
    (lang == 'ar' ? nameAr : nameEn) ?? nameEn ?? nameAr ?? '',
  );

  factory MaintBranch.fromJson(Map<String, dynamic> j) => MaintBranch(
    id: _s(j['id']),
    nameAr: _s(j['nameAr']),
    nameEn: _s(j['nameEn']),
    cityAr: _s(j['cityAr']),
    cityEn: _s(j['cityEn']),
    address: _s(j['address']),
    telephone: _s(j['telephone']),
  );

  @override
  List<Object?> get props => [id];
}
