import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../analytics/analytics.dart';
import 'remote_config.dart';
import 'remote_config_repository.dart';
import 'remote_flags.dart';

enum RemoteConfigSource { bundled, cache, network }

final class RemoteConfigState extends Equatable {
  const RemoteConfigState({
    required this.config,
    required this.source,
    this.previewMode = false,
    this.tick = 0,
    this.optedOutPacks = const {},
  });

  final RemoteConfig config;
  final RemoteConfigSource source;

  /// A staff preview token is set (the «معاينة» badge shows).
  final bool previewMode;

  /// Bumped when a schedule boundary passes (a theme, popup or notice
  /// starts or ends), so slots re-check their windows without a restart.
  final int tick;

  /// Pack ids the customer switched away from (Settings › المظهر picked
  /// system / light / dark while the occasion was offered, or the greeting
  /// sheet's «العودة للمظهر المعتاد»). Per device; a new pack starts
  /// selected again.
  final Set<String> optedOutPacks;

  /// Whether the theme [id] may show: not opted out, or staff preview.
  bool packAllowed(String id) => previewMode || !optedOutPacks.contains(id);

  RemoteConfigState copyWith({
    RemoteConfig? config,
    RemoteConfigSource? source,
    bool? previewMode,
    int? tick,
    Set<String>? optedOutPacks,
  }) => RemoteConfigState(
    config: config ?? this.config,
    source: source ?? this.source,
    previewMode: previewMode ?? this.previewMode,
    tick: tick ?? this.tick,
    optedOutPacks: optedOutPacks ?? this.optedOutPacks,
  );

  @override
  List<Object?> get props => [config, source, previewMode, tick, optedOutPacks];
}

/// The staff preview token (docs/REMOTE_CONFIG_SPEC.md §8.7), kept on the
/// device for at most 7 days. It only unlocks unpublished marketing content.
final class StaffPreviewStore {
  StaffPreviewStore(this._prefs);

  final SharedPreferences _prefs;
  static const _key = 'hj_rc_preview';
  static const maxAge = Duration(days: 7);

  String? token({DateTime? now}) {
    final raw = _prefs.getStringList(_key);
    if (raw == null || raw.length != 2) return null;
    final at = DateTime.tryParse(raw[1]);
    if (at == null || (now ?? DateTime.now()).difference(at) > maxAge) {
      _prefs.remove(_key);
      return null;
    }
    return raw[0];
  }

  /// A token from the `/staff-preview?token=` link: 16–128 URL-safe chars.
  static bool valid(String? t) =>
      t != null && RegExp(r'^[A-Za-z0-9_-]{16,128}$').hasMatch(t);

  Future<bool> save(String token, {DateTime? now}) async {
    if (!valid(token)) return false;
    await _prefs.setStringList(_key, [
      token,
      (now ?? DateTime.now()).toIso8601String(),
    ]);
    return true;
  }

  Future<void> clear() => _prefs.remove(_key);

  static const _optOutKey = 'hj_occasion_optout';

  /// The packs the customer switched away from (same device storage).
  Set<String> get optedOutPacks => {...?_prefs.getStringList(_optOutKey)};

  Future<void> setOptedOutPacks(Set<String> ids) =>
      _prefs.setStringList(_optOutKey, ids.toList()..sort());
}

/// The effective remote config for the whole app: the saved copy (or the
/// bundled defaults) at once, then a refresh after the first frame, on
/// resume after [throttle], and when preview mode starts or ends. A 404
/// (not deployed), an error or no network keeps what is shown, silently.
final class RemoteConfigCubit extends Cubit<RemoteConfigState>
    with WidgetsBindingObserver {
  RemoteConfigCubit(
    this._repo,
    this._preview, {
    required Future<String> Function() appVersion,
    required String Function() lang,
    DateTime Function()? now,
    this.throttle = const Duration(minutes: 15),
    this.scheduleTicks = true,
  }) : _appVersion = appVersion,
       _lang = lang,
       _now = now ?? DateTime.now,
       super(_initial(_repo, _preview)) {
    RemoteFlags.apply(state.config.flags);
    _report();
    _arm();
  }

  final RemoteConfigRepository _repo;
  final StaffPreviewStore _preview;
  final Future<String> Function() _appVersion;
  final String Function() _lang;
  final DateTime Function() _now;
  final Duration throttle;

  /// Re-check schedules at their boundaries (tests switch it off: a
  /// pending timer outlives the widget tree there).
  final bool scheduleTicks;

  DateTime? _lastCheck;
  Future<void>? _inFlight;
  bool _observing = false;
  Timer? _boundary;

  /// The next start / end of a theme, popup or notice after now, at most
  /// [_maxWait] ahead (re-armed when it fires).
  static const _maxWait = Duration(hours: 6);

  void _arm() {
    _boundary?.cancel();
    if (!scheduleTicks) return;
    final now = clock();
    final c = state.config;
    DateTime? next;
    void consider(Schedule s) {
      for (final t in [s.start, s.end]) {
        if (t.isAfter(now) && (next == null || t.isBefore(next!))) next = t;
      }
    }

    for (final t in c.themes) {
      consider(t.schedule);
    }
    for (final p in c.popups) {
      consider(p.schedule);
    }
    final n = c.content.notice;
    if (n != null) consider(n.schedule);
    if (next == null) return;
    var wait = next!.difference(now) + const Duration(seconds: 1);
    if (wait > _maxWait) wait = _maxWait;
    _boundary = Timer(wait, () {
      if (isClosed) return;
      emit(state.copyWith(tick: state.tick + 1));
      _arm();
    });
  }

  static RemoteConfigState _initial(
    RemoteConfigRepository repo,
    StaffPreviewStore preview,
  ) {
    final saved = repo.cached();
    return RemoteConfigState(
      config: saved?.config ?? repo.bundled(),
      source: saved == null
          ? RemoteConfigSource.bundled
          : RemoteConfigSource.cache,
      previewMode: preview.token() != null,
      optedOutPacks: preview.optedOutPacks,
    );
  }

  /// Watches app resume and runs the first refresh after the first frame.
  void start() {
    if (!_observing) {
      WidgetsBinding.instance.addObserver(this);
      _observing = true;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(refresh()));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(refresh());
  }

  /// One fetch unless the last one is younger than [throttle] ([force]
  /// skips the throttle). Concurrent calls share one request.
  Future<void> refresh({bool force = false}) {
    final last = _lastCheck;
    if (!force && last != null && _now().difference(last) < throttle) {
      return Future.value();
    }
    return _inFlight ??= _fetch().whenComplete(() => _inFlight = null);
  }

  Future<void> _fetch() async {
    _lastCheck = _now();
    final token = _preview.token(now: _now());
    String version;
    try {
      version = await _appVersion();
    } catch (_) {
      version = '0.0.0';
    }
    final r = await _repo.fetch(
      appVersion: version,
      lang: _lang(),
      previewToken: token,
    );
    if (isClosed) return;
    switch (r.status) {
      case RemoteFetchStatus.updated:
        final cfg = r.config!;
        // A token the server no longer accepts (revoked / expired): leave
        // preview mode and use the normal config.
        if (token != null && !cfg.preview) await _preview.clear();
        _set(
          RemoteConfigState(
            config: cfg,
            source: RemoteConfigSource.network,
            previewMode: token != null && cfg.preview,
            optedOutPacks: state.optedOutPacks,
          ),
        );
      case RemoteFetchStatus.notModified:
        break;
      case RemoteFetchStatus.unavailable:
        break;
    }
  }

  void _set(RemoteConfigState next) {
    if (next == state) return;
    final analyticsBefore = RemoteFlags.isOn(RemoteFeature.analytics);
    final changed = next.config != state.config;
    emit(next);
    _arm();
    RemoteFlags.apply(next.config.flags);
    if (analyticsBefore != RemoteFlags.isOn(RemoteFeature.analytics)) {
      unawaited(Analytics.applyCollection());
    }
    if (changed) _report();
  }

  void _report() => Analytics.track('config_applied', {
    'source': state.source.name,
    'config_version': state.config.configVersion ?? '',
    'schema': 1,
  });

  /// `/staff-preview?token=…`: saves the token and fetches the preview.
  Future<bool> enterPreview(String token) async {
    if (!await _preview.save(token, now: _now())) return false;
    emit(state.copyWith(previewMode: true));
    await refresh(force: true);
    return true;
  }

  /// Settings › «إنهاء المعاينة»: back to the saved normal copy.
  Future<void> exitPreview() async {
    await _preview.clear();
    final saved = _repo.cached();
    _set(
      RemoteConfigState(
        config: saved?.config ?? _repo.bundled(),
        source: saved == null
            ? RemoteConfigSource.bundled
            : RemoteConfigSource.cache,
        optedOutPacks: state.optedOutPacks,
      ),
    );
    await refresh(force: true);
  }

  /// The appearance picker's occasion option ([on]) or a standard mode
  /// (off) while pack [id] is live; the greeting sheet's «العودة للمظهر
  /// المعتاد» and its Undo. Persisted per pack id, applied at once.
  Future<void> setPackSelected(String id, bool on) async {
    if (on == !state.optedOutPacks.contains(id)) return;
    final next = {...state.optedOutPacks};
    on ? next.remove(id) : next.add(id);
    emit(state.copyWith(optedOutPacks: next));
    Analytics.track(on ? 'theme_opt_in' : 'theme_opt_out', {'theme_id': id});
    await _preview.setOptedOutPacks(next);
  }

  /// "Now" for schedules: the preview's simulated time, else the clock.
  DateTime clock() => state.config.clock(_now());

  @override
  Future<void> close() {
    _boundary?.cancel();
    if (_observing) WidgetsBinding.instance.removeObserver(this);
    return super.close();
  }

  /// The app's instance (null in tests / hosts that never registered it):
  /// every remote-config widget renders nothing without it.
  static RemoteConfigCubit? instance;

  @visibleForTesting
  static void debugReset() {
    instance = null;
    RemoteFlags.apply(const {});
  }
}
