import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/debug_shortcuts.dart';

/// SharedPreferences facade. Mirrors the website's localStorage keys
/// (hj_lang, hj_theme, user) so the mental model stays identical.
///
/// The signed-in user (and, once the backend issues them, the session
/// tokens) live in the iOS Keychain / Android Keystore-backed storage, never
/// in plain SharedPreferences. They are read once at startup into memory so
/// [user] stays synchronous for the router and the AuthBloc.
final class LocalStore {
  LocalStore(this._prefs, {FlutterSecureStorage? secure, Map<String, dynamic>? user})
      : _secure = secure ?? _secureStorage,
        _user = user;

  final SharedPreferences _prefs;
  final FlutterSecureStorage _secure;
  Map<String, dynamic>? _user;

  static const _secureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    // Readable after the first unlock (push handlers, widgets refresh) and
    // never migrated to another device through a backup.
    iOptions: IOSOptions(
        accessibility: KeychainAccessibility.first_unlock_this_device),
  );

  static const _kInstalled = 'hj_installed';

  /// Loads the secure session and migrates the old plaintext copy.
  static Future<LocalStore> create(SharedPreferences prefs) async {
    const secure = _secureStorage;
    // Keychain items survive an uninstall on iOS: a fresh install must not
    // come back already signed in as the previous owner of the phone.
    if (!(prefs.getBool(_kInstalled) ?? false)) {
      try {
        await secure.deleteAll();
      } catch (_) {}
      await prefs.setBool(_kInstalled, true);
    }

    Map<String, dynamic>? user;
    try {
      user = _decode(await secure.read(key: _kUser));
    } catch (_) {}

    // Pre-6.1 builds kept the user JSON in SharedPreferences.
    final legacy = prefs.getString(_kUser);
    if (legacy != null) {
      if (user == null) {
        user = _decode(legacy);
        if (user != null) {
          try {
            await secure.write(key: _kUser, value: legacy);
          } catch (_) {}
        }
      }
      await prefs.remove(_kUser);
    }
    return LocalStore(prefs, secure: secure, user: user);
  }

  static Map<String, dynamic>? _decode(String? raw) {
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  static const _kLang = 'hj_lang';
  static const _kThemeMode = 'hj_theme'; // system | light | dark
  static const _kBrand = 'hj_brand'; // toyota | lexus
  static const _kThemesCache = 'hj_themes_cache'; // JSON list from /api/app/themes
  static const _kOnboardingDone = 'hj_onboarding_done';
  static const _kUser = 'hj_user'; // JSON UserDto, same as the website session

  String? get lang => _prefs.getString(_kLang);

  /// Debug builds only: a screen to open at launch, passed as the launch
  /// argument `-flutter.hj_debug_route /models` (App Store screenshots).
  String? get debugLaunchRoute {
    if (!DebugShortcuts.enabled) return null;
    final v = _prefs.get('hj_debug_route');
    return v is String && v.startsWith('/') ? v : null;
  }
  Future<void> setLang(String v) => _prefs.setString(_kLang, v);

  String? get themeMode => _prefs.getString(_kThemeMode);
  Future<void> setThemeMode(String v) => _prefs.setString(_kThemeMode, v);

  String? get brand => _prefs.getString(_kBrand);
  Future<void> setBrand(String v) => _prefs.setString(_kBrand, v);

  List<dynamic>? get themesCache {
    final raw = _prefs.getString(_kThemesCache);
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as List<dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> setThemesCache(List<dynamic> themes) =>
      _prefs.setString(_kThemesCache, jsonEncode(themes));

  bool get onboardingDone => _prefs.getBool(_kOnboardingDone) ?? false;
  Future<void> setOnboardingDone() => _prefs.setBool(_kOnboardingDone, true);

  /// Signature of the onboarding slides the user last saw (dashboard set).
  /// When the dashboard publishes a different set, onboarding shows again.
  static const _kOnboardingSlidesSig = 'hj_onboarding_slides_sig';
  String? get onboardingSlidesSig => _prefs.getString(_kOnboardingSlidesSig);
  Future<void> setOnboardingSlidesSig(String sig) =>
      _prefs.setString(_kOnboardingSlidesSig, sig);
  Future<void> resetOnboardingDone() => _prefs.setBool(_kOnboardingDone, false);

  // "Entered the app as guest" — persists so the welcome screen shows only
  // on the very first entry; cleared when a real account signs out.
  static const _kGuestMode = 'hj_guest_mode';

  bool get guestMode => _prefs.getBool(_kGuestMode) ?? false;
  Future<void> setGuestMode(bool v) => _prefs.setBool(_kGuestMode, v);

  Map<String, dynamic>? get user => _user;

  Future<void> setUser(Map<String, dynamic> u) async {
    _user = u;
    try {
      await _secure.write(key: _kUser, value: jsonEncode(u));
    } catch (_) {
      // Keychain unavailable (rare: device locked during a background
      // task). The in-memory session still works for this run.
    }
  }

  Future<void> clearUser() async {
    _user = null;
    try {
      await _secure.delete(key: _kUser);
    } catch (_) {}
  }

  /// Everything that belongs to the person who just signed out. Language,
  /// theme and onboarding stay: they belong to the phone, not the account.
  Future<void> clearPersonalData() async {
    for (final k in [
      _kFavorites,
      _kCart,
      _kPartsCart,
      _kPendingCarPurchase,
      'hj_active_car_vin',
      'app_notifications',
      'app_notifications_unread',
      // The phone typed on the last complaint (PDPL: personal data of the
      // account that signed out; complaints_repository._phoneKey).
      'hj_complaint_phone',
    ]) {
      await _prefs.remove(k);
    }
    for (final k in _prefs.getKeys().where((k) => k.startsWith('home_state_'))) {
      await _prefs.remove(k);
    }
  }

  static const _kFavorites = 'hj_favorites'; // car slugs
  static const _kCart = 'hj_cart'; // car slugs

  List<String> get favorites => _prefs.getStringList(_kFavorites) ?? const [];
  Future<void> setFavorites(List<String> v) =>
      _prefs.setStringList(_kFavorites, v);

  List<String> get cart => _prefs.getStringList(_kCart) ?? const [];
  Future<void> setCart(List<String> v) => _prefs.setStringList(_kCart, v);

  static const _kPartsCart = 'hj_parts_cart'; // spare-part cart lines (json)

  List<String> get partsCart => _prefs.getStringList(_kPartsCart) ?? const [];
  Future<void> setPartsCart(List<String> v) =>
      _prefs.setStringList(_kPartsCart, v);

  // Pending car-purchase continuation (post-deposit) — the deposit's
  // OrderGUID + car name, so the "complete your purchase" flow stays
  // reachable after the app is closed (website: /car/complete/{orderGuid}).
  static const _kPendingCarPurchase = 'hj_pending_car_purchase';

  Map<String, dynamic>? get pendingCarPurchase {
    final raw = _prefs.getString(_kPendingCarPurchase);
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> setPendingCarPurchase({required String guid, String? carName}) =>
      _prefs.setString(_kPendingCarPurchase,
          jsonEncode({'guid': guid, 'carName': carName}));

  Future<void> clearPendingCarPurchase() async {
    await _prefs.remove(_kPendingCarPurchase);
  }
}
