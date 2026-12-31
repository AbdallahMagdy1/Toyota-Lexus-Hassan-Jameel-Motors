import 'package:flutter/foundation.dart';

import '../../../../core/config/feature_switches.dart';
import '../../../../core/di/injector.dart';
import '../../../../core/network/api_client.dart';
import '../../../parts/data/parts_repository.dart';
import '../../../parts/domain/parts_kit.dart';

/// Dashboard tile second lines (FeatureFlags.homeTileDetails): the due kit
/// for «قطع لسيارتي» from the parts home-extras endpoint (same call as the
/// Parts kit card), cached per car for the session. Never requests while
/// the flag is off.
abstract final class HomeTileKit {
  @visibleForTesting
  static Future<PartsMaintenanceKit?> Function(String modelCode, String? vin)?
  loaderOverride;

  static final _cache = <String, Future<PartsMaintenanceKit?>>{};

  static Future<PartsMaintenanceKit?> load(
    String? modelCode,
    String? vin,
    int brand,
  ) {
    final code = (modelCode ?? '').trim();
    if (!FeatureSwitches.homeTileDetails || code.isEmpty) {
      return Future.value();
    }
    final key = '$code|${vin ?? ''}|$brand';
    return _cache[key] ??= (loaderOverride != null
        ? loaderOverride!(code, vin)
        : PartsRepository(sl<ApiClient>())
              .homeExtras(modelCode: code, vin: vin, brand: brand)
              .then((x) => x?.kit));
  }

  @visibleForTesting
  static void clear() => _cache.clear();
}
