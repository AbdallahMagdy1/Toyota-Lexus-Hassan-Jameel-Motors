import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import '../analytics/analytics.dart';
import 'crash_reporter.dart';

/// Firebase Crashlytics behind [CrashBackend]. The only file that talks to
/// the Crashlytics SDK.
final class FirebaseCrashBackend implements CrashBackend {
  FirebaseCrashBackend([FirebaseCrashlytics? instance])
    : _c = instance ?? FirebaseCrashlytics.instance;

  final FirebaseCrashlytics _c;

  @override
  Future<void> setCollectionEnabled(bool enabled) =>
      _c.setCrashlyticsCollectionEnabled(enabled);

  @override
  Future<void> recordFlutterFatalError(FlutterErrorDetails details) =>
      _c.recordFlutterFatalError(details);

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    required bool fatal,
    String? reason,
  }) => _c.recordError(error, stack, fatal: fatal, reason: reason);

  @override
  Future<void> setUserIdentifier(String identifier) =>
      _c.setUserIdentifier(identifier);

  @override
  Future<void> setCustomKey(String key, Object value) =>
      _c.setCustomKey(key, value);
}

/// Firebase Analytics behind [AnalyticsSink] / [AnalyticsCollection]. The
/// only file that talks to the Analytics SDK. Events arrive already
/// scrubbed by [Analytics.track]; `screen_view` maps to logScreenView.
final class FirebaseAnalyticsSink
    implements AnalyticsSink, AnalyticsCollection {
  FirebaseAnalyticsSink([FirebaseAnalytics? instance])
    : _a = instance ?? FirebaseAnalytics.instance;

  final FirebaseAnalytics _a;

  @override
  void log(String event, Map<String, Object> props) {
    if (event == Analytics.screenViewEvent) {
      final name = props['screen_name'];
      if (name is String) {
        _a.logScreenView(screenName: name, screenClass: name).ignore();
      }
      return;
    }
    // Firebase params take String / num only.
    _a
        .logEvent(
          name: event,
          parameters: {
            for (final e in props.entries)
              e.key: e.value is bool ? (e.value as bool ? 1 : 0) : e.value,
          },
        )
        .ignore();
  }

  @override
  Future<void> setCollectionEnabled(bool enabled) async {
    // Consent Mode v2: analytics storage follows the user's answer; ad
    // storage / ad signals stay denied (the app runs no ads).
    await _a.setConsent(
      analyticsStorageConsentGranted: enabled,
      adStorageConsentGranted: false,
      adUserDataConsentGranted: false,
      adPersonalizationSignalsConsentGranted: false,
    );
    await _a.setAnalyticsCollectionEnabled(enabled);
  }
}
