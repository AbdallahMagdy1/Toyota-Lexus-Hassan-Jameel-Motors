import '../../../core/constants/api_paths.dart';
import '../../../core/network/api_client.dart';
import '../../../core/di/injector.dart' show appBrand;
import '../domain/vehicle_recall.dart';

/// Planned endpoint (FeatureFlags.recalls,
/// docs/integration/vehicle_recalls.md):
/// `GET /api/app/garage/recalls?vin=…&userId=…&brand=…`.
///
/// Never throws and never blocks the garage: a 404 (not shipped yet), a
/// non-200, a malformed body or a network error gives null ("unknown"),
/// which callers treat as no recalls.
final class RecallsRepository {
  const RecallsRepository(this._api);

  final ApiClient _api;

  Future<List<VehicleRecall>?> forVin(String vin, {int? userId}) async {
    try {
      final res = await _api.get<Object>(
        ApiPaths.garageRecalls,
        query: {'vin': vin, 'userId': ?userId, 'brand': appBrand},
      );
      if (res.statusCode != 200) return null;
      return parseRecalls(res.data);
    } catch (_) {
      return null;
    }
  }
}
