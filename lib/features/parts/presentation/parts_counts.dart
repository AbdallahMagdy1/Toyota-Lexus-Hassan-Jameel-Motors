import '../../../core/config/feature_switches.dart';
import '../../../l10n/app_localizations.dart';
import '../../home/presentation/widgets/home_bits.dart' show formatPrice;
import '../domain/parts_models.dart';

/// Board Parts / PartsCategory counts (FeatureFlags.partsCategoryCounts):
/// the count under a category tile, null while off or unknown.
String? partsCategoryCount(Map<String, int> counts, String? id) {
  if (!FeatureSwitches.partsCategoryCounts || id == null) return null;
  final n = counts[id];
  return n == null ? null : formatPrice(n.toDouble());
}

/// Sub-category chip «الفحمات · 4»; the plain name while off / unknown.
String partsChipLabel(String name, int? count) =>
    FeatureSwitches.partsCategoryCounts && count != null
    ? '$name · ${formatPrice(count.toDouble())}'
    : name;

/// The part row's availability: «متوفر · استلام اليوم» / «متوفر · خلال
/// يومين» / «بالطلب · خلال 3 أيام» with the flag on and `leadDays` sent;
/// otherwise the plain «متوفر» / out-of-stock word as before.
String partStockLine(AppLocalizations t, PartItem part) {
  final base = part.inStock ? t.partsInStock : t.partsOutOfStock;
  final d = part.leadDays;
  if (!FeatureSwitches.partsCategoryCounts || d == null || d < 0) return base;
  final word = part.inStock ? t.partsInStock : t.partsOnOrder;
  return '$word · ${d == 0 ? t.partsPickupToday : t.partsWithinDays(d)}';
}
