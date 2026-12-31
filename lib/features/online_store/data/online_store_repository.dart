import '../../../shared/data/car_signals.dart' show OnlineStockIndex;
import 'package:dio/dio.dart';

import '../../../core/constants/api_paths.dart';
import '../../../core/di/injector.dart' show appBrand;
import '../../../core/network/api_client.dart';
import '../../../core/network/load_failure.dart';
import '../../home/domain/home_models.dart';
import '../../vehicles/domain/vehicle_models.dart'
    show EquipmentRow, VehicleColor, VehicleColorImage, VehicleGalleryItem;
import '../domain/online_store_models.dart';
import '../domain/pending_car_order.dart';
import '../domain/stock_photos.dart' show CarImagesFeed;

/// Buy-online cycle — same endpoints/DTOs as the website's online store.
final class OnlineStoreRepository {
  OnlineStoreRepository(this._api);

  final ApiClient _api;

  Future<List<OnlineVehicle>> vehicles() async {
    try {
      return await vehiclesOrThrow();
    } on LoadFailure {
      return const [];
    }
  }

  /// [vehicles] for callers that must tell «couldn't load» from «none
  /// listed» (the cart's price re-check would otherwise mark every car
  /// «لم تعد متاحة» on a weak connection — r31 #28).
  Future<List<OnlineVehicle>> vehiclesOrThrow() async {
    try {
      // brand: the Lexus app must never list Toyota cars (and vice versa).
      // dynamic: an error body is an object, not a list.
      final res = await _api.get<dynamic>(
        '/api/app/online/vehicles',
        query: {'brand': appBrand},
      );
      final failure = LoadFailure.fromStatus(res.statusCode);
      if (failure != null) throw failure;
      final data = res.data;
      final list = (data is List ? data : const [])
          .whereType<Map<String, dynamic>>()
          .map(OnlineVehicle.fromJson)
          .toList();
      // Defensive client-side pass for servers deployed before the brand
      // filter existed: Lexus keeps only explicit Lexus rows, Toyota (the
      // house brand) keeps everything that isn't Lexus.
      bool isLexus(OnlineVehicle v) =>
          (v.brandEn ?? '').toLowerCase().contains('lexus') ||
          (v.brandAr ?? '').contains('لكزس');
      final mine = appBrand == 'lexus'
          ? list.where(isLexus).toList()
          : list.where((v) => !isLexus(v)).toList();
      // Model cards price from these units (one rule with the car page).
      OnlineStockIndex.remember(mine);
      return mine;
    } on DioException catch (e) {
      throw LoadFailure.fromDio(e);
    }
  }

  /// Detail row (SliderVehicleDto shape) — carries the stock `sn` the quick
  /// reservation requires.
  /// Background enrichment of the car page (it draws from the list row);
  /// a deep link uses it too and says «لم يعد هذا متاحًا» on null (r31 #28).
  Future<SliderVehicle?> detail(String slug) async {
    try {
      final res = await _api.get<Map<String, dynamic>>(
        '/api/app/online/vehicles/$slug',
      );
      return res.statusCode == 200 && res.data != null
          ? SliderVehicle.fromJson(res.data!)
          : null;
    } on DioException {
      return null;
    }
  }

  /// Equipment/spec rows of every trim in the car's model group + year —
  /// the website's online detail specs source (filter to the trim with
  /// equipmentsForTrim).
  /// Background enrichment: no rows → the specs link hides (r31 #28).
  Future<List<EquipmentRow>> equipments(String slug) async {
    try {
      final res = await _api.get<List<dynamic>>(
        '/api/app/vehicles/$slug/equipments',
      );
      return (res.data ?? [])
          .whereType<Map<String, dynamic>>()
          .map(EquipmentRow.fromJson)
          .toList();
    } on DioException {
      return const [];
    }
  }

  /// The model's full colour palette — carries the INTERIOR swatch image
  /// (interiorImage) the stock-colour list lacks; matched by colorId.
  /// Background enrichment: no palette → no swatches (r31 #28).
  Future<List<VehicleColor>> palette(String slug) async {
    try {
      final res = await _api.get<List<dynamic>>(
        '/api/app/vehicles/$slug/colors',
      );
      return (res.data ?? [])
          .whereType<Map<String, dynamic>>()
          .map(VehicleColor.fromJson)
          .toList();
    } on DioException {
      return const [];
    }
  }

  /// Per-colour car photos (/vehicles/{slug}/color-images — the same
  /// read-only feed «كل الموديلات» shows); matched by exterior code.
  /// Background enrichment: no colour photos → the list photo (r31 #28).
  Future<List<VehicleColorImage>> colorImages(String slug) async {
    try {
      final res = await _api.get<List<dynamic>>(
        '/api/app/vehicles/$slug/color-images',
      );
      return (res.data ?? [])
          .whereType<Map<String, dynamic>>()
          .map(VehicleColorImage.fromJson)
          .toList();
    } on DioException {
      return const [];
    }
  }

  /// The model's photo gallery (/vehicles/{slug}/gallery), read-only.
  /// Background enrichment: no gallery → the stage photo alone (r31 #28).
  Future<List<VehicleGalleryItem>> gallery(String slug) async {
    try {
      final res = await _api.get<List<dynamic>>(
        '/api/app/vehicles/$slug/gallery',
      );
      return (res.data ?? [])
          .whereType<Map<String, dynamic>>()
          .map(VehicleGalleryItem.fromJson)
          .toList();
    } on DioException {
      return const [];
    }
  }

  /// Real showroom photos of every online stock car, per product and per
  /// chassis (sn) + colour (`/api/app/online/car-images`, the website's
  /// `api/online/car-images`). Cached for [carImagesTtl] like the website;
  /// concurrent callers share one request. 404 (not deployed yet) or any
  /// failure → [CarImagesFeed.unavailable] (empty; the page falls back to
  /// the stock detail photos), never an error.
  Future<CarImagesFeed> carImages() {
    final cached = _carImages;
    if (cached != null && _now().difference(cached.at) < carImagesTtl) {
      return Future.value(cached.feed);
    }
    return _carImagesPending ??= _fetchCarImages()
        .then((feed) {
          _carImages = (feed: feed, at: _now());
          return feed;
        })
        .whenComplete(() => _carImagesPending = null);
  }

  /// The website caches the same feed for 60 s.
  static const carImagesTtl = Duration(seconds: 60);

  /// Path of the car-images feed.
  static const carImagesPath = '/api/app/online/car-images';

  ({CarImagesFeed feed, DateTime at})? _carImages;
  Future<CarImagesFeed>? _carImagesPending;

  DateTime Function() _now = DateTime.now;

  /// Clock seam (tests).
  set debugClock(DateTime Function() now) => _now = now;

  Future<CarImagesFeed> _fetchCarImages() async {
    try {
      final res = await _api.get<dynamic>(carImagesPath);
      final data = res.data;
      if (res.statusCode != 200 || data is! Map<String, dynamic>) {
        return CarImagesFeed.unavailable;
      }
      return CarImagesFeed.fromJson(data);
    } on Object {
      return CarImagesFeed.unavailable;
    }
  }

  /// "Pick a bank" — figures precomputed per price by the API.
  /// Background enrichment: no banks → no monthly line (r31 #28).
  /// With the car ([car]: brand + group [+ year, trim]) each bank's figures
  /// use THAT car's rate — its bank-offer rate while an offer covers it,
  /// else the bank's base (mig 376, same as the website checkout).
  Future<List<BankOffer>> banks(double? price, {OnlineVehicle? car}) async {
    String? id(String? s) {
      final v = (s ?? '').trim();
      return v.isEmpty ? null : v;
    }

    final brand = id(car?.brandId), group = id(car?.carGroupId);
    final withCar = brand != null && group != null;
    // the API's year is a number — anything else is left out (any year)
    final year = int.tryParse(id(car?.year) ?? '');
    try {
      final res = await _api.get<List<dynamic>>(
        '/api/app/online/banks',
        query: {
          'price': ?price,
          if (withCar) 'brandId': brand,
          if (withCar) 'groupId': group,
          if (withCar) 'year': ?year,
          if (withCar) 'type': ?id(car?.type),
        },
      );
      return (res.data ?? [])
          .whereType<Map<String, dynamic>>()
          .map(BankOffer.fromJson)
          .toList();
    } on DioException {
      return const [];
    }
  }

  /// The agreed applicant types — G4 individuals / G3 companies — shown
  /// whenever the API answers without custGroups so the "نوع مقدم الطلب"
  /// picker is never empty.
  static const List<CustGroup> kDefaultCustGroups = [
    CustGroup(
      id: 'G4',
      nameAr: 'فرد',
      nameEn: 'Individual',
      needIdentity: true,
      // Board BuyReserve segment (FeatureFlags.custGroupShortLabels).
      shortNameAr: 'فرد',
      shortNameEn: 'Individual',
    ),
    CustGroup(
      id: 'G3',
      nameAr: 'شركة / مؤسسة',
      nameEn: 'Company',
      needIdentity: false,
      shortNameAr: 'شركة / مؤسسة',
      shortNameEn: 'Company',
    ),
  ];

  static FormSettings _withCustGroupFallback(FormSettings s) =>
      s.custGroups.isNotEmpty
      ? s
      : FormSettings(
          custGroups: kDefaultCustGroups,
          cities: s.cities,
        );

  /// Cities and buyer types for the request forms. Lenient:
  /// the buyer types fall back to the defaults. [strict] (the car page's
  /// buy step): a failed load throws [LoadFailure] (r31 #28).
  Future<FormSettings> formSettings({bool strict = false}) => guardRead(
    strict: strict,
    notFoundIsEmpty: false,
    fallback: _withCustGroupFallback(const FormSettings()),
    () async {
      final res = await _api.get<dynamic>('/api/app/online/form-settings');
      throwIfFailed(res.statusCode);
      final d = res.data;
      return _withCustGroupFallback(
        d is Map<String, dynamic>
            ? FormSettings.fromJson(d)
            : const FormSettings(),
      );
    },
  );

  /// The deposit per brand. [strict] (the reserve step): a failed load
  /// throws — a deposit is never taken from a default (r31 #28).
  Future<ReservationSettings> reservationSettings({bool strict = false}) =>
      guardRead(
        strict: strict,
        notFoundIsEmpty: false,
        fallback: const ReservationSettings(),
        () async {
          final res = await _api.get<dynamic>(
            '/api/app/online/reservation-settings',
          );
          throwIfFailed(res.statusCode);
          final d = res.data;
          return d is Map<String, dynamic>
              ? ReservationSettings.fromJson(d)
              : const ReservationSettings();
        },
      );

  Future<SubmissionResult> submitContact(Map<String, dynamic> body) =>
      _post('/api/app/online/contact-requests', body);

  Future<SubmissionResult> submitFinance(Map<String, dynamic> body) =>
      _post('/api/app/online/finance-requests', body);

  Future<SubmissionResult> submitReservation(Map<String, dynamic> body) =>
      _post('/api/app/online/reservations', body);

  /// The old store's BUY: down-payment reservation via
  /// Site_Reservation_Car_Payment (MyFatoorah). Returns the raw result
  /// {status, urlPayment, sadadNumber, orderId, messageError}.
  Future<Map<String, dynamic>?> reservationPay(
    Map<String, dynamic> body,
  ) async {
    try {
      final res = await _api.post<Map<String, dynamic>>(
        '/api/app/online/reservations/pay',
        body: body,
      );
      return res.data;
    } on DioException catch (e) {
      final d = e.response?.data;
      return d is Map<String, dynamic> ? d : null;
    }
  }

  /// PLANNED (FeatureFlags.guestReservation): guest down-payment
  /// reservation — the same body as [reservationPay] plus the buyer's
  /// name / phone / identity / email, without a signed-in userId. Same
  /// response shape {status, urlPayment, sadadNumber, orderId, orderGuid,
  /// messageError}. Endpoint does not exist yet; see
  /// docs/integration/buy_online.md.
  Future<Map<String, dynamic>?> guestReservationPay(
    Map<String, dynamic> body,
  ) async {
    try {
      final res = await _api.post<Map<String, dynamic>>(
        '/api/app/online/reservations/guest-pay',
        body: body,
      );
      return res.data;
    } on DioException catch (e) {
      final d = e.response?.data;
      return d is Map<String, dynamic> ? d : null;
    }
  }

  /// PLANNED (FeatureFlags.taxInvoicePdf): a short-lived link to the car
  /// order's tax invoice PDF. Null until issued (404) or on error.
  /// Contract: docs/integration/tax_invoice_pdf.md.
  static String taxInvoicePath(String salesOrderGuid) =>
      '/api/app/online/orders/${Uri.encodeComponent(salesOrderGuid)}/invoice';

  /// Null = no invoice link yet: the button stays hidden (r31 #28).
  Future<Uri?> taxInvoiceUrl(String salesOrderGuid) async {
    try {
      final res = await _api.get<dynamic>(taxInvoicePath(salesOrderGuid));
      final d = res.data;
      final url = d is Map ? '${d['url'] ?? ''}'.trim() : '';
      if (res.statusCode != 200 || url.isEmpty || url == 'null') return null;
      final uri = Uri.tryParse(url);
      return uri != null && uri.scheme == 'https' ? uri : null;
    } on DioException {
      return null;
    }
  }

  /// One reservation draft by its deposit OrderGUID — the post-payment
  /// "complete purchase" resume (website getCarReservationByGuid).
  /// Null = no such reservation (404 / empty). A dropped connection or a
  /// server error throws [LoadFailure]: «تعذّر التحميل» + retry, not
  /// «لم نجد هذا الحجز» (r31 #28).
  Future<CarReservation?> reservationByGuid(String guid) => guardRead(
    strict: true,
    fallback: null,
    () async {
      final res = await _api.get<dynamic>(
        '/api/app/online/reservations/by-guid',
        query: {'guid': guid},
      );
      throwIfFailed(res.statusCode);
      final d = res.data;
      return d is Map<String, dynamic> ? CarReservation.fromJson(d) : null;
    },
  );

  /// The signed-in user's orders (GET /api/app/account/orders — the
  /// website's "My orders"). Empty on any error.
  /// Read by «طلباتي» (car purchase orders, CarOrdersMiniList).
  Future<List<UserOrderRow>> myOrders(int userId) async {
    try {
      final res = await _api.get<List<dynamic>>(
        ApiPaths.accountOrders,
        query: {'userId': userId},
      );
      return (res.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(UserOrderRow.fromJson)
          .toList();
    } on DioException {
      return const [];
    }
  }

  /// Orders_PendingPay: an earlier order for the same stock car [sn] whose
  /// deposit is still unpaid, so «أكمل الدفع» resumes it instead of
  /// creating a second reservation. Reads only existing GETs: the orders
  /// list, then the reservation detail (which carries the SN) for each
  /// order still awaiting payment, newest first, at most [maxLookups].
  /// Null when none is pending or the lookup fails (the caller then
  /// creates a new order, as before).
  Future<PendingCarOrder?> pendingCarOrder({
    required int userId,
    required String sn,
    int maxLookups = 5,
  }) async {
    if (userId <= 0 || sn.trim().isEmpty) return null;
    final open = (await myOrders(userId)).where((o) => o.awaitsPayment).toList()
      ..sort(
        (a, b) =>
            (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)),
      );
    for (final o in open.take(maxLookups)) {
      final r = await reservationByGuid(o.guid!);
      if (r == null || !sameStockCar(r.sn, sn)) continue;
      return PendingCarOrder(
        guid: o.guid!,
        orderId: r.orderId ?? o.cartId,
        urlPayment: o.urlPayment,
        sadadNumber: o.sadadNumber ?? r.sadadNumber,
        total: o.total ?? r.reqDownPayment,
        createdAt: o.createdAt,
      );
    }
    return null;
  }

  /* ── Post-deposit continuation — the website's /api/carso wrappers ── */

  /// The ERP webreports URL for the online-registration sales contract —
  /// same constant as the website's contractPdfUrl().
  static String contractPdfUrl(String orderGuid) =>
      'https://cloud.hassanjameel.com.sa/tools/webreports?ObjectName=MInvoiceOnline'
      '&GUID=${Uri.encodeComponent(orderGuid)}'
      '&ReportID=329B1875-3DB2-4AC5-B8ED-3A9D2B511D11&type=OnlineRegistration';

  // Site_Car_Payment / the PDF proxy can be slow (order creation + ERP
  // report render) — give them a longer receive window than the default.
  static const _slow = Duration(seconds: 60);

  /// Site_Car_Payment — order-init (InitializeOrder:true → OrderGUID/OrderId)
  /// AND the final charge (InitializeOrder:false → URL_Payment/SadadNumber).
  Future<List<Map<String, dynamic>>> carsoCarPayment(
    Map<String, dynamic> payload,
  ) async {
    try {
      final res = await _api.dio.post<List<dynamic>>(
        '/api/app/carso/car-payment',
        data: payload,
        options: Options(receiveTimeout: _slow),
      );
      return (res.data ?? []).whereType<Map<String, dynamic>>().toList();
    } on DioException {
      return const [];
    }
  }

  /// Payment status by sales-order GUID (after the gateway callback).
  /// Polled after the gateway: an empty answer means «not confirmed yet»
  /// and the poll asks again (r31 #28).
  Future<List<Map<String, dynamic>>> carsoPaymentStatus(String guid) async {
    try {
      final res = await _api.post<List<dynamic>>(
        '/api/app/carso/car-payment/status?id=${Uri.encodeComponent(guid)}',
      );
      return (res.data ?? []).whereType<Map<String, dynamic>>().toList();
    } on DioException {
      return const [];
    }
  }

  /// Absher OTP as the digital signature on the contract — send then verify.
  Future<Map<String, dynamic>?> carsoSignSend(
    String identityNumber,
    String lang,
  ) => _postOne('/api/app/carso/sign/send', {
    'identityNumber': identityNumber,
    'lang': lang,
  });

  Future<Map<String, dynamic>?> carsoSignVerify(
    String identityNumber,
    String codeOtp,
  ) => _postOne('/api/app/carso/sign/verify', {
    'identityNumber': identityNumber,
    'codeOtp': codeOtp,
  });

  /// Contract PDF via the allow-listed server-side proxy → base64 string.
  /// Null = the PDF couldn't be fetched: the viewer offers the link.
  Future<String?> carsoAgreementPdf(String url) async {
    try {
      final res = await _api.dio.post<String>(
        '/api/app/carso/agreement-pdf',
        data: {'url': url},
        options: Options(
          receiveTimeout: _slow,
          responseType: ResponseType.plain,
        ),
      );
      final b64 = res.data;
      return (res.statusCode == 200 && b64 != null && b64.isNotEmpty)
          ? b64
          : null;
    } on DioException {
      return null;
    }
  }

  /// The vehicle's delivery-schedule row (GUID/SiteID/StandardDeliveryDuration).
  /// [strict] (the delivery step): a failed load throws [LoadFailure] — it
  /// is not «the order is still being confirmed» (r31 #28).
  Future<List<Map<String, dynamic>>> carsoDeliveryVehicle(
    String sn,
    String salesOrderId,
    String guestId, {
    bool strict = false,
  }) => guardRead(
    strict: strict,
    fallback: const <Map<String, dynamic>>[],
    () async {
      final res = await _api.get<dynamic>(
        '/api/app/carso/delivery/vehicle',
        query: {'sn': sn, 'salesOrderId': salesOrderId, 'guestId': guestId},
      );
      throwIfFailed(res.statusCode);
      final d = res.data;
      return (d is List ? d : const []).whereType<Map<String, dynamic>>().toList();
    },
  );

  /// Available delivery slots (FromTime/ToTime) for a date + site.
  /// [strict]: a failed load throws — not «لا توجد مواعيد» (r31 #28).
  Future<List<Map<String, dynamic>>> carsoDeliveryAvailable(
    String date,
    String siteId,
    bool standardDuration, {
    bool strict = false,
  }) => guardRead(
    strict: strict,
    fallback: const <Map<String, dynamic>>[],
    () async {
      final res = await _api.get<dynamic>(
        '/api/app/carso/delivery/available',
        query: {
          'date': date,
          'siteId': siteId,
          'standardDuration': standardDuration ? 'true' : 'false',
        },
      );
      throwIfFailed(res.statusCode);
      final d = res.data;
      return (d is List ? d : const []).whereType<Map<String, dynamic>>().toList();
    },
  );

  /// Book a delivery slot (writes BookingFrom/BookingTo by schedule GUID).
  Future<Map<String, dynamic>?> carsoDeliveryBook(
    String guid,
    String bookingFrom,
    String bookingTo,
  ) => _postOne('/api/app/carso/delivery/book', {
    'guid': guid,
    'bookingFrom': bookingFrom,
    'bookingTo': bookingTo,
  });

  /// POST returning a single dynamic row — tolerates both an object and a
  /// one-row array body (the procs return either).
  Future<Map<String, dynamic>?> _postOne(
    String path,
    Map<String, dynamic> body,
  ) async {
    try {
      final res = await _api.post<dynamic>(path, body: body);
      final d = res.data;
      if (d is Map<String, dynamic>) return d;
      if (d is List) return d.whereType<Map<String, dynamic>>().firstOrNull;
      return null;
    } on DioException {
      return null;
    }
  }

  Future<SubmissionResult> _post(String path, Map<String, dynamic> body) async {
    try {
      final res = await _api.post<Map<String, dynamic>>(path, body: body);
      if (res.data != null) return SubmissionResult.fromJson(res.data!);
      return const SubmissionResult(ok: false);
    } on DioException {
      return const SubmissionResult(ok: false, error: 'network');
    }
  }
}
