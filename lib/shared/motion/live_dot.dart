import 'package:flutter/material.dart';

import '../../core/utils/motion.dart';

/// The "live" status dot (car in the workshop, tracking stream connected)
/// with a soft halo that pulses outward — MOTION.md #9.
///
/// The loop has explicit stop conditions: it runs only while its route is
/// the current one, the app is in the foreground, and Reduce Motion is off;
/// otherwise the dot is static. The halo is painted outside the dot's
/// [size] box, so swapping a plain dot for this one never changes layout.
final class LiveDot extends StatefulWidget {
  const LiveDot({super.key, this.size = 8, this.color});

  /// Diameter of the solid dot.
  final double size;

  /// Dot and halo colour; defaults to the scheme's primary.
  final Color? color;

  @override
  State<LiveDot> createState() => _LiveDotState();
}

final class _LiveDotState extends State<LiveDot>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _period = Duration(milliseconds: 1600);

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: _period,
  );

  bool _foreground = true;
  bool _routeCurrent = true;
  bool _reduce = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final s = WidgetsBinding.instance.lifecycleState;
    _foreground = s == null || s == AppLifecycleState.resumed;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Depending on ModalRoute re-runs this when the route stops (or starts)
    // being current, e.g. a page pushed over home.
    _routeCurrent = ModalRoute.isCurrentOf(context) ?? true;
    _reduce = context.reduceMotion;
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _sync();
  }

  void _sync() {
    final run = _foreground && _routeCurrent && !_reduce;
    if (run && !_c.isAnimating) {
      _c.repeat();
    } else if (!run && _c.isAnimating) {
      _c
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Theme.of(context).colorScheme.primary;
    final dot = DecoratedBox(
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
    return SizedBox.square(
      dimension: widget.size,
      child: RepaintBoundary(
        child: Stack(
          clipBehavior: Clip.none,
          fit: StackFit.expand,
          children: [
            AnimatedBuilder(
              animation: _c,
              builder: (context, child) {
                final t = Curves.easeOutCubic.transform(_c.value);
                if (!_c.isAnimating) return const SizedBox.shrink();
                return Transform.scale(
                  scale: 1 + 1.6 * t,
                  child: Opacity(opacity: 0.45 * (1 - t), child: child),
                );
              },
              child: dot,
            ),
            dot,
          ],
        ),
      ),
    );
  }
}
