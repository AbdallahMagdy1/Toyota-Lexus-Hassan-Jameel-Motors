import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../maintenance_packages/domain/package_models.dart';
import '../domain/maintenance_hub_models.dart';
import '../../../core/design/tokens.dart';
import '../../../shared/widgets/segment_style.dart';

/// Shared owner-manual pieces of the periodic schedule (maintenance hub +
/// باقات الصيانة): the ascending interval strip / rail with the car's next
/// due interval highlighted and scrolled into view, the «whichever comes
/// first» line, and the items grouped into replace vs inspect.

/// «45,000 كم» for a mileage tab, the tab's own label for a model tab.
String intervalLabel(BuildContext context, PeriodicRow row, String lang) {
  final km = periodicKm(row);
  if (km == null) return row.tab(lang);
  return '${groupKm(km)} ${AppLocalizations.of(context).acKm}';
}

/// «عند 40,000 كم أو 24 شهرًا، أيهما أسبق»; null for a model tab.
String? intervalWhicheverFirst(BuildContext context, PeriodicRow row) {
  // Owner 2026-10-26: the due service comes from the SERVER (NextPM:
  // nextPmkm + nextServiceName); the schedule payload carries no time
  // limit, so no month rule is invented here. Re-enable when the server
  // sends months per interval.
  return null;
}

/// Horizontal interval chips (phone): passed intervals de-emphasised with a
/// check, the due one brand-filled with a dot, future ones normal. The
/// selected chip is scrolled into view on open and on every change.
final class PeriodicIntervalStrip extends StatefulWidget {
  const PeriodicIntervalStrip({
    super.key,
    required this.rows,
    required this.lang,
    required this.selectedIndex,
    required this.statusOf,
    required this.onSelected,
  });

  final List<PeriodicRow> rows;
  final String lang;
  final int selectedIndex;
  final IntervalStatus Function(int i) statusOf;
  final ValueChanged<int> onSelected;

  @override
  State<PeriodicIntervalStrip> createState() => _PeriodicIntervalStripState();
}

final class _PeriodicIntervalStripState extends State<PeriodicIntervalStrip> {
  final _keys = <int, GlobalKey>{};

  GlobalKey _key(int i) => _keys.putIfAbsent(i, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    _reveal();
  }

  @override
  void didUpdateWidget(PeriodicIntervalStrip old) {
    super.didUpdateWidget(old);
    if (old.selectedIndex != widget.selectedIndex ||
        old.rows.length != widget.rows.length) {
      _reveal();
    }
  }

  void _reveal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _keys[widget.selectedIndex]?.currentContext;
      if (ctx == null) return;
      // Only the strip's own horizontal scroll moves. Scrollable.ensureVisible
      // walks EVERY ancestor scrollable, so it also dragged the maintenance
      // page down to centre the strip the moment the screen opened.
      revealInNearestScrollable(ctx, alignment: 0.5);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Semantics(
      label: t.schedIntervals,
      container: true,
      child: SizedBox(
        height: math.max(
          48,
          MediaQuery.textScalerOf(context).scale(context.rs(46)),
        ),
        // A Row in a scroll view (not a lazy list) so every chip has a
        // context and the due one can always be scrolled into view.
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsetsDirectional.only(
            start: context.rs(16),
            end: context.rs(16) + 56,
          ),
          child: Row(
            children: [
              for (var i = 0; i < widget.rows.length; i++) ...[
                if (i > 0) SizedBox(width: context.rs(8)),
                _IntervalChip(
                  key: _key(i),
                  label: intervalLabel(context, widget.rows[i], widget.lang),
                  status: widget.statusOf(i),
                  selected: i == widget.selectedIndex,
                  onTap: () => widget.onSelected(i),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

final class _IntervalChip extends StatelessWidget {
  const _IntervalChip({
    super.key,
    required this.label,
    required this.status,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IntervalStatus status;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final passed = status == IntervalStatus.passed;
    final due = status == IntervalStatus.due;
    // The shared choice chip (raised pill + check + bold when picked,
    // `selected` semantics); the status icon stays before the label.
    return SegmentOption(
      label: label,
      selected: selected,
      onTrack: false,
      radius: Corners.pill,
      fontSize: context.rf(12.5),
      hPadding: context.rs(14),
      semanticsLabel: [
        label,
        if (due) t.pkgDueForCar,
        if (passed) t.schedPassed,
      ].join('، '),
      leading: passed
          ? (ink) => Icon(
              Icons.check_circle_outline_rounded,
              size: 15,
              color: selected ? ink : scheme.onSurfaceVariant,
            )
          : due
          ? (ink) => Icon(
              Icons.schedule_rounded,
              size: 15,
              color: selected ? ink : scheme.primary,
            )
          : null,
      onTap: onTap,
    );
  }
}

/// Vertical interval list (wide windows, the start pane of the two-pane
/// layout): one row per interval with its «whichever first» line and status.
final class PeriodicIntervalRail extends StatelessWidget {
  const PeriodicIntervalRail({
    super.key,
    required this.rows,
    required this.lang,
    required this.selectedIndex,
    required this.statusOf,
    required this.onSelected,
  });

  final List<PeriodicRow> rows;
  final String lang;
  final int selectedIndex;
  final IntervalStatus Function(int i) statusOf;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: t.schedIntervals,
      container: true,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            Builder(
              builder: (context) {
                final status = statusOf(i);
                final selected = i == selectedIndex;
                final passed = status == IntervalStatus.passed;
                final due = status == IntervalStatus.due;
                final sub = intervalWhicheverFirst(context, rows[i]);
                return _RevealWhen(
                  active: selected,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Material(
                      color: selected
                          ? scheme.primary.withValues(alpha: 0.10)
                          : Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: Corners.media,
                        side: BorderSide(
                          color: selected || due
                              ? scheme.primary
                              : scheme.outlineVariant,
                        ),
                      ),
                      child: ListTile(
                        minTileHeight: 52,
                        selected: selected,
                        onTap: () => onSelected(i),
                        shape: RoundedRectangleBorder(
                          borderRadius: Corners.media,
                        ),
                        leading: Icon(
                          passed
                              ? Icons.check_circle_outline_rounded
                              : due
                              ? Icons.schedule_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: passed
                              ? scheme.onSurfaceVariant
                              : scheme.primary,
                        ),
                        title: Text(
                          intervalLabel(context, rows[i], lang),
                          style: TextStyle(
                            fontWeight: selected || due
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: passed
                                ? scheme.onSurfaceVariant
                                : scheme.onSurface,
                          ),
                        ),
                        subtitle: sub == null
                            ? null
                            : Text(
                                sub,
                                style: TextStyle(
                                  fontSize: context.rf(TypeScale.caption),
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                        trailing: due
                            ? Text(
                                t.pkgDueForCar,
                                style: TextStyle(
                                  fontSize: context.rf(TypeScale.caption),
                                  fontWeight: FontWeight.w700,
                                  color: scheme.primary,
                                ),
                              )
                            : passed
                            ? Text(
                                t.schedPassed,
                                style: TextStyle(
                                  fontSize: context.rf(TypeScale.caption),
                                  color: scheme.onSurfaceVariant,
                                ),
                              )
                            : null,
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

/// Scrolls [context] into view inside its NEAREST scrollable only — never
/// the outer page (unlike [Scrollable.ensureVisible], which moves every
/// ancestor scroll view).
void revealInNearestScrollable(BuildContext context, {double alignment = 0}) {
  final scrollable = Scrollable.maybeOf(context);
  final target = context.findRenderObject();
  if (scrollable == null || target == null || !target.attached) return;
  unawaited(scrollable.position.ensureVisible(
    target,
    alignment: alignment,
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 280),
  ));
}

/// Scrolls its child into view when it becomes [active] after the first
/// build.
final class _RevealWhen extends StatefulWidget {
  const _RevealWhen({required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  State<_RevealWhen> createState() => _RevealWhenState();
}

final class _RevealWhenState extends State<_RevealWhen> {
  // No reveal on first build: the screen opens at the top (owner). Only a
  // later change of selection scrolls, and only the rail's own pane.
  @override
  void didUpdateWidget(_RevealWhen old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _reveal();
  }

  void _reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    revealInNearestScrollable(context, alignment: 0.3);
  });

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The interval's items grouped as the owner's manual does: replacements
/// («بنود التغيير»), inspections («بنود الفحص»), then anything untagged.
final class GroupedScheduleItems extends StatelessWidget {
  const GroupedScheduleItems({super.key, required this.items});

  final List<(String, ItemAction)> items;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final groups = [
      (ItemAction.replace, t.schedReplacements, Icons.autorenew_rounded),
      (ItemAction.inspect, t.schedInspections, Icons.manage_search_rounded),
      (ItemAction.none, t.schedOtherItems, Icons.check_rounded),
    ];
    final tagged = items.any((e) => e.$2 != ItemAction.none);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (action, title, icon) in groups)
          if (items.any((e) => e.$2 == action)) ...[
            if (tagged)
              Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 4),
                child: Semantics(
                  header: true,
                  child: Row(
                    children: [
                      Icon(icon, size: 18, color: scheme.primary),
                      const SizedBox(width: 6),
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.label),
                          fontWeight: FontWeight.w700,
                          color: scheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            for (final (name, a) in items)
              if (a == action)
                Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: scheme.outlineVariant),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(icon, size: IconSizes.s, color: scheme.onSurfaceVariant),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          name,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.label),
                            height: 1.5,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
          ],
      ],
    );
  }
}

/// No odometer / service mileage: ask for the reading so the next due
/// interval can be found.
final class AddReadingHint extends StatelessWidget {
  const AddReadingHint({super.key, this.onAdd});

  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 6, 6),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.07),
        borderRadius: Corners.media,
      ),
      child: Row(
        children: [
          Icon(Icons.speed_rounded, size: IconSizes.m, color: scheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              t.schedAddReading,
              style: TextStyle(fontSize: context.rf(TypeScale.small), height: 1.5),
            ),
          ),
          if (onAdd != null)
            TextButton(
              onPressed: onAdd,
              style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
              child: Text(t.schedAddReadingCta),
            ),
        ],
      ),
    );
  }
}
