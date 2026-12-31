import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Keeps floating SnackBars above the current page's sticky footer
/// (boards PayFailed / AbsherFilled / L_PayFailed: the toast floats over
/// the pinned bar with its CTA still visible, never on top of it).
///
/// A sticky footer wraps itself in [StickyFooterClearance]; while its route
/// is the current one it reports how far its top edge sits above the line
/// a floating SnackBar already clears (the keyboard or the home-indicator
/// inset). [SnackClearanceTheme] then lifts every SnackBar's bottom inset
/// by that much, app-wide, so call sites need no margin of their own.
abstract final class SnackClearance {
  /// The gap between a lifted toast and the footer's top edge.
  static const double gap = 16;

  /// The largest clearance any visible sticky footer reports (0: none).
  static final ValueNotifier<double> bottom = ValueNotifier<double>(0);

  static final Map<Object, double> _footers = <Object, double>{};

  /// Records (or with null, forgets) [owner]'s clearance.
  static void report(Object owner, double? clearance) {
    if (clearance == null || clearance <= 0) {
      _footers.remove(owner);
    } else {
      _footers[owner] = clearance;
    }
    _publish();
  }

  /// Forgets [owner] from a dispose: the tree is locked then, so the new
  /// value is published after the frame.
  static void forget(Object owner) {
    if (_footers.remove(owner) == null) return;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) => _publish())
      ..scheduleFrame();
  }

  static void _publish() {
    bottom.value = _footers.values.fold<double>(0, math.max);
  }

  /// The clearance of a footer whose top edge is at [footerTop] (global)
  /// on a screen [screenHeight] tall: its distance from the screen bottom
  /// minus what a floating SnackBar already sits above (the larger of the
  /// keyboard inset and the bottom view padding — Scaffold's own base).
  static double clearanceFor({
    required double footerTop,
    required double screenHeight,
    required double viewInsetBottom,
    required double viewPaddingBottom,
  }) {
    final base = math.max(viewInsetBottom, viewPaddingBottom);
    return math.max(0, screenHeight - footerTop - base);
  }

  /// [inset] with its bottom raised to clear [clearance] (+ [gap]); kept as
  /// is when it already clears more (the floating tab bar's inset).
  static EdgeInsets lift(EdgeInsets inset, double clearance) {
    if (clearance <= 0) return inset;
    return inset.copyWith(bottom: math.max(inset.bottom, clearance + gap));
  }

  /// Boards PayFailed / AbsherFilled: over a sticky footer the toast's
  /// bottom edge sits 176px above the screen bottom — floating over the
  /// last fields, well clear of the CTA — not just [gap] above the footer.
  static const double boardToastBottom = 176;

  /// The SnackBar inset while a footer reports [clearance]: [lift], then no
  /// lower than [boardToastBottom] above the screen bottom ([base] is what
  /// a floating SnackBar already sits above: the keyboard or the
  /// home-indicator inset, so a raised keyboard drops the floor).
  static EdgeInsets insetFor(EdgeInsets inset, double clearance,
      {required double base}) {
    if (clearance <= 0) return inset;
    final lifted = lift(inset, clearance);
    final floor = boardToastBottom - base;
    return floor > lifted.bottom ? lifted.copyWith(bottom: floor) : lifted;
  }

  /// Test hook: forget every footer.
  @visibleForTesting
  static void reset() {
    _footers.clear();
    bottom.value = 0;
  }
}

/// Marks [child] as the page's sticky footer for [SnackClearance].
final class StickyFooterClearance extends StatefulWidget {
  const StickyFooterClearance({super.key, required this.child});

  final Widget child;

  @override
  State<StickyFooterClearance> createState() => _StickyFooterClearanceState();
}

final class _StickyFooterClearanceState extends State<StickyFooterClearance> {
  bool _scheduled = false;

  void _schedule() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted) return;
      _measure();
    });
  }

  void _measure() {
    final route = ModalRoute.of(context);
    final box = context.findRenderObject();
    // Not on screen: a covered route, or a muted (offstage) shell branch.
    if ((route != null && !route.isCurrent) ||
        !TickerMode.of(context) ||
        box is! RenderBox ||
        !box.hasSize ||
        !box.attached) {
      SnackClearance.report(this, null);
      return;
    }
    final view = MediaQueryData.fromView(View.of(context));
    SnackClearance.report(
      this,
      SnackClearance.clearanceFor(
        footerTop: box.localToGlobal(Offset.zero).dy,
        screenHeight: view.size.height,
        viewInsetBottom: view.viewInsets.bottom,
        viewPaddingBottom: view.viewPadding.bottom,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _schedule();
  }

  @override
  void dispose() {
    SnackClearance.forget(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Rebuilt (and re-measured) when the route stops / starts being the
    // current one, its shell branch is muted / shown, and when the
    // keyboard or the screen size changes.
    ModalRoute.of(context);
    TickerMode.of(context);
    MediaQuery.viewInsetsOf(context);
    MediaQuery.sizeOf(context);
    _schedule();
    return NotificationListener<SizeChangedLayoutNotification>(
      onNotification: (_) {
        _schedule();
        return false;
      },
      child: SizeChangedLayoutNotifier(child: widget.child),
    );
  }
}

/// Applies [SnackClearance] to the SnackBar theme below it (see there).
final class SnackClearanceTheme extends StatelessWidget {
  const SnackClearanceTheme({super.key, required this.child});

  final Widget child;

  /// Material's floating SnackBar inset when the theme sets none.
  static const EdgeInsets materialInset = EdgeInsets.fromLTRB(15, 5, 15, 10);

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: SnackClearance.bottom,
      child: child,
      builder: (context, clearance, child) {
        if (clearance <= 0) return child!;
        final theme = Theme.of(context);
        final inset = theme.snackBarTheme.insetPadding ?? materialInset;
        final base = math.max(
          MediaQuery.viewInsetsOf(context).bottom,
          MediaQuery.viewPaddingOf(context).bottom,
        );
        return Theme(
          data: theme.copyWith(
            snackBarTheme: theme.snackBarTheme.copyWith(
              insetPadding: SnackClearance.insetFor(inset, clearance,
                  base: base),
            ),
          ),
          child: child!,
        );
      },
    );
  }
}
