import 'package:flutter/material.dart';

import 'motion_tokens.dart';

/// MOTION_V49 #8 — workshop progress as a quiet stepped line.
///
/// A 4 px track with 12 px stage dots. When the stage changes, the filled
/// line extends to the new stage over 400 ms (Lexus 450 ms) on
/// `ease.standard` and that stage's dot takes the "now" style (a soft
/// ring). Nothing repeats, so there are no stop conditions; the first build
/// shows the current stage as-is. Reading direction decides where the line
/// starts. Reduced motion: the new stage shows at once.
///
/// The widget is decorative — the caller renders the stage labels and the
/// status line, which carry the meaning for screen readers.
final class WorkshopProgress extends StatelessWidget {
  const WorkshopProgress({
    super.key,
    required this.count,
    required this.current,
    required this.colorOf,
    required this.trackColor,
    this.lineWidth = 4,
    this.dotSize = 12,
    this.segmented = false,
  });

  /// Mockup Orders/«.steps»: one rounded 4px bar per stage with a 4px gap
  /// (done = [colorOf], current = [colorOf] of the current index, rest =
  /// [trackColor]) instead of dots on a line. Off by default.
  final bool segmented;

  final int count;

  /// Index of the current stage (0-based).
  final int current;

  /// Fill colour of stage `i` (done vs current vs cancelled…). The segment
  /// leading into stage `i` uses the same colour.
  final Color Function(int i) colorOf;
  final Color trackColor;
  final double lineWidth;
  final double dotSize;

  /// Fill length (Toyota ms).
  static const fillMs = 400;

  @override
  Widget build(BuildContext context) {
    if (count == 0) return const SizedBox.shrink();
    final m = MotionTheme.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final target = current.clamp(0, count - 1).toDouble();
    return ExcludeSemantics(
      child: SizedBox(
        height: segmented ? lineWidth : dotSize + 6,
        width: double.infinity,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: target),
          duration: m.ms(fillMs),
          curve: m.standard,
          builder: (context, p, _) => CustomPaint(
            painter: _ProgressPainter(
              count: count,
              progress: p,
              current: current.clamp(0, count - 1),
              colorOf: colorOf,
              trackColor: trackColor,
              lineWidth: lineWidth,
              dotSize: dotSize,
              rtl: rtl,
              segmented: segmented,
            ),
          ),
        ),
      ),
    );
  }
}

final class _ProgressPainter extends CustomPainter {
  _ProgressPainter({
    required this.count,
    required this.progress,
    required this.current,
    required this.colorOf,
    required this.trackColor,
    required this.lineWidth,
    required this.dotSize,
    required this.rtl,
    this.segmented = false,
  });

  final bool segmented;

  final int count;
  final double progress;
  final int current;
  final Color Function(int i) colorOf;
  final Color trackColor;
  final double lineWidth;
  final double dotSize;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    if (segmented) {
      const gap = 4.0;
      final w = (size.width - gap * (count - 1)) / count;
      final h = size.height;
      for (var i = 0; i < count; i++) {
        final left = rtl ? size.width - (i + 1) * w - i * gap : i * (w + gap);
        final rect = Rect.fromLTWH(left, 0, w, h);
        final rr = RRect.fromRectAndRadius(rect, Radius.circular(h));
        canvas.drawRRect(rr, Paint()..color = trackColor);
        // Fill sweeps stage by stage up to (and including) the current one.
        final f = (progress + 1 - i).clamp(0.0, 1.0);
        if (f <= 0) continue;
        final fw = w * f;
        final fill = Rect.fromLTWH(rtl ? left + w - fw : left, 0, fw, h);
        canvas.drawRRect(RRect.fromRectAndRadius(fill, Radius.circular(h)),
            Paint()..color = colorOf(i));
      }
      return;
    }
    final cy = size.height / 2;
    final r = dotSize / 2;
    // Dot centres span the width with half a dot of margin (plus the ring).
    final inset = r + 3;
    final span = size.width - inset * 2;
    double xOf(double i) {
      final f = count <= 1 ? 0.0 : i / (count - 1);
      final x = inset + span * f;
      return rtl ? size.width - x : x;
    }

    final line = Paint()
      ..strokeWidth = lineWidth
      ..strokeCap = StrokeCap.round;
    if (count > 1) {
      canvas.drawLine(
        Offset(xOf(0), cy),
        Offset(xOf(count - 1.0), cy),
        line..color = trackColor,
      );
      for (var i = 1; i < count; i++) {
        final f = (progress - (i - 1)).clamp(0.0, 1.0);
        if (f <= 0) continue;
        canvas.drawLine(
          Offset(xOf(i - 1.0), cy),
          Offset(xOf(i - 1 + f), cy),
          line..color = colorOf(i),
        );
      }
    }
    for (var i = 0; i < count; i++) {
      final reached = progress >= i - .001;
      final c = Offset(xOf(i.toDouble()), cy);
      if (i == current && reached) {
        // "Now" style: a soft ring around the filled dot.
        canvas.drawCircle(
          c,
          r + 3,
          Paint()..color = colorOf(i).withValues(alpha: .22),
        );
      }
      canvas.drawCircle(
        c,
        r,
        Paint()..color = reached ? colorOf(i) : trackColor,
      );
    }
  }

  @override
  bool shouldRepaint(_ProgressPainter old) =>
      old.progress != progress ||
      old.current != current ||
      old.count != count ||
      old.trackColor != trackColor ||
      old.rtl != rtl ||
      old.lineWidth != lineWidth ||
      old.dotSize != dotSize;
}
