import '../../../../core/theme/app_palette.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';


import '../../../../core/utils/responsive.dart';
import '../../../../shared/widgets/pressable.dart';
import '../../../../shared/motion/stagger_in.dart';
import '../../../../shared/widgets/segment_style.dart';
import '../../../../core/design/tokens.dart';
import '../../../../shared/remote/pack_decor.dart';
import '../../../../shared/layout/text_lines.dart' show TextLines;

// The media engine, stage colours and the price formatter moved to their
// single sources of truth; re-exported so existing imports keep working.
export '../../../../shared/widgets/app_media.dart'
    show HomeImage, pageStageColors, photoStageGradient, stageColors;
export '../../../../shared/widgets/price_text.dart';

/// Shared building blocks for the home sections.

/// "Section title + subtitle + View all" row, like the website headers.
final class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final titleBlock = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  container: true,
                  header: true,
                  child: PackOrnamented(
                    child: Text(
                    title,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.title),
                      height: 1.45,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.small),
                      height: 1.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            );
    final action = actionLabel == null ? null : Semantics(
              container: true,
              button: true,
              child: InkWell(
                onTap: onAction,
                borderRadius: Corners.thumb,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  child: Align(
                    widthFactor: 1,
                    heightFactor: 1,
                    alignment: AlignmentDirectional.bottomEnd,
                    child: Padding(
                      padding: EdgeInsets.only(bottom: context.rs(2)),
                      child: Text(
                        actionLabel!,
                        style: TextStyle(
                          // The body role (15): one size fewer per screen.
                          fontSize: context.rf(TypeScale.bodyLarge),
                          fontWeight: FontWeight.w700,
                          // Links are ink (owner rule), never brand red.
                          color: AppPalette.of(context).link,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
    return Padding(
      // Board system: 16 pt page gutter, 22 pt between sections, 12 pt
      // between the header and its content.
      // Title-only headers centre the title on the 44 pt link row and trim
      // the padding so the title lands where the board puts it.
      padding: EdgeInsets.fromLTRB(
        context.rs(16),
        context.rs(subtitle == null ? 13 : 22),
        context.rs(16),
        context.rs(subtitle == null ? 3 : 12),
      ),
      // Large text: the link runs beside the title while both fit, else
      // under it (beside a long title «عروض لسيارتك» broke at 2×).
      child: context.largeText
          ? Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: context.rs(12),
              children: [
                titleBlock,
                ?action,
              ],
            )
          : Row(
        crossAxisAlignment: subtitle == null
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.end,
        children: [
          Expanded(child: titleBlock),
          // A gap so the link never touches a long subtitle.
          if (action != null) SizedBox(width: context.rs(Space.m)),
          ?action,
        ],
      ),
    );
  }
}

/// Horizontal filter chips (vehicle categories, parts categories).
final class FilterChipsRow extends StatelessWidget {
  const FilterChipsRow({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  /// Index 0 is the "All" chip.
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      // 44pt floor, and the row grows with the text size so large text
      // never clips inside the pills.
      height: math.max(
        TapTarget.min,
        MediaQuery.textScalerOf(context).scale(context.rs(TapTarget.min)),
      ),
      child: ListView.separated(
        // The page gutter on both ends: the row starts exactly at the
        // reading-start edge (right in Arabic) and ends at the gutter.
        padding: EdgeInsetsDirectional.symmetric(horizontal: context.rs(16)),
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: labels.length,
        separatorBuilder: (_, _) => SizedBox(width: context.rs(8)),
        // The shared choice chip (raised pill + check + bold when picked,
        // `selected` semantics). Tabs never wrap («التعليق و / التوجيه»):
        // one line, the row scrolls sideways.
        itemBuilder: (context, i) => SegmentOption(
          label: labels[i],
          selected: i == selectedIndex,
          onTrack: false,
          radius: Corners.pill,
          hPadding: context.rs(14),
          onTap: () => onSelected(i),
        ),
      ),
    );
  }
}

/// Horizontal card rail — fixed-extent, lazily built, cheap to scroll.
final class CardRail extends StatelessWidget {
  const CardRail({
    super.key,
    required this.height,
    required this.itemCount,
    required this.itemBuilder,
    this.itemWidth,
  });

  final double height;
  final int itemCount;
  final double? itemWidth;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: ListView.separated(
        padding: EdgeInsets.symmetric(horizontal: context.rs(20)),
        scrollDirection: Axis.horizontal,
        itemCount: itemCount,
        cacheExtent: 600,
        separatorBuilder: (_, _) => SizedBox(width: context.rs(12)),
        // The house entrance (StaggerIn, flutter_animate): each card fades
        // in and rises (slideY .2), 80 ms after the previous one; once per
        // card — scrolling back never replays it; Reduce Motion skips it.
        itemBuilder: (context, i) => RepaintBoundary(
          child: StaggerIn(
            index: i,
            child: itemWidth == null
                ? itemBuilder(context, i)
                : SizedBox(width: itemWidth, child: itemBuilder(context, i)),
          ),
        ),
      ),
    );
  }
}

/// The single elevation switch — every card updates together. The app is
/// fully FLAT: no shadows anywhere; hairline borders and tone separate
/// surfaces instead (and skipping shadow layers is cheaper to paint).
List<BoxShadow> kSoftShadows(BuildContext context, {double opacity = 1}) =>
    const [];

/// The reference kit's soft surface decoration: white floating card in
/// light mode (no border), elevated bordered surface in dark. Optional
/// [tint] lays a subtle brand gradient wash over the surface.
BoxDecoration softCardDecoration(
  BuildContext context, {
  double radius = 20,
  Color? tint,
}) {
  final scheme = Theme.of(context).colorScheme;
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return BoxDecoration(
    color: scheme.surface,
    // Mockup: no tinted washes — [tint] is accepted for old call sites.
    borderRadius: BorderRadius.circular(radius),
    // Hairline border for structure + the soft ambient shadow for depth
    // (light mode only — see kSoftShadows).
    // Mockup: white cards sit on the grey page with no border in light
    // mode; a hairline keeps them apart in dark.
    border: isDark
        ? Border.all(color: scheme.outline.withValues(alpha: 0.5))
        : null,
    boxShadow: kSoftShadows(context),
  );
}

/// The shared card chrome: surface + hairline border, soft ambient shadow in
/// light mode, and press-scale feedback on tappable cards.
final class HomeCard extends StatelessWidget {
  const HomeCard({super.key, required this.child, this.onTap, this.padding});

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // Flat card — hairline border only, NO drop shadow: reads as a card on
    // any background and paints in a single cheap layer.
    final card = Material(
      color: scheme.surface,
      borderRadius: Corners.card,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: Corners.card,
            border: Border.all(
              color: scheme.outline.withValues(alpha: isDark ? 0.5 : 0.35),
            ),
          ),
          child: child,
        ),
      ),
    );
    return onTap == null ? card : Pressable(child: card);
  }
}

/// The Services-mock bottom fade: a lightweight gradient band that melts
/// the image bottom into the page background — pure gradient paint, no
/// BackdropFilter, so it costs nothing while rails scroll. Place as the
/// LAST child of the image's Stack, inside its ClipRRect so it takes the
/// same rounded corners.
final class GlassBottomFade extends StatelessWidget {
  const GlassBottomFade({super.key, this.height = 56});

  final double height;

  @override
  Widget build(BuildContext context) {
    final bg = Theme.of(context).scaffoldBackgroundColor;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              bg.withValues(alpha: 0),
              bg.withValues(alpha: 0.55),
              bg.withValues(alpha: 0.94),
            ],
            stops: const [0, 0.55, 1],
          ),
        ),
      ),
    );
  }
}

/// Protection-package tier palette resolved from the package NAME —
/// gold ذهبية / silver فضية / bronze برونزية / diamond ماسية (falls back to
/// the brand color for unknown tiers). `color` drives CTAs + overlay
/// washes, `deep` icons/text on tinted surfaces.
({Color color, Color deep}) packageTierColors(String name, ColorScheme scheme) {
  // Mockup: packages are plain white cards with ink accents — no metal
  // tints. Kept as a function so every card follows one rule.
  return (color: scheme.onSurface, deep: scheme.onSurface);
}
