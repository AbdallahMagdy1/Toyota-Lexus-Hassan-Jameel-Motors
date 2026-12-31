/// Working hours — the website's «ساعات العمل» table (GET /api/app/
/// maintenance/work-hours: the ERP calendar SiteGetCalenderDetails(12) +
/// fun_GetHolidays), with a split day (ShiftCount 2) kept as two periods
/// instead of the website's one start-to-last-close range.
library;

import 'package:equatable/equatable.dart';

/// Riyadh wall-clock time (UTC+3, no daylight saving) as a UTC DateTime —
/// read its fields, never convert it. The hours are the branches' local
/// time whatever the phone's own time zone is.
DateTime riyadhNow([DateTime? now]) =>
    (now ?? DateTime.now()).toUtc().add(const Duration(hours: 3));

/// One open period of a day, in minutes from midnight ([to] may pass 24:00).
final class WorkPeriod extends Equatable {
  const WorkPeriod(this.from, this.to);

  final int from;
  final int to;

  bool contains(int minute) => minute >= from && minute < to;

  @override
  List<Object?> get props => [from, to];
}

final class WorkHoliday extends Equatable {
  const WorkHoliday({
    required this.day,
    required this.month,
    this.descriptionAr,
    this.descriptionEn,
  });

  final int day;
  final int month;
  final String? descriptionAr;
  final String? descriptionEn;

  String? description(String lang) {
    final d = (lang == 'ar' ? descriptionAr : descriptionEn) ??
        descriptionEn ??
        descriptionAr;
    return (d == null || d.trim().isEmpty) ? null : d.trim();
  }

  @override
  List<Object?> get props => [day, month];
}

/// One row of the Saturday-first week.
final class WorkDay {
  const WorkDay({
    required this.date,
    required this.isToday,
    required this.periods,
    this.holiday,
  });

  final DateTime date;
  final bool isToday;

  /// Empty = closed (a closed weekday or a [holiday]).
  final List<WorkPeriod> periods;
  final WorkHoliday? holiday;

  bool get open => periods.isNotEmpty;
}

final class WorkHours extends Equatable {
  const WorkHours({
    this.openDays = const {},
    this.periods = const [],
    this.holidays = const [],
  });

  /// [DateTime.weekday] values (1 Monday … 7 Sunday) the calendar opens.
  final Set<int> openDays;

  /// The periods of every open day (one row in the ERP calendar).
  final List<WorkPeriod> periods;
  final List<WorkHoliday> holidays;

  bool get isEmpty => openDays.isEmpty || periods.isEmpty;

  /// "08:00:00(.0000000)" → minutes; "00:00" is "no time" (the website's
  /// rule — the ERP leaves unused shift times at midnight).
  static int? _minutes(Object? v) {
    final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch('${v ?? ''}'.trim());
    if (m == null) return null;
    final h = int.parse(m.group(1)!), mi = int.parse(m.group(2)!);
    if (h > 23 || mi > 59 || (h == 0 && mi == 0)) return null;
    return h * 60 + mi;
  }

  static WorkPeriod? _period(int? from, int? to) {
    if (from == null || to == null || from == to) return null;
    // A period that closes after midnight.
    return WorkPeriod(from, to > from ? to : to + 24 * 60);
  }

  factory WorkHours.fromJson(Map<String, dynamic> j) {
    final cal = j['calendar'];
    final holidays = [
      for (final h in (j['holidays'] as List? ?? const []))
        if (h is Map<String, dynamic> && h['day'] is num && h['month'] is num)
          WorkHoliday(
            day: (h['day'] as num).toInt(),
            month: (h['month'] as num).toInt(),
            descriptionAr: h['descriptionAr']?.toString(),
            descriptionEn: h['descriptionEn']?.toString(),
          ),
    ];
    if (cal is! Map<String, dynamic>) return WorkHours(holidays: holidays);

    const days = {
      'monday': DateTime.monday,
      'tuesday': DateTime.tuesday,
      'wednesday': DateTime.wednesday,
      'thursday': DateTime.thursday,
      'friday': DateTime.friday,
      'saturday': DateTime.saturday,
      'sunday': DateTime.sunday,
    };
    final open = {
      for (final e in days.entries)
        if (cal[e.key] is num && (cal[e.key] as num).toInt() == 1) e.value,
    };

    final s1 = _minutes(cal['shift1From']), e1 = _minutes(cal['shift1To']);
    final split = cal['shiftCount'] is num && (cal['shiftCount'] as num) == 2;
    final s2 = split ? _minutes(cal['shift2From']) : null;
    final e2 = split ? _minutes(cal['shift2To']) : null;
    final first = _period(s1, e1);
    final second = _period(s2, e2);
    final periods = <WorkPeriod>[];
    if (first != null && second != null) {
      periods
        ..add(first)
        ..add(second);
    } else {
      // Not split — or split without a second start (an older API): one
      // range to the last close, like the website.
      final one = _period(s1, e2 ?? e1);
      if (one != null) periods.add(one);
    }
    return WorkHours(openDays: open, periods: periods, holidays: holidays);
  }

  WorkHoliday? holidayOn(DateTime d) => holidays
      .where((h) => h.day == d.day && h.month == d.month)
      .firstOrNull;

  /// The periods [d] is open (none on a closed weekday or a holiday).
  List<WorkPeriod> periodsOn(DateTime d) =>
      openDays.contains(d.weekday) && holidayOn(d) == null
      ? periods
      : const [];

  /// The current Saturday-first week around [now] (Riyadh, [riyadhNow]).
  List<WorkDay> week(DateTime now) {
    final today = DateTime.utc(now.year, now.month, now.day);
    final sinceSaturday = (today.weekday + 1) % 7;
    final start = today.subtract(Duration(days: sinceSaturday));
    WorkDay row(DateTime d) => WorkDay(
      date: d,
      isToday: d == today,
      periods: periodsOn(d),
      holiday: holidayOn(d),
    );
    return [for (var i = 0; i < 7; i++) row(start.add(Duration(days: i)))];
  }

  /// Open right now and when it closes, or closed and when it next opens
  /// (Riyadh wall clock). Null without usable hours or no opening within
  /// two weeks.
  ({bool open, DateTime at})? statusAt(DateTime now) {
    if (isEmpty) return null;
    final today = DateTime.utc(now.year, now.month, now.day);
    final minute = now.hour * 60 + now.minute;
    DateTime at(DateTime day, int m) => day.add(Duration(minutes: m));

    // Still inside yesterday's period that runs past midnight.
    final yesterday = today.subtract(const Duration(days: 1));
    for (final p in periodsOn(yesterday)) {
      if (p.to > 24 * 60 && minute < p.to - 24 * 60) {
        return (open: true, at: at(yesterday, p.to));
      }
    }
    final todays = periodsOn(today);
    for (final p in todays) {
      if (p.contains(minute)) return (open: true, at: at(today, p.to));
    }
    for (final p in todays) {
      if (p.from > minute) return (open: false, at: at(today, p.from));
    }
    for (var i = 1; i <= 14; i++) {
      final d = today.add(Duration(days: i));
      final ps = periodsOn(d);
      if (ps.isNotEmpty) return (open: false, at: at(d, ps.first.from));
    }
    return null;
  }

  @override
  List<Object?> get props => [openDays, periods, holidays];
}
