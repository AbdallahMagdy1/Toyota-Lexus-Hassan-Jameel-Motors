import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../core/constants/api_paths.dart';
import '../../core/di/injector.dart';
import '../../core/network/api_client.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../navigation/sheet_routes.dart';
import '../../core/format/app_dates.dart';
import '../../core/design/tokens.dart';

/// One day of the maintenance availability month grid
/// (GET /api/app/maintenance/available-days — the website's
/// GetAvailableDaysInMonth cycle): type 1 = bookable, 0 = holiday,
/// otherwise unavailable; hoursCount = bookable slots that day.
final class AvailabilityDay {
  const AvailabilityDay({
    required this.date,
    required this.type,
    required this.hoursCount,
  });

  final DateTime date;
  final int type;
  final int hoursCount;
}

/// Opens the SHARED maintenance availability calendar — the same
/// month-grid sheet the maintenance booking uses (month navigation,
/// weekday headers, per-day capacity badges, holiday/unavailable states,
/// legend) — and resolves with the picked date (null on dismiss).
///
/// [minDate]: earliest selectable day (inclusive). Defaults to today;
/// the maintenance-OFFER reservation passes tomorrow to block same-day
/// booking regardless of availability.
bool _afterToday(DateTime? d) {
  if (d == null) return false;
  final now = DateTime.now();
  return DateTime(d.year, d.month, d.day)
      .isAfter(DateTime(now.year, now.month, now.day));
}

Future<DateTime?> showAvailabilityCalendarSheet(
  BuildContext context, {
  DateTime? initialMonth,
  DateTime? selected,
  DateTime? minDate,
  String? service,
}) {
  return showAppModalSheet<DateTime>(
    context,
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    builder: (_) => _AvailabilityCalendarSheet(
      initialMonth: initialMonth,
      selected: selected,
      minDate: minDate,
      service: service,
    ),
  );
}

/// The same month grid, inline on a page (mockup booking step): no
/// handle, no pop — [onPicked] gets the tapped day.
final class AvailabilityCalendar extends StatelessWidget {
  const AvailabilityCalendar({
    super.key,
    required this.onPicked,
    this.selected,
    this.minDate,
    this.current,
    this.days,
    this.autoPickFirst = false,
    this.service,
  });

  /// The booking's service (dashboard mig 1134), sent with the month
  /// request: periodic maintenance and the other services each have their
  /// own last booking hour. Null = the later of the two, as before.
  final String? service;

  /// Booking boards: with nothing picked yet, the first bookable day of the
  /// shown month comes picked (its hours load at once). Off → no pick.
  final bool autoPickFirst;

  /// Availability supplied by the caller (e.g. car delivery days) instead
  /// of the maintenance month API; null keeps the maintenance fetch.
  final List<AvailabilityDay>? days;

  final ValueChanged<DateTime> onPicked;
  final DateTime? selected;
  final DateTime? minDate;

  /// Mockup Reschedule: the booking's current day, outlined in ink (the new
  /// pick stays filled) with a «الحالي» legend entry.
  final DateTime? current;

  @override
  Widget build(BuildContext context) => _AvailabilityCalendarSheet(
        selected: selected,
        minDate: minDate,
        onPicked: onPicked,
        current: current,
        days: days,
        autoPickFirst: autoPickFirst,
        service: service,
      );
}

/// Day-cell aspect ratio: phones keep square cells; windows wider than 600
/// keep the 1.6 cells; a wide grid inside a phone-width window
/// (Duo_Inner_Booking, ~76 per column) keeps the board's 44pt height.
double calendarCellAspect(double windowWidth, double gridWidth) {
  if (windowWidth > 600) return 1.6;
  final cell = (gridWidth - 6 * 6) / 7;
  return cell > 56 ? cell / 44 : 1;
}

/// The first day of [days] that can be booked — open (type 1) and not
/// before [minDay] — or null. Pure, for the inline calendar's auto-pick.
DateTime? firstBookableDay(List<AvailabilityDay> days, DateTime minDay) {
  final floor = DateTime(minDay.year, minDay.month, minDay.day);
  DateTime? best;
  for (final d in days) {
    if (d.type != 1) continue;
    final day = DateTime(d.date.year, d.date.month, d.date.day);
    if (day.isBefore(floor)) continue;
    if (best == null || day.isBefore(best)) best = day;
  }
  return best;
}

/// The `service` query of the maintenance days / hours requests (dashboard
/// mig 1134): the chosen service, or nothing when none is known.
Map<String, String> serviceQuery(String? service) {
  final s = (service ?? '').trim();
  return s.isEmpty ? const {} : {'service': s};
}

final class _AvailabilityCalendarSheet extends StatefulWidget {
  const _AvailabilityCalendarSheet({
    this.initialMonth,
    this.selected,
    this.minDate,
    this.onPicked,
    this.current,
    this.days,
    this.autoPickFirst = false,
    this.service,
  });

  final bool autoPickFirst;
  final List<AvailabilityDay>? days;
  final String? service;
  final DateTime? current;
  final DateTime? initialMonth;
  final DateTime? selected;
  final DateTime? minDate;

  /// Inline mode when set (no sheet handle, no pop).
  final ValueChanged<DateTime>? onPicked;

  @override
  State<_AvailabilityCalendarSheet> createState() =>
      _AvailabilityCalendarSheetState();
}

final class _AvailabilityCalendarSheetState
    extends State<_AvailabilityCalendarSheet> {
  late DateTime _month =
      widget.initialMonth ?? widget.selected ?? DateTime.now();
  List<AvailabilityDay> _days = const [];
  bool _loading = true;

  /// [AvailabilityCalendar.autoPickFirst] fires once per calendar.
  bool _autoPicked = false;

  void _maybeAutoPick() {
    final pick = widget.onPicked;
    if (!widget.autoPickFirst || _autoPicked || pick == null) return;
    if (widget.selected != null) return;
    final now = DateTime.now();
    final min = widget.minDate ?? DateTime(now.year, now.month, now.day);
    final first = firstBookableDay(_days, min);
    if (first == null) return;
    _autoPicked = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.selected == null) pick(first);
    });
  }

  @override
  void initState() {
    super.initState();
    _load(_month);
  }

  Future<void> _load(DateTime month) async {
    setState(() {
      _month = DateTime(month.year, month.month, 1);
      _loading = true;
    });
    final given = widget.days;
    if (given != null) {
      setState(() {
        _days = given;
        _loading = false;
      });
      _maybeAutoPick();
      return;
    }
    try {
      final res = await sl<ApiClient>().get<List<dynamic>>(
        ApiPaths.maintDays,
        query: {'month': month.month, ...serviceQuery(widget.service)},
      );
      if (!mounted) return;
      setState(() {
        _days = (res.data ?? [])
            .whereType<Map<String, dynamic>>()
            .map((j) {
              final d = DateTime.tryParse('${j['date']}');
              return d == null
                  ? null
                  : AvailabilityDay(
                      date: d,
                      type: (j['type'] as num?)?.toInt() ?? -1,
                      hoursCount:
                          (j['availableHoursCount'] as num?)?.toInt() ?? 0,
                    );
            })
            .whereType<AvailabilityDay>()
            .toList();
        _loading = false;
      });
      _maybeAutoPick();
    } on DioException {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final month = _month;
    final now = DateTime.now();
    // Earliest selectable day (inclusive) — defaults to today.
    final min = widget.minDate ?? DateTime(now.year, now.month, now.day);
    final minDay = DateTime(min.year, min.month, min.day);
    final byDay = {
      for (final d in _days) '${d.date.year}-${d.date.month}-${d.date.day}': d
    };
    final first = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    // Week starts Sunday (الأحد), like the website grid.
    final leading = first.weekday % 7;

    // Scrollable body — a 6-row month on a small screen must never
    // RenderFlex-overflow the sheet.
    final inline = widget.onPicked != null;
    final body = LayoutBuilder(builder: (context, box) {
      final calendarWidth = box.maxWidth;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Mockup: grey round chevrons around "October 2026" in ink.
          Row(children: [
            _MonthArrow(
              icon: Icons.chevron_left_rounded,
              tooltip: t.calPrevMonth,
              onTap: () => _load(DateTime(month.year, month.month - 1, 1)),
            ),
            Expanded(
              child: Text(
                // Month name localized, year in Latin digits (app-wide).
                '${formatDate(month, DatePatterns.month, Localizations.localeOf(context).languageCode)} ${month.year}',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: context.rf(TypeScale.title), fontWeight: FontWeight.w800),
              ),
            ),
            _MonthArrow(
              icon: Icons.chevron_right_rounded,
              tooltip: t.calNextMonth,
              onTap: () => _load(DateTime(month.year, month.month + 1, 1)),
            ),
          ]),
          const SizedBox(height: 12),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(30),
              child: CircularProgressIndicator(),
            )
          else ...[
            // Weekday names, one line each: the short forms when a column is
            // too narrow for the full name (a small phone, large text).
            LayoutBuilder(builder: (context, box) {
              final names = [
                t.calSun, t.calMon, t.calTue, t.calWed,
                t.calThu, t.calFri, t.calSat
              ];
              final style = TextStyle(
                  fontSize: context.rf(TypeScale.caption),
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant);
              final col = box.maxWidth / 7;
              final fitsAll = names.every((d) {
                final tp = TextPainter(
                  text: TextSpan(text: d, style: style),
                  textDirection: Directionality.of(context),
                  textScaler: MediaQuery.textScalerOf(context),
                  maxLines: 1,
                )..layout();
                final ok = tp.width <= col - 2;
                tp.dispose();
                return ok;
              });
              final lang = Localizations.localeOf(context).languageCode;
              final shown = fitsAll
                  ? names
                  : lang == 'ar'
                      ? const ['ح', 'ن', 'ث', 'ر', 'خ', 'ج', 'س']
                      : const ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
              return Row(children: [
                for (final (i, d) in shown.indexed)
                  Expanded(
                    child: Semantics(
                      label: names[i],
                      excludeSemantics: true,
                      child: Text(d,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          softWrap: false,
                          style: style),
                    ),
                  ),
              ]);
            }),
            const SizedBox(height: 6),
            // The days are 7 columns at any width: at a large text size the
            // grid's text grows only as far as a two-digit day fits its
            // cell on one line (it never wraps, clips or drops below 1x).
            LayoutBuilder(builder: (context, box) {
              final cell = (box.maxWidth - 6 * 6) / 7;
              final tp = TextPainter(
                text: TextSpan(
                    text: '28',
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.bodyLarge),
                        fontWeight: FontWeight.w700)),
                textDirection: Directionality.of(context),
                maxLines: 1,
              )..layout();
              final fit = ((cell - 8) / tp.width).clamp(1.0, 3.0);
              tp.dispose();
              final ts = MediaQuery.textScalerOf(context).scale(10) / 10;
              return MediaQuery(
                data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(ts < fit ? ts : fit)),
                child: Builder(builder: (context) =>
            GridView.count(
                  crossAxisCount: 7,
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  // Wide screens: keep the cells phone-sized, not huge squares.
                  // A wide grid in a phone-width window (Duo_Inner_Booking, ~76
                  // per column) keeps the board's 44pt cell height too.
                  // Large text: taller cells, so the day and its slot count are
                  // never clipped (owner 11-02).
                  childAspectRatio: calendarCellAspect(
                        MediaQuery.sizeOf(context).width,
                        calendarWidth,
                      ) /
                      ts.clamp(1.0, 2.5) /
                      // Narrow cells hold the count under the day.
                      (calendarWidth / 7 < 44 ? 1.3 : 1),
                  children: [
                    for (var i = 0; i < leading; i++) const SizedBox.shrink(),
                    for (var day = 1; day <= daysInMonth; day++)
                      Builder(builder: (context) {
                        final date = DateTime(month.year, month.month, day);
                        final info = byDay['${month.year}-${month.month}-$day'];
                        final tooEarly = date.isBefore(minDay);
                        final clickable = (info?.type ?? -1) == 1 && !tooEarly;
                        final selected = widget.selected != null &&
                            widget.selected!.year == date.year &&
                            widget.selected!.month == date.month &&
                            widget.selected!.day == date.day;
                        final holiday = info?.type == 0;
                        final cur = widget.current;
                        final isCurrent = !selected &&
                            cur != null &&
                            cur.year == date.year &&
                            cur.month == date.month &&
                            cur.day == date.day;
    
                        // Large text: the free-slot count moves under the day
                        // (an overlaid corner badge would cover it).
                        // Narrow cells (320 phones, ~36pt) do the same: the
                        // corner badge covered a two-digit day.
                        final large = ts > 1.3 || calendarWidth / 7 < 44;
                        final slots = clickable && !selected
                            ? (info?.hoursCount ?? 0)
                            : 0;
                        return InkWell(
                          borderRadius: Corners.thumb,
                          onTap: clickable
                              ? () => inline
                                  ? widget.onPicked!(date)
                                  : Navigator.of(context).pop(date)
                              : null,
                          child: Stack(children: [
                            Container(
                              alignment: Alignment.center,
                              // Mockup cells: available = white + hairline,
                              // selected = brand, holiday = grey, rest faded.
                              decoration: BoxDecoration(
                                borderRadius: Corners.thumb,
                                color: selected
                                    ? scheme.primary
                                    : clickable
                                        ? scheme.surface
                                        : holiday
                                            ? scheme.surfaceContainerHighest
                                            : Colors.transparent,
                                border: isCurrent
                                    ? Border.all(color: scheme.onSurface, width: 2)
                                    : clickable && !selected
                                        ? Border.all(color: scheme.outlineVariant)
                                        : null,
                              ),
                              child: large && slots > 0
                                  ? Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                '$day',
                                style: TextStyle(
                                  fontSize: context.rf(TypeScale.bodyLarge),
                                  // «الحالي» stays bold ink even when past.
                                  fontWeight: clickable || selected || isCurrent
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                  color: selected
                                      ? scheme.onPrimary
                                      : clickable || isCurrent
                                          ? scheme.onSurface
                                          : scheme.onSurfaceVariant
                                              .withValues(alpha: 0.6),
                                ),
                              ),
                                        Text(
                                          '$slots',
                                          style: TextStyle(
                                            fontSize: TypeScale.micro,
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    )
                                  : Text(
                                '$day',
                                style: TextStyle(
                                  fontSize: context.rf(TypeScale.bodyLarge),
                                  // «الحالي» stays bold ink even when past.
                                  fontWeight: clickable || selected || isCurrent
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                  color: selected
                                      ? scheme.onPrimary
                                      : clickable || isCurrent
                                          ? scheme.onSurface
                                          : scheme.onSurfaceVariant
                                              .withValues(alpha: 0.6),
                                ),
                              ),
                            ),
                            // Free slots as a small grey count (mockup).
                            if (!large && slots > 0)
                              // Board: the count rides the cell's top-right
                              // corner in Arabic (top-left in English).
                              PositionedDirectional(
                                top: 3,
                                start: 3,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 4, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: scheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    '${info!.hoursCount}',
                                    style: TextStyle(
                                        // Never under the type scale's minimum.
                                        fontSize: TypeScale.micro,
                                        fontWeight: FontWeight.w700,
                                        color: scheme.onSurfaceVariant),
                                  ),
                                ),
                              ),
                          ]),
                        );
                      }),
                  ],
                )),
              );
            }),
            const SizedBox(height: 16),
            // The legend wraps onto a second line instead of overflowing.
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 6,
              children: [
                for (final (color, label) in [
                  if (widget.current != null) ...[
                    (scheme.primary, t.calNew),
                    (null, t.calCurrent),
                  ] else
                    (scheme.primary, t.calAvailable),
                  (scheme.surfaceContainerHighest, t.calHoliday),
                  (scheme.outlineVariant, t.calUnavailable),
                ]) ...[
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                            color: color,
                            border: color == null
                                ? Border.all(color: scheme.onSurface, width: 2)
                                : null,
                            borderRadius: BorderRadius.circular(3))),
                    const SizedBox(width: 4),
                    Text(label,
                        style: TextStyle(
                            fontSize: context.rf(TypeScale.caption),
                            color: scheme.onSurfaceVariant)),
                    const SizedBox(width: 12),
                  ]),
                ],
              ],
            ),
            const SizedBox(height: 3),
          ],
        ],
      );
    });
    if (inline) return body;
    // Mockup CalendarSheet: handle, «اختر التاريخ» + round close, the
    // month in a white card, then a note on the slot counts.
    // The handle's own 10pt top margin is the board's whole gap.
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Board CalendarSheet: the title row 33pt under the handle.
          const Center(child: SheetHandle()),
          Row(children: [
            Expanded(
              child: Semantics(
                header: true,
                container: true,
                child: Text(t.calPickDate,
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.display),
                        fontWeight: FontWeight.w700)),
              ),
            ),
            IconButton(
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              style: IconButton.styleFrom(
                backgroundColor: scheme.surface,
                minimumSize: const Size(44, 44),
              ),
              onPressed: () => Navigator.of(context).pop(),
              icon: const CloseGlyph(),
            ),
          ]),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: Corners.card,
            ),
            child: body,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: Corners.card,
            ),
            child: Row(children: [
              Icon(Icons.calendar_today_outlined,
                  size: IconSizes.m, color: scheme.onSurfaceVariant),
              const SizedBox(width: 10),
              Expanded(
                // Offer bookings (min date after today) say why today is
                // closed, like the board.
                child: Text(
                    _afterToday(widget.minDate)
                        ? '${t.calNote} ${t.calOfferFromTomorrow}'
                        : t.calNote,
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        color: scheme.onSurfaceVariant)),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}

/// Grey round month arrow (mockup calendar header).
final class _MonthArrow extends StatelessWidget {
  const _MonthArrow({required this.icon, required this.onTap, this.tooltip});

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip ?? '',
        child: Material(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
                width: 44, height: 44, child: Icon(icon, size: IconSizes.m)),
          ),
        ),
      );
}

/// Board AS_Book_Days: the next two weeks as a horizontal strip of day
/// cards (weekday, date, and «N مواعيد» / «إجازة» / «ممتلئ»), from the same
/// GET /api/app/maintenance/available-days month cycle as the grid. The
/// first bookable day comes picked so its time chips show at once.
final class AvailabilityDayStrip extends StatefulWidget {
  const AvailabilityDayStrip({
    super.key,
    required this.onPicked,
    this.selected,
    this.minDate,
    this.span = 14,
    this.service,
  });

  final ValueChanged<DateTime> onPicked;
  final DateTime? selected;
  final DateTime? minDate;
  final int span;

  /// The chosen service (dashboard mig 1134), sent with the month requests
  /// so each day counts only the hours this service can take (periodic
  /// maintenance and the other services stop at different hours). A new
  /// service reloads the strip. Null = the later of the two, as before.
  final String? service;

  @override
  State<AvailabilityDayStrip> createState() => _AvailabilityDayStripState();
}

final class _AvailabilityDayStripState extends State<AvailabilityDayStrip> {
  Map<String, AvailabilityDay> _byDay = const {};
  bool _loading = true;

  static String _k(DateTime d) => '${d.year}-${d.month}-${d.day}';

  DateTime get _first {
    final now = DateTime.now();
    final m = widget.minDate ?? DateTime(now.year, now.month, now.day);
    return DateTime(m.year, m.month, m.day);
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant AvailabilityDayStrip old) {
    super.didUpdateWidget(old);
    if ((old.service ?? '').trim() != (widget.service ?? '').trim()) {
      setState(() => _loading = true);
      _load();
    }
  }

  /// Bumped per load: a slower answer for the previous service must not
  /// paint over the current one.
  int _loadSeq = 0;

  Future<void> _load() async {
    final seq = ++_loadSeq;
    final first = _first;
    final last = first.add(Duration(days: widget.span - 1));
    final months = {
      (first.year, first.month),
      (last.year, last.month),
    };
    final out = <String, AvailabilityDay>{};
    for (final (_, m) in months) {
      try {
        final res = await sl<ApiClient>().get<List<dynamic>>(
          ApiPaths.maintDays,
          query: {'month': m, ...serviceQuery(widget.service)},
        );
        for (final j in (res.data ?? []).whereType<Map<String, dynamic>>()) {
          final d = DateTime.tryParse('${j['date']}');
          if (d == null) continue;
          out[_k(d)] = AvailabilityDay(
            date: d,
            type: (j['type'] as num?)?.toInt() ?? -1,
            hoursCount: (j['availableHoursCount'] as num?)?.toInt() ?? 0,
          );
        }
      } on DioException {
        // A month that fails shows its days as unavailable.
      }
    }
    if (!mounted || seq != _loadSeq) return;
    setState(() {
      _byDay = out;
      _loading = false;
    });
    if (widget.selected == null) {
      for (var i = 0; i < widget.span; i++) {
        final d = first.add(Duration(days: i));
        final a = _byDay[_k(d)];
        if (a != null && a.type == 1 && a.hoursCount > 0) {
          widget.onPicked(d);
          break;
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final first = _first;
    final sel = widget.selected;
    // The strip grows with the text size (three lines: weekday, day,
    // slots) so 2x text never overflows a day.
    final tall = math.max(
      context.rs(76),
      MediaQuery.textScalerOf(context).scale(TypeScale.micro) * 2 * 1.5 +
          MediaQuery.textScalerOf(context).scale(TypeScale.headline) * 1.5 +
          16,
    );
    return SizedBox(
      height: tall,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: widget.span,
        separatorBuilder: (_, _) => SizedBox(width: context.rs(8)),
        itemBuilder: (context, i) {
          final d = first.add(Duration(days: i));
          final a = _byDay[_k(d)];
          final open = a != null && a.type == 1 && a.hoursCount > 0;
          final on = sel != null &&
              sel.year == d.year &&
              sel.month == d.month &&
              sel.day == d.day;
          final status = _loading
              ? ''
              : a?.type == 0
              ? t.calHoliday
              : open
              ? t.calSlotsCount(a.hoursCount)
              : t.calFull;
          final fg = on ? scheme.surface : (open ? scheme.onSurface : scheme.onSurfaceVariant);
          return Semantics(
            button: true,
            selected: on,
            enabled: open,
            label: '${formatDate(d, DatePatterns.weekdayDayMonth, lang)}، $status',
            excludeSemantics: true,
            child: InkWell(
              borderRadius: Corners.control,
              onTap: open ? () => widget.onPicked(d) : null,
              child: Container(
                constraints: BoxConstraints(minWidth: context.rs(64)),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  color: on ? scheme.onSurface : (open ? scheme.surface : Colors.transparent),
                  borderRadius: Corners.control,
                  border: on || !open
                      ? null
                      : Border.all(color: scheme.outlineVariant),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      formatDate(d, 'EEEE', lang),
                      style: TextStyle(fontSize: TypeScale.micro, color: fg),
                    ),
                    Text(
                      '${d.day}',
                      style: TextStyle(
                        fontSize: TypeScale.headline,
                        fontWeight: FontWeight.w800,
                        color: fg,
                        decoration: open ? null : TextDecoration.lineThrough,
                      ),
                    ),
                    Text(
                      status,
                      maxLines: 1,
                      style: TextStyle(fontSize: TypeScale.micro, color: fg),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
