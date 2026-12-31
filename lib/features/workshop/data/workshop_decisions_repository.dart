import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../domain/workshop_decision_models.dart';

/// Typed failure of a decision call — the UI maps each code to copy.
enum DecisionFailure { network, conflict, notFound, unknown }

/// Result of a load or a decision: the fresh snapshot, or a failure code.
typedef DecisionResult = ({WorkshopDecisions? data, DecisionFailure? failure});

/// Contract for the planned workshop-decision endpoints (not deployed yet —
/// see docs/integration/workshop_tracking_and_packages.md). Kept apart from
/// JobCardRepository so the existing job-card calls stay byte-for-byte
/// unchanged.
abstract interface class WorkshopDecisionsSource {
  Future<DecisionResult> load(String jobOrderGuid);

  /// [decision] `pending` is the undo.
  Future<DecisionResult> decide({
    required String jobOrderGuid,
    required String itemId,
    required ItemDecision decision,
  });
}

final class WorkshopDecisionsRepository implements WorkshopDecisionsSource {
  WorkshopDecisionsRepository(this._api);

  final ApiClient _api;

  static const path = '/api/app/jobcard/decisions';

  @override
  Future<DecisionResult> load(String jobOrderGuid) async {
    try {
      final res = await _api.get<Map<String, dynamic>>(
        path,
        query: {'guid': jobOrderGuid},
      );
      final data = res.data;
      if (res.statusCode == 200 && data != null) {
        return (data: WorkshopDecisions.fromJson(data), failure: null);
      }
      return (data: null, failure: DecisionFailure.unknown);
    } on DioException catch (e) {
      return (data: null, failure: _map(e));
    }
  }

  @override
  Future<DecisionResult> decide({
    required String jobOrderGuid,
    required String itemId,
    required ItemDecision decision,
  }) async {
    try {
      final res = await _api.post<Map<String, dynamic>>(
        path,
        body: {
          'guid': jobOrderGuid,
          'itemId': itemId,
          'decision': decision.wire,
        },
      );
      final data = res.data;
      if (res.statusCode == 200 && data != null) {
        return (data: WorkshopDecisions.fromJson(data), failure: null);
      }
      return (data: null, failure: DecisionFailure.unknown);
    } on DioException catch (e) {
      return (data: null, failure: _map(e));
    }
  }

  static DecisionFailure _map(DioException e) =>
      switch (e.response?.statusCode) {
        null => DecisionFailure.network,
        404 => DecisionFailure.notFound,
        409 => DecisionFailure.conflict,
        _ => DecisionFailure.unknown,
      };
}
