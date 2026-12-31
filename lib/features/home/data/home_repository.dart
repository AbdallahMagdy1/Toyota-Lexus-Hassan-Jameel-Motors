import '../../../shared/data/car_signals.dart' show OnlineStockIndex;
import 'package:dio/dio.dart';

import '../../../core/brand/brand_scope.dart';
import '../../../core/constants/api_paths.dart';
import '../../../core/network/api_client.dart';
import '../domain/home_models.dart';

final class HomeRepository {
  HomeRepository(this._api);

  final ApiClient _api;

  /// One request paints the whole home page (server-side warmed aggregate).
  ///
  /// `fresh: true` bypasses the stale-while-revalidate disk cache
  /// (SwrCacheInterceptor) and hits the network, so pull-to-refresh reflects
  /// live inventory immediately — a car that just sold drops off the home rail
  /// at once instead of lingering behind the cached payload.
  Future<HomeFeed?> fetch(String brandKey, {bool fresh = false}) async {
    try {
      final res = await _api.get<Map<String, dynamic>>(
        ApiPaths.home,
        query: {'brand': brandKey},
        options: fresh ? Options(extra: const {'fresh': true}) : null,
      );
      final data = res.data;
      if (res.statusCode != 200 || data == null) return null;
      // Defensive brand pass on the buy-online rail for servers deployed
      // before the backend filter existed: Lexus shows only Lexus rows,
      // Toyota (the house brand) everything that isn't Lexus.
      final online = data['onlineVehicles'];
      if (online is List) {
        bool isLexus(Map m) =>
            (m['brandEn']?.toString().toLowerCase() ?? '').contains('lexus') ||
            (m['brandAr']?.toString() ?? '').contains('لكزس');
        data['onlineVehicles'] = online
            .whereType<Map<String, dynamic>>()
            .where((m) => brandKey == 'lexus' ? isLexus(m) : !isLexus(m))
            .toList();
      }
      final feed = HomeFeed.fromJson(scopeHomeFeedJson(data, brandKey));
      // Model cards price from these units (one rule with the car page).
      OnlineStockIndex.remember(feed.onlineVehicles);
      return feed;
    } catch (_) {
      return null;
    }
  }

  /// Protection & shading packages for a selected model (ProductTypeID).
  Future<List<ProtectionService>> protectionByModel(
      String productTypeId, String? brandId) async {
    try {
      final res = await _api.get<Map<String, dynamic>>(
        ApiPaths.protectionByModel,
        query: {'productTypeId': productTypeId, 'brandId': ?brandId},
      );
      final services = res.data?['services'] as List<dynamic>? ?? [];
      return services
          .whereType<Map<String, dynamic>>()
          .map(ProtectionService.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  /// Spare parts for a main category tab (+ optional sub-category).
  Future<List<SparePart>> partsByCategory(String? categoryId, {String? subCategoryId}) async {
    try {
      final res = await _api.post<Map<String, dynamic>>(
        ApiPaths.partsSearch,
        body: {
          'isStock': true,
          'pageSize': 10,
          'cat': ?categoryId,
          'subCat': ?subCategoryId,
        },
      );
      final items = res.data?['items'] as List<dynamic>? ?? [];
      return items.whereType<Map<String, dynamic>>().map(SparePart.fromJson).toList();
    } catch (_) {
      return const [];
    }
  }
}

/// Brand pass over every list of the home aggregate (models, offers, used
/// cars, parts) — shared/unknown rows stay, the other brand's rows go.
Map<String, dynamic> scopeHomeFeedJson(Map<String, dynamic> j, String brand) {
  // Copy rather than mutate in place: decoded/literal maps may be covariantly
  // typed (e.g. Map<String, List<Map<String, Object>>>), so writing a
  // List<Map<String, dynamic>> back into them throws.
  final out = Map<String, dynamic>.of(j);
  for (final k in ['vehicles', 'usedCars', 'spareParts']) {
    if (out[k] is List) out[k] = scopeJsonList(out[k], brand);
  }
  final offers = out['offers'];
  if (offers is Map) {
    final o = Map<String, dynamic>.from(offers);
    for (final k in ['vehicleAndFinance', 'maintenanceAndParts']) {
      if (o[k] is List) o[k] = scopeJsonList(o[k], brand);
    }
    out['offers'] = o;
  }
  return out;
}
