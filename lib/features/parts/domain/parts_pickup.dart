
import '../../../core/config/feature_switches.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/time_pills.dart' show twelveHour;
import '../../../core/format/app_dates.dart';

/// PurchaseDone «جاهز للاستلام»: the time the branch has the order ready,
/// read from the parts checkout (or payment-status) response — planned
/// field `readyAt` (ISO date-time; `pickupReadyAt` accepted as an alias).
/// Null while [FeatureSwitches.partsPickupReadyTime] is off or the field is
/// missing, so the row stays hidden. Contract:
/// docs/integration/parts_pickup_ready.md.
DateTime? partsReadyAtFrom(Map<String, dynamic>? res) {
  if (!FeatureSwitches.partsPickupReadyTime || res == null) return null;
  final v = res['readyAt'] ?? res['pickupReadyAt'];
  if (v == null) return null;
  return DateTime.tryParse('$v');
}

/// «الأربعاء 21 أكتوبر، من 10:00 ص» (board PurchaseDone).
String formatPickupReady(AppLocalizations t, DateTime at, String lang) {
  final day = formatDate(at, DatePatterns.weekdayDayMonth, lang);
  final hh = at.hour.toString().padLeft(2, '0');
  final mm = at.minute.toString().padLeft(2, '0');
  return t.pdReadyFrom(day, twelveHour('$hh:$mm', lang));
}

/// Planned (FeatureFlags.partsPickupEstimate): when the cart would be ready
/// at a branch *before* ordering — Checkout «الاستلام من فرع الخبر · جاهز
/// الأربعاء 21 أكتوبر», PartsCheckout «من الفرع · اليوم بعد 4:00 م ·
/// مجانًا». Contract: docs/integration/parts_pickup_estimate.md.
final class PartsPickupEstimate {
  const PartsPickupEstimate({
    this.branchId,
    this.branchNameAr,
    this.branchNameEn,
    required this.readyAt,
  });

  static PartsPickupEstimate? fromJson(Object? j) {
    if (j is! Map<String, dynamic>) return null;
    final at = DateTime.tryParse('${j['readyAt'] ?? ''}');
    if (at == null) return null;
    String? s(Object? v) {
      final x = v?.toString().trim();
      return x == null || x.isEmpty || x == 'null' ? null : x;
    }

    return PartsPickupEstimate(
      branchId: s(j['branchId']),
      branchNameAr: s(j['branchNameAr']),
      branchNameEn: s(j['branchNameEn']),
      readyAt: at,
    );
  }

  final String? branchId;
  final String? branchNameAr;
  final String? branchNameEn;
  final DateTime readyAt;

  String branch(String lang) =>
      (lang == 'ar' ? branchNameAr : branchNameEn) ??
      branchNameEn ??
      branchNameAr ??
      '';
}

/// «اليوم بعد 4:00 م» / «غدًا بعد 4:00 م» / «الأربعاء 21 أكتوبر».
String pickupWhen(
  AppLocalizations t,
  DateTime at,
  String lang, {
  DateTime? now,
}) {
  final n = now ?? DateTime.now();
  final l = at.toLocal();
  final days = DateTime(l.year, l.month, l.day)
      .difference(DateTime(n.year, n.month, n.day))
      .inDays;
  final hh = l.hour.toString().padLeft(2, '0');
  final mm = l.minute.toString().padLeft(2, '0');
  final time = twelveHour('$hh:$mm', lang);
  if (days <= 0) return t.pcPickupTodayAfter(time);
  if (days == 1) return t.pcPickupTomorrowAfter(time);
  return formatDate(l, DatePatterns.weekdayDayMonth, lang);
}
