import 'package:flutter/material.dart' show Theme;
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The spare-parts glyph: a vented brake disc with its five wheel studs
/// (24×24 artwork, 1.8 stroke, like the app's other line glyphs). Behaves
/// like [Icon]: [size] and [color] default from the ambient [IconTheme];
/// decorative unless [semanticLabel] is set.
final class HjPartIcon extends StatelessWidget {
  const HjPartIcon({super.key, this.size, this.color, this.semanticLabel});

  final double? size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final s = size ?? theme.size ?? 24;
    var c = color ?? theme.color ?? Theme.of(context).colorScheme.onSurface;
    final opacity = theme.opacity ?? 1;
    if (color == null && opacity != 1) {
      c = c.withValues(alpha: c.a * opacity);
    }
    final glyph = RepaintBoundary(
      child: SizedBox.square(
        dimension: s,
        child: CustomPaint(painter: HjPartPainter(c)),
      ),
    );
    final label = semanticLabel;
    if (label == null) return ExcludeSemantics(child: glyph);
    return Semantics(label: label, child: ExcludeSemantics(child: glyph));
  }
}

/// Paints the brake disc into any square (24-unit artwork, scaled).
final class HjPartPainter extends CustomPainter {
  const HjPartPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.shortestSide / 24;
    canvas.save();
    canvas.scale(k);
    const c = Offset(12, 12);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final dot = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // The disc and its hub.
    canvas.drawCircle(c, 9.2, line);
    canvas.drawCircle(c, 3.6, line);
    // Five wheel studs around the hub.
    for (var i = 0; i < 5; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / 5;
      canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * 6.1, 0.95, dot);
    }
    // Three cooling vents on the friction ring.
    for (var i = 0; i < 3; i++) {
      final a = math.pi / 6 + i * 2 * math.pi / 3;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + dir * 7.4, c + dir * 8.4, line);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(HjPartPainter old) => old.color != color;
}
