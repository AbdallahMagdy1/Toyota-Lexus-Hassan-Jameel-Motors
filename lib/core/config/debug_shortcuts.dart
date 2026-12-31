import 'package:flutter/foundation.dart';

/// Debug-only conveniences (server-echoed dev OTP, the launch-route
/// argument, the API recorder, demo playback on a device) are NEVER live in
/// a release build. Every such shortcut reads through here;
/// test/policy/debug_shortcuts_policy_test.dart keeps it that way.
abstract final class DebugShortcuts {
  /// False in every release build (const, so the shortcut code is
  /// tree-shaken out of it).
  static const bool enabled = !kReleaseMode;

  /// [value] in debug / profile builds, always null in release. A server
  /// that ever echoes `devOtp` in production must not show it: anyone
  /// typing a victim's number would see their code.
  static T? debugOnly<T>(T? value, {bool release = kReleaseMode}) {
    if (release) return null;
    assert(
      !kReleaseMode,
      'DebugShortcuts.debugOnly must never yield a value in release',
    );
    return value;
  }
}
