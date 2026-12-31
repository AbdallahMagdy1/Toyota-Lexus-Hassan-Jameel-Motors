import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../account/data/account_repository.dart';
import '../../account/domain/account_models.dart';
import '../../maintenance_hub/data/maintenance_hub_repository.dart';
import '../../maintenance_hub/domain/maintenance_hub_models.dart';
import '../domain/package_models.dart';

/// Everything the packages page reads. [periodic], [garage] and [nextPm]
/// delegate to the EXISTING repositories (same calls, same params);
/// [quote] is the planned tiers endpoint (flagged off).
abstract interface class PackagesSource {
  Future<PeriodicData?> periodic();
  Future<List<GarageCar>> garage(int userId);
  Future<NextPm?> nextPm(GarageCar car, int userId);
  Future<PackageQuote?> quote({required String modelCode, required int km});
}

final class PackagesRepository implements PackagesSource {
  PackagesRepository(this._api);

  final ApiClient _api;

  static const quotePath = '/api/app/maintenance/packages';

  @override
  Future<PeriodicData?> periodic() => MaintenanceHubRepository(_api).periodic();

  @override
  Future<List<GarageCar>> garage(int userId) async {
    final repo = AccountRepository(_api);
    final cached = (await repo.cachedHomeDisk(userId))?.garage;
    if (cached != null && cached.isNotEmpty) return cached;
    return repo.garage(userId);
  }

  @override
  Future<NextPm?> nextPm(GarageCar car, int userId) {
    final vin = car.vin ?? '';
    final code = car.modelCode ?? '';
    if (vin.isEmpty || code.isEmpty) return Future.value(null);
    return AccountRepository(
      _api,
    ).nextPm(vin: vin, modelCode: code, userId: userId);
  }

  @override
  Future<PackageQuote?> quote({
    required String modelCode,
    required int km,
  }) async {
    try {
      final res = await _api.get<Map<String, dynamic>>(
        quotePath,
        query: {'modelCode': modelCode, 'km': km},
      );
      final data = res.data;
      return res.statusCode == 200 && data != null
          ? PackageQuote.fromJson(data)
          : null;
    } on DioException {
      return null;
    }
  }
}
