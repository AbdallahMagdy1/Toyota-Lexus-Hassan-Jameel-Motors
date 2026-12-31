import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/settings/bloc/theme_cubit.dart';
import '../icons/hj_icons.dart';
import 'skeleton.dart' show BreathingSkeleton;

/// The active brand's bare EMBLEM — the Toyota ovals / Lexus "L", no
/// wordmark. The assets are solid silhouettes on transparency, so [color]
/// recolors the whole mark; leave it null to keep the brand's own colour.
/// Used where an icon slot should carry the brand instead of a Material
/// glyph (bottom nav, the onboarding swipe thumb) and, at a low [opacity],
/// as a card watermark.
final class BrandMark extends StatelessWidget {
  const BrandMark({
    super.key,
    required this.size,
    this.color,
    this.opacity = 1,
  });

  final double size;
  final Color? color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final asset = context.select((ThemeCubit c) => c.state.brand.mark);
    if (asset == null || asset.isEmpty) {
      // Never leave a hole in a nav bar if a custom dashboard brand has no
      // emblem bundled — fall back to a neutral glyph.
      return HjGlyphIcon(HjGlyph.store, size: size, color: color);
    }
    final image = Image.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      color: color,
      // Excluded from semantics: it is decoration next to a real label.
      excludeFromSemantics: true,
    );
    return opacity >= 1 ? image : Opacity(opacity: opacity, child: image);
  }
}

/// [BrandMark] as an icon: size and colour from the ambient [IconTheme],
/// like [Icon] — for «cars / models» slots in rows of line icons.
final class BrandMarkIcon extends StatelessWidget {
  const BrandMarkIcon({super.key, this.size, this.color});

  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    return BrandMark(
      size: size ?? theme.size ?? 24,
      color: color ?? theme.color,
    );
  }
}

/// The active brand's logo (Toyota / Lexus), correct variant per brightness.
final class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.height = 36, this.forceDark = false});

  final double height;

  /// Auth/onboarding render on a dark backdrop regardless of theme mode.
  final bool forceDark;

  @override
  Widget build(BuildContext context) {
    final brand = context.select((ThemeCubit c) => c.state.brand);
    final brightness =
        forceDark ? Brightness.dark : Theme.of(context).brightness;
    final asset = brand.logoFor(brightness);
    if (asset.isEmpty) return SizedBox(height: height);
    return Image.asset(asset, height: height, fit: BoxFit.contain);
  }
}

/// The shared branded loader: the brand mark, breathing (after 200 ms, so
/// a fast load never flashes it). Payment gateways and full-page waits use
/// it instead of a raw spinner or a blank white page.
final class BrandLoader extends StatelessWidget {
  const BrandLoader({super.key, this.size = 56, this.label});

  final double size;

  /// Announced to screen readers (e.g. «دفع آمن»).
  final String? label;

  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(
      label: label,
      child: BreathingSkeleton(child: BrandMark(size: size)),
    ),
  );
}
