import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/format/app_dates.dart' show kRiyadhOffset;

// The Riyadh zone helpers live with the date formatter.
export '../../../core/format/app_dates.dart' show kRiyadhOffset, riyadhWallClock;

/// Offer validity rules shared by every offers list (home, hub, store,
/// offers page) and the detail sheet.
///
/// The backend sends offer dates as Saudi wall-clock times without an
/// offset; they are read as Asia/Riyadh (UTC+03:00, no DST) — never as the
/// device's zone — so a phone set to another zone sees the same window.

final RegExp _hasZone = RegExp(r'(Z|[+-]\d{2}:?\d{2})$', caseSensitive: false);

/// Parses an API offer date. A value with its own zone (`Z`, `+03:00`) is
/// kept; a bare `2026-10-31T23:59:00` is Riyadh time. Returned in UTC.
DateTime? parseRiyadhDate(dynamic v) {
  if (v == null) return null;
  final s = '$v'.trim();
  if (s.isEmpty) return null;
  final d = DateTime.tryParse(s);
  if (d == null) return null;
  if (_hasZone.hasMatch(s)) return d.toUtc();
  return DateTime.utc(
    d.year,
    d.month,
    d.day,
    d.hour,
    d.minute,
    d.second,
    d.millisecond,
    d.microsecond,
  ).subtract(kRiyadhOffset);
}

/// Riyadh calendar date (year/month/day as a UTC midnight) of [t].
DateTime riyadhDay(DateTime t) {
  final r = t.toUtc().add(kRiyadhOffset);
  return DateTime.utc(r.year, r.month, r.day);
}

/// Next Riyadh midnight after [now] — when day captions change.
DateTime nextRiyadhMidnight(DateTime now) =>
    riyadhDay(now).add(const Duration(days: 1)).subtract(kRiyadhOffset);

/// Live = started (or no start) and not yet ended (or no end).
bool isOfferLive(DateTime? start, DateTime? end, DateTime now) =>
    (start == null || !start.isAfter(now)) && (end == null || end.isAfter(now));

/// THE day count for every offer / coupon / parts-kit caption: Riyadh
/// calendar days from [now] to [end] (0 = [end] is today, negative = it
/// was on an earlier day). Device zone and time of day never matter.
int riyadhDaysUntil(DateTime end, DateTime now) =>
    riyadhDay(end).difference(riyadhDay(now)).inDays;

/// Calendar days (Riyadh) left on an offer: 0 = ends today, null = no end
/// date. Never negative; ended offers are dropped before display.
int? offerDaysLeft(DateTime? end, DateTime now) {
  if (end == null) return null;
  if (!end.isAfter(now)) return 0;
  final d = riyadhDaysUntil(end, now);
  return d < 0 ? 0 : d;
}

/// Rebuilds [builder] at each Riyadh midnight and when the app resumes, so
/// «N days left» captions and the expired filter stay true without a
/// per-second clock.
final class OfferDayBuilder extends StatefulWidget {
  const OfferDayBuilder({super.key, required this.builder, this.clock});

  final Widget Function(BuildContext context, DateTime now) builder;

  /// Test seam.
  final DateTime Function()? clock;

  @override
  State<OfferDayBuilder> createState() => _OfferDayBuilderState();
}

final class _OfferDayBuilderState extends State<OfferDayBuilder>
    with WidgetsBindingObserver {
  Timer? _timer;

  DateTime _now() => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    final now = _now();
    _timer = Timer(nextRiyadhMidnight(now).difference(now), () {
      if (!mounted) return;
      setState(() {});
      _schedule();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) {
      if (mounted) setState(() {});
      _schedule();
    } else if (s == AppLifecycleState.paused) {
      _timer?.cancel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _now());
}
