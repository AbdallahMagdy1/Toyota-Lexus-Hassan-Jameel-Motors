import 'package:intl/intl.dart' as intl;

import '../utils/digits.dart';

/// THE date formatter (the consistency gate allows `DateFormat` only here).
///
/// * Locale: the app language (`ar` / `en`, LocaleCubit) — month and day
///   names follow it.
/// * Digits: always Western («31 أكتوبر», «10:30 م») — intl's `ar` prints
///   Arabic-Indic digits, the approved design never does.
/// * Zone: API dates without an offset are Saudi wall-clock times; pass
///   [riyadhWallClock] of an instant to show it as Riyadh sees it.

/// Asia/Riyadh: UTC+03:00, no DST.
const Duration kRiyadhOffset = Duration(hours: 3);

/// [t] as Riyadh wall-clock fields (for display).
/// Riyadh wall-clock time now (UTC+3, no daylight saving) as a UTC
/// DateTime — read its fields, never convert it. Booking rules work in the
/// branches' local time whatever the phone's own time zone is.
DateTime riyadhNow([DateTime? now]) =>
    (now ?? DateTime.now()).toUtc().add(const Duration(hours: 3));

DateTime riyadhWallClock(DateTime t) {
  final r = t.toUtc().add(kRiyadhOffset);
  return DateTime(r.year, r.month, r.day, r.hour, r.minute);
}

/// Named patterns: skeletons (locale-ordered) or explicit patterns used by
/// the boards. Add a pattern here rather than writing one at a call site.
abstract final class DatePatterns {
  /// «31 أكتوبر» / «31 October».
  static const dayMonth = 'd MMMM';

  /// «الجمعة 31 أكتوبر».
  static const weekdayDayMonth = 'EEEE d MMMM';

  /// «الجمعة 31 أكتوبر 2026».
  static const weekdayDayMonthYear = 'EEEE d MMMM y';

  /// «الجمعة، 31 أكتوبر 2026».
  static const weekdayCommaDayMonthYear = 'EEEE, d MMMM yyyy';

  /// «31 أكتوبر 2026».
  static const dayMonthYear = 'd MMMM y';

  /// «الجمعة».
  static const weekday = 'EEEE';

  /// «أكتوبر».
  static const month = 'MMMM';

  /// Locale skeleton: «31 أكتوبر 2026» / «Oct 31, 2026».
  static const yMMMd = 'yMMMd';

  /// Locale skeleton: «31 أكتوبر» / «Oct 31».
  static const monthDay = 'MMMd';

  /// Locale skeleton: «الجمعة، 31 أكتوبر» / «Friday, October 31».
  static const weekdayMonthDay = 'MMMMEEEEd';

  /// «10:30 م» / «10:30 AM».
  static const time = 'h:mm a';

  /// «10 م» (on the hour).
  static const hour = 'h a';

  /// Locale skeleton: «10:30 م» / «10:30 AM».
  static const jm = 'jm';

  /// 24-hour «22:30».
  static const hm24 = 'Hm';

  /// «2026/10/31».
  static const numeric = 'yyyy/MM/dd';

  /// «Fri 31 Oct, 10:30 AM» (English complaint stamps).
  static const stamp = 'EEE d MMM, h:mm a';
}

/// [d] in [pattern] (a [DatePatterns] value) for [lang], Western digits.
String formatDate(DateTime d, String pattern, String lang) =>
    latinDigits(intl.DateFormat(pattern, lang).format(d));

/// «10 م» on the hour, «10:30 م» otherwise.
String formatClock(DateTime d, String lang) => formatDate(
  d,
  d.minute == 0 ? DatePatterns.hour : DatePatterns.time,
  lang,
);
