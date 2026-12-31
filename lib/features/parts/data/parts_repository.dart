import 'package:dio/dio.dart';

import '../../../core/constants/api_paths.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/load_failure.dart';
import '../domain/parts_kit.dart';
import '../domain/parts_pickup.dart';
import '../domain/parts_models.dart';
import '../domain/part_availability.dart';

/// Spare-parts cycle — same endpoints/DTOs as the website's /parts page.
final class PartsRepository {
  PartsRepository(this._api);

  final ApiClient _api;

  Future<PartsFilters> filters() async {
    try {
      final res = await _api.get<Map<String, dynamic>>(ApiPaths.partsFilters);
      return res.data == null
          ? const PartsFilters()
          : PartsFilters.fromJson(res.data!);
    } on DioException {
      return const PartsFilters();
    }
  }

  /// Dashboard Parts Banners (brand: 1=Toyota, 2=Lexus).
  Future<List<PartsBanner>> banners(int brand) async {
    try {
      final res = await _api
          .get<List<dynamic>>(ApiPaths.partsBanners, query: {'brand': brand});
      return (res.data ?? [])
          .whereType<Map<String, dynamic>>()
          .map(PartsBanner.fromJson)
          .toList();
    } on DioException {
      return const [];
    }
  }

  /// Dashboard-managed parts-page hero (App Onboarding placement
  /// 'parts_hero', brand-aware).
  Future<PartsHero?> hero(String brandKey) async {
    try {
      final res = await _api.get<List<dynamic>>(ApiPaths.onboarding,
          query: {'placement': 'parts_hero', 'brand': brandKey});
      final row =
          (res.data ?? []).whereType<Map<String, dynamic>>().firstOrNull;
      return row == null ? null : PartsHero.fromJson(row);
    } on DioException {
      return null;
    }
  }

  /// [searchOrThrow], with a failed call read as an empty result — only for
  /// best-effort teasers (store rail, quick search) that hide on empty.
  Future<PartsSearchResult> search({
    String? freeText,
    String? cat,
    String? subCat,
    bool inStockOnly = false,
    String? modelCode,
    int pageNumber = 1,
    int pageSize = 12,
    String? sortBy,
    String sortDir = 'DESC',
  }) async {
    try {
      return await searchOrThrow(
        freeText: freeText,
        cat: cat,
        subCat: subCat,
        inStockOnly: inStockOnly,
        modelCode: modelCode,
        pageNumber: pageNumber,
        pageSize: pageSize,
        sortBy: sortBy,
        sortDir: sortDir,
      );
    } on LoadFailure {
      return const PartsSearchResult();
    }
  }

  /// POST search — website payload (EpartSearchPayload). A null [sortBy]
  /// keeps the backend's relevance ranking (App_Parts_Search). Throws
  /// [LoadFailure] when the call fails, so the parts list can say
  /// "couldn't load · retry" instead of "no parts".
  Future<PartsSearchResult> searchOrThrow({
    String? freeText,
    String? cat,
    String? subCat,
    bool inStockOnly = false,
    String? modelCode,
    int pageNumber = 1,
    int pageSize = 12,
    String? sortBy,
    String sortDir = 'DESC',
  }) async {
    try {
      final res = await _api.post<Map<String, dynamic>>(
        ApiPaths.partsSearch,
        body: {
          'freeText': (freeText ?? '').trim().isEmpty ? null : freeText!.trim(),
          'cat': cat,
          'subCat': subCat,
          'isStock': inStockOnly,
          // Registered users: only parts that fit their car (App_Parts_Search @ModelCode).
          if ((modelCode ?? '').isNotEmpty) 'modelCode': modelCode,
          'pageNumber': pageNumber,
          'pageSize': pageSize,
          'sortBy': sortBy,
          'sortDir': sortDir,
        },
      );
      return res.data == null
          ? const PartsSearchResult()
          : PartsSearchResult.fromJson(res.data!);
    } on DioException catch (e) {
      throw LoadFailure.fromDio(e);
    }
  }

  /// Order-level coupon (Site coupon procs). Returns (valid, couponId,
  /// discountAmount, message) — the server computes the discount. Throws
  /// [LoadFailure] when the check itself fails (offline, 5xx): that is
  /// "couldn't check the code", never "invalid code".
  Future<(bool, int?, double, String?)> validateCoupon(
      String code, List<Map<String, dynamic>> items, String lang) async {
    try {
      final res = await _api.post<Map<String, dynamic>>(
        '/api/app/parts/coupon',
        body: {'code': code, 'items': items, 'lang': lang},
      );
      final d = res.data ?? const {};
      final valid = d['valid'] == true || d['found'] == true;
      return (
        valid,
        (d['couponId'] as num?)?.toInt(),
        ((d['discountAmount'] ?? d['amount']) as num?)?.toDouble() ?? 0,
        d['message']?.toString(),
      );
    } on DioException catch (e) {
      throw LoadFailure.fromDio(e);
    }
  }

  /// The website's exact checkout (Site_SpareParts_Payment): creates the
  /// sales order and returns the provider URL / Sadad number.
  Future<Map<String, dynamic>?> checkout(Map<String, dynamic> payload) async {
    try {
      final res = await _api.post<Map<String, dynamic>>(
        '/api/app/parts/checkout',
        body: payload,
      );
      return res.data;
    } on DioException {
      return null;
    }
  }

  /// PLANNED (FeatureFlags.partsMaintenanceKit / partOffers): the due
  /// maintenance kit and the running offer for the customer's car. Null on
  /// any error (both cards stay hidden). Contract:
  /// docs/integration/parts_maintenance_kit.md.
  static const homeExtrasPath = '/api/app/parts/home-extras';

  Future<PartsHomeExtras?> homeExtras({
    required String modelCode,
    String? vin,
    required int brand,
  }) async {
    try {
      final res = await _api.get<dynamic>(
        homeExtrasPath,
        query: {
          'modelCode': modelCode,
          if ((vin ?? '').isNotEmpty) 'vin': vin,
          'brand': brand,
        },
      );
      final d = res.data;
      return res.statusCode == 200 && d is Map<String, dynamic>
          ? PartsHomeExtras.fromJson(d)
          : null;
    } on DioException {
      return null;
    }
  }

  /// PLANNED (FeatureFlags.partsPickupEstimate): when these lines would be
  /// ready at [branchId] (null = the customer's default / nearest branch).
  /// Null on any error. Contract: integration/parts_pickup_estimate.md.
  static const pickupEstimatePath = '/api/app/parts/pickup-estimate';

  Future<PartsPickupEstimate?> pickupEstimate({
    String? branchId,
    required List<Map<String, dynamic>> products,
  }) async {
    try {
      final res = await _api.post<dynamic>(
        pickupEstimatePath,
        body: {'branchId': branchId, 'products': products},
      );
      return res.statusCode == 200
          ? PartsPickupEstimate.fromJson(res.data)
          : null;
    } on DioException {
      return null;
    }
  }

  /// GET /api/app/parts/{guid} (EpartPartDetailDto, the website's part
  /// page): stock per branch + delivery times per city. Kept in memory for
  /// ten minutes (the server caches it as long), so the cart lines reuse
  /// what the detail page loaded. Null on any error or a bad GUID.
  static final Map<String, (DateTime, PartAvailability?)> _availCache = {};

  Future<PartAvailability?> availability(String guid) async {
    final g = guid.trim();
    if (!_guidRe.hasMatch(g)) return null;
    final hit = _availCache[g];
    if (hit != null && DateTime.now().difference(hit.$1).inMinutes < 10) {
      return hit.$2;
    }
    try {
      final res = await _api.get<dynamic>('/api/app/parts/$g');
      final a = res.statusCode == 200 ? PartAvailability.fromJson(res.data) : null;
      _availCache[g] = (DateTime.now(), a);
      return a;
    } on DioException {
      return null;
    }
  }

  /// A shared part link (/parts/{guid}, r31 #32): the part itself from
  /// the same GET /api/app/parts/{guid} the detail page already calls
  /// (its `detail` block, EpartDetailDto). Null when the GUID is bad or
  /// the part is gone; throws [LoadFailure] when it couldn't be loaded.
  Future<PartItem?> partByGuid(String guid) async {
    final g = guid.trim();
    if (!_guidRe.hasMatch(g)) return null;
    try {
      final res = await _api.get<dynamic>('/api/app/parts/$g');
      final failure = LoadFailure.fromStatus(res.statusCode);
      if (failure != null) {
        if (failure.kind == LoadFailureKind.notFound) return null;
        throw failure;
      }
      final data = res.data;
      _availCache[g] = (DateTime.now(), PartAvailability.fromJson(data));
      final d = data is Map<String, dynamic> ? data['detail'] : null;
      if (d is! Map<String, dynamic>) return null;
      final part = PartItem.fromJson({
        ...d,
        'guid': d['guid'] ?? g,
        // EpartDetailDto names the prices price / discount.
        'salesPrice': d['salesPrice'] ?? d['price'],
        'salesPriceDiscount': d['salesPriceDiscount'] ?? d['discount'],
      });
      return part.name('ar').isEmpty ? null : part;
    } on DioException catch (e) {
      final f = LoadFailure.fromDio(e);
      if (f.kind == LoadFailureKind.notFound) return null;
      throw f;
    }
  }

  static final _guidRe = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  /// Confirm the order's payment after returning from the provider.
  Future<Map<String, dynamic>?> paymentStatus(
      String orderGuid, String payType) async {
    try {
      final res = await _api.post<Map<String, dynamic>>(
        '/api/app/parts/payment-status',
        body: {'orderGuid': orderGuid, 'payType': payType},
      );
      return res.data;
    } on DioException {
      return null;
    }
  }
}
