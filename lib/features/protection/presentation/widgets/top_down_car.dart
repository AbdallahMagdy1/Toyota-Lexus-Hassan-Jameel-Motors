import '../../../../core/design/data_colors.dart';
import '../../../../core/theme/app_palette.dart';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../../core/utils/motion.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/protection_zones.dart';

/// Shape keys of the painted car. Covered zones map onto one or more of
/// these; the tint screen lights the window shapes directly.
abstract final class CarShape {
  static const bumper = 'bumper';
  static const hood = 'hood';
  static const wind = 'wind';
  static const wstrip = 'wstrip';
  static const roof = 'roof';
  static const rear = 'rear';
  static const trunk = 'trunk';
  static const swf = 'swf';
  static const swr = 'swr';
  static const sides = 'sides';
  static const mirrors = 'mirrors';
  static const wheels = 'wheels';
  static const handles = 'handles';
}

/// Shape keys lit by [zones].
Set<String> shapesForZones(Set<CarZone> zones) => {
  for (final z in zones)
    ...switch (z) {
      CarZone.bumper => [CarShape.bumper],
      CarZone.hood => [CarShape.hood],
      CarZone.mirrors => [CarShape.mirrors],
      CarZone.windshield => [CarShape.wind],
      CarZone.sideWindows => [CarShape.swf, CarShape.swr],
      CarZone.rearGlass => [CarShape.rear],
      CarZone.handles => [CarShape.handles],
      CarZone.sides => [CarShape.sides],
      CarZone.wheels => [CarShape.wheels],
      CarZone.roof => [CarShape.roof],
      CarZone.trunk => [CarShape.trunk],
    },
};

/// Localised zone name.
String zoneLabel(AppLocalizations t, CarZone z) => switch (z) {
  CarZone.bumper => t.protZoneBumper,
  CarZone.hood => t.protZoneHood,
  CarZone.mirrors => t.protZoneMirrors,
  CarZone.windshield => t.protZoneWindshield,
  CarZone.sideWindows => t.protZoneSideWindows,
  CarZone.rearGlass => t.protZoneRearGlass,
  CarZone.handles => t.protZoneHandles,
  CarZone.sides => t.protZoneSides,
  CarZone.wheels => t.protZoneWheels,
  CarZone.roof => t.protZoneRoof,
  CarZone.trunk => t.protZoneTrunk,
};

/// "الصدام، الكبوت، …" in enum order.
String zonesText(AppLocalizations t, Set<CarZone> zones) => [
  for (final z in CarZone.values)
    if (zones.contains(z)) zoneLabel(t, z),
].join(t.localeName == 'ar' ? '، ' : ', ');

/// Board hero copy: «الصدام والكبوت والمرايا وكل الزجاج، مع المقابض
/// والأكتاف والجنوط» — short names, all three glass zones as «كل الزجاج»,
/// the paint-finish extras after «مع». (The full list stays in semantics.)
String zonesSummary(AppLocalizations t, Set<CarZone> zones) {
  final ar = t.localeName == 'ar';
  String short(CarZone z) => switch (z) {
    CarZone.bumper => t.protZoneShortBumper,
    CarZone.hood => t.protZoneHood,
    CarZone.mirrors => t.protZoneMirrors,
    CarZone.handles => t.protZoneShortHandles,
    CarZone.sides => t.protZoneShortSides,
    CarZone.wheels => t.protZoneWheels,
    CarZone.roof => t.protZoneRoof,
    CarZone.trunk => t.protZoneTrunk,
    _ => zoneLabel(t, z),
  };
  const glass = [CarZone.windshield, CarZone.sideWindows, CarZone.rearGlass];
  final allGlass = glass.every(zones.contains);
  final first = <String>[
    for (final z in const [CarZone.bumper, CarZone.hood, CarZone.mirrors])
      if (zones.contains(z)) short(z),
    if (allGlass)
      t.protZoneAllGlass
    else
      for (final z in glass)
        if (zones.contains(z)) short(z),
  ];
  final second = <String>[
    for (final z in const [
      CarZone.handles,
      CarZone.sides,
      CarZone.wheels,
      CarZone.roof,
      CarZone.trunk,
    ])
      if (zones.contains(z)) short(z),
  ];
  String join(List<String> xs) {
    if (xs.isEmpty) return '';
    if (ar) return xs.join(' و');
    if (xs.length == 1) return xs.first;
    return '${xs.sublist(0, xs.length - 1).join(', ')} and ${xs.last}';
  }

  final a = join(first), b = join(second);
  if (a.isEmpty) return b;
  if (b.isEmpty) return a;
  return ar ? '$a، مع $b' : '$a, plus $b';
}

enum _Kind { body, glass, mirror, wheel, handle }

final class _Shape {
  const _Shape(this.key, this.kind, this.path);
  final String key;
  final _Kind kind;
  final Path path;
}

// ── Geometry: viewBox 160×340, front at the top (mockup s22_protect.py). ──

Path _p(List<Object> cmds) {
  // Tiny absolute-path builder: 'M', x, y, 'L', x, y, 'C', x1..y3, 'Z'.
  final path = Path();
  var i = 0;
  double n() => (cmds[i++] as num).toDouble();
  while (i < cmds.length) {
    final c = cmds[i++] as String;
    switch (c) {
      case 'M':
        path.moveTo(n(), n());
      case 'L':
        path.lineTo(n(), n());
      case 'C':
        path.cubicTo(n(), n(), n(), n(), n(), n());
      case 'Z':
        path.close();
    }
  }
  return path;
}

Path _rr(double x, double y, double w, double h, double r) =>
    Path()..addRRect(RRect.fromLTRBR(x, y, x + w, y + h, Radius.circular(r)));

final Path _bodyPath = _p([
  'M',
  80,
  6,
  'C',
  108,
  6,
  130,
  10,
  136,
  26,
  'C',
  141,
  40,
  143,
  60,
  143,
  84,
  'L',
  143,
  270,
  'C',
  143,
  300,
  140,
  318,
  130,
  326,
  'C',
  116,
  334,
  98,
  335,
  80,
  335,
  'C',
  62,
  335,
  44,
  334,
  30,
  326,
  'C',
  20,
  318,
  17,
  300,
  17,
  270,
  'L',
  17,
  84,
  'C',
  17,
  60,
  19,
  40,
  24,
  26,
  'C',
  30,
  10,
  52,
  6,
  80,
  6,
  'Z',
]);

final Path _tiresLeft = Path()
  ..addPath(_rr(12, 58, 8, 36, 4), Offset.zero)
  ..addPath(_rr(12, 238, 8, 36, 4), Offset.zero);

final Matrix4 _mirrorX = Matrix4.identity()
  ..translateByDouble(160, 0, 0, 1)
  ..scaleByDouble(-1, 1, 1, 1);

Path _both(Path left) => Path()
  ..addPath(left, Offset.zero)
  ..addPath(left.transform(_mirrorX.storage), Offset.zero);

final List<_Shape> _shapes = [
  _Shape(
    CarShape.bumper,
    _Kind.body,
    _p([
      'M',
      24,
      26,
      'C',
      30,
      10,
      52,
      6,
      80,
      6,
      'C',
      108,
      6,
      130,
      10,
      136,
      26,
      'C',
      118,
      20.5,
      42,
      20.5,
      24,
      26,
      'Z',
    ]),
  ),
  _Shape(
    CarShape.hood,
    _Kind.body,
    _p([
      'M',
      24,
      26,
      'C',
      42,
      20.5,
      118,
      20.5,
      136,
      26,
      'C',
      140,
      36,
      142,
      52,
      142.5,
      66,
      'L',
      142.5,
      100,
      'C',
      122,
      92,
      38,
      92,
      17.5,
      100,
      'L',
      17.5,
      66,
      'C',
      18,
      52,
      20,
      36,
      24,
      26,
      'Z',
    ]),
  ),
  _Shape(
    CarShape.wind,
    _Kind.glass,
    _p([
      'M',
      30,
      106,
      'C',
      50,
      98,
      110,
      98,
      130,
      106,
      'L',
      123,
      148,
      'C',
      102,
      143,
      58,
      143,
      37,
      148,
      'Z',
    ]),
  ),
  _Shape(
    CarShape.roof,
    _Kind.body,
    _p([
      'M',
      37,
      148,
      'C',
      58,
      143,
      102,
      143,
      123,
      148,
      'L',
      123,
      224,
      'C',
      102,
      228,
      58,
      228,
      37,
      224,
      'Z',
    ]),
  ),
  _Shape(
    CarShape.rear,
    _Kind.glass,
    _p([
      'M',
      37,
      224,
      'C',
      58,
      228,
      102,
      228,
      123,
      224,
      'L',
      129,
      256,
      'C',
      108,
      263,
      52,
      263,
      31,
      256,
      'Z',
    ]),
  ),
  _Shape(
    CarShape.trunk,
    _Kind.body,
    _p([
      'M',
      31,
      256,
      'C',
      52,
      263,
      108,
      263,
      129,
      256,
      'L',
      140,
      268,
      'C',
      142,
      276,
      142.5,
      284,
      142.5,
      290,
      'C',
      142,
      306,
      138,
      318,
      129,
      325,
      'C',
      115,
      333,
      98,
      334.5,
      80,
      334.5,
      'C',
      62,
      334.5,
      45,
      333,
      31,
      325,
      'C',
      22,
      318,
      18,
      306,
      17.5,
      290,
      'C',
      17.5,
      284,
      18,
      276,
      20,
      268,
      'Z',
    ]),
  ),
  _Shape(
    CarShape.swf,
    _Kind.glass,
    _both(
      _p([
        'M',
        28,
        112,
        'C',
        31,
        114,
        34,
        128,
        36,
        148,
        'L',
        36,
        184,
        'L',
        28,
        184,
        'Z',
      ]),
    ),
  ),
  _Shape(
    CarShape.swr,
    _Kind.glass,
    _both(
      _p([
        'M',
        28,
        188,
        'L',
        36,
        188,
        'L',
        36,
        224,
        'C',
        34,
        240,
        31,
        252,
        28,
        256,
        'Z',
      ]),
    ),
  ),
  _Shape(
    CarShape.sides,
    _Kind.body,
    _both(
      _p([
        'M',
        17.5,
        104,
        'C',
        21,
        102.5,
        24.5,
        104,
        26,
        108,
        'L',
        26,
        262,
        'C',
        24.5,
        267,
        21,
        269,
        17.5,
        269,
        'Z',
      ]),
    ),
  ),
  _Shape(
    CarShape.mirrors,
    _Kind.mirror,
    _both(
      _p([
        'M',
        18,
        111,
        'C',
        12,
        107.5,
        7,
        107,
        5,
        110,
        'C',
        3,
        114,
        4,
        120,
        7,
        122,
        'L',
        18,
        122,
        'Z',
      ]),
    ),
  ),
  _Shape(
    CarShape.wheels,
    _Kind.wheel,
    _both(
      Path()
        ..addPath(_rr(11, 57, 10, 38, 5), Offset.zero)
        ..addPath(_rr(11, 237, 10, 38, 5), Offset.zero),
    ),
  ),
  _Shape(
    CarShape.handles,
    _Kind.handle,
    _both(
      Path()
        ..addPath(_rr(19, 158, 4.5, 12, 2.25), Offset.zero)
        ..addPath(_rr(19, 208, 4.5, 12, 2.25), Offset.zero),
    ),
  ),
];

final Path _wstrip = _p([
  'M',
  30,
  106,
  'C',
  50,
  98,
  110,
  98,
  130,
  106,
  'L',
  128.6,
  114,
  'C',
  108,
  107,
  52,
  107,
  31.4,
  114,
  'Z',
]);

/// An original top-down sedan whose protected zones glow in the brand
/// colour. Uncovered body zones are drawn dashed so the state never rests
/// on colour alone. Zone changes cross-fade (instant under reduce motion).
/// Board `--brand-ink` for text links and the warranty line: Toyota
/// #C40818 light / #FF4D5E dark (≥4.5:1 on the dark surface), Lexus
/// #111212 light / #EDE8DE dark.
Color protBrandInk(BuildContext context) {
  return brandAccentInk(Theme.of(context).colorScheme);
}

/// Ink used on the (always light) car drawing and legend swatches.
const Color kCarInk = DataColors.carInk;

/// Brand tone on the light car: the theme primary, or ink when the primary
/// is near-black (Lexus) — never the dark-theme on-surface white.
Color carBrandColor(ColorScheme scheme) =>
    scheme.primary.computeLuminance() < 0.05 ? kCarInk : scheme.primary;

final class TopDownCar extends StatefulWidget {
  const TopDownCar({
    super.key,
    required this.lit,
    required this.height,
    required this.semanticLabel,
    this.tint = false,
    this.glassTint = false,
  });

  /// Tinted-glass look: lit glass is filled smoked dark (#1B1E23) instead
  /// of the brand tone (store «التظليل الحراري» thumbnail).
  final bool glassTint;

  /// Lit shape keys ([CarShape]).
  final Set<String> lit;
  final double height;
  final String semanticLabel;

  /// Tint mode draws the windshield strip shape.
  final bool tint;

  @override
  State<TopDownCar> createState() => _TopDownCarState();
}

final class _TopDownCarState extends State<TopDownCar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  Map<String, double> _from = {};
  Map<String, double> _to = {};

  Map<String, double> _targets(Set<String> lit) => {
    for (final s in [..._shapes.map((s) => s.key), CarShape.wstrip])
      s: lit.contains(s) ? 1.0 : 0.0,
  };

  Map<String, double> get _current => {
    for (final k in _to.keys)
      k: ui.lerpDouble(
        _from[k] ?? 0,
        _to[k] ?? 0,
        Curves.easeOutCubic.transform(_c.value),
      )!,
  };

  @override
  void initState() {
    super.initState();
    _to = _targets(widget.lit);
    _from = _to;
    _c.value = 1;
  }

  @override
  void didUpdateWidget(TopDownCar old) {
    super.didUpdateWidget(old);
    if (old.lit.length == widget.lit.length &&
        old.lit.containsAll(widget.lit)) {
      return;
    }
    _from = _current;
    _to = _targets(widget.lit);
    if (context.reduceMotion) {
      _c.value = 1;
    } else {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    return Semantics(
      image: true,
      label: widget.semanticLabel,
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: SizedBox(
            height: widget.height,
            width: widget.height * 160 / 340,
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) => CustomPaint(
                // Light: a white body, protected zones in the brand tone, the
                // rest neutral; uncovered zones stay dashed in both themes.
                // Dark theme (boards Dark_Protection / Dark_Store): the car
                // takes the theme's dark palette — body in the card surface,
                // lines and tyres in ink, zones in the brand tone.
                painter: _CarPainter(
                  values: _current,
                  brand: dark ? scheme.primary : carBrandColor(scheme),
                  ink: dark ? scheme.onSurface : kCarInk,
                  surface: dark ? scheme.surface : DataColors.carBody,
                  surface2: dark
                      ? scheme.surfaceContainerHigh
                      : DataColors.carBody2,
                  tint: widget.tint,
                  glassTint: widget.glassTint,
                  darkCard: Theme.of(context).brightness == Brightness.dark,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _CarPainter extends CustomPainter {
  _CarPainter({
    required this.values,
    required this.brand,
    required this.ink,
    required this.surface,
    required this.surface2,
    required this.tint,
    this.glassTint = false,
    this.darkCard = false,
  });

  /// The car sits on a dark card: near-black tyres would vanish, so they
  /// get a lighter fill and a soft light rim.
  final bool glassTint;
  final bool darkCard;

  final Map<String, double> values;
  final Color brand;
  final Color ink;
  final Color surface;
  final Color surface2;
  final bool tint;

  static Path dashed(Path src, double on, double off) {
    final out = Path();
    for (final m in src.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        out.addPath(m.extractPath(d, d + on), Offset.zero);
        d += on + off;
      }
    }
    return out;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.height / 340;
    canvas
      ..save()
      ..translate((size.width - 160 * s) / 2, 0)
      ..scale(s);

    // Board: no ground halo behind the car.
    final shapes = [
      ..._shapes,
      if (tint) _Shape(CarShape.wstrip, _Kind.glass, _wstrip),
    ];

    // Glow layer under the body: blurred brand fill of lit zones.
    for (final sh in shapes) {
      final v = values[sh.key] ?? 0;
      if (v <= 0) continue;
      canvas.drawPath(
        sh.path,
        Paint()
          ..color = brand.withValues(alpha: 0.30 * v)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }

    // Tires + body.
    final tires = _both(_tiresLeft);
    canvas.drawPath(
      tires,
      Paint()
        // Board: tyres in ink at 75% (light ink on the dark theme).
        ..color = darkCard
            ? ink.withValues(alpha: 0.75)
            : DataColors.carTyre,
    );
    canvas.drawPath(
      _bodyPath,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(17, 0),
          const Offset(143, 0),
          [surface2, surface, surface2],
          [0, 0.5, 1],
        ),
    );
    canvas.drawPath(
      _bodyPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = ink.withValues(alpha: 0.30),
    );

    // Decorative lights + crease lines.
    final deco = Paint()..color = ink.withValues(alpha: 0.10);
    for (final d in [
      _p([
        'M',
        27,
        23,
        'C',
        33,
        14,
        44,
        10.5,
        54,
        10,
        'L',
        53,
        15.5,
        'C',
        44,
        16.5,
        35,
        19.5,
        29.5,
        26,
        'Z',
      ]),
      _p([
        'M',
        133,
        23,
        'C',
        127,
        14,
        116,
        10.5,
        106,
        10,
        'L',
        107,
        15.5,
        'C',
        116,
        16.5,
        125,
        19.5,
        130.5,
        26,
        'Z',
      ]),
    ]) {
      canvas.drawPath(d, deco);
    }
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = ink.withValues(alpha: 0.12);
    canvas
      ..drawPath(_p(['M', 62, 34, 'C', 64, 56, 65, 76, 65, 92]), line)
      ..drawPath(_p(['M', 98, 34, 'C', 96, 56, 95, 76, 95, 92]), line);

    // Zones.
    for (final sh in shapes) {
      final v = values[sh.key] ?? 0;
      _zone(canvas, sh, v);
    }
    canvas.restore();
  }

  void _zone(Canvas canvas, _Shape sh, double v) {
    final fill = Paint();
    final stroke = Paint()..style = PaintingStyle.stroke;
    Color mix(Color off, Color on) => Color.lerp(off, on, v)!;

    switch (sh.kind) {
      case _Kind.body:
        fill.color = mix(
          surface.withValues(alpha: 0),
          brand.withValues(alpha: 0.12),
        );
      case _Kind.glass:
        final base = sh.key == CarShape.wstrip ? 0.0 : 0.24;
        fill.color = mix(
          ink.withValues(alpha: base),
          glassTint
              ? DataColors.carTintedGlass
              : brand.withValues(
                  alpha: sh.key == CarShape.wstrip ? 0.42 : 0.30),
        );
      case _Kind.mirror:
        fill.color = mix(surface, brand.withValues(alpha: 0.45));
      case _Kind.wheel:
        fill.color = brand.withValues(alpha: 0.22 * v);
      case _Kind.handle:
        fill.color = mix(ink.withValues(alpha: 0.26), brand);
    }
    canvas.drawPath(sh.path, fill);

    final offStroke = switch (sh.kind) {
      _Kind.body => ink.withValues(alpha: 0.24),
      _Kind.glass => ink.withValues(
        alpha: sh.key == CarShape.wstrip ? 0 : 0.18,
      ),
      _Kind.mirror => ink.withValues(alpha: 0.34),
      _ => ink.withValues(alpha: 0),
    };
    // Off state: dashed outline (never colour alone).
    if (v < 1 && offStroke.a > 0) {
      stroke
        ..strokeWidth = 0.9
        ..color = offStroke.withValues(alpha: offStroke.a * (1 - v));
      canvas.drawPath(
        sh.kind == _Kind.mirror ? sh.path : dashed(sh.path, 2.4, 2.4),
        stroke,
      );
    }
    // On state: solid brand outline (smoked glass keeps its own edge).
    if (v > 0 && sh.kind != _Kind.handle &&
        !(glassTint && sh.kind == _Kind.glass)) {
      stroke
        ..strokeWidth = sh.kind == _Kind.wheel ? 1.6 : 1.3
        ..color = brand.withValues(alpha: 0.95 * v);
      canvas.drawPath(sh.path, stroke);
    }
  }

  @override
  bool shouldRepaint(_CarPainter old) =>
      old.values != values ||
      old.brand != brand ||
      old.ink != ink ||
      old.surface != surface ||
      old.tint != tint ||
      old.glassTint != glassTint ||
      old.darkCard != darkCard;
}

/// "محمي ▢ / غير مشمول ┅" legend.
final class CarLegend extends StatelessWidget {
  const CarLegend({super.key, this.onLabel, this.offLabel});

  final String? onLabel;
  final String? offLabel;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final style = TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant);
    Widget item(bool on, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(
          size: const Size(14, 10),
          painter: _LegendSwatch(
            on: on,
            brand: carBrandColor(scheme),
            ink: kCarInk,
          ),
        ),
        const SizedBox(width: 6),
        // Flexible: at 200% text the label wraps instead of overflowing.
        Flexible(child: Text(label, style: style)),
      ],
    );
    return Wrap(
      spacing: 16,
      runSpacing: 6,
      children: [
        item(true, onLabel ?? t.protLegendOn),
        item(false, offLabel ?? t.protLegendOff),
      ],
    );
  }
}

final class _LegendSwatch extends CustomPainter {
  _LegendSwatch({required this.on, required this.brand, required this.ink});
  final bool on;
  final Color brand;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(3),
    );
    // Same light base as the car body, so the swatch reads like the car in
    // both themes.
    canvas.drawRRect(r, Paint()..color = DataColors.carBody);
    if (on) {
      // Board `.lg .on`: 22% brand fill, 1.3px brand rim, soft brand glow.
      canvas
        ..drawRRect(
          r,
          Paint()
            ..color = brand.withValues(alpha: 0.45)
            ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 3),
        )
        ..drawRRect(r, Paint()..color = brand.withValues(alpha: 0.22))
        ..drawRRect(
          r.deflate(0.65),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.3
            ..color = brand,
        );
    } else {
      // Board `.lg .off`: 1px line-strong rim over 2px-wide vertical
      // stripes (transparent / surface), not a dashed outline.
      canvas.save();
      canvas.clipRRect(r);
      final stripe = Paint()..color = ink.withValues(alpha: 0.10);
      for (var x = 0.0; x < size.width; x += 4) {
        canvas.drawRect(Rect.fromLTWH(x, 0, 2, size.height), stripe);
      }
      canvas.restore();
      canvas.drawRRect(
        r.deflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = ink.withValues(alpha: 0.55),
      );
    }
  }

  @override
  bool shouldRepaint(_LegendSwatch old) =>
      old.on != on || old.brand != brand || old.ink != ink;
}
