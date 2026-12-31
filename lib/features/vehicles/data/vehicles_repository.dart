import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/load_failure.dart';
import '../../home/domain/home_models.dart';
import '../domain/vehicle_models.dart';

/// Vehicle model detail — same Site_Vehicle_* cycle as the website page.
final class VehiclesRepository {
  VehiclesRepository(this._api);

  final ApiClient _api;

  /// [strict]: a dropped connection / 5xx throws [LoadFailure] (the tab
  /// shows error + retry, r31 #28) instead of an empty list read as «لا
  /// توجد بيانات». A 404 stays an empty list either way (older servers).
  Future<List<T>> _list<T>(
    String path,
    T Function(Map<String, dynamic>) parse, {
    bool strict = false,
  }) async {
    try {
      // dynamic: a 404 body is a problem-details object, not a list.
      final res = await _api.get<dynamic>(path);
      final failure = LoadFailure.fromStatus(res.statusCode);
      if (failure != null) {
        if (strict && failure.retryable) throw failure;
        return const [];
      }
      final data = res.data;
      return (data is List ? data : const [])
          .whereType<Map<String, dynamic>>()
          .map(parse)
          .toList();
    } on DioException catch (e) {
      final f = LoadFailure.fromDio(e);
      if (strict && f.retryable) throw f;
      return const [];
    }
  }

  Future<SliderVehicle?> detail(String slug) async {
    try {
      final res = await _api.get<Map<String, dynamic>>('/api/app/vehicles/$slug');
      return res.statusCode == 200 && res.data != null
          ? SliderVehicle.fromJson(res.data!)
          : null;
    } on DioException {
      return null;
    }
  }

  Future<List<VehicleTrim>> trims(String slug, {bool strict = false}) =>
      _list('/api/app/vehicles/$slug/trims', VehicleTrim.fromJson, strict: strict);

  Future<List<VehicleColor>> colors(String slug) =>
      _list('/api/app/vehicles/$slug/colors', VehicleColor.fromJson);

  Future<List<VehicleColorImage>> colorImages(String slug) =>
      _list('/api/app/vehicles/$slug/color-images', VehicleColorImage.fromJson);

  Future<List<VehicleFeature>> features(String slug, {bool strict = false}) =>
      _list('/api/app/vehicles/$slug/features', VehicleFeature.fromJson, strict: strict);

  /// Website "اكتشف المزايا" cards — categorized (DESIGN / OWNERSHIP / …),
  /// drives the Features sub-tabs. Empty on older servers → the tab falls
  /// back to the flat features list.
  Future<List<VehicleFeatureCard>> featureCards(String slug) =>
      _list('/api/app/vehicles/$slug/feature-cards', VehicleFeatureCard.fromJson);

  Future<List<VehicleGalleryItem>> gallery(String slug) =>
      _list('/api/app/vehicles/$slug/gallery', VehicleGalleryItem.fromJson);

  Future<List<EquipmentRow>> equipments(String slug, {bool strict = false}) =>
      _list('/api/app/vehicles/$slug/equipments', EquipmentRow.fromJson, strict: strict);

  /// PLANNED (FeatureFlags.notifyWhenOnline): subscribe / unsubscribe the
  /// signed-in user to a push when this model becomes buyable online.
  /// PUT /api/app/vehicles/{slug}/online-alert {"enabled": bool} →
  /// {"enabled": bool}. Returns the server state, or null on failure.
  Future<bool?> setOnlineAlert(String slug, {required bool enabled}) async {
    try {
      final res = await _api.put<Map<String, dynamic>>(
          '/api/app/vehicles/$slug/online-alert',
          body: {'enabled': enabled});
      final v = res.data?['enabled'];
      return v is bool ? v : null;
    } on DioException {
      return null;
    }
  }
}
