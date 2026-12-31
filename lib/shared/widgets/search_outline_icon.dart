import 'package:flutter/material.dart';

/// The mockup's stroked magnifier (Lucide-style, 24×24): a 7px lens and a
/// short handle. [cross] draws the empty-state variant with an × inside the
/// lens («لا توجد نتائج»). Material only ships a heavier search glyph and
/// a search-off icon with the × outside the lens.
final class SearchOutlineIcon extends StatelessWidget {
  const SearchOutlineIcon({
    super.key,
    this.size = 24,
    this.color,
    this.cross = false,
  });

  final double size;
  final Color? color;
  final bool cross;

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? Theme.of(context).colorScheme.onSurface;
    // Like [Icon]: keeps its size and centres itself when a slot (an
    // input's prefixIcon) hands it a larger minimum.
    return ExcludeSemantics(
      child: Align(
        widthFactor: 1,
        heightFactor: 1,
        child: SizedBox.square(
          dimension: size,
          child: CustomPaint(painter: _SearchPainter(c, cross)),
        ),
      ),
    );
  }
}

final class _SearchPainter extends CustomPainter {
  const _SearchPainter(this.color, this.cross);

  final Color color;
  final bool cross;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = cross ? 1.6 : 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // <circle cx="11" cy="11" r="7"/><path d="m20 20-4-4"/>
    canvas
      ..drawCircle(const Offset(11, 11), 7, paint)
      ..drawLine(const Offset(20, 20), const Offset(16, 16), paint);
    if (cross) {
      // M8 8l6 6M14 8l-6 6
      canvas
        ..drawLine(const Offset(8, 8), const Offset(14, 14), paint)
        ..drawLine(const Offset(14, 8), const Offset(8, 14), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SearchPainter old) =>
      old.color != color || old.cross != cross;
}
