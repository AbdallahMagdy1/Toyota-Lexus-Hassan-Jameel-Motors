import '../layout/text_lines.dart';
import '../../core/theme/app_palette.dart';
import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/app_localizations_ar.dart';
import '../icons/hj_icons.dart';
import 'app_media.dart' show photoStageGradient;
import 'skeleton.dart';

/// The ONE stand-in for a car photo that is missing, failed or still
/// loading (store rails, online store, models, used cars, cart, car sheet,
/// offers — everything that renders a car through HomeImage).
///
/// Shows the boards' neutral «صورة الموديل غير متوفرة» placeholder
/// ([ModelPhotoPlaceholder]: camera glyph + caption) — never a drawn or
/// toy car standing in for a real photo. With [stage] it also draws
/// the board image stage (stageColors) — for callers that have none; car
/// tiles already sit on a stage, so HomeImage uses it stage-less. While
/// [loading], the area breathes softly (BreathingSkeleton, honours reduced
/// motion) and shows no car.
final class CarImageFallback extends StatelessWidget {
  const CarImageFallback({super.key, this.loading = false, this.stage = true});

  /// Image still on its way: a soft shimmer, no car.
  final bool loading;

  /// Draw the board stage behind the car (off when the tile has one).
  final bool stage;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final Widget back = stage
        ? DecoratedBox(
            decoration: BoxDecoration(
              gradient: photoStageGradient(context),
            ),
            child: const SizedBox.expand(),
          )
        : const SizedBox.expand();
    if (loading) {
      return ExcludeSemantics(
        child: BreathingSkeleton(
          child: stage
              ? back
              : ColoredBox(
                  color: scheme.onSurface.withValues(alpha: 0.05),
                  child: const SizedBox.expand(),
                ),
        ),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [back, const ModelPhotoPlaceholder()],
    );
  }
}

/// The boards' missing-photo stand-in (`.ph-car`, Store / OnlineCar):
/// a Tabler camera over «صورة الموديل غير متوفرة» in the muted ink,
/// centred in the photo's frame. The caption hides in a narrow frame
/// (≤ 150 pt, the boards' container rule) and the camera stays. Announced
/// once as an image with the caption as its label.
final class ModelPhotoPlaceholder extends StatelessWidget {
  const ModelPhotoPlaceholder({
    super.key,
    this.onDark = false,
    this.caption = false,
  });

  /// On a dark stage (heroes, offer / news covers): a faint white ink.
  final bool onDark;

  /// Off (the default, owner build 35): the neutral camera glyph only —
  /// the caption «صورة الموديل غير متوفرة» is no longer drawn; screen
  /// readers still hear it as the image label.
  final bool caption;

  /// Frames at most this wide show the camera only.
  static const double captionMinWidth = 150;

  /// Frames shorter than this show the camera only.
  static const double captionMinHeight = 72;

  @override
  Widget build(BuildContext context) {
    // Arabic (the app default) when a bare host has no localizations.
    final label =
        (Localizations.of<AppLocalizations>(context, AppLocalizations) ??
                AppLocalizationsAr())
            .mediaModelPhotoMissing;
    final ink = onDark
        ? MediaInk.onMedia.withValues(alpha: 0.55)
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return Semantics(
      image: true,
      label: label,
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth.isFinite ? box.maxWidth : double.infinity;
            final h = box.maxHeight.isFinite ? box.maxHeight : double.infinity;
            final caption =
                this.caption && w > captionMinWidth && h >= captionMinHeight;
            // Tiny thumbnails: the camera shrinks to half the frame.
            final glyph = [
              IconSizes.l,
              w / 2,
              h / 2,
            ].reduce((a, b) => a < b ? a : b);
            // Never overflows a short frame or a large text scale: the
            // stack scales down as one piece.
            return Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: EdgeInsets.all(caption ? Space.s : 0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      HjGlyphIcon(HjGlyph.camera, size: glyph, color: ink),
                      if (caption) ...[
                        const SizedBox(height: Space.s - Space.xxs),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: w.isFinite ? w - 2 * Space.s : 320,
                          ),
                          child: Text(
                            label,
                            textAlign: TextAlign.center,
                            maxLines: context.lines(2),
                            style: TextStyle(
                              fontSize: TypeScale.small,
                              height: 1.3,
                              fontWeight: FontWeight.w500,
                              color: ink,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
