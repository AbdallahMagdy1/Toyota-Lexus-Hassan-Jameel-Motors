import 'package:flutter/foundation.dart';

import '../../core/config/feature_switches.dart';
import '../../core/di/injector.dart';
import '../../core/network/api_client.dart';
import 'content_models.dart';
import 'content_repository.dart';

/// Account «الأخبار · جديد اليوم» (FeatureFlags.accountNewsToday): true
/// when the brand has an article dated today in the existing news list.
/// Loaded once per brand while the flag is on; never requests while off.
abstract final class NewsToday {
  static final has = ValueNotifier<bool>(false);
  static String? _loadedFor;

  /// Test seam for the news list.
  @visibleForTesting
  static Future<List<NewsItem>> Function()? loaderOverride;

  static bool anyToday(List<NewsItem> items, DateTime now, String brandDbId) =>
      items.any((n) {
        final d = n.createdDate?.toLocal();
        return d != null &&
            n.visibleForBrand(brandDbId) &&
            d.year == now.year &&
            d.month == now.month &&
            d.day == now.day;
      });

  static void ensure(String brandDbId) {
    if (!FeatureSwitches.accountNewsToday || _loadedFor == brandDbId) return;
    _loadedFor = brandDbId;
    final load =
        loaderOverride ?? () => ContentRepository(sl<ApiClient>()).news();
    load().then((items) {
      has.value = anyToday(items, DateTime.now(), brandDbId);
    });
  }

  @visibleForTesting
  static void reset() {
    _loadedFor = null;
    has.value = false;
  }
}
