import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// The campaign that brought the user in (MARKETING_TRACKING.md §3): the
/// `utm_*` (and ad click-id) parameters of the last incoming deep link,
/// kept for [ttl] and attached to every marketing event meanwhile.
///
/// Last touch wins: a new link carrying any campaign parameter replaces the
/// stored set (and restarts the 30 days); a link without one changes
/// nothing.
final class MarketingAttribution {
  MarketingAttribution(this._prefs, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final SharedPreferences _prefs;
  final DateTime Function() _clock;

  /// How long a captured campaign stays attached.
  static const ttl = Duration(days: 30);

  /// The parameters read from a link (the website's own set).
  static const keys = [
    'utm_source',
    'utm_medium',
    'utm_campaign',
    'utm_term',
    'utm_content',
    'gclid',
    'fbclid',
    'ScCid',
  ];

  /// Longest value kept per parameter.
  static const maxValue = 100;

  static const _kStore = 'hj_mkt_attribution';

  /// The live instance (set by Telemetry.startMarketing); the router feeds
  /// it every location it resolves.
  static MarketingAttribution? instance;

  /// Records the campaign parameters of [uri], if any. Never throws.
  void capture(Uri uri) {
    try {
      final q = uri.queryParameters;
      final found = <String, String>{};
      for (final k in keys) {
        final v = q[k]?.trim();
        if (v == null || v.isEmpty) continue;
        // A phone / ID pasted into a campaign field never leaves.
        final clean = v.replaceAll(RegExp(r'\d{6,}'), '').trim();
        if (clean.isEmpty) continue;
        found[k] = clean.length > maxValue
            ? clean.substring(0, maxValue)
            : clean;
      }
      if (found.isEmpty) return;
      _prefs.setString(
        _kStore,
        jsonEncode({'at': _clock().toUtc().toIso8601String(), 'params': found}),
      );
    } catch (_) {
      // Attribution must never break navigation.
    }
  }

  /// The stored campaign while it is younger than [ttl]; empty (and
  /// forgotten) once it has expired.
  Map<String, String> current() {
    final raw = _prefs.getString(_kStore);
    if (raw == null) return const {};
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final at = DateTime.parse(j['at'] as String);
      if (_clock().toUtc().difference(at) >= ttl) {
        _prefs.remove(_kStore);
        return const {};
      }
      return {
        for (final e in (j['params'] as Map<String, dynamic>).entries)
          if (keys.contains(e.key) && e.value is String)
            e.key: e.value as String,
      };
    } catch (_) {
      _prefs.remove(_kStore);
      return const {};
    }
  }
}
