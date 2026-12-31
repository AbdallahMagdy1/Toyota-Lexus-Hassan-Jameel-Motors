import 'package:flutter/material.dart';

import '../../../core/di/injector.dart' show appBrand;
import '../../../l10n/app_localizations.dart';
import '../../../shared/icons/hj_icons.dart';
import '../domain/usage_models.dart';

/// The profile's Tabler glyph (USAGE_SPEC §1).
HjGlyph usageGlyph(UsageProfileKey k) => switch (k) {
  UsageProfileKey.heat => HjGlyph.tempSun,
  UsageProfileKey.coast => HjGlyph.droplet,
  UsageProfileKey.hybrid => HjGlyph.leaf,
  UsageProfileKey.low => HjGlyph.parkingCircle,
  UsageProfileKey.offroad => HjGlyph.tent,
  UsageProfileKey.sport => HjGlyph.helmet,
  UsageProfileKey.tow => HjGlyph.weight,
  UsageProfileKey.fleet => HjGlyph.route,
};

String usageName(AppLocalizations t, UsageProfileKey k) => switch (k) {
  UsageProfileKey.heat => t.usProfileHeat,
  UsageProfileKey.coast => t.usProfileCoast,
  UsageProfileKey.hybrid => t.usProfileHybrid,
  UsageProfileKey.low => t.usProfileLow,
  UsageProfileKey.offroad => t.usProfileOffroad,
  UsageProfileKey.sport => t.usProfileSport,
  UsageProfileKey.tow => t.usProfileTow,
  UsageProfileKey.fleet => t.usProfileFleet,
};

/// The care programme a profile turns on («فعّل عناية الطرق البرية»).
String usageCare(AppLocalizations t, UsageProfileKey k) => switch (k) {
  UsageProfileKey.offroad => t.usCareOffroad,
  UsageProfileKey.sport => t.usCareSport,
  UsageProfileKey.coast => t.usCareCoast,
  _ => usageName(t, k),
};

String usageSeal(AppLocalizations t, UsageProfileKey k) => switch (k) {
  UsageProfileKey.offroad => t.usSealOffroad,
  UsageProfileKey.sport => t.usSealSport,
  UsageProfileKey.heat => t.usSealHeat,
  _ => t.usSealSeason,
};

String usageSeason(AppLocalizations t, UsageProfileKey k) =>
    k == UsageProfileKey.sport ? t.usSeasonSport : t.usSeasonOffroad;

String brandName(String lang) => appBrand == 'lexus'
    ? (lang == 'ar' ? 'لكزس' : 'Lexus')
    : (lang == 'ar' ? 'تويوتا' : 'Toyota');

enum EmblemState { off, suggested, on }

/// UsageEmblem (USAGE_SPEC §4): a squircle plate, a faint terrain band and
/// the Tabler glyph (46 % of the plate). Monochrome in both brands, never on
/// a car photo, its name always in text beside it. Sizes per context: 20
/// inline, 40 list row, 48 card, 72 page header.
final class UsageEmblem extends StatelessWidget {
  const UsageEmblem({
    super.key,
    required this.profile,
    this.size = 40,
    this.state = EmblemState.on,
  });

  final UsageProfileKey profile;
  final double size;
  final EmblemState state;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final on = state == EmblemState.on;
    final ink = on ? scheme.surface : scheme.onSurface;
    final plate = on ? scheme.onSurface : scheme.surface;
    return ExcludeSemantics(
      child: SizedBox.square(
        key: ValueKey('usage-emblem-${profile.name}'),
        dimension: size,
        child: CustomPaint(
          painter: _PlatePainter(
            fill: plate,
            border: state == EmblemState.on
                ? null
                : scheme.onSurface.withValues(
                    alpha: state == EmblemState.suggested ? 0.6 : 0.18,
                  ),
            dashed: state == EmblemState.suggested,
            terrain: size >= 40 ? profile : null,
            terrainInk: ink.withValues(alpha: 0.42),
          ),
          child: Center(
            child: HjGlyphIcon(
              usageGlyph(profile),
              size: size * (size <= 24 ? 0.6 : 0.46),
              color: ink,
            ),
          ),
        ),
      ),
    );
  }
}

final class _PlatePainter extends CustomPainter {
  _PlatePainter({
    required this.fill,
    required this.border,
    required this.dashed,
    required this.terrain,
    required this.terrainInk,
  });

  final Color fill;
  final Color? border;
  final bool dashed;
  final UsageProfileKey? terrain;
  final Color terrainInk;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.width * 0.3),
    );
    canvas.drawRRect(r, Paint()..color = fill);
    if (border != null) {
      final p = Paint()
        ..color = border!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      if (!dashed) {
        canvas.drawRRect(r.deflate(0.75), p);
      } else {
        final path = Path()..addRRect(r.deflate(0.75));
        for (final m in path.computeMetrics()) {
          for (var d = 0.0; d < m.length; d += 7) {
            canvas.drawPath(m.extractPath(d, d + 4), p);
          }
        }
      }
    }
    final k = terrain;
    if (k == null) return;
    // The terrain band along the plate's foot (a hint, 42 % ink).
    canvas.save();
    canvas.clipRRect(r);
    final w = size.width, h = size.height;
    final p = Paint()
      ..color = terrainInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    final y = h * 0.86;
    final path = Path();
    switch (k) {
      case UsageProfileKey.offroad:
        path
          ..moveTo(0, y)
          ..quadraticBezierTo(w * 0.25, y - h * 0.1, w * 0.5, y)
          ..quadraticBezierTo(w * 0.75, y + h * 0.08, w, y - h * 0.04);
      case UsageProfileKey.coast:
        for (var x = 0.0; x < w; x += w / 4) {
          path
            ..moveTo(x, y)
            ..quadraticBezierTo(x + w / 8, y - h * 0.06, x + w / 4, y);
        }
      case UsageProfileKey.sport || UsageProfileKey.fleet:
        path
          ..moveTo(0, y)
          ..lineTo(w, y)
          ..moveTo(w * 0.15, y + h * 0.07)
          ..lineTo(w * 0.35, y + h * 0.07)
          ..moveTo(w * 0.6, y + h * 0.07)
          ..lineTo(w * 0.8, y + h * 0.07);
      case UsageProfileKey.heat:
        path.addArc(
          Rect.fromCircle(center: Offset(w / 2, h * 1.02), radius: w * 0.3),
          3.4,
          2.6,
        );
      case UsageProfileKey.low:
        for (var x = w * 0.12; x < w; x += w * 0.2) {
          path
            ..moveTo(x, y)
            ..lineTo(x + w * 0.08, y);
        }
      case UsageProfileKey.hybrid:
        path
          ..moveTo(0, y)
          ..lineTo(w * 0.3, y)
          ..lineTo(w * 0.4, y - h * 0.06)
          ..lineTo(w * 0.6, y - h * 0.06)
          ..lineTo(w * 0.7, y)
          ..lineTo(w, y);
      case UsageProfileKey.tow:
        path
          ..moveTo(w * 0.1, y)
          ..lineTo(w * 0.9, y)
          ..moveTo(w * 0.25, y - h * 0.06)
          ..lineTo(w * 0.75, y - h * 0.06);
    }
    canvas.drawPath(path, p);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PlatePainter old) =>
      old.fill != fill || old.border != border || old.terrain != terrain;
}

/// «جاهزة للموسم» seal (USAGE_SPEC §4): Tabler rosette-check with the
/// profile emblem docked at the bottom-start corner.
final class SeasonSeal extends StatelessWidget {
  const SeasonSeal({super.key, required this.profile, this.size = 72});

  final UsageProfileKey profile;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: SizedBox.square(
        key: const ValueKey('season-seal'),
        dimension: size,
        child: Stack(
          children: [
            Positioned.fill(
              child: HjGlyphIcon(
                HjGlyph.rosetteCheck,
                size: size,
                color: scheme.onSurface,
              ),
            ),
            PositionedDirectional(
              start: 0,
              bottom: 0,
              child: UsageEmblem(profile: profile, size: size * 0.34),
            ),
          ],
        ),
      ),
    );
  }
}
