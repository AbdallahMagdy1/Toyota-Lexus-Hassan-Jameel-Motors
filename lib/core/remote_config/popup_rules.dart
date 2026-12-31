import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'remote_config.dart';
import 'remote_config_rules.dart';

/// What the app already knows about the person (docs/REMOTE_CONFIG_SPEC.md
/// §3.4, audience). Nothing here leaves the device.
final class PopupAudienceContext {
  const PopupAudienceContext({
    required this.signedIn,
    this.carModels = const {},
    this.cityId,
    required this.brand,
    required this.platform,
    required this.appVersion,
  });

  /// true = registered, false = guest.
  final bool signedIn;

  /// Lower-cased model / group names of the garage cars (both languages).
  final Set<String> carModels;
  final String? cityId;
  final String brand;
  final String platform;
  final String appVersion;
}

bool audienceMatches(PopupAudience a, PopupAudienceContext c) {
  switch (a.segment) {
    case AudienceSegment.guest when c.signedIn:
      return false;
    case AudienceSegment.registered when !c.signedIn:
      return false;
    default:
  }
  if (a.brands.isNotEmpty && !a.brands.contains(c.brand)) return false;
  if (a.platforms.isNotEmpty && !a.platforms.contains(c.platform)) return false;
  if (a.minAppVersion != null &&
      compareVersions(c.appVersion, a.minAppVersion!) < 0) {
    return false;
  }
  if (a.cities.isNotEmpty &&
      (c.cityId == null || !a.cities.contains(c.cityId!.toLowerCase()))) {
    return false;
  }
  if (a.carModels.isNotEmpty) {
    final hit = a.carModels.any(
      (m) => c.carModels.any((mine) => mine == m || mine.contains(m)),
    );
    if (!hit) return false;
  }
  return true;
}

/// Per-device frequency caps (§3.4 rule 7), persisted in SharedPreferences.
/// `every_launch` also needs the launch's own memory ([shownThisLaunch]).
final class PopupFrequencyStore {
  PopupFrequencyStore(this._prefs);

  final SharedPreferences _prefs;
  static const _key = 'hj_rc_popups';

  /// Ids shown since this launch began (memory only).
  final Set<String> shownThisLaunch = {};

  Map<String, dynamic> _read() {
    try {
      final raw = _prefs.getString(_key);
      return raw == null ? {} : (jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return {};
    }
  }

  int shownCount(String id) => ((_read()[id] as Map?)?['n'] as int?) ?? 0;

  String? lastDay(String id) => (_read()[id] as Map?)?['d'] as String?;

  bool allowed(RemotePopup p, DateTime now) {
    if (shownCount(p.id) >= p.cap) return false;
    return switch (p.frequency) {
      PopupFrequency.once => shownCount(p.id) == 0,
      PopupFrequency.oncePerDay => lastDay(p.id) != riyadhDay(now),
      PopupFrequency.everyLaunch => !shownThisLaunch.contains(p.id),
    };
  }

  Future<void> recordShown(RemotePopup p, DateTime now) async {
    shownThisLaunch.add(p.id);
    final all = _read();
    final e = (all[p.id] as Map?) ?? {};
    all[p.id] = {'n': ((e['n'] as int?) ?? 0) + 1, 'd': riyadhDay(now)};
    // Forget popups no longer in any config after 60 entries.
    if (all.length > 60) all.remove(all.keys.first);
    await _prefs.setString(_key, jsonEncode(all));
  }
}

/// The ordered candidates for [screen] at [now] (§3.4 rules 1–2): in their
/// window, for this audience, allowed here and under their caps; highest
/// priority first, then the newest start, then the id.
List<RemotePopup> popupCandidates(
  RemoteConfig config, {
  required DateTime now,
  required String screen,
  required PopupAudienceContext audience,
  required PopupFrequencyStore store,
}) {
  final list = [
    for (final p in config.popups)
      if (p.schedule.activeAt(now) &&
          p.screens.contains(screen) &&
          audienceMatches(p.audience, audience) &&
          store.allowed(p, now))
        p,
  ];
  list.sort((a, b) {
    final byPriority = b.priority.compareTo(a.priority);
    if (byPriority != 0) return byPriority;
    final byStart = b.schedule.start.compareTo(a.schedule.start);
    if (byStart != 0) return byStart;
    return a.id.compareTo(b.id);
  });
  return list;
}
