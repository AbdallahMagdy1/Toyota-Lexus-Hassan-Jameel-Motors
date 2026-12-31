import 'package:flutter/material.dart';

import '../../core/theme/app_brand.dart';
import '../../core/utils/media_url.dart';
import 'app_media.dart';
import 'stage_ink.dart';

/// Full-bleed dark backdrop: optional dashboard image/video poster with a
/// legibility gradient, else the board's flat near-black stage.
/// RepaintBoundary + const gradients keep it cheap.
final class BrandBackdrop extends StatelessWidget {
  const BrandBackdrop({
    super.key,
    required this.brand,
    this.imageUrl,
    this.overlay = true,
  });

  final AppBrand brand;
  final String? imageUrl;
  final bool overlay;

  @override
  Widget build(BuildContext context) {
    final ink = StageInk.of(context);
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Board Onboarding: a flat stage — no brand glow (it read as a
          // red smear behind the header). Owner rule 2026-10-31: the page
          // surface in the light theme, near-black (#0B0C0D) in dark.
          ColoredBox(color: ink.bg),
          if (optimizedImageUrl(imageUrl) != null)
            AppMedia(
              kind: MediaKind.backdrop,
              url: imageUrl,
              decodeWidth: MediaQuery.sizeOf(context).width,
            ),
          if (overlay)
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.0, 0.45, 1.0],
                  colors: [
                    ink.scrim.withValues(alpha: 0.4),
                    ink.scrim.withValues(alpha: 0.2),
                    ink.scrim.withValues(alpha: 0.9),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
