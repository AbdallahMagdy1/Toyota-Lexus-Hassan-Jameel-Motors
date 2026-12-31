import 'package:flutter/foundation.dart';

/// When the data a tab shows was last fetched from the server (backlog r31
/// #29). Screens that paint from a cache (the SWR disk cache, the last home
/// payload) read it to say «آخر تحديث 10:42» under the offline banner, so a
/// days-old «في الورشة · المرحلة 2» never reads as live.
///
/// Scopes: [catalog] (every SWR-cached catalog GET — Store, models, offers,
/// parts) and [home] (the registered home payload). A scope with no
/// timestamp has nothing cached: the banner then just says «لا يوجد اتصال».
final class DataFreshness {
  DataFreshness._();

  static final DataFreshness instance = DataFreshness._();

  static const catalog = 'catalog';
  static const home = 'home';

  final Map<String, ValueNotifier<DateTime?>> _scopes = {};

  /// Listenable timestamp of [scope] (null = never fetched / not cached).
  ValueListenable<DateTime?> of(String scope) =>
      _scopes.putIfAbsent(scope, () => ValueNotifier<DateTime?>(null));

  /// A live server answer for [scope] just arrived.
  void markFresh(String scope, [DateTime? at]) =>
      _set(scope, at ?? DateTime.now(), force: true);

  /// [scope] was painted from a copy saved at [savedAt]. Never moves the
  /// time backwards past a live answer this session.
  void markCached(String scope, DateTime savedAt) =>
      _set(scope, savedAt, force: false);

  void _set(String scope, DateTime at, {required bool force}) {
    final n = _scopes.putIfAbsent(scope, () => ValueNotifier<DateTime?>(null));
    final cur = n.value;
    if (force || cur == null || at.isAfter(cur)) n.value = at;
  }

  @visibleForTesting
  void debugReset() {
    for (final n in _scopes.values) {
      n.value = null;
    }
  }
}
