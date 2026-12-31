import 'package:flutter/material.dart' show Theme;
import 'package:flutter/widgets.dart';

/// The face-scan line glyph (24×24 artwork, 1.8 stroke, round caps and
/// joins): four corner brackets around two eyes, a nose and a smile — the
/// boards' Face ID icon. Material has no such glyph (its "face" icons are a
/// smiley). Behaves like [Icon]: [size] and [color] default from the
/// ambient [IconTheme]; decorative unless [semanticLabel] is set. Not
/// mirrored in RTL.
final class FaceIdGlyph extends StatelessWidget {
  const FaceIdGlyph({super.key, this.size, this.color, this.semanticLabel});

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
    final glyph = SizedBox.square(
      dimension: s,
      child: CustomPaint(painter: FaceIdPainter(c)),
    );
    final label = semanticLabel;
    if (label == null) return ExcludeSemantics(child: glyph);
    return Semantics(
      label: label,
      child: ExcludeSemantics(child: glyph),
    );
  }
}

/// Paints the face-scan glyph into any square; public for tests.
final class FaceIdPainter extends CustomPainter {
  const FaceIdPainter(this.color);

  final Color color;

  static const double _viewBox = 24;
  static const double _stroke = 1.8;
  static const _r = Radius.circular(2);

  /// The SVG, command by command, in the 24-unit viewBox.
  static final Path path = () {
    final p = Path()
      // M4 8V6a2 2 0 0 1 2-2h2
      ..moveTo(4, 8)
      ..lineTo(4, 6)
      ..arcToPoint(const Offset(6, 4), radius: _r)
      ..lineTo(8, 4)
      // M16 4h2a2 2 0 0 1 2 2v2
      ..moveTo(16, 4)
      ..lineTo(18, 4)
      ..arcToPoint(const Offset(20, 6), radius: _r)
      ..lineTo(20, 8)
      // M20 16v2a2 2 0 0 1-2 2h-2
      ..moveTo(20, 16)
      ..lineTo(20, 18)
      ..arcToPoint(const Offset(18, 20), radius: _r)
      ..lineTo(16, 20)
      // M8 20H6a2 2 0 0 1-2-2v-2
      ..moveTo(8, 20)
      ..lineTo(6, 20)
      ..arcToPoint(const Offset(4, 18), radius: _r)
      ..lineTo(4, 16)
      // M9 9v1 M15 9v1 (eyes)
      ..moveTo(9, 9)
      ..lineTo(9, 10)
      ..moveTo(15, 9)
      ..lineTo(15, 10)
      // M12 9v4h-1 (nose)
      ..moveTo(12, 9)
      ..lineTo(12, 13)
      ..lineTo(11, 13)
      // M9 16c1.5 1 4.5 1 6 0 (smile)
      ..moveTo(9, 16)
      ..cubicTo(10.5, 17, 13.5, 17, 15, 16);
    return p;
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / _viewBox;
    canvas
      ..save()
      ..translate(
        (size.width - _viewBox * scale) / 2,
        (size.height - _viewBox * scale) / 2,
      )
      ..scale(scale)
      ..drawPath(
        path,
        Paint()
          ..color = color
          ..isAntiAlias = true
          ..style = PaintingStyle.stroke
          ..strokeWidth = _stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(covariant FaceIdPainter old) => old.color != color;
}
