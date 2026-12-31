import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_10y.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'notifications.dart' show PushService;

/// What [LocalReminders.schedule] did.
enum ReminderResult {
  /// Scheduled: the phone will alert at the time.
  scheduled,

  /// The customer has notifications off for the app (or refused now).
  permissionDenied,

  /// The moment has already passed — nothing to schedule.
  tooLate,

  /// Not supported here (web, desktop, tests) or the plugin failed.
  unavailable,
}

/// Reminders the customer asked for, scheduled ON THIS PHONE with
/// flutter_local_notifications — no server, no calendar app, no share
/// sheet («ذكّرني قبل انتهاء العرض بيوم», car paperwork).
///
/// * Times are Riyadh wall-clock ([at] is read as Asia/Riyadh), whatever
///   the phone's own time zone is.
/// * Android: inexact alarms (`inexactAllowWhileIdle`) — no exact-alarm
///   permission; the system may deliver a few minutes late, fine for a
///   reminder. The boot receiver in AndroidManifest.xml restores them
///   after a restart.
/// * Each reminder has a stable string [key] → a stable notification id,
///   so scheduling the same key again REPLACES it (no duplicates) and
///   [cancel] removes it.
/// * The keys and times are kept in SharedPreferences so the UI can show
///   «سيتم تذكيرك ✓», and so [cancelWhere] can drop a user's reminders on
///   sign-out. Reminders are lost on uninstall (as is everything local).
abstract final class LocalReminders {
  static const _prefsKey = 'local_reminders_v1';

  /// Bumped on every change, so a mounted button can refresh its state.
  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  static FlutterLocalNotificationsPlugin get _plugin =>
      FlutterLocalNotificationsPlugin();

  static tz.Location? _riyadh;

  static bool get _supported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  static tz.Location get _zone {
    if (_riyadh == null) {
      tzdata.initializeTimeZones();
      _riyadh = tz.getLocation('Asia/Riyadh');
    }
    return _riyadh!;
  }

  /// Stable, positive 31-bit id for [key] (FNV-1a), kept in its own range
  /// (2^30 … 2^31-1) away from small fixed ids like the live notification.
  @visibleForTesting
  static int idFor(String key) {
    var h = 0x811c9dc5;
    for (final c in utf8.encode(key)) {
      h ^= c;
      h = (h * 0x01000193) & 0xFFFFFFFF;
    }
    return (h & 0x3FFFFFFF) | 0x40000000;
  }

  static Future<Map<String, String>> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) return {};
    try {
      final j = jsonDecode(raw);
      return j is Map<String, dynamic>
          ? {for (final e in j.entries) e.key: '${e.value}'}
          : {};
    } on FormatException {
      return {};
    }
  }

  static Future<void> _save(Map<String, String> all) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(all));
    changes.value++;
  }

  /// When [key] is set to fire (Riyadh wall-clock), or null — also null
  /// once that moment has passed.
  static Future<DateTime?> scheduledAt(String key) async {
    final at = DateTime.tryParse((await _load())[key] ?? '');
    if (at == null) return null;
    final now = tz.TZDateTime.now(_zone);
    final fire = tz.TZDateTime(_zone, at.year, at.month, at.day, at.hour, at.minute);
    return fire.isAfter(now) ? at : null;
  }

  /// Notifications allowed for this app — asking once if they are not
  /// (the same single system prompt the push primer uses).
  static Future<bool> _ensurePermission() async {
    if (await _allowed()) return true;
    await PushService.requestPermission();
    if (await _allowed()) return true;
    // Firebase never started on this phone: ask through the plugin.
    try {
      if (Platform.isAndroid) {
        return await _plugin
                .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin
                >()
                ?.requestNotificationsPermission() ??
            false;
      }
      return await _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, sound: true) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> _allowed() async {
    try {
      if (Platform.isAndroid) {
        return await _plugin
                .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin
                >()
                ?.areNotificationsEnabled() ??
            false;
      }
      final p = await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.checkPermissions();
      return p?.isEnabled ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Schedules [title]/[body] at [at] — read as RIYADH wall-clock (only its
  /// date, hour and minute are used). [route] is opened when it is tapped
  /// (an in-app path such as `/offers?slug=…`). The same [key] replaces
  /// any earlier reminder. [askPermission]: false for background
  /// re-scheduling (never prompt without a tap).
  static Future<ReminderResult> schedule({
    required String key,
    required DateTime at,
    required String title,
    required String body,
    String? route,
    bool askPermission = true,
  }) async {
    if (!_supported) return ReminderResult.unavailable;
    try {
      await PushService.ensureLocal();
      final fire = tz.TZDateTime(_zone, at.year, at.month, at.day, at.hour, at.minute);
      if (!fire.isAfter(tz.TZDateTime.now(_zone))) {
        await cancel(key);
        return ReminderResult.tooLate;
      }
      final ok = askPermission ? await _ensurePermission() : await _allowed();
      if (!ok) return ReminderResult.permissionDenied;
      const ch = PushService.remindersChannel;
      await _plugin.zonedSchedule(
        idFor(key),
        title,
        body,
        fire,
        NotificationDetails(
          android: AndroidNotificationDetails(
            ch.id,
            ch.name,
            channelDescription: ch.description,
            importance: Importance.high,
            priority: Priority.high,
            styleInformation: BigTextStyleInformation(body),
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentSound: true,
            interruptionLevel: InterruptionLevel.active,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: route,
      );
      final all = await _load();
      all[key] = DateTime(at.year, at.month, at.day, at.hour, at.minute)
          .toIso8601String();
      await _save(all);
      return ReminderResult.scheduled;
    } catch (e) {
      debugPrint('Reminder not scheduled ($key): $e');
      return ReminderResult.unavailable;
    }
  }

  /// Removes the reminder [key] (no-op when there is none).
  static Future<void> cancel(String key) async {
    if (!_supported) return;
    try {
      await PushService.ensureLocal();
      await _plugin.cancel(idFor(key));
    } catch (_) {}
    final all = await _load();
    if (all.remove(key) != null) await _save(all);
  }

  /// Removes every reminder whose key matches [test] (e.g. one user's car
  /// paperwork on sign-out).
  static Future<void> cancelWhere(bool Function(String key) test) async {
    final all = await _load();
    final keys = all.keys.where(test).toList();
    for (final k in keys) {
      await cancel(k);
    }
  }
}
