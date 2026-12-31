import 'package:dio/dio.dart';

import '../../core/brand/brand_scope.dart';
import '../../core/network/api_client.dart';
import '../../core/network/load_failure.dart';
import 'used_cars_models.dart';

/// Used-cars cycle — the website's exact endpoints via the mobile API
/// passthrough (/api/app/used-cars/*).
final class UsedCarsRepository {
  UsedCarsRepository(this._api);

  final ApiClient _api;

  /// Brand-scoped like the website: Toyota theme shows Toyota only.
  ///
  /// Throws [LoadFailure] when the feed couldn't be loaded, so the screen
  /// shows «تعذّر التحميل · إعادة المحاولة» — an empty list means the
  /// server really has no approved cars.
  Future<List<UsedCarItem>> list({String? brand}) async {
    try {
      final res = await _api.get<List<dynamic>>(
        '/api/app/used-cars/list',
        query: {if ((brand ?? '').isNotEmpty) 'brand': brand},
      );
      final failed = LoadFailure.fromStatus(res.statusCode);
      if (failed != null) throw failed;
      final rows = (brand ?? '').isEmpty
          ? (res.data ?? []).whereType<Map<String, dynamic>>()
          : scopeJsonList(res.data, brand!);
      return rows
          .map(UsedCarItem.fromJson)
          .toList();
    } on DioException catch (e) {
      throw LoadFailure.fromDio(e);
    } on TypeError {
      // Body of an unexpected shape (e.g. an HTML error page).
      throw const LoadFailure(LoadFailureKind.server);
    }
  }

  /// One car by GUID (deep link / card tap). Throws [LoadFailure]:
  /// [LoadFailureKind.notFound] when the car is gone (sold / unlisted),
  /// otherwise a retryable network/server failure.
  Future<UsedCarDetail> detail(String guid) async {
    try {
      final res =
          await _api.get<Map<String, dynamic>>('/api/app/used-cars/$guid');
      final failed = LoadFailure.fromStatus(res.statusCode);
      if (failed != null) throw failed;
      final data = res.data;
      if (data == null) throw const LoadFailure(LoadFailureKind.notFound);
      return UsedCarDetail.fromJson(data);
    } on DioException catch (e) {
      throw LoadFailure.fromDio(e);
    } on TypeError {
      // Body of an unexpected shape (e.g. an HTML error page).
      throw const LoadFailure(LoadFailureKind.server);
    }
  }

  /// "اعرض سيارتك" — the website's public submission payload verbatim.
  /// Returns (ok, error, reference) — reference is the request number
  /// when the backend sends one (same `reference` field as complaints).
  ///
  /// [onSendProgress] / [cancelToken]: the upload's overall progress and
  /// its cancel (backlog #69; the payload is unchanged).
  Future<(bool, String?, String?)> submit(
    Map<String, dynamic> payload, {
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    try {
      final res = await _api.post<Map<String, dynamic>>(
        '/api/app/used-cars/submit',
        body: payload,
        onSendProgress: onSendProgress,
        cancelToken: cancelToken,
      );
      final ok = res.data?['ok'] == true;
      return (
        ok,
        res.data?['error']?.toString(),
        res.data?['reference']?.toString(),
      );
    } on DioException catch (e) {
      final data = e.response?.data;
      return (
        false,
        data is Map<String, dynamic> ? data['error']?.toString() : null,
        null,
      );
    }
  }
}
