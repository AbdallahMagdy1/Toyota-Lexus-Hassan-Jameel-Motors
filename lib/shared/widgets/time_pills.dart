import 'package:flutter/material.dart';

import '../../core/utils/responsive.dart';
import '../../core/design/tokens.dart';
import 'segment_style.dart';

/// "08:00" / "13:30" → "8:00 ص" / "1:30 م" (or AM/PM).
String twelveHour(String hhmm, String lang) {
  final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(hhmm.trim());
  if (m == null) return hhmm;
  final h = int.parse(m.group(1)!);
  final pm = h >= 12;
  final h12 = h % 12 == 0 ? 12 : h % 12;
  final suffix = lang == 'ar' ? (pm ? 'م' : 'ص') : (pm ? 'PM' : 'AM');
  // No-break space: «9:00 ص» never leaves «ص» alone on a line.
  return '$h12:${m.group(2)}\u00A0$suffix';
}

/// The mockup's time picker: roomy pills in 12-hour time, the picked one
/// the shared selected chip ([SegmentOption]). One widget for every booking flow (maintenance, reschedule,
/// protection) so they never drift apart.
final class TimePills extends StatelessWidget {
  const TimePills({
    super.key,
    required this.hours,
    required this.selected,
    required this.onSelect,
    this.scroll = false,
  });

  /// One horizontal row that scrolls sideways (boards Booking2 /
  /// Reschedule / BuyDelivery) instead of wrapping onto more rows.
  final bool scroll;

  final List<String> hours;
  final String? selected;

  /// Null disables the pills (e.g. while submitting).
  final ValueChanged<String>? onSelect;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final pills = <Widget>[
        for (final h in hours)
          // The shared choice chip: raised pill + check + bold when picked,
          // `selected` semantics; one line (a slot never wraps).
          SegmentOption(
            label: twelveHour(h, lang),
            selected: selected == h,
            onTrack: false,
            radius: Corners.pill,
            hPadding: context.rs(16),
            onTap: onSelect == null ? null : () => onSelect!(h),
          ),
    ];
    if (!scroll) return Wrap(spacing: 8, runSpacing: 8, children: pills);
    // 44pt-tall pills in one sideways-scrolling row; it bleeds to the
    // page edges so the next slot peeks in.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          for (final (i, p) in pills.indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              // The picked slot scrolls into view (a late slot sat cut at
              // the screen edge).
              child: hours[i] == selected ? _InView(child: p) : p,
            ),
          ],
        ],
      ),
    );
  }
}

/// The day's hours could not be loaded (network / server) — never shown as
/// «لا توجد أوقات», which would send the user to another day for nothing.
/// [message] + a 44-pt «إعادة المحاولة» that reloads the same day.
final class HoursLoadFailed extends StatelessWidget {
  const HoursLoadFailed({
    super.key,
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: context.rf(TypeScale.small),
              color: scheme.onSurfaceVariant,
            ),
          ),
          TextButton.icon(
            style: TextButton.styleFrom(
              minimumSize: const Size(TapTarget.min, TapTarget.min),
            ),
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: IconSizes.m),
            label: Text(retryLabel),
          ),
        ],
      ),
    );
  }
}

/// Scrolls its sideways row so [child] is fully on screen once laid out.
final class _InView extends StatefulWidget {
  const _InView({required this.child});

  final Widget child;

  @override
  State<_InView> createState() => _InViewState();
}

final class _InViewState extends State<_InView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Only the row's own scroll moves (never the page around it).
      final ro = context.findRenderObject();
      final pos = Scrollable.maybeOf(context)?.position;
      if (ro != null && pos != null) {
        pos.ensureVisible(ro, alignment: 0.5);
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
