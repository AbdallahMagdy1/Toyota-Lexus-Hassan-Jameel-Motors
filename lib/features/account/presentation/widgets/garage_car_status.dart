
import '../../../../core/config/feature_switches.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/time_pills.dart' show twelveHour;
import '../../../home/presentation/widgets/home_bits.dart' show formatPrice;
import '../../domain/account_models.dart';
import '../../../../core/format/app_dates.dart';

/// MyCars status line (FeatureFlags.garageCarStatus): «في الورشة الآن ·
/// جاهزة 6:15 م», else «صيانة 45,000 كم بعد 300 كم» / «… متأخرة N كم».
/// Null while the flag is off or the garage row carries no status.
String? garageCarStatusLine(
  AppLocalizations t,
  GarageCar car,
  String lang, {
  DateTime? now,
}) {
  if (!FeatureSwitches.garageCarStatus) return null;
  if (car.inWorkshop) {
    final at = car.readyAt;
    if (at == null) return t.gcInWorkshop;
    final n = now ?? DateTime.now();
    final hh = at.hour.toString().padLeft(2, '0');
    final mm = at.minute.toString().padLeft(2, '0');
    var time = twelveHour('$hh:$mm', lang);
    final sameDay = at.year == n.year && at.month == n.month && at.day == n.day;
    if (!sameDay) {
      time = '${formatDate(at, DatePatterns.weekday, lang)} $time';
    }
    return '${t.gcInWorkshop} · ${t.gcReadyAt(time)}';
  }
  final next = car.nextPmKm;
  final left = car.remainingKm;
  if (next == null || next <= 0 || left == null) return null;
  return left >= 0
      ? t.gcServiceIn(formatPrice(next.toDouble()), formatPrice(left.toDouble()))
      : t.gcServiceOverdue(
          formatPrice(next.toDouble()),
          formatPrice((-left).toDouble()),
        );
}

/// CarHub subtitle «كامري هايبرد SE 2.5 · فضي معدني» — the colour joins
/// only with the flag on and a colour sent.
String garageCarSubtitle(GarageCar car, String name, String lang) {
  final c = FeatureSwitches.garageCarStatus ? car.color(lang) : '';
  return c.isEmpty ? name : '$name · $c';
}
