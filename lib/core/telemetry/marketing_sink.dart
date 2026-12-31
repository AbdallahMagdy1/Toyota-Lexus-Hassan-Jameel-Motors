import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../analytics/analytics.dart';
import '../constants/api_paths.dart';
import 'marketing_attribution.dart';
import 'marketing_events.dart';

/// What happened to one event POST.
enum MarketingSendOutcome {
  /// Accepted (2xx): remove it from the queue.
  sent,

  /// Refused for good (a 4xx other than 408 / 429): retrying cannot help,
  /// so it is dropped.
  rejected,

  /// Offline, timed out, 408 / 429 / 5xx: kept and retried with backoff.
  retry,
}

/// Where queued events go. One event per request: the body is exactly the
/// website's `/api/track/collect` body (site_be `TrackBatchDto`):
/// `{consent:{analytics, ads}, attr:{utmSource…}, events:[{eventId, name,
/// ts, …}]}` with one event in `events`.
abstract interface class MarketingTransport {
  Future<MarketingSendOutcome> send(Map<String, Object?> event);
}

/// `POST {ApiPaths.trackOrigin(brand)}/api/track/collect`. Its own Dio:
/// the website host, never the app API's bearer token or headers.
///
/// The website treats an empty or library user-agent (okhttp, axios …) as a
/// bot and drops the batch, so the app names itself ([userAgent]). The
/// visitor cookie `hj_vid` the endpoint sets is sent back on later posts, so
/// one app run is one website visitor (not one per event).
final class DioMarketingTransport implements MarketingTransport {
  DioMarketingTransport(String origin, [Dio? dio, String? userAgent])
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: origin,
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 10),
              headers: {
                'Content-Type': 'application/json',
                'User-Agent': userAgent ?? defaultUserAgent('android'),
              },
              validateStatus: (s) => s != null,
            ),
          );

  final Dio _dio;
  String? _visitor;

  /// The app's user-agent: never matches the website's bot pattern, and
  /// says "Mobile" so the website files it as a mobile device.
  static String defaultUserAgent(String platform) =>
      'HassanJameelApp/1 ($platform; Mobile)';

  @override
  Future<MarketingSendOutcome> send(Map<String, Object?> event) async {
    try {
      final r = await _dio.post<Object?>(
        ApiPaths.trackCollect,
        data: event,
        options: _visitor == null
            ? null
            : Options(headers: {'Cookie': 'hj_vid=$_visitor'}),
      );
      _visitor = visitorFrom(r.headers['set-cookie']) ?? _visitor;
      return outcomeFor(r.statusCode);
    } catch (_) {
      return MarketingSendOutcome.retry;
    }
  }

  /// The `hj_vid` value (a GUID) from Set-Cookie headers, else null.
  @visibleForTesting
  static String? visitorFrom(List<String>? setCookie) {
    for (final c in setCookie ?? const <String>[]) {
      final m = RegExp(r'(?:^|;\s*)hj_vid=([0-9a-fA-F-]{36})').firstMatch(c);
      if (m != null) return m[1];
    }
    return null;
  }

  @visibleForTesting
  static MarketingSendOutcome outcomeFor(int? status) {
    if (status == null) return MarketingSendOutcome.retry;
    if (status >= 200 && status < 300) return MarketingSendOutcome.sent;
    if (status == 408 || status == 429 || status >= 500) {
      return MarketingSendOutcome.retry;
    }
    return MarketingSendOutcome.rejected;
  }
}

/// The app side of MARKETING_TRACKING.md: every consented funnel event,
/// renamed to the standard names ([MarketingEvents.map]), sent to the
/// website's first-party endpoint, next to the Firebase sink.
///
/// - Behind the remote switch `marketingTracking` (default OFF) AND the
///   user's analytics consent: with either off nothing is queued, and a
///   queue left from before is dropped unsent at the next flush.
/// - Every event is one website batch ([toBatch]): the consent (ads is
///   always false: the app asks for analytics only, so ad click ids and
///   server-side ad events never go), the campaign (utm_*, 30 days) as
///   `attr`, and one event with a UUID `eventId`, the website's event
///   name, `ts` in Unix ms and only the fields the website reads. No
///   account id, install id or phone (the endpoint has no field for them;
///   the website brand comes from the host it is posted to).
/// - Batched: queued in memory and persisted, flushed every
///   [flushEvery], at [batchSize] events and when the app goes to the
///   background; capped at [maxQueue]; retried with backoff; dropped after
///   [maxAge]. [log] is synchronous and never waits on the network.
final class MarketingTrackingSink implements AnalyticsSink {
  MarketingTrackingSink({
    required SharedPreferences prefs,
    required MarketingTransport transport,
    required bool Function() switchOn,
    required bool Function() consented,
    MarketingAttribution? attribution,
    DateTime Function()? clock,
    Random? random,
  }) : _prefs = prefs,
       _transport = transport,
       _switchOn = switchOn,
       _consented = consented,
       _attribution = attribution,
       _clock = clock ?? DateTime.now,
       _random = random ?? Random.secure() {
    _queue.addAll(_restore());
  }

  final SharedPreferences _prefs;
  final MarketingTransport _transport;
  final bool Function() _switchOn;
  final bool Function() _consented;
  final MarketingAttribution? _attribution;
  final DateTime Function() _clock;
  final Random _random;

  static const flushEvery = Duration(seconds: 30);
  static const batchSize = 20;
  static const maxQueue = 200;
  static const maxAge = Duration(hours: 24);
  static const baseBackoff = Duration(seconds: 30);
  static const maxBackoff = Duration(minutes: 30);

  static const _kQueue = 'hj_mkt_queue';

  final List<Map<String, Object?>> _queue = [];
  Timer? _timer;
  AppLifecycleListener? _lifecycle;
  bool _flushing = false;
  int _failures = 0;
  DateTime? _retryAt;

  /// Events waiting to be sent (oldest first).
  @visibleForTesting
  List<Map<String, Object?>> get queued => List.unmodifiable(_queue);

  /// When the next retry may run after a failure (null = no backoff).
  @visibleForTesting
  DateTime? get retryAt => _retryAt;

  bool get _active {
    try {
      return _switchOn() && _consented();
    } catch (_) {
      return false;
    }
  }

  /// Starts the 30 s flush timer and the background flush.
  void start() {
    _timer ??= Timer.periodic(flushEvery, (_) => unawaited(flush()));
    _lifecycle ??= AppLifecycleListener(
      onStateChange: (s) {
        if (s == AppLifecycleState.hidden || s == AppLifecycleState.paused) {
          unawaited(flush());
        }
      },
    );
  }

  void dispose() {
    _timer?.cancel();
    _timer = null;
    _lifecycle?.dispose();
    _lifecycle = null;
  }

  @override
  void log(String event, Map<String, Object> props) {
    if (!_active) return;
    final m = MarketingEvents.map(event, props);
    if (m == null) return;
    _queue.add(_envelope(m));
    if (_queue.length > maxQueue) {
      _queue.removeRange(0, _queue.length - maxQueue);
    }
    _persist();
    if (_queue.length >= batchSize) unawaited(flush());
  }

  Map<String, Object?> _envelope(MarketingEvent m) => toBatch(
    m,
    eventId: _uuid(),
    tsMs: _clock().toUtc().millisecondsSinceEpoch,
    analytics: _consented(),
    campaign: _attribution?.current() ?? const {},
  );

  /// The utm_* link parameters → the website's `attr` keys. Ad click ids
  /// (gclid, fbclid, ScCid) are left out: they need ads consent.
  static const _attrKeys = {
    'utm_source': 'utmSource',
    'utm_medium': 'utmMedium',
    'utm_campaign': 'utmCampaign',
    'utm_content': 'utmContent',
    'utm_term': 'utmTerm',
  };

  /// [m] as one website `/api/track/collect` batch (site_be TrackBatchDto /
  /// TrackEventDto; field names as the website's beacon sends them).
  @visibleForTesting
  static Map<String, Object?> toBatch(
    MarketingEvent m, {
    required String eventId,
    required int tsMs,
    required bool analytics,
    Map<String, String> campaign = const {},
  }) {
    final p = m.params;
    String? str(Object? v, [int max = 200]) {
      if (v == null) return null;
      final t = '$v'.trim();
      if (t.isEmpty || t == 'null') return null;
      return t.length > max ? t.substring(0, max) : t;
    }

    num? number(Object? v) => v is num && v.isFinite ? v : null;
    int? whole(Object? v) => v is num && v.isFinite ? v.round() : null;
    final model = str(p['model'], 120);
    final year = str(p['year'], 4);
    final event = <String, Object?>{
      'eventId': eventId,
      'name': m.name,
      'ts': tsMs,
      'contentIds': str(p['slug'] ?? p['offer_id'] ?? p['part_no'], 100),
      'contentName': model == null
          ? str(p['type'], 120)
          : (year == null ? model : '$model $year'),
      'contentCategory': str(
        p['form'] ?? p['category'] ?? p['area'] ?? p['kind'],
        60,
      ),
      'value': number(p['value']),
      'currency': str(p['currency'], 3),
      'numItems': whole(p['qty'] ?? p['items'] ?? p['results']),
      'orderId': str(p['order_id'], 64),
      'searchString': str(p['term'], MarketingEvents.searchTermMax),
      'leadType': str(p['lead_type'], 40),
    }..removeWhere((_, v) => v == null);
    final attr = <String, Object?>{
      for (final e in _attrKeys.entries)
        if (campaign[e.key] != null) e.value: campaign[e.key],
    };
    return {
      'consent': {'analytics': analytics, 'ads': false},
      if (attr.isNotEmpty) 'attr': attr,
      'events': [event],
    };
  }

  /// Unix ms of a queued batch's event, else null.
  static int? _tsOf(Map<String, Object?> batch) {
    final events = batch['events'];
    if (events is! List || events.isEmpty) return null;
    final first = events.first;
    final ts = first is Map ? first['ts'] : null;
    return ts is int ? ts : null;
  }

  /// Sends what is queued: drops anything older than [maxAge], then posts
  /// up to [batchSize] events in order, stopping at the first that must be
  /// retried (backoff doubles from [baseBackoff] to [maxBackoff]). With the
  /// switch or the consent off, the queue is dropped unsent. Never throws.
  Future<void> flush() async {
    if (_flushing) return;
    if (!_active) {
      if (_queue.isNotEmpty) {
        _queue.clear();
        _persist();
      }
      return;
    }
    _dropExpired();
    if (_queue.isEmpty) return;
    final now = _clock();
    final wait = _retryAt;
    if (wait != null && now.isBefore(wait)) return;
    _flushing = true;
    try {
      for (final e in _queue.take(batchSize).toList()) {
        if (!_active) break;
        MarketingSendOutcome out;
        try {
          out = await _transport.send(e);
        } catch (_) {
          out = MarketingSendOutcome.retry;
        }
        if (out == MarketingSendOutcome.retry) {
          _failures++;
          final ms = baseBackoff.inMilliseconds * (1 << min(_failures - 1, 10));
          _retryAt = _clock().add(
            Duration(milliseconds: min(ms, maxBackoff.inMilliseconds)),
          );
          break;
        }
        _queue.remove(e);
        _failures = 0;
        _retryAt = null;
      }
      if (!_active) _queue.clear();
      _persist();
    } finally {
      _flushing = false;
    }
  }

  void _dropExpired() {
    final now = _clock().toUtc();
    final before = _queue.length;
    _queue.removeWhere((e) {
      final ts = _tsOf(e);
      if (ts == null) return true;
      final at = DateTime.fromMillisecondsSinceEpoch(ts, isUtc: true);
      return now.difference(at) > maxAge;
    });
    if (_queue.length != before) _persist();
  }

  List<Map<String, Object?>> _restore() {
    try {
      final raw = _prefs.getString(_kQueue);
      if (raw == null) return const [];
      // A queue written before the website format (no `events`) is dropped:
      // the endpoint would have stored nothing from it.
      return [
        for (final e in jsonDecode(raw) as List<dynamic>)
          if (e is Map<String, dynamic> && e['events'] is List) e,
      ];
    } catch (_) {
      return const [];
    }
  }

  void _persist() {
    try {
      if (_queue.isEmpty) {
        unawaited(_prefs.remove(_kQueue));
      } else {
        unawaited(_prefs.setString(_kQueue, jsonEncode(_queue)));
      }
    } catch (_) {
      // Persisting is best effort; the in-memory queue still sends.
    }
  }

  /// A random RFC 4122 version-4 UUID.
  String _uuid() {
    final b = List<int>.generate(16, (_) => _random.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-'
        '${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }
}
