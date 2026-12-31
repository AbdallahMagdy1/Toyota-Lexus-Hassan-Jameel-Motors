import 'dart:async';

import 'package:flutter/material.dart';

import '../motion/motion_tokens.dart';

/// MOTION_V49 #5 — the calm loading skeleton.
///
/// Low-contrast placeholder blocks ([skeletonFill]: `ink` 8% over
/// `surface`) that breathe gently — opacity 1 → .6 and back, 1200 ms per
/// half (`ease.standard`). The skeleton only appears after a 200 ms delay,
/// so a fast load never flashes it. One controller per instance; nested
/// [BreathingSkeleton]s render plain so composite skeletons never
/// double-breathe.
///
/// Stop conditions (repeating animation): the route is not current
/// (`TickerMode` off), the app is in the background, or reduced motion — a
/// static skeleton then shows.
final class BreathingSkeleton extends StatefulWidget {
  const BreathingSkeleton({super.key, required this.child});

  final Widget child;

  /// One breath half (1 → .6), Toyota. Lexus ×1.2 (not capped: it is a
  /// slow ambient loop, not a timed moment).
  static const breathMs = 1200;

  /// The skeleton waits this long before showing.
  static const showDelayMs = 200;

  /// The lowest opacity of a breath.
  static const minOpacity = .6;

  @override
  State<BreathingSkeleton> createState() => _BreathingSkeletonState();
}

final class _SkeletonScope extends InheritedWidget {
  const _SkeletonScope({required super.child});

  @override
  bool updateShouldNotify(_SkeletonScope oldWidget) => false;
}

final class _BreathingSkeletonState extends State<BreathingSkeleton>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _c = AnimationController(
    vsync: this,
    value: 1,
    duration: const Duration(milliseconds: BreathingSkeleton.breathMs),
  );
  bool _foreground = true;
  bool _reduced = false;
  bool _visible = false;
  Timer? _delay;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _delay = Timer(
      const Duration(milliseconds: BreathingSkeleton.showDelayMs),
      () {
        if (!mounted) return;
        setState(() => _visible = true);
        _sync();
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _sync();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final m = MotionTheme.of(context);
    _reduced = m.reduced;
    if (!_reduced) {
      _c.duration = Duration(
        milliseconds: (BreathingSkeleton.breathMs * m.scale).round(),
      );
    }
    _sync();
  }

  void _sync() {
    final run = _visible && _foreground && !_reduced && TickerMode.of(context);
    if (run && !_c.isAnimating) {
      _c.repeat(reverse: true);
    } else if (!run && _c.isAnimating) {
      _c
        ..stop()
        ..value = 1;
    }
  }

  @override
  void dispose() {
    _delay?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (context.dependOnInheritedWidgetOfExactType<_SkeletonScope>() != null) {
      return widget.child;
    }
    final child = _SkeletonScope(child: widget.child);
    final standard = MotionTheme.of(context).standard;
    return Opacity(
      // Hidden (but laid out) during the show delay.
      opacity: _visible ? 1 : 0,
      child: FadeTransition(
        opacity: _c.drive(
          Tween<double>(
            begin: BreathingSkeleton.minOpacity,
            end: 1,
          ).chain(CurveTween(curve: standard)),
        ),
        child: child,
      ),
    );
  }
}

/// The skeleton block colour: `ink` (onSurface) 8% over `surface`.
Color skeletonFill(ColorScheme scheme) =>
    Color.alphaBlend(scheme.onSurface.withValues(alpha: .08), scheme.surface);

/// MOTION_V49 #5 — the swap from skeleton (or any state) to content.
///
/// Keyed by [stateKey] (e.g. the screen's status enum), so only a change of
/// state animates — a refresh that keeps the same state never re-plays.
/// The incoming child fades in over 250 ms (Lexus 300 ms) and rises 4 px on
/// `ease.decelerate`. Reduced motion: the new state shows at once.
final class SkeletonSwap extends StatelessWidget {
  const SkeletonSwap({super.key, required this.stateKey, required this.child});

  final Object stateKey;
  final Widget child;

  /// Content fade length (Toyota).
  static const fadeMs = 250;

  /// How far the content rises as it fades in.
  static const risePx = 4.0;

  @override
  Widget build(BuildContext context) {
    final m = MotionTheme.of(context);
    return AnimatedSwitcher(
      duration: m.ms(fadeMs),
      switchInCurve: m.decelerate,
      switchOutCurve: m.standard,
      layoutBuilder: (current, previous) =>
          Stack(fit: StackFit.expand, children: [...previous, ?current]),
      transitionBuilder: (child, a) => FadeTransition(
        opacity: a,
        child: AnimatedBuilder(
          animation: a,
          child: child,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, risePx * (1 - a.value)),
            child: child,
          ),
        ),
      ),
      child: KeyedSubtree(key: ValueKey(stateKey), child: child),
    );
  }
}
