import 'dart:async';
import 'dart:io' show SocketException;

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';

/// True when [error] means the device never reached the server (no
/// network, DNS failure, refused connection, connect timeout) rather than
/// the server answering badly. Used to tell «لا يوجد اتصال بالإنترنت»
/// apart from a generic load failure.
bool isOfflineError(Object? error) {
  if (error is SocketException) return true;
  if (error is DioException) {
    return switch (error.type) {
      DioExceptionType.connectionError ||
      DioExceptionType.connectionTimeout => true,
      DioExceptionType.unknown => error.error is SocketException,
      _ => false,
    };
  }
  return false;
}

/// Lightweight connectivity signal with no extra package: a Dio
/// interceptor that watches the app's own API traffic. Any answer from the
/// server means online; a connection-level failure ([isOfflineError])
/// means offline. Screens listen to [offline] to show the offline banner
/// and error state (State_Error board) and call [retry] to reload.
final class ConnectivityStatus extends Interceptor {
  ConnectivityStatus();

  /// The app-wide instance the ApiClient reports into.
  static final ConnectivityStatus instance = ConnectivityStatus();

  /// Whether the last request failed to reach the server.
  final ValueNotifier<bool> offline = ValueNotifier<bool>(false);

  /// Bumped by [retry]; screens key their content on it so their loads run
  /// again.
  final ValueNotifier<int> attempt = ValueNotifier<int>(0);

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    offline.value = false;
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (isOfflineError(err)) {
      offline.value = true;
    } else if (err.response != null) {
      offline.value = false;
    }
    handler.next(err);
  }

  /// Clears the offline flag and asks listening screens to load again; the
  /// next failed request sets it back.
  void retry() {
    offline.value = false;
    attempt.value++;
  }

  Future<void> Function()? _probe;
  Duration _every = const Duration(seconds: 15);
  Timer? _probeTimer;
  bool _probing = false;
  AppLifecycleListener? _lifecycle;

  /// While [offline], re-checks the connection every [every] and when the
  /// app comes back to the foreground, with [probe] (one small uncached
  /// GET). The first answer clears the banner and reloads the screens on
  /// their own — the user no longer has to find «إعادة المحاولة».
  void startAutoProbe(
    Future<void> Function() probe, {
    Duration every = const Duration(seconds: 15),
  }) {
    _probe = probe;
    _every = every;
    offline.removeListener(_onOfflineChanged);
    offline.addListener(_onOfflineChanged);
    _onOfflineChanged();
    try {
      _lifecycle ??= AppLifecycleListener(onResume: () {
        if (offline.value) unawaited(probeNow());
      });
    } catch (_) {
      // No binding (plain unit test): the timer alone.
    }
  }

  void _onOfflineChanged() {
    if (offline.value && _probe != null) {
      _probeTimer ??= Timer.periodic(_every, (_) => unawaited(probeNow()));
    } else {
      _probeTimer?.cancel();
      _probeTimer = null;
    }
  }

  /// One probe now (resume, timer). Back online → [retry] so every
  /// listening screen loads again.
  @visibleForTesting
  Future<void> probeNow() async {
    final probe = _probe;
    if (probe == null || _probing || !offline.value) return;
    _probing = true;
    var reached = false;
    try {
      await probe();
      reached = true;
    } on DioException catch (e) {
      // The server answered (4xx / 5xx): the connection is back.
      reached = e.response != null;
    } catch (_) {
      reached = false;
    } finally {
      _probing = false;
    }
    if (reached) retry();
  }

  /// Stops the auto-probe (tests).
  @visibleForTesting
  void stopAutoProbe() {
    offline.removeListener(_onOfflineChanged);
    _probeTimer?.cancel();
    _probeTimer = null;
    _probe = null;
    _lifecycle?.dispose();
    _lifecycle = null;
  }
}
