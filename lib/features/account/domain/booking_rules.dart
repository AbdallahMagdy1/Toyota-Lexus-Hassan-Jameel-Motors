/// The same-day maintenance booking rule set from the dashboard (Booking
/// Rules page, dbo.App_BookingRules): nothing can be booked for today except
/// the services whose name contains one of [sameDayServices], and those only
/// before [cutoffHour] (Riyadh time). The booking API enforces the same rule
/// (BookingRulesDto.Check), so this only opens the calendar on the right day:
/// the server is the source of truth, the app never decides a booking.
library;

import '../../../core/format/app_dates.dart' show riyadhNow;

final class BookingRules {
  const BookingRules({
    this.sameDayEnabled = true,
    this.cutoffHour = 17,
    this.sameDayServices = 'Body,Paint,سمكرة,دهان',
  });

  factory BookingRules.fromJson(Map<String, dynamic> j) => BookingRules(
    sameDayEnabled: j['sameDayEnabled'] != false,
    cutoffHour: j['sameDayCutoffHour'] is num
        ? (j['sameDayCutoffHour'] as num).toInt()
        : 17,
    sameDayServices:
        j['sameDayServices']?.toString() ?? 'Body,Paint,سمكرة,دهان',
  );

  /// Used when the rules can't be loaded: no same-day booking, so the
  /// calendar opens on tomorrow. Being conservative here never offers a
  /// slot the server would then refuse.
  static const unavailable = BookingRules(sameDayEnabled: false);

  final bool sameDayEnabled;
  final int cutoffHour;
  final String sameDayServices;

  List<String> get _terms => sameDayServices
      .split(RegExp(r'[,،|\n]'))
      .map((t) => t.trim().toLowerCase())
      .where((t) => t.length >= 2)
      .toList();

  /// Whether a service (its Arabic / English names) may be booked for today.
  bool allowsSameDay(Iterable<String?> names, {DateTime? now}) {
    final at = now ?? riyadhNow();
    if (!sameDayEnabled || at.hour >= cutoffHour) return false;
    final n = names.whereType<String>().join(' ').toLowerCase().trim();
    return n.isNotEmpty && _terms.any(n.contains);
  }

  /// The first bookable day as a local date (the calendar's minDate):
  /// today (Riyadh) when the service may be booked for today, else tomorrow.
  DateTime firstDay(Iterable<String?> names, {DateTime? now}) {
    final at = now ?? riyadhNow();
    final today = DateTime(at.year, at.month, at.day);
    return allowsSameDay(names, now: at)
        ? today
        : today.add(const Duration(days: 1));
  }
}
