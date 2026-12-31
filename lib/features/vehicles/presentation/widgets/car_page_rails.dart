import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart' hide Motion;
import '../../../../core/utils/responsive.dart';
import '../../../../shared/widgets/app_media.dart';
import '../../../../shared/widgets/image_gallery_viewer.dart';
import 'car_page.dart' show CarPageLink;

/// One highlight card: the photo on top, the title (and a short line) under
/// it — never text over the photo.
typedef CarHighlight = ({String image, String title, String body});

/// A section header with an optional ink link at the end.
final class _RailHeader extends StatelessWidget {
  const _RailHeader({required this.title, this.link, this.onLink});

  final String title;
  final String? link;
  final VoidCallback? onLink;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(
            title,
            style: TextStyle(
              fontSize: context.rf(TypeScale.subtitle),
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
      if (link != null && onLink != null)
        CarPageLink(label: link!, onTap: onLink!),
    ],
  );
}

/// «المزايا» on the car page (owner, build 35: the highlights were only
/// behind a link): the model's feature cards with a photo, as a horizontal
/// carousel; «عرض الكل» opens the full features tab.
final class CarHighlightsRail extends StatelessWidget {
  const CarHighlightsRail({
    super.key,
    required this.title,
    required this.items,
    this.allLabel,
    this.onAll,
  });

  final String title;
  final List<CarHighlight> items;
  final String? allLabel;
  final VoidCallback? onAll;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final w = context.rs(188);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _RailHeader(title: title, link: allLabel, onLink: onAll),
        SizedBox(height: context.rs(Space.s)),
        SingleChildScrollView(
          key: const ValueKey('car-highlights-rail'),
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, h) in items.indexed) ...[
                if (i > 0) SizedBox(width: context.rs(Space.m)),
                SizedBox(
                  width: w,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: Corners.media,
                        child: AspectRatio(
                          aspectRatio: 16 / 9,
                          child: AppMedia(
                            kind: MediaKind.carPhoto,
                            url: h.image,
                            decodeWidth: 440,
                          ),
                        ),
                      ),
                      SizedBox(height: context.rs(Space.s)),
                      // Whole caption, no faded third line (X_CalcManual).
                      Text(
                        h.title,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.label),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (h.body.trim().isNotEmpty)
                        Text(
                          h.body,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            height: 1.45,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// «الصور» on the car page: the model gallery (every angle and colour) as
/// its own section, so the stage strip under the hero only carries the
/// selected colour's photos. A tap opens the viewer.
final class CarPhotosRail extends StatelessWidget {
  const CarPhotosRail({super.key, required this.title, required this.photos});

  final String title;
  final List<GalleryImage> photos;

  @override
  Widget build(BuildContext context) {
    final h = context.rs(96);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _RailHeader(title: '$title · ${photos.length}'),
        SizedBox(height: context.rs(Space.s)),
        SizedBox(
          height: h,
          child: ListView.separated(
            key: const ValueKey('car-photos-rail'),
            scrollDirection: Axis.horizontal,
            itemCount: photos.length,
            separatorBuilder: (_, _) => SizedBox(width: context.rs(Space.s)),
            itemBuilder: (context, i) => Semantics(
              button: true,
              image: true,
              label: photos[i].caption ?? title,
              child: InkWell(
                borderRadius: Corners.media,
                onTap: () => showImageGalleryViewer(
                  context,
                  images: photos,
                  initialIndex: i,
                ),
                child: ClipRRect(
                  borderRadius: Corners.media,
                  child: SizedBox(
                    width: h * 1.6,
                    child: AppMedia(
                      kind: MediaKind.carPhoto,
                      url: photos[i].url,
                      decodeWidth: 240,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
