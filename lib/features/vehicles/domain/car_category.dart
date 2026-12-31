import '../../../l10n/app_localizations.dart';

/// Display label for the API's body-type bucket (SEDAN / SUV / COUPES /
/// COMMERCIAL / PICKUP / MVP …). Unknown buckets show as they arrive.
String carCategoryLabel(AppLocalizations t, String raw) {
  final n = raw.trim().toLowerCase();
  if (n.contains('sedan') || n.contains('سيدان')) return t.catSedan;
  if (n.contains('suv')) return t.catSuv;
  if (n.contains('coupe') || n.contains('كوبيه')) return t.catCoupe;
  if (n.contains('pick') || n.contains('بيك')) return t.catPickup;
  if (n.contains('commercial') || n.contains('تجاري')) return t.catCommercial;
  if (n.contains('mvp') || n.contains('mpv')) return t.catMpv;
  if (n.contains('hybrid') || n.contains('هجين')) return t.catHybrid;
  return raw;
}
