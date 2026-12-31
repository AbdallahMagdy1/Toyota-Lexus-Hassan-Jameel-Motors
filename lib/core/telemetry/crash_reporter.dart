import 'dart:convert' show utf8;
import 'dart:ui' show ErrorCallback, PlatformDispatcher;

import 'package:crypto/crypto.dart' show Hmac, sha256;
import 'package:flutter/foundation.dart';

import '../network/load_failure.dart';

/// Where crash reports go — the Firebase Crashlytics adapter in the app
/// (`firebase_telemetry.dart`), a fake in tests. Nothing here imports
/// Firebase, so the wiring is testable without a Firebase app.
abstract interface class CrashBackend {
  Future<void> setCollectionEnabled(bool enabled);
  Future<void> recordFlutterFatalError(FlutterErrorDetails details);
  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    required bool fatal,
    String? reason,
  });
  Future<void> setUserIdentifier(String identifier);
  Future<void> setCustomKey(String key, Object value);
}

/// A non-fatal «couldn't load» report: the failure kind and the endpoint
/// PATH only (no host, no query string, id-like segments masked).
final class LoadFailureReport implements Exception {
  const LoadFailureReport(this.kind, this.endpoint);

  final LoadFailureKind kind;
  final String endpoint;

  @override
  String toString() => 'LoadFailure(${kind.name}) $endpoint';
}

/// THE crash hook. Order in `main()` (see `runBrandedApp`):
/// 1. [installHandlers] — first, before anything that can throw; errors
///    raised before Firebase is up are held (a few) until [attach].
/// 2. [attach] the backend once Firebase is initialised; collection is off
///    in debug builds and on in release.
/// 3. [setUser] on every sign-in / sign-out — an opaque HMAC of the user
///    id, never the phone, national id or name.
abstract final class CrashReporter {
  static CrashBackend? _backend;
  static bool _collect = false;
  static bool _attached = false;
  static bool _installed = false;
  static FlutterExceptionHandler? _previousFlutter;
  static ErrorCallback? _previousPlatform;
  static final List<_Held> _held = [];
  static final Set<String> _reportedEndpoints = {};

  /// Errors kept until [attach] (startup crashes before Firebase is up).
  static const int maxHeld = 8;

  /// Mixed into the user-id hash so the id can't be looked up from a plain
  /// SHA-256 table. Override per build with `--dart-define`.
  static const String _pepper = String.fromEnvironment(
    'CRASH_ID_PEPPER',
    defaultValue: 'hj-crashlytics-v1',
  );

  /// Installs `FlutterError.onError` (→ fatal Flutter error) and
  /// `PlatformDispatcher.instance.onError` (→ fatal async error). The
  /// previous Flutter handler (the console dump) still runs.
  static void installHandlers() {
    if (_installed) return;
    _installed = true;
    _previousFlutter = FlutterError.onError;
    _previousPlatform = PlatformDispatcher.instance.onError;
    FlutterError.onError = (details) {
      (_previousFlutter ?? FlutterError.presentError)(details);
      _send(_Held.flutter(details));
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      final previous = _previousPlatform;
      if (previous != null) {
        previous(error, stack);
      } else if (!_collect) {
        // Debug / not attached: keep the error visible in the console.
        FlutterError.presentError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'platform dispatcher',
          ),
        );
      }
      _send(_Held.error(error, stack, fatal: true));
      return true;
    };
  }

  /// Connects [backend]. [collect] = false (debug builds) switches
  /// collection off and drops everything; true flushes the held errors.
  static Future<void> attach(
    CrashBackend backend, {
    required String brand,
    required String flavor,
    required bool collect,
  }) async {
    _backend = backend;
    _collect = collect;
    _attached = true;
    await _guard(() => backend.setCollectionEnabled(collect));
    if (!collect) {
      _held.clear();
      return;
    }
    await _guard(() => backend.setCustomKey('brand', brand));
    await _guard(() => backend.setCustomKey('flavor', flavor));
    final held = List.of(_held);
    _held.clear();
    for (final h in held) {
      await _deliver(backend, h);
    }
  }

  /// The signed-in user (null = signed out → the identifier is cleared).
  static Future<void> setUser(int? userId) async {
    final b = _backend;
    if (b == null || !_collect) return;
    await _guard(
      () => b.setUserIdentifier(
        userId == null || userId <= 0 ? '' : opaqueUserId(userId),
      ),
    );
  }

  /// HMAC-SHA256(pepper, user id), first 32 hex chars: stable per user so
  /// crashes group by «users affected», but not the id itself.
  static String opaqueUserId(int userId) => Hmac(
    sha256,
    utf8.encode(_pepper),
  ).convert(utf8.encode('uid:$userId')).toString().substring(0, 32);

  /// A non-fatal [LoadFailure] for [pathOrUrl], at most once per session
  /// per endpoint. 404 («not found») is an answer, not a failure: skipped.
  static void recordLoadFailure(LoadFailureKind kind, String pathOrUrl) {
    if (kind == LoadFailureKind.notFound) return;
    final endpoint = endpointKey(pathOrUrl);
    if (!_reportedEndpoints.add(endpoint)) return;
    _send(
      _Held.error(
        LoadFailureReport(kind, endpoint),
        StackTrace.current,
        fatal: false,
        reason: 'load_failure',
      ),
    );
  }

  /// A non-fatal report of something the app met but could not present
  /// (e.g. an unknown server status — OrderAnomalyTelemetry). [error] must
  /// carry no personal data; [reason] groups the reports.
  static void recordNonFatal(Object error, {required String reason}) => _send(
    _Held.error(error, StackTrace.current, fatal: false, reason: reason),
  );

  /// «https://api.x/api/Cars/Get/123456?phone=05…» → «/api/cars/get/:id».
  /// Host, query and fragment are dropped; a segment with 3+ digits, an
  /// «@», «=», or longer than 24 chars (a token, a VIN) becomes «:id».
  static String endpointKey(String pathOrUrl) {
    var path = pathOrUrl;
    final cut = path.indexOf(RegExp('[?#]'));
    if (cut >= 0) path = path.substring(0, cut);
    final uri = Uri.tryParse(path);
    if (uri != null && uri.hasScheme) path = uri.path;
    final segments = [
      for (final s in path.split('/'))
        if (s.isNotEmpty)
          RegExp(r'\d{3,}|[@=]').hasMatch(s) || s.length > 24
              ? ':id'
              : s.toLowerCase(),
    ];
    final key = '/${segments.join('/')}';
    return key.length > 100 ? key.substring(0, 100) : key;
  }

  static void _send(_Held h) {
    final b = _backend;
    if (_attached) {
      if (b != null && _collect) _deliver(b, h);
      return;
    }
    if (_held.length < maxHeld) _held.add(h);
  }

  static Future<void> _deliver(CrashBackend b, _Held h) => _guard(() {
    final details = h.details;
    if (details != null) return b.recordFlutterFatalError(details);
    return b.recordError(h.error!, h.stack, fatal: h.fatal, reason: h.reason);
  });

  /// Crash reporting must never itself crash the app.
  static Future<void> _guard(Future<void> Function() f) async {
    try {
      await f();
    } catch (_) {}
  }

  /// Restores the handlers that were there before [installHandlers] and
  /// forgets the backend (tests).
  @visibleForTesting
  static void reset() {
    if (_installed) {
      FlutterError.onError = _previousFlutter;
      PlatformDispatcher.instance.onError = _previousPlatform;
    }
    _installed = false;
    _previousFlutter = null;
    _previousPlatform = null;
    _backend = null;
    _collect = false;
    _attached = false;
    _held.clear();
    _reportedEndpoints.clear();
  }
}

final class _Held {
  _Held.flutter(FlutterErrorDetails this.details)
    : error = null,
      stack = null,
      fatal = true,
      reason = null;
  _Held.error(Object this.error, this.stack, {required this.fatal, this.reason})
    : details = null;

  final FlutterErrorDetails? details;
  final Object? error;
  final StackTrace? stack;
  final bool fatal;
  final String? reason;
}
