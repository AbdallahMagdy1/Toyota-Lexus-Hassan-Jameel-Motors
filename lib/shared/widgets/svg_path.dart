import 'dart:ui';

/// A minimal SVG path-data reader (M L H V C S A Z, absolute and
/// relative) — enough for the board's line icons and brand glyphs.
/// Arc flags must be separate numbers (`0 0 1`, not the compact `01`).
Path svgPath(String d) {
  final path = Path();
  final tokens = RegExp(
    r'[MmLlHhVvCcSsAaZz]|-?(?:\d*\.\d+|\d+\.?)(?:[eE][-+]?\d+)?',
  ).allMatches(d).map((m) => m.group(0)!).toList();
  var i = 0;
  var cmd = '';
  var x = 0.0, y = 0.0, sx = 0.0, sy = 0.0;
  double? lastC2x, lastC2y;
  bool isCmd(String t) => RegExp(r'^[A-Za-z]$').hasMatch(t);
  double n() => double.parse(tokens[i++]);
  while (i < tokens.length) {
    if (isCmd(tokens[i])) cmd = tokens[i++];
    final rel = cmd == cmd.toLowerCase();
    final ox = rel ? x : 0.0, oy = rel ? y : 0.0;
    var curve = false;
    switch (cmd.toLowerCase()) {
      case 'm':
        x = ox + n();
        y = oy + n();
        path.moveTo(x, y);
        sx = x;
        sy = y;
        // Further pairs after a moveto are linetos.
        cmd = rel ? 'l' : 'L';
      case 'l':
        x = ox + n();
        y = oy + n();
        path.lineTo(x, y);
      case 'h':
        x = ox + n();
        path.lineTo(x, y);
      case 'v':
        y = oy + n();
        path.lineTo(x, y);
      case 'c':
        final x1 = ox + n(), y1 = oy + n();
        final x2 = ox + n(), y2 = oy + n();
        x = ox + n();
        y = oy + n();
        path.cubicTo(x1, y1, x2, y2, x, y);
        lastC2x = x2;
        lastC2y = y2;
        curve = true;
      case 's':
        final x1 = lastC2x == null ? x : 2 * x - lastC2x;
        final y1 = lastC2y == null ? y : 2 * y - lastC2y;
        final x2 = ox + n(), y2 = oy + n();
        x = ox + n();
        y = oy + n();
        path.cubicTo(x1, y1, x2, y2, x, y);
        lastC2x = x2;
        lastC2y = y2;
        curve = true;
      case 'a':
        final rx = n(), ry = n(), rot = n();
        final large = n() != 0, sweep = n() != 0;
        x = ox + n();
        y = oy + n();
        path.arcToPoint(
          Offset(x, y),
          radius: Radius.elliptical(rx, ry),
          rotation: rot,
          largeArc: large,
          clockwise: sweep,
        );
      case 'z':
        path.close();
        x = sx;
        y = sy;
      default:
        i++; // unknown token: skip
    }
    if (!curve) {
      lastC2x = null;
      lastC2y = null;
    }
  }
  return path;
}
