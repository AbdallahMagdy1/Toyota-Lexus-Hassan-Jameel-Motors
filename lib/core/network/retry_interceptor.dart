import 'dart:io' show SocketException;

import 'package:dio/dio.dart';

/// Retries an idempotent GET once after a short pause when the connection
/// dropped (timeout, reset, no route) — a 1–2 s 4G gap used to become an
/// error screen. Writes (POST / PUT / DELETE) are never retried: a payment
/// or booking must not be sent twice. Streams (SSE) and cancelled requests
/// are left alone, and a server that answered (any status) is not retried.
final class RetryGetInterceptor extends Interceptor {
  RetryGetInterceptor(
    this._dio, {
    this.delay = const Duration(milliseconds: 800),
    Future<void> Function(Duration)? sleep,
  }) : _sleep = sleep ?? Future<void>.delayed;

  final Dio _dio;
  final Duration delay;
  final Future<void> Function(Duration) _sleep;

  static const _kRetried = 'hj_retried';

  /// Whether [err] is worth one more try.
  static bool retryable(DioException err) {
    final o = err.requestOptions;
    if (o.method.toUpperCase() != 'GET') return false;
    if (o.extra[_kRetried] == true) return false;
    if (o.responseType == ResponseType.stream) return false;
    if (o.cancelToken?.isCancelled ?? false) return false;
    if (err.response != null) return false;
    return switch (err.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.connectionError => true,
      DioExceptionType.unknown => err.error is SocketException,
      _ => false,
    };
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (!retryable(err)) {
      handler.next(err);
      return;
    }
    await _sleep(delay);
    final o = err.requestOptions;
    if (o.cancelToken?.isCancelled ?? false) {
      handler.next(err);
      return;
    }
    o.extra[_kRetried] = true;
    try {
      handler.resolve(await _dio.fetch<dynamic>(o));
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}
