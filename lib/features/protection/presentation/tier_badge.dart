import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/design/data_colors.dart';

/// A protection package's grade as a metal shield — the finish the package
/// NAME states (owner 2026-11-07: «الجولد ايقونة ذهبية وهكذا»):
///
/// | grade | 1 basic | 2 bronze | 3 silver | 4 gold | 5 platinum | 6 diamond |
/// |-------|---------|----------|----------|--------|------------|-----------|
/// | metal | steel   | bronze   | silver   | gold   | platinum   | ice blue  |
///
/// Emblem: a check on basic / ungraded, a star on bronze → platinum, a cut
/// gem on diamond. Drawn (no image asset): crisp at any size, identical in
/// light and dark (metals are data colours). Decorative for screen readers
/// — the package name beside it carries the grade.
final class TierBadge extends StatelessWidget {
  const TierBadge({super.key, required this.grade, this.size = 36});

  /// 1 basic … 6 diamond (see [protectionMetalOf]); null = ungraded.
  final int? grade;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _ShieldPainter(_Metal.of(grade))),
    ),
  );
}

enum _Emblem { check, star, gem }

final class _Metal {
  const _Metal(this.sweep, this.ink, this.emblem);

  final List<Color> sweep;
  final Color ink;
  final _Emblem emblem;

  static _Metal of(int? grade) => switch (grade) {
    2 => const _Metal(
      DataColors.metalBronze,
      DataColors.metalBronzeInk,
      _Emblem.star,
    ),
    3 => const _Metal(
      DataColors.metalSilver,
      DataColors.metalSilverInk,
      _Emblem.star,
    ),
    4 => const _Metal(
      DataColors.metalGold,
      DataColors.metalGoldInk,
      _Emblem.star,
    ),
    5 => const _Metal(
      DataColors.metalPlatinum,
      DataColors.metalPlatinumInk,
      _Emblem.star,
    ),
    6 => const _Metal(
      DataColors.metalDiamond,
      DataColors.metalDiamondInk,
      _Emblem.gem,
    ),
    _ => const _Metal(
      DataColors.metalSteel,
      DataColors.metalSteelInk,
      _Emblem.check,
    ),
  };
}

final class _ShieldPainter extends CustomPainter {
  const _ShieldPainter(this.metal);

  final _Metal metal;

  /// Heraldic shield in a unit square: shoulders, straight sides, a soft
  /// point at the bottom.
  static Path _shield(Size s, {double inset = 0}) {
    final w = s.width, h = s.height;
    double x(double v) => (inset + v * (1 - 2 * inset)) * w;
    double y(double v) => (inset + v * (1 - 2 * inset)) * h;
    return Path()
      ..moveTo(x(.5), y(.03))
      ..cubicTo(x(.64), y(.11), x(.78), y(.13), x(.90), y(.14))
      ..lineTo(x(.90), y(.48))
      ..cubicTo(x(.90), y(.74), x(.72), y(.89), x(.5), y(.97))
      ..cubicTo(x(.28), y(.89), x(.10), y(.74), x(.10), y(.48))
      ..lineTo(x(.10), y(.14))
      ..cubicTo(x(.22), y(.13), x(.36), y(.11), x(.5), y(.03))
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final outer = _shield(size);
    final s = size.shortestSide;

    // Soft drop shadow, then the metal body: a 135° sweep with a bright
    // band (the "brushed metal" read).
    canvas.drawShadow(outer, DataColors.metalShadow, s * .04, false);
    canvas.drawPath(
      outer,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: metal.sweep,
          stops: const [0.0, 0.46, 0.60, 1.0],
        ).createShader(rect),
    );

    // Top sheen, clipped to the shield.
    canvas.save();
    canvas.clipPath(outer);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height * .5),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            DataColors.metalSheen,
            DataColors.metalSheen.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * .5)),
    );
    canvas.restore();

    // Edge + inner bevel ring.
    canvas.drawPath(
      outer,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * .035
        ..color = metal.sweep.last.withValues(alpha: .75),
    );
    canvas.drawPath(
      _shield(size, inset: .11),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * .028
        ..color = DataColors.metalBevel,
    );

    // Engraved emblem.
    final c = Offset(size.width * .5, size.height * .5);
    final ink = Paint()..color = metal.ink.withValues(alpha: .9);
    switch (metal.emblem) {
      case _Emblem.star:
        canvas.drawPath(_star(c, s * .19, s * .085), ink);
      case _Emblem.gem:
        _gem(canvas, c, s * .2, ink);
      case _Emblem.check:
        canvas.drawPath(
          Path()
            ..moveTo(c.dx - s * .14, c.dy + s * .005)
            ..lineTo(c.dx - s * .035, c.dy + s * .11)
            ..lineTo(c.dx + s * .155, c.dy - s * .1),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * .07
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..color = metal.ink.withValues(alpha: .9),
        );
    }
  }

  /// Five-point star centred on [c].
  static Path _star(Offset c, double r, double inner) {
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? r : inner;
      final a = -math.pi / 2 + i * math.pi / 5;
      final pt = Offset(c.dx + rad * math.cos(a), c.dy + rad * math.sin(a));
      if (i == 0) {
        p.moveTo(pt.dx, pt.dy);
      } else {
        p.lineTo(pt.dx, pt.dy);
      }
    }
    return p..close();
  }

  /// A brilliant-cut gem seen from the side: crown + pavilion with facets.
  static void _gem(Canvas canvas, Offset c, double r, Paint ink) {
    final top = c.dy - r * .55, girdle = c.dy - r * .12, tip = c.dy + r;
    final gem = Path()
      ..moveTo(c.dx - r * .55, top)
      ..lineTo(c.dx + r * .55, top)
      ..lineTo(c.dx + r, girdle)
      ..lineTo(c.dx, tip)
      ..lineTo(c.dx - r, girdle)
      ..close();
    canvas.drawPath(gem, ink);
    final facet = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * .09
      ..color = DataColors.metalBevel;
    canvas.drawLine(Offset(c.dx - r, girdle), Offset(c.dx + r, girdle), facet);
    canvas.drawLine(Offset(c.dx - r * .2, girdle), Offset(c.dx, tip), facet);
    canvas.drawLine(Offset(c.dx + r * .2, girdle), Offset(c.dx, tip), facet);
    canvas.drawLine(
      Offset(c.dx - r * .2, girdle),
      Offset(c.dx - r * .55, top),
      facet,
    );
    canvas.drawLine(
      Offset(c.dx + r * .2, girdle),
      Offset(c.dx + r * .55, top),
      facet,
    );
  }

  @override
  bool shouldRepaint(_ShieldPainter old) => !identical(old.metal, metal);
}
