import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/data_freshness.dart';
import '../../../core/constants/api_paths.dart';
import '../../../core/di/injector.dart' show appBrand;
import '../../../core/network/api_client.dart';
import '../../../core/network/load_failure.dart';
import '../domain/account_models.dart';
import '../domain/pm_schedule.dart';

/// Brand pass over garage rows — mirrors the server's FilterGarageByBrand
/// so pre-update caches and not-yet-redeployed servers can never surface a
/// Toyota car inside the Lexus app (and vice versa). Cars with no brand
/// info (user-added) stay visible in both apps rather than vanish.
List<GarageCar> filterGarageByBrand(List<GarageCar> cars) {
  bool hasBrand(GarageCar c) =>
      (c.brandEn ?? '').trim().isNotEmpty || (c.brandAr ?? '').trim().isNotEmpty;
  bool isLexus(GarageCar c) =>
      (c.brandEn ?? '').toLowerCase().contains('lexus') ||
      (c.brandAr ?? '').contains('لكزس');
  return appBrand == 'lexus'
      ? cars.where((c) => isLexus(c) || !hasBrand(c)).toList()
      : cars.where((c) => !isLexus(c)).toList();
}

/// Same pass over the raw home-state JSON, applied BEFORE parsing so the
/// dynamic card / cached cold-start paint are brand-scoped too.
Map<String, dynamic> _filterHomeStateJson(Map<String, dynamic> j) {
  final garage = j['garage'];
  if (garage is List) {
    bool hasBrand(Map m) =>
        (m['brandEn']?.toString().trim().isNotEmpty ?? false) ||
        (m['brandAr']?.toString().trim().isNotEmpty ?? false);
    bool isLexus(Map m) =>
        (m['brandEn']?.toString().toLowerCase() ?? '').contains('lexus') ||
        (m['brandAr']?.toString() ?? '').contains('لكزس');
    j['garage'] = garage
        .whereType<Map<String, dynamic>>()
        .where((m) =>
            appBrand == 'lexus' ? (isLexus(m) || !hasBrand(m)) : !isLexus(m))
        .toList();
  }
  return j;
}

/// Registered-user home cycle — backend owns state + priority; the app only
/// renders what /home-state returns.
final class AccountRepository {
  AccountRepository(this._api);

  final ApiClient _api;

  // Last-known home per user — painted instantly while the fresh state
  // loads, so the registered home never blocks on the heavy garage TVF.
  static final Map<int, HomeState> _memo = {};

  HomeState? cachedHome(int userId) => _memo[userId];

  /// Sign-out: forget every in-memory home.
  static void clearMemory() => _memo.clear();

  /// Disk copy of the last home payload — makes the very first paint after
  /// a cold app start instant (the network refresh continues behind it).
  Future<HomeState?> cachedHomeDisk(int userId) async {
    final inMemory = _memo[userId];
    if (inMemory != null) return inMemory;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('home_state_$userId');
      if (raw == null) return null;
      // «آخر تحديث» for the offline banner (r31 #29).
      final at = DateTime.tryParse(
        prefs.getString('home_state_at_$userId') ?? '',
      );
      if (at != null) DataFreshness.instance.markCached(DataFreshness.home, at);
      final state = HomeState.fromJson(
          _filterHomeStateJson(jsonDecode(raw) as Map<String, dynamic>));
      _memo[userId] = state;
      return state;
    } catch (_) {
      return null;
    }
  }

  /// Null = couldn't load: RegisteredHomeCubit keeps the cached home or
  /// shows the error page with retry (typed by its status, r31 #28).
  Future<HomeState?> homeState({
    required int userId,
    String? custId,
    String? phone,
    bool fresh = false,
  }) async {
    try {
      final res = await _api.get<Map<String, dynamic>>(
        ApiPaths.accountHomeState,
        query: {
          'userId': userId,
          // Brand-scopes the garage/dynamic card: the Lexus app must never
          // surface the customer's Toyota cars (and vice versa).
          'brand': appBrand,
          if ((custId ?? '').isNotEmpty) 'custId': custId,
          if ((phone ?? '').isNotEmpty) 'phone': phone,
          if (fresh) 'fresh': true,
        },
      );
      if (res.statusCode == 200 && res.data != null) {
        final state = HomeState.fromJson(_filterHomeStateJson(res.data!));
        _memo[userId] = state;
        // Fire-and-forget disk copy for instant cold-start paint.
        final raw = jsonEncode(res.data);
        final now = DateTime.now();
        DataFreshness.instance.markFresh(DataFreshness.home, now);
        SharedPreferences.getInstance()
            .then((p) async {
              await p.setString('home_state_$userId', raw);
              await p.setString(
                'home_state_at_$userId',
                now.toIso8601String(),
              );
            })
            .ignore();
        return state;
      }
      return null;
    } on DioException {
      return null;
    }
  }

  /// Reschedule a maintenance booking — the website profile tab's cycle
  /// (App_ServiceRequestUpdate: ownership + status='Created' gated in SQL,
  /// ops notified). Returns null on success, else the error to show.
  Future<String?> updateBooking({
    required String guid,
    required String custId,
    required String orderdate, // yyyy-MM-dd
    required String orderTime, // HH:mm:ss
    String? serviceName, // the booking's service — the same-day rule
  }) async {
    try {
      final res = await _api.put<Map<String, dynamic>>(
        '/api/app/maintenance/bookings',
        body: {
          'guid': guid,
          'custId': custId,
          'orderdate': orderdate,
          'orderTime': orderTime,
          if ((serviceName ?? '').trim().isNotEmpty) 'serviceName': serviceName,
        },
      );
      if (res.data?['ok'] == true) return null;
      final err = '${res.data?['error'] ?? ''}';
      return err.isEmpty || err == 'null' ? '' : err;
    } on DioException {
      return '';
    }
  }

  /// Cancel (soft-delete) a maintenance booking — the website myBookings
  /// cycle (App_ServiceRequestDelete: ownership + status='Created' gated in
  /// SQL, row kept for audit, ops notified). Null on success, else error.
  Future<String?> cancelBooking({
    required String guid,
    required String custId,
    required String reason,
  }) async {
    try {
      final res = await _api.post<Map<String, dynamic>>(
        '/api/app/maintenance/bookings/cancel',
        body: {'guid': guid, 'custId': custId, 'reason': reason},
      );
      if (res.data?['ok'] == true) return null;
      final err = '${res.data?['error'] ?? ''}';
      return err.isEmpty || err == 'null' ? '' : err;
    } on DioException {
      return '';
    }
  }

  /// Unified tracking over the three cycles (maintenance reservations /
  /// protection & shading / parts orders) — App_Orders_TrackingSnapshot.
  /// «طلباتي». [strict] (the Orders tab): a failed load throws
  /// [LoadFailure] — error + retry, never «لا توجد طلبات» (r31 #28).
  Future<List<TrackedOrder>> ordersTracking({
    required int userId,
    String? custId,
    bool strict = false,
  }) => guardRead(
    strict: strict,
    fallback: const <TrackedOrder>[],
    () async {
      final res = await _api.get<dynamic>(
        '/api/app/account/orders-tracking',
        query: {
          'userId': userId,
          if ((custId ?? '').isNotEmpty) 'custId': custId,
        },
      );
      throwIfFailed(res.statusCode);
      final d = res.data;
      return (d is List ? d : const [])
          .whereType<Map<String, dynamic>>()
          .map(TrackedOrder.fromJson)
          .toList();
    },
  );

  /// The signed-in user's cars. [strict]: a failed load throws
  /// [LoadFailure] (a garage list that shows it can retry); lenient
  /// callers use it as background enrichment (car names on order cards,
  /// pickers) where an empty garage only hides an extra.
  Future<List<GarageCar>> garage(int userId, {bool strict = false}) =>
      guardRead(
        strict: strict,
        fallback: const <GarageCar>[],
        () async {
          final res = await _api.get<dynamic>(
            ApiPaths.accountGarage,
            query: {'userId': userId, 'brand': appBrand},
          );
          throwIfFailed(res.statusCode);
          final d = res.data;
          return filterGarageByBrand(
            (d is List ? d : const [])
                .whereType<Map<String, dynamic>>()
                .map(GarageCar.fromJson)
                .toList(),
          );
        },
      );

  /// Add-car flow (pickers + manual VIN). Returns (ok, reason).
  Future<(bool, String?)> addCar(Map<String, dynamic> body) async {
    try {
      final res =
          await _api.post<Map<String, dynamic>>(ApiPaths.accountGarage, body: body);
      final j = res.data ?? const {};
      // The legacy inner proc answers InsertedId/Affected; the wrapper
      // answers Ok/Reason — treat either shape as success.
      final ok = j['ok'] == true || (j['affected'] is num && j['affected'] > 0);
      return (ok, j['reason']?.toString());
    } on DioException {
      return (false, 'network');
    }
  }

  /// Customer odometer reading. Returns (ok, reason, latestKnown).
  Future<(bool, String?, int?)> addMeterReading({
    required String vin,
    required int userId,
    required int reading,
  }) async {
    try {
      final res = await _api.post<Map<String, dynamic>>(
        ApiPaths.accountMeterReading,
        body: {'vin': vin, 'userId': userId, 'reading': reading},
      );
      final j = res.data ?? const {};
      return (
        j['ok'] == true,
        j['reason']?.toString(),
        j['latestKnown'] is num ? (j['latestKnown'] as num).toInt() : null,
      );
    } on DioException {
      return (false, 'network', null);
    }
  }

  /// Rename a garage car (App_UserCar_SetAlias). Returns (ok, reason).
  Future<(bool, String?)> setCarAlias({
    required String vin,
    required int userId,
    required String alias,
  }) async {
    try {
      final res = await _api.post<Map<String, dynamic>>(
        '/api/app/account/garage/alias',
        body: {'vin': vin, 'userId': userId, 'alias': alias},
      );
      final j = res.data ?? const {};
      return (j['ok'] == true, j['reason']?.toString());
    } on DioException {
      return (false, 'network');
    }
  }

  /// Background enrichment (the due-service line, package suggestions):
  /// null on any failure hides the line; the primary schedule screen uses
  /// [pmSchedule], whose null means «couldn't load» (r31 #28).
  Future<NextPm?> nextPm({
    required String vin,
    required String modelCode,
    int? userId,
  }) async {
    try {
      final res = await _api.get<Map<String, dynamic>>(
        ApiPaths.accountNextPm,
        query: {'vin': vin, 'modelCode': modelCode, 'userId': ?userId},
      );
      return res.statusCode == 200 && res.data != null
          ? NextPm.fromJson(res.data!)
          : null;
    } on DioException {
      return null;
    }
  }

  /// The car's schedule: the NextPM summary + every plan step. Servers
  /// without the endpoint (404) fall back to the bare NextPM summary, so
  /// the screen still shows the due service (just no steps). Null on error.
  Future<PmSchedule?> pmSchedule({
    required String vin,
    required String modelCode,
    int? userId,
  }) async {
    try {
      final res = await _api.get<Map<String, dynamic>>(
        ApiPaths.accountPmSchedule,
        query: {'vin': vin, 'modelCode': modelCode, 'userId': ?userId},
      );
      final d = res.data;
      if (res.statusCode == 200 && d != null) return PmSchedule.fromJson(d);
    } on DioException catch (e) {
      if (e.response?.statusCode != 404) return null;
    }
    final pm = await nextPm(vin: vin, modelCode: modelCode, userId: userId);
    return pm == null ? null : PmSchedule(summary: pm);
  }

  /// «سجل الصيانة»: the car's previous visits with us, newest first.
  /// Null on error (the screen offers a retry); empty = none on record.
  Future<List<ServiceVisit>?> serviceHistory({
    required String vin,
    required int userId,
  }) async {
    try {
      final res = await _api.get<dynamic>(
        ApiPaths.accountServiceHistory,
        query: {'vin': vin, 'userId': userId},
      );
      final d = res.data;
      if (res.statusCode != 200 || d is! List) return null;
      return d
          .whereType<Map<String, dynamic>>()
          .map(ServiceVisit.fromJson)
          .toList();
    } on DioException {
      return null;
    }
  }

  /// Saves how the next service is worked out for this car (App_User_
  /// SetPmBasis); App_Vehicle_NextPM then applies it on every screen.
  Future<bool> setPmBasis({
    required String vin,
    required int userId,
    required PmBasis basis,
  }) async {
    try {
      final res = await _api.post<Map<String, dynamic>>(
        ApiPaths.accountPmBasis,
        body: {'vin': vin, 'userId': userId, 'basis': basis.wire},
      );
      return res.data?['ok'] == true;
    } on DioException {
      return false;
    }
  }

  /// PLANNED (FeatureFlags.guestDueService): the due service for a model
  /// at a typed odometer, for guests / cars outside the garage (no VIN).
  /// Same NextPm shape as [nextPm]. Contract:
  /// docs/integration/guest_odometer.md.
  static const nextPmEstimatePath = '/api/app/maintenance/next-pm/estimate';

  /// Background enrichment: null on failure hides the estimate (r31 #28).
  Future<NextPm?> nextPmEstimate({
    required String modelCode,
    required int km,
  }) async {
    try {
      final res = await _api.get<dynamic>(
        nextPmEstimatePath,
        query: {'modelCode': modelCode, 'km': km},
      );
      final d = res.data;
      return res.statusCode == 200 && d is Map<String, dynamic>
          ? NextPm.fromJson(d)
          : null;
    } on DioException {
      return null;
    }
  }

  /// Not called by a screen today; lenient (r31 #28) until one shows it.
  Future<List<OrderTrackingStep>> orderTracking(int cartId) async {
    try {
      final res = await _api
          .get<List<dynamic>>('${ApiPaths.accountOrders}/$cartId/tracking');
      return (res.data ?? [])
          .whereType<Map<String, dynamic>>()
          .map(OrderTrackingStep.fromJson)
          .toList();
    } on DioException {
      return const [];
    }
  }
}
