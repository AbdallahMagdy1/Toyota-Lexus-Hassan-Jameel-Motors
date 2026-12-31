import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../account/data/account_repository.dart';
import '../../account/domain/account_models.dart';
import '../domain/live_tracking_models.dart';

/// Data for the live-tracking page. [workOrders] and [garage] reuse the
/// EXISTING endpoints with the same paths and parameters the tracking hub
/// and home already send; [details] is the planned endpoint (flagged).
abstract interface class LiveTrackingSource {
  Future<List<WorkOrder>?> workOrders(String custId);
  Future<List<GarageCar>> garage(int userId);
  Future<LiveTrackingDetails?> details(String jobOrderGuid);
}

final class LiveTrackingRepository implements LiveTrackingSource {
  LiveTrackingRepository(this._api);

  final ApiClient _api;

  static const detailsPath = '/api/app/account/work-orders/live';

  /// Same call as ServiceTrackingScreen's snapshot. Null = failed.
  @override
  Future<List<WorkOrder>?> workOrders(String custId) async {
    try {
      final res = await _api.get<List<dynamic>>(
        '/api/app/account/work-orders',
        query: {'custId': custId},
      );
      return (res.data ?? [])
          .whereType<Map<String, dynamic>>()
          .map(WorkOrder.fromJson)
          .toList();
    } on DioException {
      return null;
    }
  }

  /// Delegates to AccountRepository.garage (same call, same params).
  @override
  Future<List<GarageCar>> garage(int userId) =>
      AccountRepository(_api).garage(userId);

  @override
  Future<LiveTrackingDetails?> details(String jobOrderGuid) async {
    try {
      final res = await _api.get<Map<String, dynamic>>(
        detailsPath,
        query: {'guid': jobOrderGuid},
      );
      final data = res.data;
      return res.statusCode == 200 && data != null
          ? LiveTrackingDetails.fromJson(data)
          : null;
    } on DioException {
      return null;
    }
  }
}
