import 'package:flutter/material.dart';

import '../../../core/design/tokens.dart';
import '../../../shared/motion/car_hero.dart';
import '../../../shared/widgets/app_media.dart';
import '../domain/offer_models.dart';

/// The offer artwork's shape: the CMS banners are 16:9 (1920×1080,
/// 2320×1350), so a 16:9 frame shows the whole design — headline, price
/// and terms line — instead of a cropped strip.
const kOfferImageAspect = 16 / 9;

/// The decode width shared by the offer cards and the offer detail, so the
/// detail's image is the card's cached file (no reload after the hero).
const kOfferImageDecodeWidth = 360.0;

/// The widest an offer banner is drawn (wide windows centre it).
const kOfferImageMaxWidth = 640.0;

/// An offer banner card's width in a rail (Home, Store) — owner W11: a big
/// banner, most of a phone (the next card peeks), capped on iPad / Fold /
/// Duo so cards stay banners.
double offerRailCardWidth(BuildContext context) =>
    offerRailCardWidthFor(MediaQuery.sizeOf(context).width);

/// One unique hero tag per offer of [slugs], scoped per screen (Home and
/// Store are alive at once in the tab shell).
List<String> offerHeroTags(String scope, Iterable<String?> slugs) =>
    carHeroTags('offer-$scope', slugs);

/// The offer's banner at 16:9 on the dark offer stage, rounded — the card
/// image on Home / Store and the detail's header. With a [heroTag] the
/// card and the detail share it, so the image flies into the detail.
/// [overlay] sits over the image (the «for your car» chip) and does not fly.
final class OfferImage extends StatelessWidget {
  const OfferImage({
    super.key,
    required this.url,
    this.heroTag,
    this.radius = Radii.media,
    this.overlay,
    this.altUrl,
  });

  final String? url;

  /// The other language's artwork, tried when [url] is missing or fails.
  final String? altUrl;
  final String? heroTag;
  final double radius;
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
    // A photo-less offer shows the sedan art, never an empty tile.
    // Decoded at the kind's width (capped at the window), not a fixed
    // 360 px that was upscaled and pixelated on a 1180 pt pane; never drawn
    // wider than [kOfferImageMaxWidth] — wide windows centre the banner.
    // (No LayoutBuilder: rails measure these cards intrinsically.)
    final image = AppMedia(
      kind: MediaKind.offerCover,
      url: url,
      altUrl: altUrl,
      framed: true,
      radius: radius,
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: kOfferImageMaxWidth),
        child: AspectRatio(
          aspectRatio: kOfferImageAspect,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ExcludeSemantics(child: CarHero(tag: heroTag, child: image)),
              ?overlay,
            ],
          ),
        ),
      ),
    );
  }
}

/// The offer's own image as a small rounded thumbnail on the dark offer
/// stage (compact offer rows: home dashboard, store banner). The sedan
/// stand-in shows only when the offer has no image or it fails to load.
final class OfferThumb extends StatelessWidget {
  const OfferThumb({
    super.key,
    required this.offer,
    required this.lang,
    this.size = 56,
  });

  final SiteOffer offer;
  final String lang;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: AppMedia(
        kind: MediaKind.offerThumb,
        url: offer.image(lang),
        altUrl: offer.imageAlt(lang),
        framed: true,
        decodeWidth: size,
      ),
    ),
  );
}

/// Owner W11: the offer's own artwork as a wide banner (the old app's offer
/// card — the full campaign image, never a tiny thumbnail). The image is
/// shown whole ([BoxFit.contain]) over a soft blurred fill of itself, so a
/// banner of any aspect keeps its price / headline / car visible at every
/// width (phone, Duo column, Fold, iPad). Width-driven: the height follows
/// [aspectRatio].
final class OfferBanner extends StatelessWidget {
  const OfferBanner({
    super.key,
    required this.url,
    this.aspectRatio = kOfferBannerAspect,
    this.radius = Radii.media,
    this.logicalWidth = kOfferImageDecodeWidth,
  });

  /// Convenience for a list offer's card image.
  OfferBanner.of(
    SiteOffer offer,
    String lang, {
    Key? key,
    double aspectRatio = kOfferBannerAspect,
    double radius = Radii.media,
  }) : this(
         key: key,
         url: offer.image(lang),
         aspectRatio: aspectRatio,
         radius: radius,
       );

  final String? url;
  final double aspectRatio;
  final double radius;
  final double logicalWidth;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    // MediaKind.offerBanner: contain over a blurred fill of itself, on the
    // dark offer stage. No LayoutBuilder: rails measure with IntrinsicHeight.
    child: AppMedia(
      kind: MediaKind.offerBanner,
      url: url,
      aspectRatio: aspectRatio,
      framed: true,
      radius: radius,
      decodeWidth: logicalWidth,
    ),
  );
}

/// The website's offer card artwork is a wide banner; 16:9 shows it whole.
const double kOfferBannerAspect = kOfferImageAspect;

/// Width of one card in a horizontal offers rail for a [viewportWidth]:
/// 70% of it (the next card peeks; shorter rails), within 260–420.
double offerRailCardWidthFor(double viewportWidth) =>
    (viewportWidth * 0.7).clamp(260.0, 420.0);
