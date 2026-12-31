import 'package:flutter/material.dart';

/// The WhatsApp outline glyph (speech bubble with a handset) from the
/// boards' icon set, drawn in the current icon colour. Decorative: the
/// button it sits in carries the label.
final class WhatsAppGlyph extends StatelessWidget {
  const WhatsAppGlyph({super.key, this.size = 20, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? DefaultTextStyle.of(context).style.color!;
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _WhatsAppPainter(c)),
      ),
    );
  }
}

final class _WhatsAppPainter extends CustomPainter {
  const _WhatsAppPainter(this.color);

  final Color color;

  /// Board SVG paths, 24×24 viewBox.
  static Path get bubble => Path()
    ..moveTo(20, 12)
    ..arcToPoint(const Offset(8, 19), radius: const Radius.circular(8))
    ..lineTo(4, 20)
    ..lineTo(5, 16)
    ..arcToPoint(const Offset(20, 12),
        radius: const Radius.circular(8), largeArc: true)
    ..close();

  static Path get handset => Path()
    ..moveTo(9, 9)
    ..cubicTo(9, 12, 12, 15, 15, 15)
    ..lineTo(16, 13.5)
    ..lineTo(14, 12.5)
    ..lineTo(13, 13.3)
    ..cubicTo(12, 12.9, 11, 11.9, 10.6, 10.9)
    ..lineTo(11.4, 9.9)
    ..lineTo(10.4, 7.9)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(bubble, paint);
    canvas.drawPath(handset, paint);
  }

  @override
  bool shouldRepaint(_WhatsAppPainter old) => old.color != color;
}
