import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/utils/motion.dart';
import 'motion_tokens.dart';

/// The app's list / grid entrance (flutter_animate): every item fades in
/// and rises from 20 % of its own height — `.fadeIn().slideY(begin: .2)` —
/// one after another, [StaggerIn.interval] (80 ms) apart by index.
///
/// Builder lists (ListView.builder, SliverList, GridView.builder) wrap the
/// item in [StaggerIn] with its index; a fixed list of children uses
/// [StaggerListX.staggered] (`children.animate(interval: 80.ms)`).
///
/// Each item plays once, the first time it is built:
///   * built while the list's window is open (the first [StaggerScope.window]
///     after the content lands) → delayed by its index (capped at
///     [StaggerIn.maxDelayed], so a tall grid never waits seconds);
///   * scrolled into view later for the first time → the same fade-and-rise
///     at once, no delay;
///   * scrolled back into view, rebuilt, refreshed → no replay.
///
/// The "list" is the nearest [StaggerScope], else the nearest [Scrollable]
/// (so a horizontal rail inside a page is its own list), else the item
/// itself (once per mount). Never animates under Reduce Motion; no haptic.
final class StaggerScope extends StatefulWidget {
  const StaggerScope({super.key, required this.child});

  final Widget child;

  /// How long after the list first shows items keep their index delay.
  static const window = Duration(milliseconds: 700);

  @override
  State<StaggerScope> createState() => _StaggerScopeState();
}

final class _StaggerScopeState extends State<StaggerScope> {
  final _StaggerWindow _window = _StaggerWindow();

  @override
  Widget build(BuildContext context) =>
      _StaggerWindowScope(window: _window, child: widget.child);
}

/// One list's entrance bookkeeping: its age and the items already shown.
final class _StaggerWindow {
  final Stopwatch _age = Stopwatch()..start();

  /// (scrollable, index) pairs already shown — a rail nested in a scoped
  /// list keeps its own indices.
  final Set<(Object?, int)> _seen = {};

  bool get open => _age.elapsed < StaggerScope.window;

  /// True the first time [index] of [list] is seen.
  bool firstSight(Object? list, int index) => _seen.add((list, index));

  /// Implicit windows, one per scrollable, created by its first item.
  static final Expando<_StaggerWindow> _byScrollable = Expando('stagger');

  static _StaggerWindow of(ScrollableState scrollable) =>
      _byScrollable[scrollable] ??= _StaggerWindow();
}

final class _StaggerWindowScope extends InheritedWidget {
  const _StaggerWindowScope({required this.window, required super.child});

  final _StaggerWindow window;

  @override
  bool updateShouldNotify(_StaggerWindowScope oldWidget) => false;
}

/// One list / grid item's entrance: fade in + rise (`slideY(begin: .2)`),
/// `index × 80 ms` after the list appears. See [StaggerScope] for when it
/// plays. Layout, size and position are [child]'s own — only opacity and a
/// paint-time translation animate, and both are identity once it lands.
final class StaggerIn extends StatefulWidget {
  const StaggerIn({super.key, required this.index, required this.child});

  /// The item's position in its list; drives the delay.
  final int index;

  final Widget child;

  /// Gap between neighbours' starts.
  static const interval = Duration(milliseconds: 80);

  /// Items past this index start with the same delay as it (~1 s at most).
  static const maxDelayed = 12;

  /// One item's fade-and-rise (Toyota; Lexus ×1.2).
  static const run = Duration(milliseconds: 400);

  /// Rise distance as a fraction of the item's own height.
  static const rise = 0.2;

  @override
  State<StaggerIn> createState() => _StaggerInState();
}

final class _StaggerInState extends State<StaggerIn> {
  /// Null: shows as is (decided once, so the tree under it never changes).
  Duration? _delay;
  Duration _run = StaggerIn.run;
  bool _decided = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_decided) return;
    _decided = true;
    if (context.reduceMotion) return;
    final scrollable = Scrollable.maybeOf(context);
    final window =
        context.getInheritedWidgetOfExactType<_StaggerWindowScope>()?.window ??
        (scrollable == null ? null : _StaggerWindow.of(scrollable));
    if (window != null && !window.firstSight(scrollable, widget.index)) {
      return;
    }
    final index = widget.index.clamp(0, StaggerIn.maxDelayed);
    _delay = window == null || window.open
        ? StaggerIn.interval * index
        : Duration.zero;
    _run = StaggerIn.run * MotionTheme.of(context).scale;
  }

  @override
  Widget build(BuildContext context) {
    final delay = _delay;
    if (delay == null) return widget.child;
    return widget.child
        .animate(delay: delay)
        .fadeIn(duration: _run, curve: Curves.easeOut)
        .slideY(
          begin: StaggerIn.rise,
          end: 0,
          duration: _run,
          curve: Curves.easeOutCubic,
        );
  }
}

/// `item.staggerIn(i)` — [StaggerIn] in flutter_animate's chaining style,
/// for an item built inline in a builder.
extension StaggerInX on Widget {
  Widget staggerIn(int index) => StaggerIn(index: index, child: this);
}

/// A fixed list's entrance — `children.animate(interval: 80.ms)
/// .fadeIn().slideY(begin: .2)` — for a Column / Wrap / ListView(children:)
/// of items. Under Reduce Motion the children are returned as they are.
///
/// Only for children that are not themselves parent-data widgets
/// (Expanded, Flexible, Positioned): wrap inside those instead.
extension StaggerListX on List<Widget> {
  List<Widget> staggered(BuildContext context) {
    if (context.reduceMotion || isEmpty) return this;
    final run = StaggerIn.run * MotionTheme.of(context).scale;
    // The first items 80 ms apart; the rest (a long list, mostly below
    // the fold) start with the last delay instead of seconds later.
    const head = StaggerIn.maxDelayed + 1;
    return [
      ...take(head)
          .toList()
          .animate(interval: StaggerIn.interval)
          .fadeIn(duration: run, curve: Curves.easeOut)
          .slideY(
            begin: StaggerIn.rise,
            end: 0,
            duration: run,
            curve: Curves.easeOutCubic,
          ),
      for (final child in skip(head))
        child
            .animate(delay: StaggerIn.interval * StaggerIn.maxDelayed)
            .fadeIn(duration: run, curve: Curves.easeOut)
            .slideY(
              begin: StaggerIn.rise,
              end: 0,
              duration: run,
              curve: Curves.easeOutCubic,
            ),
    ];
  }
}
