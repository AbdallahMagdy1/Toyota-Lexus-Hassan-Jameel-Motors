import 'package:dio/dio.dart';

/// An expired or revoked session: the backend answers 401 to a call that
/// carried the user's Bearer token. The app then signs out once (the usual
/// sign-out cleanup) and opens sign-in with «انتهت الجلسة، سجّل الدخول
/// مجددًا». Public calls (no token: catalog, sign-in's own bad-password 401)
/// are left alone.
abstract final class SessionExpiry {
  static bool _handling = false;

  /// Set from the first 401 until the next sign-in: later 401s from calls
  /// already in flight do nothing (no loop, no second sign-out).
  static bool get handling => _handling;

  /// Wired in the injector: signs the session out.
  static void Function()? onExpired;

  /// Reports one expiry. Returns false when one is already being handled.
  static bool report() {
    if (_handling) return false;
    _handling = true;
    onExpired?.call();
    return true;
  }

  /// A new session began (signed in again).
  static void reset() => _handling = false;
}

/// Reports a 401 on an authenticated request to [SessionExpiry].
final class SessionExpiryInterceptor extends Interceptor {
  static bool _authenticated(RequestOptions o) {
    final h = o.headers['Authorization'];
    return h is String && h.startsWith('Bearer ');
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    if (response.statusCode == 401 && _authenticated(response.requestOptions)) {
      SessionExpiry.report();
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response?.statusCode == 401 && _authenticated(err.requestOptions)) {
      SessionExpiry.report();
    }
    handler.next(err);
  }
}
