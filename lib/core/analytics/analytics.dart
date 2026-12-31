import 'package:flutter/foundation.dart';

import '../remote_config/remote_flags.dart';

/// Where events go once the owner picks an analytics SDK (backlog r31 #30):
/// one adapter class implementing this, assigned to [Analytics.sink] at
/// start-up. Until then nothing is sent anywhere.
abstract interface class AnalyticsSink {
  void log(String event, Map<String, Object> props);
}

/// The SDK's own collection switch (Firebase
/// `setAnalyticsCollectionEnabled` + Consent Mode): follows the user's
/// consent, so nothing — not even automatic events — is collected before
/// the user agrees (Saudi PDPL).
abstract interface class AnalyticsCollection {
  Future<void> setCollectionEnabled(bool enabled);
}

/// THE event helper (backlog r31 #22 / #23 / #30). Call sites name the
/// funnel step and a few non-personal properties; this class decides
/// whether anything leaves the device:
/// - `FeatureFlags.analytics` (on: Firebase Analytics, owner 2026-10-31),
///   read through [RemoteFlags] so the control panel can switch it off;
/// - the user must have opted in ([consented]: the one-time consent card
///   or Settings › Privacy «مشاركة بيانات الاستخدام») — EVERY event;
/// - no phone, ID, VIN, plate, name or e-mail ever goes out: such keys are
///   dropped, and so is any value that looks like a phone / ID number.
abstract final class Analytics {
  /// The SDK adapter; null = no SDK yet.
  static AnalyticsSink? sink;

  /// The website's first-party endpoint (MarketingTrackingSink), beside
  /// [sink]; null = not started. Gets the same consented events (with
  /// order ids kept); it applies its own switch (`marketingTracking`).
  static AnalyticsSink? marketing;

  /// The SDK's collection switch; null = no SDK yet.
  static AnalyticsCollection? collection;

  /// The user's opt-in. Written through [setConsent] (AnalyticsConsentCubit).
  static bool consented = false;

  /// The event name screen views are sent under.
  static const screenViewEvent = 'screen_view';

  /// Records the user's answer and switches the SDK's collection to match
  /// (off unless the flag is on AND the user agreed). Never throws.
  static void setConsent(bool granted) {
    consented = granted;
    applyCollection();
  }

  /// Pushes the current consent to the SDK's collection switch.
  static Future<void> applyCollection() async {
    final c = collection;
    if (c == null) return;
    try {
      await c.setCollectionEnabled(
        (enabledOverride ?? RemoteFlags.isOn(RemoteFeature.analytics)) && consented,
      );
    } catch (_) {
      // Analytics must never break a flow.
    }
  }

  /// A screen view: [name] is a route name or pattern, never a concrete
  /// path (see ScreenViews).
  static void screen(String name) =>
      track(screenViewEvent, {'screen_name': name});

  /// Tests switch the hook on without the compile-time flag.
  @visibleForTesting
  static bool? enabledOverride;

  static bool get _flagOn =>
      enabledOverride ?? RemoteFlags.isOn(RemoteFeature.analytics);

  static bool get enabled => _flagOn && consented && sink != null;

  static const _personalKeys = {
    'phone', 'mobile', 'email', 'name', 'firstname', 'lastname', //
    'vin', 'plate', 'plateno', 'nationalid', 'idnumber', 'iqama', 'custid',
    'userid', 'iban',
  };

  static final _longDigits = RegExp(r'\d{7,}');

  /// Keys whose value is a reference number, not a person: kept for the
  /// marketing endpoint (CAPI needs the order id, parts the part number)
  /// even when long.
  static const referenceKeys = {'order_id', 'part_no'};

  /// [props] without anything personal; values are kept short.
  /// [keepReferences]: [referenceKeys] skip the long-number rule.
  @visibleForTesting
  static Map<String, Object> scrub(
    Map<String, Object?> props, {
    bool keepReferences = false,
  }) {
    final out = <String, Object>{};
    props.forEach((k, v) {
      if (v == null) return;
      if (_personalKeys.contains(k.toLowerCase().replaceAll('_', ''))) return;
      if (v is String) {
        final ref = keepReferences && referenceKeys.contains(k);
        if (!ref && _longDigits.hasMatch(v.replaceAll(RegExp(r'[\s+-]'), ''))) {
          return;
        }
        out[k] = v.length > 64 ? v.substring(0, 64) : v;
      } else if (v is num || v is bool) {
        out[k] = v;
      }
    });
    return out;
  }

  /// Logs [event] («booking_submit», «tracking_open» …) with [props] when
  /// analytics is on and consented; a no-op otherwise. Never throws.
  static void track(String event, [Map<String, Object?> props = const {}]) {
    if (enabled) {
      try {
        sink!.log(event, scrub(props));
      } catch (_) {
        // Analytics must never break a flow.
      }
    }
    final m = marketing;
    if (m != null && _flagOn && consented) {
      try {
        m.log(event, scrub(props, keepReferences: true));
      } catch (_) {
        // Neither may marketing tracking.
      }
    }
  }
}
