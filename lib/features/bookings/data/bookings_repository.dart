import 'package:dio/dio.dart';

import '../../../core/constants/api_paths.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/load_failure.dart';
import '../domain/booking.dart';

/// «حجوزاتي»: offer and maintenance bookings with their tracking (the same
/// procedures as the website's /booking/{guid} page). Until the API and
/// dashboard migration 1041 are live the list answers 404 or empty: that
/// reads as «no bookings», never as an error.
final class BookingsRepository {
  BookingsRepository(this._api);

  final ApiClient _api;

  /// GET /api/app/bookings?userId=&custId= (last 12 months, newest first).
  /// [strict]: a dropped connection / 5xx throws [LoadFailure] (the list
  /// screen's error + retry); lenient callers get an empty list.
  Future<List<Booking>> mine({
    int? userId,
    String? custId,
    bool strict = false,
  }) => guardRead(strict: strict, fallback: const <Booking>[], () async {
    final uid = (userId ?? 0) > 0 ? userId : null;
    final cid = (custId ?? '').trim().isEmpty ? null : custId!.trim();
    if (uid == null && cid == null) return const <Booking>[];
    final res = await _api.get<dynamic>(
      ApiPaths.bookings,
      query: {'userId': ?uid, 'custId': ?cid},
    );
    throwIfFailed(res.statusCode);
    final d = res.data;
    return (d is List ? d : const [])
        .whereType<Map<String, dynamic>>()
        .map(Booking.fromJson)
        .where((b) => b.guid.isNotEmpty)
        .toList();
  });

  /// GET /api/app/bookings/{guid}. Throws [LoadFailure]: notFound for an
  /// unknown booking, network / server when it could not load.
  Future<BookingDetail> track(String guid) async {
    final detail = await guardRead<BookingDetail?>(
      strict: true,
      notFoundIsEmpty: false,
      fallback: null,
      () async {
        final res = await _api.get<dynamic>(
          '${ApiPaths.bookings}/${Uri.encodeComponent(guid.trim())}',
        );
        throwIfFailed(res.statusCode);
        final d = res.data;
        if (d is! Map<String, dynamic> || d['booking'] is! Map) {
          throw const LoadFailure(LoadFailureKind.notFound);
        }
        return BookingDetail.fromJson(d);
      },
    );
    if (detail == null) throw const LoadFailure(LoadFailureKind.notFound);
    return detail;
  }

  /// POST /api/app/bookings/{guid}/cancel with an optional reason. Any
  /// failure comes back as `ok: false` (no error text).
  Future<BookingCancelResult> cancel(String guid, {String? reason}) async {
    final why = (reason ?? '').trim();
    try {
      final res = await _api.post<dynamic>(
        '${ApiPaths.bookings}/${Uri.encodeComponent(guid.trim())}/cancel',
        body: {'reason': why.isEmpty ? null : why},
      );
      final d = res.data;
      final code = res.statusCode ?? 0;
      if (code >= 200 && code < 300 && d is Map<String, dynamic>) {
        return BookingCancelResult.fromJson(d);
      }
      return const BookingCancelResult(ok: false);
    } on DioException {
      return const BookingCancelResult(ok: false);
    }
  }
}
