import '../../../core/theme/app_palette.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;

import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/load_failure.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/time_pills.dart';
import '../../../shared/navigation/sheet_routes.dart';
import '../../../shared/widgets/availability_calendar.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../protection/data/protection_repository.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../data/account_repository.dart';
import '../domain/account_models.dart';
import '../domain/booking_rules.dart';
import '../../../shared/motion/check_draw.dart';
import '../../home/presentation/widgets/home_bits.dart';
import 'success_actions.dart';
import '../../../core/design/tokens.dart';
import '../../../shared/layout/text_lines.dart' show WordSafeText;

/// "تعديل الموعد" — reschedules an upcoming maintenance booking with the
/// website profile tab's exact cycle: pick a day (shared availability
/// calendar) + an hour slot, then PUT /api/app/maintenance/bookings →
/// App_ServiceRequestUpdate (ownership + status='Created' enforced in SQL,
/// operations notified). Resolves with true when the booking was moved.
Future<bool?> showRescheduleBookingSheet(
    BuildContext context, UpcomingBooking booking) {
  return showHeroBottomSheet<bool>(
    context,
    // Mockup Reschedule: a tall sheet (top ≈ 60px) holding the whole
    // month, the times and both actions without scrolling.
    heightFactor: 0.93,
    builder: (_) => _RescheduleSheet(booking: booking),
  );
}

final class _RescheduleSheet extends StatefulWidget {
  const _RescheduleSheet({required this.booking});

  final UpcomingBooking booking;

  @override
  State<_RescheduleSheet> createState() => _RescheduleSheetState();
}

final class _RescheduleSheetState extends State<_RescheduleSheet> {
  late final ProtectionRepository _maint =
      ProtectionRepository(sl<ApiClient>());
  late final AccountRepository _account = AccountRepository(sl<ApiClient>());

  DateTime? _date;
  List<String> _hours = const [];
  bool _hoursLoading = false;
  String? _hour;
  bool _busy = false;
  String? _error;

  /// The dashboard's same-day rule, applied to this booking's service.
  BookingRules _rules = BookingRules.unavailable;

  List<String?> get _serviceNames =>
      [widget.booking.descriptionAr, widget.booking.descriptionEn];

  /// Dashboard mig 1134: the booking's service with the days / hours, so
  /// a periodic booking moves within its own last hour and any other
  /// service within its own (the server checks the same on save).
  String get _hoursService => {
        for (final n in [
          widget.booking.descriptionEn,
          widget.booking.descriptionAr,
        ])
          if ((n ?? '').trim().isNotEmpty) n!.trim(),
      }.join(' / ');

  @override
  void initState() {
    super.initState();
    _maint.bookingRules().then((r) {
      if (mounted) setState(() => _rules = r);
    });
    // Board Reschedule: the current day stays outlined («الحالي») and
    // nothing is picked until the user taps a new day (filled «الجديد»).
  }

  /// Bumped per request: tapping day A then day B quickly must show B's
  /// times even when A's answer arrives last.
  int _hoursSeq = 0;
  bool _hoursFailed = false;

  Future<void> _loadHours(DateTime d, {bool keepHour = false}) async {
    final seq = ++_hoursSeq;
    setState(() {
      _hoursLoading = true;
      _hoursFailed = false;
      if (!keepHour) _hour = null;
    });
    List<String> hours;
    try {
      hours = await _maint.hours(d, service: _hoursService);
    } on LoadFailure {
      if (!mounted || seq != _hoursSeq) return;
      setState(() {
        _hours = const [];
        _hoursLoading = false;
        _hoursFailed = true;
      });
      return;
    }
    if (!mounted || seq != _hoursSeq) return;
    setState(() {
      _hours = hours;
      _hoursLoading = false;
      if (_hour != null && !hours.contains(_hour)) _hour = null;
    });
  }

  Future<void> _submit() async {
    final t = AppLocalizations.of(context);
    final user = sl<AuthBloc>().state.user;
    final guid = widget.booking.guid ?? '';
    final custId = user?.custId ?? '';
    final d = _date;
    final h = _hour;
    if (d == null || h == null || guid.isEmpty || custId.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await _account.updateBooking(
      guid: guid,
      custId: custId,
      orderdate:
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
      orderTime: h.length == 5 ? '$h:00' : h,
      serviceName: _serviceNames.whereType<String>().join(' '),
    );
    if (!mounted) return;
    if (err == null) {
      // Reschedule_Done board: a short, content-sized sheet of its own
      // (not the tall calendar sheet) confirms the move.
      final lang = sl<LocaleCubit>().state.languageCode;
      // Reschedule_Done: «الخميس 22 أكتوبر، 9:30 ص · فرع الخبر».
      final branch = widget.booking.branch(lang);
      final when = [
        _whenLabel(d, h, lang),
        if (branch.isNotEmpty) branch,
      ].where((x) => x.isNotEmpty).join(' · ');
      final nav = Navigator.of(context, rootNavigator: true);
      nav.pop(true);
      showAppModalSheet<void>(
        nav.context,
        backgroundColor: Theme.of(nav.context).scaffoldBackgroundColor,
        builder: (_) => _RescheduleDone(when: when),
      );
    } else {
      setState(() {
        _busy = false;
        // Never the server's raw message: a known code, or the generic one.
        _error = err == 'same_day_not_allowed'
            ? t.rsSameDayNotAllowed
            : ProtectionRepository.isHourNotAllowed(err)
            ? t.bookingHourNotAllowed
            : t.rsFailed;
      });
    }
  }

  /// Mockup CancelBooking: an iOS-style action sheet — the question with
  /// what is booked, a red «إلغاء الحجز», and «الإبقاء على الحجز» apart.
  Future<void> _confirmCancel() async {
    final t = AppLocalizations.of(context);
    final lang = sl<LocaleCubit>().state.languageCode;
    final b = widget.booking;
    final when = _whenLabel(b.orderdate, b.ordertime, lang);
    final yes = await showModalBottomSheet<bool>(
      useRootNavigator: true,
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        Widget action(String label, Color color, bool bold, bool v) => InkWell(
              onTap: () => Navigator.of(ctx).pop(v),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Center(
                  child: Text(label,
                      style: TextStyle(
                          fontSize: TypeScale.title,
                          color: color,
                          fontWeight: bold ? FontWeight.w700 : FontWeight.w400)),
                ),
              ),
            );
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Material(
                color: scheme.surface,
                borderRadius: Corners.tile,
                clipBehavior: Clip.antiAlias,
                child: Column(children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                    child: Column(children: [
                      Text(t.rsCancelQ(when),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: TypeScale.label, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      // CancelBooking board: «صيانة 45,000 كم · فرع الخبر.
                      // يمكنك الحجز…» (the branch when the booking has one).
                      Text(
                          [
                            [b.description(lang), b.branch(lang)]
                                .where((x) => x.isNotEmpty)
                                .join(' · '),
                            t.rsCancelSub,
                          ].where((x) => x.isNotEmpty).join('. '),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: TypeScale.small, color: scheme.onSurfaceVariant)),
                    ]),
                  ),
                  Divider(height: 1, color: scheme.outlineVariant),
                  action(t.rsCancel, _brandInk(ctx), false, true),
                ]),
              ),
              const SizedBox(height: 8),
              Material(
                color: scheme.surface,
                borderRadius: Corners.tile,
                clipBehavior: Clip.antiAlias,
                child: action(t.rsKeep, scheme.onSurface, true, false),
              ),
            ]),
          ),
        );
      },
    );
    if (yes != true || !mounted) return;
    final user = sl<AuthBloc>().state.user;
    setState(() {
      _busy = true;
      _error = null;
    });
    // Same cycle as the home booking card (App_ServiceRequestDelete).
    final err = await _account.cancelBooking(
      guid: b.guid ?? '',
      custId: user?.custId ?? '',
      reason: lang == 'ar'
          ? 'تم الإلغاء من قِبل العميل عبر التطبيق'
          : 'Cancelled by customer via app',
    );
    if (!mounted) return;
    if (err == null) {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop(true);
      messenger.showSnackBar(SnackBar(content: Text(t.rsCancelled)));
    } else {
      setState(() {
        _busy = false;
        _error = t.rsCancelFailed;
      });
    }
  }

  static String _whenLabel(DateTime? d, String? time, String lang) {
    final h = (time ?? '').trim();
    return [
      if (d != null) dayMonthLabel(d, lang),
      if (h.length >= 5) twelveHour(h.substring(0, 5), lang),
    ].join('، ');
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = sl<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;
    final b = widget.booking;
    final current = _whenLabel(b.orderdate, b.ordertime, lang);

    // Board: the sheet is the grey page colour, so the calendar's white
    // card reads as a card.
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        top: false,
        child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  // Mockup: no grab — title at the start, a round close at
                  // the end, 12px between every block.
                  Row(children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        container: true,
                        child: WordSafeText(t.rsTitle,
                            style: TextStyle(
                                fontSize: context.rf(TypeScale.display),
                                fontWeight: FontWeight.w700)),
                      ),
                    ),
                    IconButton(
                      tooltip:
                          MaterialLocalizations.of(context).closeButtonTooltip,
                      // Board Reschedule: the bold ink «×», no disc fill.
                      style: IconButton.styleFrom(
                        minimumSize: const Size(44, 44),
                      ),
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const CloseGlyph(),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: Corners.card,
                    ),
                    child: Row(children: [
                      Icon(Icons.calendar_today_outlined,
                          size: 22, color: scheme.onSurfaceVariant),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(t.rsCurrent,
                                style: TextStyle(
                                    fontSize: context.rf(TypeScale.small),
                                    color: scheme.onSurfaceVariant)),
                            // Reschedule board: «الثلاثاء 20 أكتوبر، 11:00 ص
                            // · فرع الخبر» — the branch; the service only
                            // when the booking has no branch.
                            Text(
                                [
                                  current,
                                  b.branch(lang).isNotEmpty
                                      ? b.branch(lang)
                                      : b.description(lang),
                                ].where((x) => x.isNotEmpty).join(' · '),
                                style: TextStyle(
                                    fontSize: context.rf(TypeScale.label),
                                    fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: softCardDecoration(context, radius: 20),
                    child: AvailabilityCalendar(
                      selected: _date,
                      current: b.orderdate,
                      // Dashboard rule: today only for its same-day
                      // services, before the cut-off.
                      minDate: _rules.firstDay(_serviceNames),
                      service: _hoursService,
                      onPicked: (d) {
                        if (_busy) return;
                        setState(() => _date = d);
                        _loadHours(d);
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_date != null) ...[
                    Semantics(
                      header: true,
                      container: true,
                      child: Text(
                        t.rsPickTime(dayMonthLabel(_date!, lang)),
                        style: TextStyle(
                            fontSize: context.rf(TypeScale.title),
                            height: 1.45,
                            fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (_hoursLoading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(10),
                        child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.4)),
                      ),
                    )
                  else if (_hoursFailed && _date != null)
                    HoursLoadFailed(
                      message: t.hoursLoadFailed,
                      retryLabel: t.stateRetry,
                      onRetry: () => _loadHours(_date!),
                    )
                  else if (_date != null && _hours.isEmpty)
                    Text(t.rsNoHours,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            color: scheme.onSurfaceVariant))
                  else if (_hours.isNotEmpty)
                    TimePills(
                      scroll: true,
                      hours: _hours,
                      selected: _hour,
                      onSelect: _busy ? null : (h) => setState(() => _hour = h),
                    ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Semantics(
                      liveRegion: true,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: scheme.error.withValues(alpha: 0.1),
                          borderRadius: Corners.control,
                        ),
                        child: Text(_error!,
                            style: TextStyle(
                                color: scheme.error, fontSize: context.rf(TypeScale.small))),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                          borderRadius: Corners.control),
                      textStyle: TextStyle(
                          fontFamily: kAppFontFamily,
                          fontSize: context.rf(TypeScale.title),
                          fontWeight: FontWeight.w700),
                    ),
                    onPressed: _busy || _date == null || _hour == null
                        ? null
                        : _submit,
                    child: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.4))
                        : Text(t.rsConfirm),
                  ),
                  if ((b.guid ?? '').isNotEmpty) ...[
                    const SizedBox(height: 12),
                    TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        // Links are ink (owner rule).
                        foregroundColor: AppPalette.of(context).link,
                        textStyle: TextStyle(
                            fontFamily: kAppFontFamily,
                            fontSize: context.rf(TypeScale.bodyLarge),
                            fontWeight: FontWeight.w700),
                      ),
                      onPressed: _busy ? null : _confirmCancel,
                      child: Text(t.rsCancel),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

/// Mockup Reschedule_Done: ink check, «تم تعديل موعدك», a line on what
/// changed, the new appointment card, then «تم».
final class _RescheduleDone extends StatelessWidget {
  const _RescheduleDone({required this.when});

  final String when;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      // Board: 16 px sides, 34 px under «تم» (the home-indicator inset
      // when larger).
      padding: EdgeInsets.fromLTRB(
          16, 8, 16, math.max(MediaQuery.paddingOf(context).bottom, 34)),
      child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: SheetHandle()),
        SizedBox(height: context.rs(26)),
        // Booking rescheduled: check draws once (+ success haptic); the
        // board's 64 px ink disc.
        Center(
          child: CheckDraw(
            size: 64,
            fill: scheme.onSurface,
            color: Theme.of(context).scaffoldBackgroundColor,
          ),
        ),
        SizedBox(height: context.rs(16)),
        Semantics(
          liveRegion: true,
          header: true,
          container: true,
          child: Text(
            t.rsDoneTitle,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: context.rf(TypeScale.display),
                height: 1.35,
                fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          t.rsDoneBody,
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: context.rf(TypeScale.label),
              height: 1.6,
              color: scheme.onSurfaceVariant),
        ),
        if (when.isNotEmpty) ...[
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: Corners.card,
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Row(children: [
              Icon(Icons.calendar_today_outlined,
                  size: 22, color: scheme.onSurfaceVariant),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.rsNewWhen,
                        style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            color: scheme.onSurfaceVariant)),
                    Text(when,
                        style: TextStyle(
                            fontSize: context.rf(TypeScale.label),
                            fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ]),
          ),
        ],
        SizedBox(height: context.rs(20)),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
                borderRadius: Corners.control),
            textStyle: TextStyle(
                fontFamily: kAppFontFamily,
                fontSize: context.rf(TypeScale.title),
                fontWeight: FontWeight.w700),
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(t.commonDone),
        ),
      ],
      ),
    );
  }
}

/// Mockup --brand-ink: brand red darkened for small text on light
/// surfaces (≥ 4.5:1); dark surfaces keep the brand colour.
Color _brandInk(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return Theme.of(context).brightness == Brightness.light
      ? Color.alphaBlend(MediaInk.scrim.withValues(alpha: 0.17), scheme.primary)
      : scheme.primary;
}
