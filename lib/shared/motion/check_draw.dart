import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/platform/haptics.dart';
import '../../core/utils/motion.dart';

/// The success mark on confirmation screens (booking confirmed, order
/// placed, finance request sent…) — MOTION.md #7: a ring draws, then the
/// check stroke draws inside it, played once.
///
/// Fires [Haptics.confirm] exactly once, when the mark is first shown (the
/// screen's own "it worked" moment) — never from the animation. A tap on
/// the mark jumps the drawing to its end; input around it is never blocked.
/// Under Reduce Motion the mark appears already complete.
final class CheckDraw extends StatefulWidget {
  const CheckDraw({
    super.key,
    this.size = 56,
    this.color,
    this.fill,
    this.haptic = true,
    this.duration = const Duration(milliseconds: 450),
  });

  /// Diameter of the ring, in logical pixels.
  final double size;

  /// Stroke colour; defaults to the scheme's primary.
  final Color? color;

  /// When set, the mark is a filled disc in this colour (growing in over
  /// the ring's part of the timeline) with the check drawn in [color] —
  /// the BookingDone / ServicePaid boards' ink disc. Null keeps the ring.
  final Color? fill;

  /// Whether showing the mark fires the success haptic. Turn off where the
  /// committing action already fired one.
  final bool haptic;

  /// Draw length before reduce-motion scaling (MOTION.md: long).
  final Duration duration;

  @override
  State<CheckDraw> createState() => _CheckDrawState();
}

final class _CheckDrawState extends State<CheckDraw>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOutCubic,
  );
  bool _started = false;

  @override
  void initState() {
    super.initState();
    // The success moment is the screen being shown — one haptic, here.
    // MOTION_V49 #19: the `confirm` slot (money and appointments).
    if (widget.haptic) Haptics.confirm();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (context.reduceMotion) {
      _c.value = 1;
    } else {
      _c.duration = context.motion(widget.duration);
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Theme.of(context).colorScheme.primary;
    return GestureDetector(
      // Tap skips the flourish to its end state.
      onTap: () => _c.value = 1,
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size.square(widget.size),
            painter: _CheckPainter(
              progress: _t,
              color: widget.fill == null
                  ? color
                  : widget.color ?? Theme.of(context).colorScheme.surface,
              fill: widget.fill,
            ),
          ),
        ),
      ),
    );
  }
}

final class _CheckPainter extends CustomPainter {
  _CheckPainter({required this.progress, required Color color, this.fill})
    : _paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
      super(repaint: progress);

  final Animation<double> progress;
  final Paint _paint;
  final Color? fill;

  Size? _cachedFor;
  final Path _check = Path();

  // Ring draws over the first 60% of the timeline, the check over the
  // last 55% (a small overlap reads as one gesture).
  static const _ringEnd = 0.6;
  static const _checkStart = 0.45;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    final stroke = size.shortestSide * 0.08;
    _paint.strokeWidth = stroke;
    final rect = (Offset.zero & size).deflate(stroke / 2);

    final ring = (t / _ringEnd).clamp(0.0, 1.0);
    if (fill != null) {
      if (ring > 0) {
        canvas.drawCircle(
          size.center(Offset.zero),
          size.shortestSide / 2 * Curves.easeOutBack.transform(ring),
          Paint()..color = fill!,
        );
      }
    } else if (ring > 0) {
      canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * ring, false, _paint);
    }

    final check = ((t - _checkStart) / (1 - _checkStart)).clamp(0.0, 1.0);
    if (check <= 0) return;
    if (_cachedFor != size) {
      _cachedFor = size;
      final w = size.width, h = size.height;
      _check
        ..reset()
        ..moveTo(w * 0.29, h * 0.52)
        ..lineTo(w * 0.44, h * 0.66)
        ..lineTo(w * 0.71, h * 0.38);
    }
    if (check >= 1) {
      canvas.drawPath(_check, _paint);
      return;
    }
    for (final m in _check.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * check), _paint);
    }
  }

  @override
  bool shouldRepaint(_CheckPainter old) =>
      old._paint.color != _paint.color || old.fill != fill;
}
