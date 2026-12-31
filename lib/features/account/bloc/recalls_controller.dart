import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../core/config/feature_switches.dart';
import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../data/recalls_repository.dart';
import '../domain/account_models.dart';
import '../domain/vehicle_recall.dart';

/// Loads one VIN's recalls; null = unknown (failure / not shipped).
typedef RecallFetch =
    Future<List<VehicleRecall>?> Function(String vin, {int? userId});

/// Session cache of the garage cars' recalls (FeatureFlags.recalls).
///
/// - One request per VIN per session; a garage row that already carries
///   `recalls` needs none. [refresh] (pull-to-refresh, app resume) asks
///   again and keeps the last answer on screen until the new one lands.
/// - Failures are silent: the car simply shows no tag.
/// - Booked from this phone → «مجدول · date» until the server answers
///   with its own status ([RecallStore]).
/// - An open recall whose id this user never saw is "fresh": the home
///   banner shows it once even when it is not a safety recall.
final class RecallsController extends ChangeNotifier {
  RecallsController({RecallFetch? fetch, RecallStore? store})
    : _fetchOverride = fetch,
      _store = store ?? RecallStore.instance;

  static RecallsController instance = RecallsController();

  /// Tests: a fresh controller (new "session").
  @visibleForTesting
  static void resetInstance([RecallsController? c]) {
    instance._lifecycle?.dispose();
    instance = c ?? RecallsController();
    RecallLinks.pending.value = null;
  }

  final RecallFetch? _fetchOverride;
  final RecallStore _store;

  Future<List<VehicleRecall>?> _fetch(String vin, int userId) {
    final f = _fetchOverride;
    if (f != null) return f(vin, userId: userId);
    return RecallsRepository(sl<ApiClient>()).forVin(vin, userId: userId);
  }

  final Map<String, List<VehicleRecall>> _server = {};
  final Set<String> _fetched = {};
  final Map<String, Future<void>> _inflight = {};
  Map<String, DateTime> _booked = const {};
  final Set<String> _fresh = {};
  final Set<String> _dismissed = {};
  int? _userId;
  final Map<String, GarageCar> _known = {};
  AppLifecycleListener? _lifecycle;

  static String? _vin(GarageCar c) {
    final v = c.vin?.trim();
    return v == null || v.isEmpty ? null : v;
  }

  /// Makes sure [cars]' recalls are known for this session.
  Future<void> ensure(List<GarageCar> cars, {required int userId}) async {
    if (!FeatureSwitches.recalls || userId <= 0) return;
    if (_userId != userId) {
      _userId = userId;
      _server.clear();
      _fetched.clear();
      _fresh.clear();
      _dismissed.clear();
      _known.clear();
      _booked = await _store.booked(userId);
    }
    _lifecycle ??= _attachLifecycle();
    final pending = <Future<void>>[];
    var changed = false;
    for (final car in cars) {
      final vin = _vin(car);
      if (vin == null) continue;
      _known[vin] = car;
      final onRow = car.recalls;
      if (onRow != null) {
        // The garage DTO carries them: no request.
        if (!listEquals(_server[vin], onRow)) {
          _server[vin] = onRow;
          changed = true;
        }
        _fetched.add(vin);
        continue;
      }
      if (_fetched.contains(vin)) continue;
      pending.add(
        _inflight[vin] ??= _load(
          vin,
          userId,
        ).whenComplete(() {
          // A block, not `=> remove(...)`: whenComplete would await the
          // removed future, which is this one.
          _inflight.remove(vin);
        }),
      );
    }
    if (pending.isEmpty && !changed) return;
    await Future.wait(pending);
    await _settle(userId);
  }

  Future<void> _load(String vin, int userId) async {
    final got = await _fetch(vin, userId);
    if (_userId != userId) return;
    _fetched.add(vin);
    // Unknown keeps whatever was shown (stale beats a flicker).
    if (got != null) _server[vin] = got;
  }

  Future<void> _settle(int userId) async {
    final all = _server.values.expand((l) => l).toList();
    final open = {
      for (final r in all)
        if (r.isOpen) r.id,
    };
    final seen = await _store.seen(userId);
    final fresh = open.difference(seen);
    if (fresh.isNotEmpty) {
      _fresh.addAll(fresh);
      await _store.markSeen(userId, fresh);
    }
    // The server now reports a status of its own → drop the local note.
    final settled = [
      for (final r in all)
        if (!r.isOpen && _booked.containsKey(r.id)) r.id,
    ];
    if (settled.isNotEmpty) {
      _booked = Map.of(_booked)..removeWhere((k, _) => settled.contains(k));
      await _store.forgetBooked(userId, settled);
    }
    notifyListeners();
  }

  AppLifecycleListener? _attachLifecycle() {
    try {
      return AppLifecycleListener(onResume: () => unawaited(refresh()));
    } catch (_) {
      return null;
    }
  }

  /// Pull-to-refresh / app resume: ask the server again.
  Future<void> refresh() async {
    _fetched.clear();
    final u = _userId;
    if (u != null) await ensure(_known.values.toList(), userId: u);
  }

  /// [car]'s recalls as shown: done ones dropped, booked-here ones
  /// scheduled. Empty while the flag is off.
  List<VehicleRecall> recallsFor(GarageCar car) {
    if (!FeatureSwitches.recalls) return const [];
    final vin = _vin(car);
    final list = vin == null ? null : (_server[vin] ?? car.recalls);
    if (list == null) return const [];
    return [
      for (final r in list)
        if (r.status != RecallStatus.done) r.withLocalBooking(_booked[r.id]),
    ];
  }

  RecallTagKind? tagFor(GarageCar car) => recallTagOf(recallsFor(car));

  VehicleRecall? recallById(GarageCar car, String? id) {
    final l = recallsFor(car);
    return (id == null ? null : l.where((r) => r.id == id).firstOrNull) ??
        leadRecall(l);
  }

  /// Whether [r] surfaced for the first time this session.
  bool isFresh(VehicleRecall r) => _fresh.contains(r.id);

  /// The home banner: one row per car (never dismissed this session) —
  /// its open safety recall, else a fresh open one.
  List<(GarageCar, VehicleRecall)> bannerItems(List<GarageCar> cars) {
    if (!FeatureSwitches.recalls) return const [];
    final out = <(GarageCar, VehicleRecall)>[];
    for (final car in cars) {
      final vin = _vin(car);
      if (vin == null || _dismissed.contains(vin)) continue;
      final open = recallsFor(car).where((r) => r.isOpen);
      final pick =
          open.where((r) => r.isSafety).firstOrNull ??
          open.where(isFresh).firstOrNull;
      if (pick != null) out.add((car, pick));
    }
    return out;
  }

  /// «إخفاء» on the banner: for this car, until the next app session.
  void dismiss(GarageCar car) {
    final vin = _vin(car);
    if (vin == null || !_dismissed.add(vin)) return;
    notifyListeners();
  }

  /// Booked from the recall sheet: «مجدول · [date]» on the car.
  Future<void> markBooked(VehicleRecall r, DateTime date) async {
    _booked = {..._booked, r.id: date};
    notifyListeners();
    final u = _userId;
    if (u != null) await _store.markBooked(u, r.id, date);
  }

  /// Tests: seed a car's recalls as if fetched.
  @visibleForTesting
  void seed(String vin, List<VehicleRecall> recalls, {int userId = 1}) {
    _userId = userId;
    _server[vin] = recalls;
    _fetched.add(vin);
    notifyListeners();
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    super.dispose();
  }
}

/// A recall deep link waiting for the home to open its sheet
/// (`/garage/recall?vin=…&id=…`, from a push, an inbox row or a widget).
@immutable
final class RecallLink {
  const RecallLink({this.vin, this.recallId, this.book = false});

  final String? vin;
  final String? recallId;

  /// `book=1`: straight to «احجز الإصلاح المجاني» (the booking for the
  /// car) instead of the recall sheet — the inbox row's action.
  final bool book;

  /// The link in a router location (`/garage/recall?vin=…&id=…&book=1`).
  factory RecallLink.fromUri(Uri uri) {
    final q = uri.queryParameters;
    return RecallLink(
      vin: q['vin'],
      recallId: q['id'] ?? q['recallId'],
      book: q['book'] == '1',
    );
  }

  /// The app path for a recall push / inbox row.
  static const path = '/garage/recall';

  static String location({String? vin, String? recallId, bool book = false}) {
    final q = <String, String>{
      if ((vin ?? '').trim().isNotEmpty) 'vin': vin!.trim(),
      if ((recallId ?? '').trim().isNotEmpty) 'id': recallId!.trim(),
      if (book) 'book': '1',
    };
    return Uri(path: path, queryParameters: q.isEmpty ? null : q).toString();
  }

  @override
  bool operator ==(Object other) =>
      other is RecallLink &&
      other.vin == vin &&
      other.recallId == recallId &&
      other.book == book;

  @override
  int get hashCode => Object.hash(vin, recallId, book);
}

abstract final class RecallLinks {
  /// Set by the router's `/garage/recall` redirect; the registered home
  /// opens the sheet and clears it.
  static final ValueNotifier<RecallLink?> pending = ValueNotifier(null);

  static void request(RecallLink link) {
    // Re-notify for the same link (a second tap on the same push).
    pending.value = null;
    pending.value = link;
  }
}
