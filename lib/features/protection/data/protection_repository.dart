import 'package:dio/dio.dart';

import '../../../core/constants/api_paths.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/load_failure.dart';
import '../../coupons/data/coupons_repository.dart';
import '../../account/domain/booking_rules.dart';
import '../../coupons/domain/coupon_models.dart';
import '../domain/protection_models.dart';

/// Protection & shading / maintenance-booking cycle — same endpoints as the
/// website's /maintenance page.
final class ProtectionRepository {
  ProtectionRepository(this._api);

  final ApiClient _api;

  /// Silent by design (r31 #28): a safety fallback, not missing data.
  /// The dashboard's same-day booking rule. When the rules can't be loaded
  /// (no endpoint, error, bad payload) the conservative fallback applies:
  /// no same-day booking — never promise a slot the branch didn't open.
  Future<BookingRules> bookingRules() async {
    try {
      final res = await _api.get<dynamic>(ApiPaths.maintBookingRules);
      final d = res.data;
      return res.statusCode == 200 && d is Map<String, dynamic>
          ? BookingRules.fromJson(d)
          : _noSameDay;
    } on DioException {
      return _noSameDay;
    }
  }

  static const _noSameDay = BookingRules(sameDayEnabled: false);

  /// /maintenance/settings — groups + product models (the two dropdowns).
  /// [strict] (the protection page, the booking sheet): a failed load
  /// throws [LoadFailure] — error + retry, never empty pickers (r31 #28).
  Future<(List<MaintGroup>, List<MaintModel>)> settings({
    bool strict = false,
  }) => guardRead(
    strict: strict,
    fallback: (const <MaintGroup>[], const <MaintModel>[]),
    () async {
      final res = await _api.get<dynamic>(ApiPaths.maintSettings);
      throwIfFailed(res.statusCode);
      final d = res.data;
      final j = d is Map<String, dynamic> ? d : const <String, dynamic>{};
      List<T> parse<T>(dynamic node, T Function(Map<String, dynamic>) f) =>
          (node is List ? node : const [])
              .whereType<Map<String, dynamic>>()
              .map(f)
              .toList();
      return (
        parse(j['groups'], MaintGroup.fromJson),
        parse(j['productModels'], MaintModel.fromJson),
      );
    },
  );

  /// /parts/filters groups — names + brand of the trim groups settings
  /// omits (completes the model pickers; same endpoint the parts page uses).
  /// Background enrichment: [] keeps the pickers [settings] filled (r31 #28).
  Future<List<MaintGroup>> partsGroups() async {
    try {
      final res = await _api.get<Map<String, dynamic>>(ApiPaths.partsFilters);
      return ((res.data ?? const {})['groups'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(MaintGroup.fromJson)
          .toList();
    } on DioException {
      return const [];
    }
  }

  /// Null = nothing to show. Home uses it as background enrichment; the
  /// protection page reads [protectionByModelOrThrow] (r31 #28).
  Future<ProtectionResult?> protectionByModel(
    String productTypeId,
    String brandId,
  ) async {
    try {
      return await protectionByModelOrThrow(productTypeId, brandId);
    } on LoadFailure {
      return null;
    }
  }

  /// [protectionByModel] for the protection page: a failed load throws.
  Future<ProtectionResult?> protectionByModelOrThrow(
    String productTypeId,
    String brandId,
  ) async {
    try {
      final res = await _api.get<dynamic>(
        ApiPaths.maintProtectionByModel,
        query: {'productTypeId': productTypeId, 'brandId': brandId},
      );
      if (res.statusCode == 404) return null;
      throwIfFailed(res.statusCode);
      final d = res.data;
      return d is Map<String, dynamic> ? ProtectionResult.fromJson(d) : null;
    } on DioException catch (e) {
      throw LoadFailure.fromDio(e);
    }
  }

  /// Main maintenance services catalog (id = GUID, bilingual).
  /// [strict]: the booking sheet's first step (r31 #28).
  Future<List<Map<String, dynamic>>> mainServices({bool strict = false}) =>
      guardRead(
        strict: strict,
        fallback: const <Map<String, dynamic>>[],
        () async {
          final res = await _api.get<dynamic>(
            '/api/app/maintenance/services',
          );
          throwIfFailed(res.statusCode);
          final d = res.data;
          return (d is List ? d : const [])
              .whereType<Map<String, dynamic>>()
              .toList();
        },
      );


  /// First-level sub-services of a main service (Mntc_SubService1).
  /// [strict]: the booking sheet's service step (r31 #28).
  Future<List<Map<String, dynamic>>> subServices1(String mainId, {bool strict = false}) =>
      guardRead(
        strict: strict,
        fallback: const <Map<String, dynamic>>[],
        () async {
          final res = await _api.get<dynamic>(
            '/api/app/maintenance/sub-services-1',
            query: {'mainId': mainId},
          );
          throwIfFailed(res.statusCode);
          final d = res.data;
          return (d is List ? d : const [])
              .whereType<Map<String, dynamic>>()
              .toList();
        },
      );


  /// Periodic (PM) packages for a main service, priced for a model.
  /// [strict]: the booking sheet's package step (r31 #28).
  Future<List<Map<String, dynamic>>> periodicServices(
    String mainId,
    String? modelCode, {
    bool strict = false,
  }) => guardRead(
    strict: strict,
    fallback: const <Map<String, dynamic>>[],
    () async {
      final res = await _api.get<dynamic>(
        '/api/app/maintenance/periodic-services',
        query: {'mainId': mainId, 'modelCode': ?modelCode},
      );
      throwIfFailed(res.statusCode);
      final d = res.data;
      return (d is List ? d : const []).whereType<Map<String, dynamic>>().toList();
    },
  );


  /// [strict]: the booking / protection sheets' branch step (r31 #28).
  Future<List<MaintBranch>> branches({bool strict = false}) => guardRead(
    strict: strict,
    fallback: const <MaintBranch>[],
    () async {
      final res = await _api.get<dynamic>(ApiPaths.maintBranches);
      throwIfFailed(res.statusCode);
      final d = res.data;
      return (d is List ? d : const [])
          .whereType<Map<String, dynamic>>()
          .map(MaintBranch.fromJson)
          .toList();
    },
  );


  /// Available booking hours for a day (real capacity cycle).
  ///
  /// An empty list means the day is really full. A failed request throws
  /// [LoadFailure] so the sheet offers «إعادة المحاولة» instead of «لا
  /// توجد أوقات».
  ///
  /// [service] (dashboard mig 1134): the chosen service as a name trail
  /// («Periodic Maintenance / SERVICE 5000 KM»), as the website sends it.
  /// Periodic maintenance and every other service each stop at their own
  /// last booking hour (dashboard «ساعات العمل والحجز»); none = the later
  /// of the two, as before.
  Future<List<String>> hours(DateTime date, {String? service}) async {
    final svc = service?.trim() ?? '';
    try {
      final res = await _api.get<List<dynamic>>(
        ApiPaths.maintHours,
        query: {
          'date':
              '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
          if (svc.isNotEmpty) 'service': svc,
        },
      );
      final failed = LoadFailure.fromStatus(res.statusCode);
      if (failed != null) throw failed;
      return (res.data ?? []).map((e) => e.toString()).toList();
    } on DioException catch (e) {
      throw LoadFailure.fromDio(e);
    } on TypeError {
      throw const LoadFailure(LoadFailureKind.server);
    }
  }

  /// POST /api/app/coupons/validate-protection — server-computed coupon
  /// verdict for the selected package(s). Failures come back as the quiet
  /// invalid result; a coupon problem never blocks payment.
  Future<CouponResult> validateCoupon({
    required String code,
    required String lang,
    required List<({String productId, double price, String? carCategory})>
    items,
  }) => CouponsRepository(_api).validateProtection(
    code: code,
    lang: lang,
    items: [
      for (final i in items)
        {
          'productId': i.productId,
          'price': i.price,
          'qty': 1,
          'carCategory': i.carCategory,
        },
    ],
  );

  /// POST /maintenance/bookings — audit insert + App_ServiceRequestAdd, so
  /// the order reaches operations + email like every website booking.
  Future<bool> book(Map<String, dynamic> body) async =>
      (await submitBooking(body)).ok;

  /// Same POST as [book], also keeping the reservation number the server
  /// returns (BookingResultDto.bookingId — App_ServiceRequestAdd's
  /// OrderId), shown on the confirmation as «رقم الحجز».
  Future<({bool ok, String? bookingId, bool slotTaken, bool hourNotAllowed})>
  submitBooking(Map<String, dynamic> body) async {
    try {
      final res = await _api.post<Map<String, dynamic>>(
        ApiPaths.maintBookings,
        body: body,
      );
      return parseBookingResult(res.data);
    } on DioException catch (e) {
      // A 409 / an error body naming the slot: the time was taken.
      final r = parseBookingResult(e.response?.data);
      return (
        ok: false,
        bookingId: null,
        slotTaken: r.slotTaken || e.response?.statusCode == 409,
        hourNotAllowed: r.hourNotAllowed,
      );
    }
  }

  /// BookingResultDto {ok, error, bookingId}; the id only counts on a
  /// successful booking and when it is not blank.
  /// `error` «slot-taken» (any spelling with slot + taken / booked /
  /// unavailable) marks the time as already booked;
  /// «booking_hour_not_allowed» ([isHourNotAllowed]) marks a time outside
  /// the work hours or after the service's last booking hour.
  static ({bool ok, String? bookingId, bool slotTaken, bool hourNotAllowed})
  parseBookingResult(Object? data) {
    if (data is! Map) {
      return (
        ok: false,
        bookingId: null,
        slotTaken: false,
        hourNotAllowed: false,
      );
    }
    final ok = data['ok'] == true;
    final id = '${data['bookingId'] ?? ''}'.trim();
    final err = '${data['error'] ?? ''}'.toLowerCase();
    final taken =
        !ok &&
        err.contains('slot') &&
        RegExp(r'taken|booked|unavailable|full|conflict').hasMatch(err);
    return (
      ok: ok,
      bookingId: ok && id.isNotEmpty && id != 'null' ? id : null,
      slotTaken: taken,
      hourNotAllowed: !ok && isHourNotAllowed(err),
    );
  }

  /// The server refused the time (dashboard mig 1134): outside the work
  /// hours, or after the last booking hour of the service type (periodic
  /// maintenance / other services). The new booking and the reschedule
  /// both answer with this code.
  static bool isHourNotAllowed(String? error) =>
      (error ?? '').toLowerCase().contains('booking_hour_not_allowed');

  /// Dashboard mig 1134: the service sent with a protection / tint
  /// package's days and hours, as the website's protection page sends it
  /// («Tinting» / «Protection» + the package name). Neither is periodic
  /// maintenance, so both follow the other services' last booking hour.
  static String hoursServiceFor(ProtectionPackage p) {
    final txt =
        '${p.nameEn} ${p.nameAr} ${p.descriptionEn} ${p.descriptionAr}'
            .toLowerCase();
    final tint =
        txt.contains('tint') || txt.contains('shad') || txt.contains('تظليل');
    final en = (p.nameEn ?? '').trim();
    final name = en.isNotEmpty ? en : (p.nameAr ?? '').trim();
    return [tint ? 'Tinting' : 'Protection', if (name.isNotEmpty) name]
        .join(' / ');
  }
}
