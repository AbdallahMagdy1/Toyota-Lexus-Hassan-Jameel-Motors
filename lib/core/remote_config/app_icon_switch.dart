/// The occasion app-icon switch (REMOTE_CONFIG_SPEC §3.7.6) — API only.
///
/// Alternate home-screen icons must be bundled in the store build
/// (iOS `CFBundleAlternateIcons` in the AppIcon set, Android
/// `<activity-alias>` per icon) and need the owner's artwork; this build
/// bundles none, so [NoAppIconSwitch] is the only implementation and a
/// pack's `appIcon` is read and ignored. A later release adds a platform
/// channel implementation (iOS `setAlternateIconName`, Android
/// component enable/disable) behind this interface.
abstract interface class AppIconSwitch {
  /// Whether this device / build can switch icons at all.
  Future<bool> get supported;

  /// The alternate icons bundled in this build (keys a pack may name).
  Set<String> get bundled;

  /// Switches to [name] (one of [bundled]), or back to the default icon
  /// for null. iOS shows a system alert the app cannot suppress, so callers
  /// switch at most once per occasion, on a user-visible moment.
  Future<void> setIcon(String? name);
}

/// This build: no alternate icons are bundled.
final class NoAppIconSwitch implements AppIconSwitch {
  const NoAppIconSwitch();

  @override
  Future<bool> get supported async => false;

  @override
  Set<String> get bundled => const {};

  @override
  Future<void> setIcon(String? name) async {}
}
