import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart' show MediaInk;
import '../../../home/domain/home_models.dart';
import '../../../../core/utils/media_url.dart';
import '../../domain/online_specs.dart';
import '../../../../shared/widgets/app_media.dart';

/// A paint colour as a lacquered disc (OnlineCar / StoreOnline boards).
/// The server sends the real paint chip — `colors[].image`, a 42×42 swatch
/// (siteOutColorImage) — and that is what shows, clipped round; the fill
/// from the colour's name (and a two-tone roof band) is only the
/// placeholder while it loads or when there is none. Over both: a soft light sheen (stronger for
/// metallic / pearl / mica paints, so they read as paint, not a flat dot)
/// and a hairline inner edge that keeps white and black visible on light
/// and dark surfaces. A two-tone paint («… with black roof») shows its roof
/// colour as the top band. A missing or failed image still reads as the
/// colour — never a car glyph or an empty dotted ring.
final class PaintSwatch extends StatelessWidget {
  const PaintSwatch({super.key, required this.color, required this.size});

  final CarColor color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final two = paintTwoTone(color.nameEn);
    final argb = two?.body ?? exteriorSwatchArgb(color.nameEn);
    final fill = argb == null ? scheme.surfaceContainerHighest : Color(argb);
    final roof = two?.roof;
    final url = optimizedImageUrl(
      color.image,
      width: (size * MediaQuery.devicePixelRatioOf(context)).round(),
    );
    final shiny = isMetallicPaint(color.nameEn);
    final tiny = size <= 20;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: fill,
          // Two-tone: the roof colour as a hard top band over the body.
          gradient: roof == null
              ? null
              : LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(roof), Color(roof), fill, fill],
                  stops: const [0, 0.42, 0.42, 1],
                ),
        ),
        // The sheen and the hairline sit over the fill AND the image.
        foregroundDecoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: scheme.onSurface.withValues(alpha: 0.22),
            width: tiny ? 0.5 : 1,
          ),
          gradient: RadialGradient(
            center: const Alignment(-0.4, -0.5),
            radius: 1.05,
            colors: [
              MediaInk.onMedia.withValues(alpha: shiny ? 0.55 : 0.32),
              MediaInk.onMedia.withValues(alpha: shiny ? 0.12 : 0.06),
              MediaInk.scrim.withValues(alpha: 0),
              MediaInk.scrim.withValues(alpha: shiny ? 0.30 : 0.18),
            ],
            stops: const [0, 0.32, 0.62, 1],
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: url == null
            ? null
            : AppMedia(
                kind: MediaKind.swatch,
                url: color.image,
                decodeWidth: size,
              ),
      ),
    );
  }
}

/// Metallic, pearl and mica paints (ERP suffixes «ME.», «MC.», «PEARL»…):
/// they get the stronger sheen.
bool isMetallicPaint(String? nameEn) {
  final ext = splitColorName(nameEn ?? '').$1 ?? '';
  return RegExp(
    r'metal|pearl|mica|\bme\b|\bmc\b|\bme\.|\bmc\.|platinum|silver|quartz',
    caseSensitive: false,
  ).hasMatch(ext);
}

/// A two-tone paint («WHITE PEARL WITH BLACK ROOF», «RED + BLACK ROOF»):
/// its body and roof fills, else null.
({int? body, int roof})? paintTwoTone(String? nameEn) {
  final ext = splitColorName(nameEn ?? '').$1 ?? '';
  final m = RegExp(
    r'^(.*?)\s*(?:\bwith\b|&|\+|-)\s*([a-z ]+?)\s+roof\b',
    caseSensitive: false,
  ).firstMatch(ext);
  if (m == null) return null;
  final roof = exteriorSwatchArgb(m.group(2));
  if (roof == null) return null;
  return (body: exteriorSwatchArgb(m.group(1)), roof: roof);
}
