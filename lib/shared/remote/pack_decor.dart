import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import '../../core/theme/theme_pack.dart';
import '../../core/utils/responsive.dart';
import '../widgets/app_media.dart';
import '../widgets/hj_car_icon.dart';

/// The decor slots of an occasion theme pack (REMOTE_CONFIG_SPEC §3.7).
/// Every widget here returns EXACTLY its child (or a zero-size box) when no
/// pack is active, so the app is pixel-identical without one; with a pack
/// the slot image is decoration only (excluded from semantics, never
/// hit-tested) and a broken URL simply shows today's look underneath.

String? packSlot(BuildContext context, String slot) =>
    ThemePackDecor.of(context)?.slots[slot];

/// A slot image filling its Stack (put it first, under the content). A
/// zero-size box without the slot.
final class PackSlotFill extends StatelessWidget {
  const PackSlotFill({
    super.key,
    required this.slot,
    this.radius,
    this.opacity = 1,
    this.fadeDown = false,
  });

  final String slot;
  final BorderRadius? radius;
  final double opacity;

  /// Fade the image out towards the bottom (hero frames: the car and the
  /// title stay on the clean stage).
  final bool fadeDown;

  @override
  Widget build(BuildContext context) {
    final url = packSlot(context, slot);
    if (url == null) return const SizedBox.shrink();
    Widget img = LayoutBuilder(
      builder: (context, box) => AppMedia(
        kind: MediaKind.backdrop,
        url: url,
        decodeWidth: box.maxWidth.isFinite ? box.maxWidth : null,
      ),
    );
    if (fadeDown) {
      // Any opaque colour works as the alpha mask.
      final ink = Theme.of(context).colorScheme.onSurface;
      img = ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (r) => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [ink, ink.withValues(alpha: 0)],
          stops: const [0.3, 0.75],
        ).createShader(r),
        child: img,
      );
    }
    if (opacity < 1) img = Opacity(opacity: opacity, child: img);
    if (radius != null) img = ClipRRect(borderRadius: radius!, child: img);
    return Positioned.fill(
      key: ValueKey('pack-slot-$slot'),
      child: IgnorePointer(child: ExcludeSemantics(child: img)),
    );
  }
}

/// [child] over the slot image; [child] itself without the slot.
final class PackBackdrop extends StatelessWidget {
  const PackBackdrop({
    super.key,
    required this.slot,
    required this.child,
    this.radius,
    this.fadeDown = false,
  });

  final String slot;
  final Widget child;
  final BorderRadius? radius;
  final bool fadeDown;

  @override
  Widget build(BuildContext context) {
    if (packSlot(context, slot) == null) return child;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        PackSlotFill(slot: slot, radius: radius, fadeDown: fadeDown),
        child,
      ],
    );
  }
}

/// The section-header ornament before a section title.
final class PackOrnamented extends StatelessWidget {
  const PackOrnamented({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final url = packSlot(context, 'sectionOrnament');
    if (url == null) return child;
    final s = context.rs(IconSizes.s);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: SizedBox(
            key: const ValueKey('pack-ornament'),
            width: s,
            height: s,
            child: AppMedia(
              kind: MediaKind.payLogo,
              url: url,
              aspectRatio: 1,
              decodeWidth: s,
            ),
          ),
        ),
        SizedBox(width: context.rs(Space.s)),
        Flexible(child: child),
      ],
    );
  }
}

/// The card corner accent over [child] (top-end corner).
final class PackCardCorner extends StatelessWidget {
  const PackCardCorner({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final url = packSlot(context, 'cardCorner');
    if (url == null) return child;
    final s = context.rs(28);
    return Stack(
      fit: StackFit.passthrough,
      children: [
        child,
        PositionedDirectional(
          key: const ValueKey('pack-card-corner'),
          top: context.rs(Space.s),
          end: context.rs(Space.s),
          width: s,
          height: s,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: AppMedia(
                kind: MediaKind.payLogo,
                url: url,
                aspectRatio: 1,
                decodeWidth: s,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The empty-state illustration in place of the glyph circle.
final class PackEmptyIllustration extends StatelessWidget {
  const PackEmptyIllustration({
    super.key,
    required this.size,
    required this.fallback,
  });

  final double size;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    final url = packSlot(context, 'emptyState');
    if (url == null) return fallback;
    final s = size * 1.6;
    return ExcludeSemantics(
      child: SizedBox(
        key: const ValueKey('pack-empty-illustration'),
        width: s,
        height: s,
        // A broken image shows the regular glyph circle.
        child: AppMedia(
          kind: MediaKind.payLogo,
          url: url,
          aspectRatio: 1,
          decodeWidth: s,
          fallback: fallback,
        ),
      ),
    );
  }
}

/// The tab bar tint: the pack's validated `tabBar` colour, else [base].
Color packTabBarTint(BuildContext context, Color base) =>
    ThemePackDecor.of(context)?.tabBar ?? base;

/// The app bar tint: the pack's validated `appBar` colour, else [base].
Color packAppBarTint(BuildContext context, Color base) =>
    ThemePackDecor.of(context)?.appBar ?? base;

/// A tab's icon: the pack's image for [key] (home | store | cart | orders
/// | account), the existing glyph [icon] as its fallback; [icon] itself
/// without a pack image.
Object? packTabIcon(BuildContext context, String key, Object? icon) {
  final url = ThemePackDecor.of(context)?.tabIcons[key];
  if (url == null) return icon;
  return _PackTabIcon(url: url, fallback: icon);
}

final class _PackTabIcon extends StatelessWidget {
  const _PackTabIcon({required this.url, required this.fallback});

  final String url;
  final Object? fallback;

  @override
  Widget build(BuildContext context) {
    final size = IconTheme.of(context).size ?? IconSizes.l;
    final color = IconTheme.of(context).color;
    return SizedBox(
      key: const ValueKey('pack-tab-icon'),
      width: size,
      height: size,
      child: AppMedia(
        kind: MediaKind.payLogo,
        url: url,
        aspectRatio: 1,
        decodeWidth: size,
        fallback: fallback == null
            ? null
            : iconGlyph(fallback!, size: size, color: color),
      ),
    );
  }
}
