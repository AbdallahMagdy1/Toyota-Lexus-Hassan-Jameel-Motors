import 'package:flutter/material.dart';

/// The mockup's stroked lightning bolt (Lucide-style, 24×24, 1.8 stroke).
/// Material only ships a filled bolt, so this draws the outline version.
final class BoltOutlineIcon extends StatelessWidget {
  const BoltOutlineIcon({super.key, this.size = 24, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? Theme.of(context).colorScheme.onSurface;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _BoltPainter(c)),
      ),
    );
  }
}

final class _BoltPainter extends CustomPainter {
  const _BoltPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    // M13 3 4 14h7l-1 7 9-11h-7z
    final path = Path()
      ..moveTo(13, 3)
      ..lineTo(4, 14)
      ..lineTo(11, 14)
      ..lineTo(10, 21)
      ..lineTo(19, 10)
      ..lineTo(12, 10)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _BoltPainter old) => old.color != color;
}
