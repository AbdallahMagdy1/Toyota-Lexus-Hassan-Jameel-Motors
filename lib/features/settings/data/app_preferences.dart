import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/platform/haptics.dart';

/// Notification categories the user can switch on or off. Each one maps to
/// an Android channel (so the OS settings show the same list) and to a
/// server-side preference key (the backend must stop sending a category the
/// user turned off — see the API notes in the review doc).
enum NotificationCategory {
  /// Booking confirmations, reminders, car stage in the workshop, car ready.
  service('service_updates'),

  /// Invoices, payment links, payment results.
  payments('payments'),

  /// Car orders, finance requests, parts orders, complaints.
  orders('orders'),

  /// Offers, new models, campaigns. Off until the user opts in (PDPL).
  marketing('marketing');

  const NotificationCategory(this.channelId);

  /// Android notification channel id (also sent as `android_channel_id`
  /// by the backend for pushes in this category).
  final String channelId;

  /// Safety recalls are not a category here: they always arrive.
  bool get defaultOn => this != NotificationCategory.marketing;
}

/// How long the app may sit in the background before Face ID is asked again.
enum LockTimeout {
  immediately(Duration.zero),
  oneMinute(Duration(minutes: 1)),
  fiveMinutes(Duration(minutes: 5)),
  fifteenMinutes(Duration(minutes: 15));

  const LockTimeout(this.duration);
  final Duration duration;
}

final class AppPreferencesState extends Equatable {
  const AppPreferencesState({
    required this.lockEnabled,
    required this.lockTimeout,
    required this.privacyShield,
    required this.haptics,
    required this.liveActivities,
    required this.categories,
    required this.lockPromptShown,
    required this.pushPrimerShown,
    this.glassNav = true,
    this.seasonReminders = true,
  });

  /// «تذكيرات الموسم» under the maintenance category (usage profiles).
  final bool seasonReminders;

  /// Mockup "زجاج سائل | كلاسيكي": Liquid Glass navigation layer (blurred,
  /// translucent) vs the classic solid bar.
  final bool glassNav;

  final bool lockEnabled;
  final LockTimeout lockTimeout;

  /// Covers the app with the brand screen in the app switcher.
  final bool privacyShield;
  final bool haptics;

  /// Live Activity (iOS) / live progress notification (Android) while the
  /// car is in the workshop.
  final bool liveActivities;
  final Map<NotificationCategory, bool> categories;

  /// One-time post-sign-in prompts.
  final bool lockPromptShown;
  final bool pushPrimerShown;

  bool isOn(NotificationCategory c) => categories[c] ?? c.defaultOn;

  AppPreferencesState copyWith({
    bool? lockEnabled,
    LockTimeout? lockTimeout,
    bool? privacyShield,
    bool? haptics,
    bool? liveActivities,
    Map<NotificationCategory, bool>? categories,
    bool? lockPromptShown,
    bool? pushPrimerShown,
    bool? glassNav,
    bool? seasonReminders,
  }) =>
      AppPreferencesState(
        lockEnabled: lockEnabled ?? this.lockEnabled,
        lockTimeout: lockTimeout ?? this.lockTimeout,
        privacyShield: privacyShield ?? this.privacyShield,
        haptics: haptics ?? this.haptics,
        liveActivities: liveActivities ?? this.liveActivities,
        categories: categories ?? this.categories,
        lockPromptShown: lockPromptShown ?? this.lockPromptShown,
        pushPrimerShown: pushPrimerShown ?? this.pushPrimerShown,
        glassNav: glassNav ?? this.glassNav,
        seasonReminders: seasonReminders ?? this.seasonReminders,
      );

  @override
  List<Object?> get props => [
        lockEnabled,
        lockTimeout,
        privacyShield,
        haptics,
        liveActivities,
        categories,
        lockPromptShown,
        pushPrimerShown,
        glassNav,
        seasonReminders,
      ];
}

/// Device-level preferences (security, feedback, notifications, live
/// surfaces). App-lifetime singleton in DI; the Settings screen is its UI.
final class AppPreferences extends Cubit<AppPreferencesState> {
  AppPreferences(this._prefs) : super(_read(_prefs)) {
    Haptics.enabled = state.haptics;
  }

  final SharedPreferences _prefs;

  static const _kLock = 'hj_lock_enabled';
  static const _kLockTimeout = 'hj_lock_timeout';
  static const _kShield = 'hj_privacy_shield';
  static const _kHaptics = 'hj_haptics';
  static const _kLive = 'hj_live_activities';
  static const _kLockPrompt = 'hj_lock_prompt_shown';
  static const _kPushPrimer = 'hj_push_primer_shown';
  static const _kGlass = 'hj_glass_nav';
  static const _kSeason = 'hj_notif_season';
  static String _kCat(NotificationCategory c) => 'hj_notif_${c.name}';

  static AppPreferencesState _read(SharedPreferences p) => AppPreferencesState(
        lockEnabled: p.getBool(_kLock) ?? false,
        lockTimeout: LockTimeout.values.firstWhere(
          (t) => t.name == p.getString(_kLockTimeout),
          orElse: () => LockTimeout.oneMinute,
        ),
        privacyShield: p.getBool(_kShield) ?? true,
        haptics: p.getBool(_kHaptics) ?? true,
        liveActivities: p.getBool(_kLive) ?? true,
        categories: {
          for (final c in NotificationCategory.values)
            c: p.getBool(_kCat(c)) ?? c.defaultOn,
        },
        lockPromptShown: p.getBool(_kLockPrompt) ?? false,
        pushPrimerShown: p.getBool(_kPushPrimer) ?? false,
        glassNav: p.getBool(_kGlass) ?? true,
        seasonReminders: p.getBool(_kSeason) ?? true,
      );

  void setLockEnabled(bool v) {
    _prefs.setBool(_kLock, v);
    emit(state.copyWith(lockEnabled: v));
  }

  void setLockTimeout(LockTimeout v) {
    _prefs.setString(_kLockTimeout, v.name);
    emit(state.copyWith(lockTimeout: v));
  }

  void setPrivacyShield(bool v) {
    _prefs.setBool(_kShield, v);
    emit(state.copyWith(privacyShield: v));
  }

  void setHaptics(bool v) {
    _prefs.setBool(_kHaptics, v);
    Haptics.enabled = v;
    emit(state.copyWith(haptics: v));
  }

  void setGlassNav(bool v) {
    _prefs.setBool(_kGlass, v);
    emit(state.copyWith(glassNav: v));
  }

  void setLiveActivities(bool v) {
    _prefs.setBool(_kLive, v);
    emit(state.copyWith(liveActivities: v));
  }

  void setSeasonReminders(bool v) {
    _prefs.setBool(_kSeason, v);
    emit(state.copyWith(seasonReminders: v));
  }

  void setCategory(NotificationCategory c, bool v) {
    _prefs.setBool(_kCat(c), v);
    emit(state.copyWith(categories: {...state.categories, c: v}));
  }

  void markLockPromptShown() {
    _prefs.setBool(_kLockPrompt, true);
    emit(state.copyWith(lockPromptShown: true));
  }

  void markPushPrimerShown() {
    _prefs.setBool(_kPushPrimer, true);
    emit(state.copyWith(pushPrimerShown: true));
  }

  /// Sign-out: the next person on this phone starts without the previous
  /// user's lock (their Face ID would not be the new user's anyway).
  void resetForSignOut() {
    _prefs
      ..remove(_kLock)
      ..remove(_kLockPrompt);
    emit(state.copyWith(lockEnabled: false, lockPromptShown: false));
  }
}
