import 'dart:async';
import '../../core/design/data_colors.dart';
import '../../core/theme/app_palette.dart';
import 'dart:ui' show ImageFilter;

import 'package:cached_network_image/cached_network_image.dart'
    show CachedNetworkImageProvider;

import 'hj_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import '../../core/utils/media_url.dart';
import '../../core/utils/motion.dart';
import 'car_image_fallback.dart';
import 'skeleton.dart';
import '../icons/hj_icons.dart';
import 'hj_car_icon.dart' show iconGlyph;
import '../remote/pack_decor.dart';

/// THE media guard: every content image in the app (car photos, offer
/// artwork, parts, news, bank logos, avatars, attachments) is drawn by
/// [AppMedia] with one fixed rule set per [MediaKind] — frame, fit,
/// alignment, stage, corner radius, loading skeleton and fallback — so an
/// image of ANY aspect ratio (tall, wide, square, missing, broken) always
/// takes the same box as its siblings.
///
/// The frame never comes from the picture: a tight parent (a fixed
/// SizedBox, Positioned.fill, Expanded) is filled exactly; any other parent
/// gets the kind's [MediaSpec.aspectRatio]. No LayoutBuilder (rails and
/// rows measure cards with IntrinsicHeight), so decode width is the
/// layout's logical width ([AppMedia.decodeWidth], else the kind default
/// capped at the window width) × devicePixelRatio.
///
/// The consistency gate (test/policy/consistency_gate_test.dart) fails any
/// raw `Image.network` / `Image.file` / `Image.memory` /
/// `CachedNetworkImage` / `CachedNetworkImageProvider` / `HomeImage(`
/// outside this file — the memory + disk cache ([MediaCache]) lives here.
enum MediaKind {
  /// A car cut-out on a card's light stage (store / favourites / garage).
  carCard,

  /// A small car cut-out in a row (cart line, picker, order summary).
  carThumb,

  /// The big car cut-out of a sheet / gallery on a light stage.
  carHero,

  /// A car cut-out on a dark stage (home hero, dashboards, live tracking).
  carHeroDark,

  /// A real (non cut-out) car photo: used cars, model gallery shots.
  carPhoto,

  /// A swipeable gallery page of car photos: fills its page, whole.
  carGallery,

  /// Offer campaign artwork shown WHOLE (contain) over a blurred fill of
  /// itself — offer cards in lists and rails.
  offerBanner,

  /// Offer artwork full-bleed (cover, safe centre crop) — hero slides,
  /// the offer detail header, coupon backdrops.
  offerCover,

  /// A small square offer thumbnail on the dark offer stage.
  offerThumb,

  /// A service / protection package illustration.
  packageImage,

  /// Editorial / feature artwork in a content card (model features).
  contentCover,

  /// A full-bleed backdrop behind a hero (model background, coupon and
  /// onboarding artwork): cover, fills its parent, nothing on failure.
  backdrop,

  /// A spare part on a light plate, whole (contain).
  partTile,

  /// News / article cover on the dark news stage.
  newsCover,

  /// A bank's logo inside its white plate.
  bankLogo,

  /// A payment brand badge (Mada, Visa, Apple Pay…).
  payLogo,

  /// The user's avatar (circle).
  avatar,

  /// A paint / trim colour swatch (circle).
  swatch,

  /// A user / staff photo or attachment thumbnail.
  photo,

  /// A full-screen / zoomable view: fills its parent, contain.
  viewer,

  /// A branch map snapshot.
  branchMap,
}

/// The surface a kind sits on.
enum MediaStage {
  /// Transparent: the parent paints (or the kind needs none).
  none,

  /// The board's light car stage ([stageColors]).
  light,

  /// The dark car / news stage.
  dark,

  /// The dark radial offer stage.
  offer,

  /// A white logo plate.
  plate,

  /// A neutral 6% ink wash (photos, avatars, packages, maps).
  muted,
}

/// What a missing / failed image leaves on the stage — never drawn toy
/// art: the brand's real-photo car SHADOW for car kinds (owner 2026-10-26),
/// a kind glyph on the empty stage for everything else.
enum MediaFallback { carShadow, carShadowOnDark, glyph, empty }

/// One kind's fixed rules.
@immutable
final class MediaSpec {
  const MediaSpec({
    required this.aspectRatio,
    required this.fit,
    required this.radius,
    required this.stage,
    required this.fallback,
    required this.decodeWidth,
    this.alignment = Alignment.center,
    this.glyph = Icons.image_outlined,
    this.fallbackScale = 1,
    this.blurFill = false,
    this.circle = false,
    this.paintsStage = false,
    this.carWhileLoading = false,
  });

  /// Frame aspect (width / height) when the parent does not fix the size;
  /// null = fill the parent.
  final double? aspectRatio;
  final BoxFit fit;
  final Alignment alignment;

  /// Corner radius when the media is its own frame ([AppMedia.framed]).
  final double radius;
  final MediaStage stage;
  final MediaFallback fallback;

  /// Glyph for [MediaFallback.glyph].
  /// An [IconData] or an [HjGlyph].
  final Object glyph;

  /// Share of the frame's width the car-shadow stand-in takes.
  final double fallbackScale;

  /// Default decode width (logical px; capped at the window width).
  final double decodeWidth;

  /// Contain over a blurred cover fill of the same image.
  final bool blurFill;

  /// Circular frame.
  final bool circle;

  /// AppMedia paints [stage] itself (else the parent card does).
  final bool paintsStage;

  /// Light stages: the car shadow (not the shimmer) holds the slot until
  /// the photo's first frame — small thumbnails never read as grey boxes.
  final bool carWhileLoading;
}

/// The rules table — one row per kind. Changing a row changes every
/// screen that shows that kind, together.
const Map<MediaKind, MediaSpec> kMediaSpecs = {
  MediaKind.carCard: MediaSpec(
    aspectRatio: 16 / 10,
    fit: BoxFit.contain,
    alignment: Alignment.bottomCenter,
    radius: Radii.media,
    stage: MediaStage.light,
    fallback: MediaFallback.carShadow,
    decodeWidth: 320,
  ),
  MediaKind.carThumb: MediaSpec(
    aspectRatio: 16 / 10,
    fit: BoxFit.contain,
    radius: Radii.thumb,
    stage: MediaStage.light,
    fallback: MediaFallback.carShadow,
    decodeWidth: 96,
    carWhileLoading: true,
  ),
  MediaKind.carHero: MediaSpec(
    aspectRatio: 16 / 9,
    fit: BoxFit.contain,
    alignment: Alignment.bottomCenter,
    radius: Radii.card,
    stage: MediaStage.light,
    fallback: MediaFallback.carShadow,
    decodeWidth: 900,
  ),
  // Dark mode: the transparent car directly on the dark hero stage (no
  // plate, no filter; the hero draws the ground shadow).
  MediaKind.carHeroDark: MediaSpec(
    aspectRatio: 16 / 9,
    fit: BoxFit.contain,
    alignment: Alignment.bottomCenter,
    radius: Radii.card,
    stage: MediaStage.dark,
    fallback: MediaFallback.carShadowOnDark,
    decodeWidth: 420,
  ),
  MediaKind.carPhoto: MediaSpec(
    aspectRatio: 16 / 10,
    fit: BoxFit.cover,
    radius: Radii.media,
    stage: MediaStage.light,
    fallback: MediaFallback.carShadow,
    decodeWidth: 480,
  ),
  MediaKind.carGallery: MediaSpec(
    aspectRatio: null,
    fit: BoxFit.contain,
    radius: 0,
    stage: MediaStage.light,
    fallback: MediaFallback.carShadow,
    decodeWidth: 480,
  ),
  MediaKind.offerBanner: MediaSpec(
    aspectRatio: 16 / 9,
    fit: BoxFit.contain,
    radius: Radii.media,
    stage: MediaStage.offer,
    fallback: MediaFallback.carShadowOnDark,
    fallbackScale: 0.6,
    decodeWidth: 360,
    blurFill: true,
    paintsStage: true,
  ),
  MediaKind.offerCover: MediaSpec(
    aspectRatio: 16 / 9,
    fit: BoxFit.cover,
    radius: Radii.media,
    stage: MediaStage.offer,
    fallback: MediaFallback.carShadowOnDark,
    fallbackScale: 0.6,
    decodeWidth: 640, // = kOfferImageMaxWidth (capped at the window)
    paintsStage: true,
  ),
  MediaKind.offerThumb: MediaSpec(
    aspectRatio: 1,
    fit: BoxFit.cover,
    radius: Radii.control,
    stage: MediaStage.offer,
    fallback: MediaFallback.carShadowOnDark,
    fallbackScale: 0.8,
    decodeWidth: 64,
    paintsStage: true,
  ),
  MediaKind.packageImage: MediaSpec(
    aspectRatio: 16 / 9,
    fit: BoxFit.cover,
    radius: Radii.media,
    stage: MediaStage.muted,
    fallback: MediaFallback.glyph,
    glyph: HjGlyph.shieldCheck,
    decodeWidth: 360,
    paintsStage: true,
  ),
  MediaKind.contentCover: MediaSpec(
    aspectRatio: 16 / 9,
    fit: BoxFit.cover,
    radius: Radii.media,
    stage: MediaStage.muted,
    fallback: MediaFallback.glyph,
    decodeWidth: 400,
    paintsStage: true,
  ),
  MediaKind.backdrop: MediaSpec(
    aspectRatio: null,
    fit: BoxFit.cover,
    radius: 0,
    stage: MediaStage.dark,
    fallback: MediaFallback.empty,
    decodeWidth: 420,
  ),
  MediaKind.partTile: MediaSpec(
    aspectRatio: 1,
    fit: BoxFit.contain,
    radius: Radii.tile,
    stage: MediaStage.light,
    fallback: MediaFallback.glyph,
    glyph: HjGlyph.tool,
    decodeWidth: 120,
  ),
  MediaKind.newsCover: MediaSpec(
    aspectRatio: 16 / 9,
    fit: BoxFit.cover,
    radius: Radii.media,
    stage: MediaStage.dark,
    fallback: MediaFallback.carShadowOnDark,
    fallbackScale: 0.7,
    decodeWidth: 720,
    paintsStage: true,
  ),
  MediaKind.bankLogo: MediaSpec(
    aspectRatio: 1.6,
    fit: BoxFit.contain,
    radius: Radii.thumb,
    stage: MediaStage.plate,
    fallback: MediaFallback.glyph,
    glyph: Icons.account_balance_outlined,
    decodeWidth: 80,
  ),
  MediaKind.payLogo: MediaSpec(
    aspectRatio: 38 / 24,
    fit: BoxFit.contain,
    radius: 0,
    stage: MediaStage.none,
    fallback: MediaFallback.empty,
    decodeWidth: 76,
  ),
  MediaKind.avatar: MediaSpec(
    aspectRatio: 1,
    fit: BoxFit.cover,
    radius: Radii.pill,
    stage: MediaStage.muted,
    fallback: MediaFallback.glyph,
    glyph: Icons.person_outline,
    decodeWidth: 96,
    circle: true,
  ),
  MediaKind.swatch: MediaSpec(
    aspectRatio: 1,
    fit: BoxFit.cover,
    radius: Radii.pill,
    stage: MediaStage.none,
    fallback: MediaFallback.empty,
    decodeWidth: 40,
    circle: true,
  ),
  MediaKind.photo: MediaSpec(
    aspectRatio: 1,
    fit: BoxFit.cover,
    radius: Radii.control,
    stage: MediaStage.muted,
    fallback: MediaFallback.glyph,
    decodeWidth: 120,
    paintsStage: true,
  ),
  MediaKind.viewer: MediaSpec(
    aspectRatio: null,
    fit: BoxFit.contain,
    radius: 0,
    stage: MediaStage.dark,
    fallback: MediaFallback.glyph,
    glyph: Icons.broken_image_outlined,
    decodeWidth: 1200,
  ),
  MediaKind.branchMap: MediaSpec(
    aspectRatio: 16 / 9,
    fit: BoxFit.cover,
    radius: Radii.media,
    stage: MediaStage.muted,
    fallback: MediaFallback.glyph,
    glyph: Icons.map_outlined,
    decodeWidth: 480,
    paintsStage: true,
  ),
};

extension MediaKindSpec on MediaKind {
  MediaSpec get spec => kMediaSpecs[this]!;
}

/// The board's light image stage behind car photos (store rails, online
/// store, models, used cars, cart): flat graphite in dark mode.
List<Color> stageColors(BuildContext context) {
  final p = AppPalette.of(context);
  return [p.photoStageTop, p.photoStageBottom];
}

/// The image box behind a car / part photo: the board's stage (light grey
/// gradient; flat #24272C in dark). The transparent car sits directly on it
/// — no plate, no glow, no filter.
Gradient photoStageGradient(BuildContext context) => LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: stageColors(context),
);

/// A soft contact shadow under a car's wheels (car photos are transparent
/// PNG / WebP and sit directly on the stage in both themes).
final class CarContactShadow extends StatelessWidget {
  const CarContactShadow({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return IgnorePointer(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: FractionallySizedBox(
          key: const ValueKey('car-contact-shadow'),
          widthFactor: 0.78,
          heightFactor: 0.09,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [
                  MediaInk.scrim.withValues(alpha: dark ? 0.55 : 0.22),
                  MediaInk.scrim.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The car page / model sheet stage (CAR_CARD_SPEC: the same stage as the
/// cards — light, or dark #24272C → #17191C; labels use the theme ink).
List<Color> pageStageColors(BuildContext context) => stageColors(context);

/// The dark radial offer stage (offer cards, thumbs, banners).
const kOfferStageGradient = RadialGradient(
  center: Alignment(0, 0.24),
  radius: 0.9,
  colors: [MediaInk.heroTop, MediaInk.stage],
);

/// The widest the dark-stage car shadow stand-in ever draws (logical pt).
const double kCarShadowMaxWidth = 360;

/// The decode width (physical px) for a logical [width] in [context].
int mediaDecodePx(BuildContext context, double width) =>
    (width * MediaQuery.devicePixelRatioOf(context)).round();

/// THE network image source behind [AppMedia] / [HomeImage] /
/// [mediaProvider]: decoded frames in Flutter's memory [ImageCache] and the
/// downloaded files on disk ([HjNetworkImage] / [MediaDiskCache]: a plain
/// file per photo, written after the photo is already on screen), so a rail
/// scrolled back or a cold start doesn't re-download every car photo.
/// Settings «مسح البيانات المؤقتة» calls [clear] (memory + disk).
abstract final class MediaCache {
  /// Tests swap the disk-backed provider for a memory-only one; null = the
  /// app default.
  @visibleForTesting
  static ImageProvider Function(String url)? providerOverride;

  /// Tests replace the disk wipe; null = the app default.
  @visibleForTesting
  static Future<void> Function()? clearDiskOverride;

  /// The cached provider for an already-sanitised [url]. Was
  /// cached_network_image: its store stalled every photo ~5 s after the
  /// bytes had arrived (see [HjNetworkImage]).
  static ImageProvider provider(String url) =>
      providerOverride?.call(url) ?? HjNetworkImage(url);

  /// Empties the memory cache and the disk cache. Never throws.
  static Future<void> clear() async {
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    try {
      final override = clearDiskOverride;
      if (override != null) {
        await override();
      } else {
        await MediaDiskCache.clear();
        // Files left by builds that used cached_network_image's store.
        await CachedNetworkImageProvider.defaultCacheManager.emptyCache();
      }
    } catch (_) {
      // A disk-cache failure must not break «clear cache».
    }
  }

  /// Memory-only images and a no-op disk wipe (test/flutter_test_config).
  @visibleForTesting
  static void useMemoryOnlyForTests() {
    providerOverride = NetworkImage.new;
    clearDiskOverride = () async {};
  }
}

/// An [ImageProvider] for a remote media URL, for APIs that take a
/// provider (photo viewers, precache). Sanitised and routed through the
/// optimizer (same cache key as [AppMedia] at [decodePx]) and the memory +
/// disk [MediaCache]; [optimize] off keeps the original host (private
/// attachment URLs) and memory only — private files are never written to
/// the disk cache. Null when empty.
ImageProvider? mediaProvider(
  String? url, {
  int? decodePx,
  bool optimize = true,
}) {
  final src = optimize
      ? optimizedImageUrl(url, width: decodePx)
      : cleanMediaUrl(url);
  if (src == null) return null;
  final net = optimize ? MediaCache.provider(src) : NetworkImage(src);
  return decodePx == null ? net : ResizeImage(net, width: decodePx);
}

/// A content image framed by its [kind]'s rules. See [MediaKind].
final class AppMedia extends StatelessWidget {
  /// A remote image ([url] is sanitised and routed through the optimizer).
  const AppMedia({
    super.key,
    required this.kind,
    this.url,
    this.decodeWidth,
    this.aspectRatio,
    this.framed = false,
    this.radius,
    this.paintStage,
    this.fallback,
    this.semanticLabel,
    this.altUrl,
  }) : image = null;

  /// A local / in-memory image (camera photo, avatar bytes, signature).
  const AppMedia.image({
    super.key,
    required this.kind,
    required ImageProvider this.image,
    this.decodeWidth,
    this.aspectRatio,
    this.framed = false,
    this.radius,
    this.paintStage,
    this.fallback,
    this.semanticLabel,
  }) : url = null,
       altUrl = null;

  final MediaKind kind;
  final String? url;

  /// The other language's photo, tried when [url] is missing or fails.
  final String? altUrl;
  final ImageProvider? image;

  /// The slot's logical width (decode = width × devicePixelRatio). Default:
  /// the kind's [MediaSpec.decodeWidth], capped at the window width.
  final double? decodeWidth;

  /// A board-specific frame aspect for this slot (overrides the kind's,
  /// e.g. a 284 × 150 offer stage). Fit, stage and fallback still follow
  /// the kind. Prefer the kind's own aspect.
  final double? aspectRatio;

  /// Clip to the kind's radius (or [radius]); off when the parent card
  /// already clips (radius by hierarchy: the card's corner wins).
  final bool framed;
  final double? radius;

  /// Paint the kind's stage behind the image (default: the kind decides —
  /// car kinds sit on their card's stage, offer / photo kinds paint it).
  final bool? paintStage;

  /// Replaces the kind's glyph fallback (e.g. a part's category glyph, a
  /// bank's initial). Shown on the empty stage when the image is missing,
  /// loading-failed or still on its way for glyph kinds.
  final Widget? fallback;

  /// Announced as an image when set; otherwise decorative.
  final String? semanticLabel;

  MediaSpec get spec => kind.spec;

  @override
  Widget build(BuildContext context) {
    final s = spec;
    final screenW = MediaQuery.sizeOf(context).width;
    final logical =
        decodeWidth ??
        (screenW > 0 && screenW < s.decodeWidth ? screenW : s.decodeWidth);
    final stage = (paintStage ?? s.paintsStage)
        ? _stage(context, s.stage)
        : null;
    // Car photos (transparent) sit directly on the stage over a soft
    // contact shadow; the heroes draw their own ground shadow.
    final shadow =
        kind.name.startsWith('car') &&
        kind != MediaKind.carHero &&
        kind != MediaKind.carHeroDark &&
        (url ?? '').trim().isNotEmpty;
    final children = <Widget>[
      ?stage,
      if (shadow) const CarContactShadow(),
      ..._layers(context, s, logical),
    ];
    Widget content = children.length == 1
        ? children.single
        : Stack(fit: StackFit.expand, children: children);
    if (s.circle) {
      content = ClipOval(child: content);
    } else if (framed) {
      content = ClipRRect(
        borderRadius: BorderRadius.all(Radius.circular(radius ?? s.radius)),
        child: content,
      );
    }
    final ratio = aspectRatio ?? s.aspectRatio;
    // The frame: a tight parent wins; otherwise the kind's aspect. The
    // picture's own size never sizes the slot.
    content = ratio == null
        ? SizedBox.expand(child: content)
        : AspectRatio(aspectRatio: ratio, child: content);
    if (semanticLabel != null) {
      return Semantics(
        image: true,
        label: semanticLabel,
        child: ExcludeSemantics(child: content),
      );
    }
    return content;
  }

  List<Widget> _layers(BuildContext context, MediaSpec s, double logical) {
    final glyph = _glyphFallback(context, s);
    if (image != null) {
      final px = mediaDecodePx(context, logical);
      return [
        Image(
          image: ResizeImage.resizeIfNeeded(px, null, image!),
          fit: s.fit,
          alignment: s.alignment,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => glyph ?? const SizedBox.expand(),
        ),
      ];
    }
    final onDark = s.fallback == MediaFallback.carShadowOnDark;
    final has = (url ?? '').trim().isNotEmpty;
    final main = HomeImage(
      url: url,
      altUrl: altUrl,
      fit: s.fit,
      alignment: s.alignment,
      logicalWidth: logical,
      onDark:
          onDark || s.stage == MediaStage.offer || s.stage == MediaStage.dark,
      carFallback: onDark,
      fallbackWidthFactor: s.fallbackScale,
      sedanWhileLoading: s.carWhileLoading,
      placeholder: glyph,
      loadingPlaceholder: glyph == null
          ? null
          : ExcludeSemantics(
              child: BreathingSkeleton(
                child: ColoredBox(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.05),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
    );
    if (!s.blurFill || !has || !(paintStage ?? s.paintsStage)) return [main];
    // Contain + blurred fill: a banner of any aspect keeps its headline,
    // price and car visible, with no letterbox bars.
    return [
      ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: HomeImage(
          url: url,
          fit: BoxFit.cover,
          logicalWidth: 120,
          onDark: true,
        ),
      ),
      ColoredBox(color: MediaInk.scrim.withValues(alpha: 0.35)),
      main,
    ];
  }

  /// The empty-stage glyph for glyph kinds (or the caller's [fallback]);
  /// null for car-shadow kinds (HomeImage draws the brand car shadow).
  Widget? _glyphFallback(BuildContext context, MediaSpec s) {
    switch (s.fallback) {
      case MediaFallback.carShadow:
      case MediaFallback.carShadowOnDark:
        return fallback;
      case MediaFallback.empty:
        return fallback ?? const SizedBox.expand();
      case MediaFallback.glyph:
        final ink = Theme.of(context).colorScheme.onSurface;
        return ExcludeSemantics(
          child: Center(
            child:
                fallback ??
                FractionallySizedBox(
                  widthFactor: 0.4,
                  heightFactor: 0.4,
                  child: FittedBox(
                    child: iconGlyph(
                      s.glyph,
                      size: IconSizes.xl,
                      color: s.stage == MediaStage.dark
                          ? MediaInk.onMedia.withValues(alpha: 0.45)
                          : ink.withValues(alpha: 0.45),
                    ),
                  ),
                ),
          ),
        );
    }
  }

  static Widget _stage(BuildContext context, MediaStage stage) {
    final scheme = Theme.of(context).colorScheme;
    return switch (stage) {
      MediaStage.none => const SizedBox.expand(),
      MediaStage.light => DecoratedBox(
        decoration: BoxDecoration(gradient: photoStageGradient(context)),
        // Occasion pack: the stage pattern behind transparent car photos.
        child: packSlot(context, 'stage') == null
            ? const SizedBox.expand()
            : const Stack(
                fit: StackFit.expand,
                children: [PackSlotFill(slot: 'stage', opacity: .7)],
              ),
      ),
      MediaStage.dark => const ColoredBox(
        color: MediaInk.photoDark,
        child: SizedBox.expand(),
      ),
      MediaStage.offer => const DecoratedBox(
        decoration: BoxDecoration(gradient: kOfferStageGradient),
        child: SizedBox.expand(),
      ),
      MediaStage.plate => const ColoredBox(
        color: DataColors.plate,
        child: SizedBox.expand(),
      ),
      MediaStage.muted => ColoredBox(
        color: scheme.onSurface.withValues(alpha: 0.06),
        child: const SizedBox.expand(),
      ),
    };
  }
}

/// The network-image ENGINE behind [AppMedia] (feature code uses
/// [AppMedia]; the gate keeps `HomeImage(` inside this file).
///
/// Fading network image with a neutral placeholder. URLs are sanitized
/// (ERP file names carry raw Arabic/control chars) and decoded at display
/// size ([logicalWidth] × devicePixelRatio) so 4MB CDN artwork doesn't
/// blow up memory or jank the rails.
final class HomeImage extends StatelessWidget {
  const HomeImage({
    super.key,
    this.url,
    this.fit = BoxFit.cover,
    this.aspectRatio,
    this.logicalWidth,
    this.alignment = Alignment.center,
    this.onDark = false,
    this.carFallback = false,
    this.fallbackWidthFactor = 1,
    this.sedanWhileLoading = false,
    this.placeholder,
    this.loadingPlaceholder,
    this.altUrl,
  });

  /// The other language's photo: shown when [url] is missing or fails to
  /// load (an Arabic row's broken `imageAr` falls back to `imageEn`).
  final String? altUrl;

  /// Light stage: hold the calm loading stand-in until the photo's first
  /// frame (small car thumbnails: BuyReserved, PayFailed).
  final bool sedanWhileLoading;

  /// Kept for callers; the missing-photo placeholder centres itself.
  final double fallbackWidthFactor;

  /// With [onDark]: a missing / failed photo shows the faint «صورة الموديل
  /// غير متوفرة» placeholder; otherwise the stage stays empty.
  final bool carFallback;

  final String? url;
  final BoxFit fit;

  /// On a dark stage (hero, offer cards): no box — a faint greyscale sedan
  /// silhouette instead of the light grey placeholder.
  final bool onDark;
  final double? aspectRatio;
  final Alignment alignment;

  /// Approximate on-screen width used to pick the decode resolution.
  final double? logicalWidth;

  /// Replaces the missing / failed stand-in (AppMedia's kind glyph).
  final Widget? placeholder;

  /// Replaces the while-loading stand-in.
  final Widget? loadingPlaceholder;

  @override
  Widget build(BuildContext context) {
    // A missing / failed car photo shows the boards' neutral «صورة
    // الموديل غير متوفرة» placeholder (camera + caption) — never drawn car
    // art. On a dark stage without [carFallback] the stage stays as the
    // board draws it.
    final Widget basePlaceholder =
        this.placeholder ??
        (onDark && !carFallback
            ? const SizedBox.expand()
            : onDark
            ? const ModelPhotoPlaceholder(onDark: true)
            : const CarImageFallback(stage: false));
    final alt = cleanMediaUrl(altUrl);
    final Widget placeholder = alt == null || alt == cleanMediaUrl(url)
        ? basePlaceholder
        : HomeImage(
            url: altUrl,
            fit: fit,
            logicalWidth: logicalWidth,
            alignment: alignment,
            onDark: onDark,
            carFallback: carFallback,
            fallbackWidthFactor: fallbackWidthFactor,
            sedanWhileLoading: sedanWhileLoading,
            placeholder: this.placeholder,
            loadingPlaceholder: loadingPlaceholder,
          );
    // While the photo is on its way nothing claims it is missing: dark
    // stages stay calm, light ones breathe (CarImageFallback.loading).
    final Widget pending =
        loadingPlaceholder ??
        (onDark
            ? const SizedBox.expand()
            : const CarImageFallback(loading: true, stage: false));
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final targetWidth = logicalWidth == null
        ? null
        : (logicalWidth! * dpr).round();
    // Server-side optimize (fixes broken CDN files + resizes); cacheWidth
    // still caps the decode when the proxy is bypassed or ignores width.
    final optimized = optimizedImageUrl(url, width: targetWidth);
    // Memory + disk cache ([MediaCache]); ResizeImage keeps the decode at
    // display size exactly as Image.network's cacheWidth did.
    ImageProvider cached(String src) =>
        ResizeImage.resizeIfNeeded(targetWidth, null, MediaCache.provider(src));
    Widget photo(ImageProvider provider, {VoidCallback? onFrame,
        Widget Function(BuildContext)? onError}) => Image(
      image: provider,
      fit: fit,
      alignment: alignment,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      errorBuilder: (ctx, _, _) => onError?.call(ctx) ?? placeholder,
      // Light stages shimmer while the photo loads (no glyph).
      loadingBuilder: onDark
          ? null
          : (context, child, progress) => progress == null ? child : pending,
      // Dark stages with [carFallback] (heroes): the sedan art holds the
      // stage until the photo's first frame.
      frameBuilder: (context, child, frame, sync) {
        if (frame != null || sync) onFrame?.call();
        return sync
            ? child
            : (onDark && carFallback || sedanWhileLoading) && frame == null
            ? pending
            : AnimatedOpacity(
                opacity: frame == null ? 0 : 1,
                duration: context.motion(const Duration(milliseconds: 300)),
                curve: Curves.easeOut,
                child: child,
              );
      },
    );
    final raw = cleanMediaUrl(url);
    final Widget image;
    if (optimized == null) {
      image = placeholder;
    } else if (!MediaProxy.isProxied(optimized) || raw == null) {
      image = photo(cached(optimized));
    } else {
      // Through the optimizer, with a watchdog: an error or no frame within
      // MediaProxy.timeout switches to the CDN URL (memory-only provider,
      // so a stuck disk-cache queue can't hold it back) and marks the
      // optimizer down for a while.
      image = _ProxiedPhoto(
        key: ValueKey(optimized),
        build: (onFrame, onError) =>
            photo(cached(optimized), onFrame: onFrame, onError: onError),
        // Slow / failed through the disk cache: the SAME small optimized
        // file, memory-only (no disk-cache queue). The phone used to fall
        // back to the raw CDN original here — 1.5-2.8 MB per offer photo,
        // 2-8 s each on mobile data, while the optimizer had already sent
        // the ~80 KB copy in 0.5 s (IIS 2026-11-14 16:22:26 → raw 16:22:38).
        // The raw original is the last resort only.
        direct: () => photo(
          ResizeImage.resizeIfNeeded(targetWidth, null, NetworkImage(optimized)),
          onError: (_) => photo(
            ResizeImage.resizeIfNeeded(targetWidth, null, NetworkImage(raw)),
          ),
        ),
      );
    }
    return aspectRatio == null
        ? image
        : AspectRatio(aspectRatio: aspectRatio!, child: image);
  }
}

/// A proxied photo with a watchdog (see [MediaProxy]).
final class _ProxiedPhoto extends StatefulWidget {
  const _ProxiedPhoto({super.key, required this.build, required this.direct});

  final Widget Function(
    VoidCallback onFrame,
    Widget Function(BuildContext) onError,
  )
  build;
  final Widget Function() direct;

  @override
  State<_ProxiedPhoto> createState() => _ProxiedPhotoState();
}

final class _ProxiedPhotoState extends State<_ProxiedPhoto> {
  Timer? _watch;
  bool _shown = false;
  bool _direct = false;

  @override
  void initState() {
    super.initState();
    _watch = Timer(MediaProxy.timeout, _fallBack);
  }

  // Slow is not down: a busy screen (the store loads a dozen photos at
  // once) often shows a proxied photo's first frame after the timeout while
  // the optimizer answered in < 0.6 s (IIS, 2026-11-14 11:12:35 → raw
  // fetches at 11:12:41). Marking the optimizer down there sent EVERY photo
  // to the raw CDN files for the cooldown, and the ERP's older raw files
  // (damaged PNG trailer) don't decode → camera placeholders on offers and
  // cars. So a slow photo only retries ITSELF from the CDN; the optimizer
  // is marked down on a real error only.
  void _fallBack() {
    if (_shown || _direct || !mounted) return;
    setState(() => _direct = true);
  }

  void _onFrame() {
    _shown = true;
    _watch?.cancel();
  }

  @override
  void dispose() {
    _watch?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_direct) return widget.direct();
    return widget.build(_onFrame, (_) {
      // Proxy error: retry from the CDN after the frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _direct) return;
        _watch?.cancel();
        MediaProxy.markDown();
        setState(() => _direct = true);
      });
      return widget.direct();
    });
  }
}
