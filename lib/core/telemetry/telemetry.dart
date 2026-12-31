import 'dart:async';
import 'dart:io' show Platform;

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show appFlavor;
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/account/domain/order_anomalies.dart';
import '../../features/auth/bloc/auth_bloc.dart';
import '../analytics/analytics.dart';
import '../constants/api_paths.dart';
import '../network/load_failure.dart';
import '../remote_config/remote_flags.dart';
import 'analytics_consent.dart';
import 'crash_reporter.dart';
import 'firebase_telemetry.dart';
import 'marketing_attribution.dart';
import 'marketing_sink.dart';
import 'order_anomaly_telemetry.dart';

/// Start-up wiring for crash reports + consented analytics (called from
/// `runBrandedApp`, after [CrashReporter.installHandlers] and DI).
abstract final class Telemetry {
  static final List<StreamSubscription<Object?>> _subs = [];

  /// Sign-in → the consent card's trigger and the crash user id. Sync and
  /// SDK-free, so it runs (and is tested) without Firebase.
  static void wire(AuthBloc auth, AnalyticsConsentCubit consent) {
    consent.recordLaunch();
    // Unknown order statuses / unmatched cars → consented non-fatals.
    OrderAnomalies.sink = const OrderAnomalyTelemetry();
    var wasSignedIn = auth.state.status == AuthStatus.authenticated;
    unawaited(CrashReporter.setUser(auth.state.user?.userId));
    _subs.add(
      auth.stream.listen((s) {
        final signedIn = s.status == AuthStatus.authenticated;
        if (signedIn && !wasSignedIn) consent.noteSignedIn();
        wasSignedIn = signedIn;
        unawaited(CrashReporter.setUser(s.user?.userId));
      }),
    );
  }

  /// Initialises Firebase (Android / iOS only) and connects Crashlytics
  /// and Analytics. Never throws, never blocks the first frame.
  static Future<void> start({required String brand, AuthBloc? auth}) async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) return;
    try {
      await Firebase.initializeApp();
    } catch (e) {
      debugPrint('Telemetry skipped: $e');
      return;
    }
    await CrashReporter.attach(
      FirebaseCrashBackend(),
      brand: brand,
      flavor: appFlavor ?? brand,
      // Debug builds never send crash reports.
      collect: !kDebugMode,
    );
    if (auth != null) await CrashReporter.setUser(auth.state.user?.userId);
    final sink = FirebaseAnalyticsSink();
    Analytics.sink = sink;
    Analytics.collection = sink;
    // Applies the stored consent (collection stays off without it).
    await Analytics.applyCollection();
  }

  /// The website marketing sink (MARKETING_TRACKING.md) beside Firebase:
  /// created on every platform, but it sends nothing unless the remote
  /// switch `marketingTracking` (default OFF) is on AND the user agreed.
  /// Never blocks the first frame.
  static void startMarketing({
    required String brand,
    required SharedPreferences prefs,
    required AuthBloc auth,
    required AnalyticsConsentCubit consent,
  }) {
    if (kIsWeb) return;
    final attribution = MarketingAttribution(prefs);
    MarketingAttribution.instance = attribution;
    final platform = defaultTargetPlatform == TargetPlatform.iOS
        ? 'ios'
        : 'android';
    final sink = MarketingTrackingSink(
      prefs: prefs,
      transport: DioMarketingTransport(
        ApiPaths.trackOrigin(brand),
        null,
        DioMarketingTransport.defaultUserAgent(platform),
      ),
      switchOn: () => RemoteFlags.isOn(RemoteFeature.marketingTracking),
      consented: () => consent.state.granted,
      attribution: attribution,
    )..start();
    Analytics.marketing = sink;
  }

  @visibleForTesting
  static Future<void> reset() async {
    final subs = List.of(_subs);
    _subs.clear();
    for (final s in subs) {
      await s.cancel();
    }
  }
}

/// Non-fatal crash report for a READ that failed (a [LoadFailure]): the
/// endpoint path only, once per session per endpoint (see
/// [CrashReporter.recordLoadFailure]). Writes are not reads: skipped.
final class LoadFailureTelemetry extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final o = err.requestOptions;
    if (o.method == 'GET' && err.type != DioExceptionType.cancel) {
      CrashReporter.recordLoadFailure(LoadFailure.fromDio(err).kind, o.path);
    }
    handler.next(err);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final o = response.requestOptions;
    final failure = LoadFailure.fromStatus(response.statusCode);
    if (failure != null && o.method == 'GET') {
      CrashReporter.recordLoadFailure(failure.kind, o.path);
    }
    handler.next(response);
  }
}
