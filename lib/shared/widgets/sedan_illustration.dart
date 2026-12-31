import '../../core/design/data_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/di/injector.dart';
import '../../features/home/data/home_repository.dart';
import '../../features/home/domain/home_models.dart';
import '../../features/settings/bloc/theme_cubit.dart';
import '../icons/hj_icons.dart';
import 'app_media.dart' show AppMedia, MediaKind, mediaDecodePx, mediaProvider;
import 'car_image_fallback.dart' show ModelPhotoPlaceholder;
import '../../core/theme/theme_factory.dart' show brandInkOf;
import 'brand_logo.dart' show BrandMark;

/// The no-car stand-in (guest, no vehicle yet): the active brand's REAL
/// model photo — never a toy, drawn or filtered car.
///
/// A real model photo the app already receives (the home feed lineup of
/// the active brand: Toyota or Lexus) is drawn as-is (full brightness) over
/// a soft ground shadow. [tone] is kept for API compatibility only. While the photo is on its way the
/// stage stays empty (only the ground shadow, so nothing jumps); when the
/// feed has no photo or it fails, the boards' neutral
/// «صورة الموديل غير متوفرة» placeholder ([ModelPhotoPlaceholder]) holds
/// the spot (boards Onboarding / State_NoCar / Welcome `.ph-car`).
/// Decorative: excluded from semantics. Scales to [width] (or the
/// incoming width), keeping the 8:3 ratio.
final class SedanIllustration extends StatelessWidget {
  const SedanIllustration({
    super.key,
    this.width,
    this.tone = kCarShadowTone,
    this.usePhoto = true,
    this.onDark = true,
  });

  final double? width;

  /// The silhouette colour (alpha kept from the photo).
  final Color tone;

  /// Off: no network — the neutral placeholder only.
  final bool usePhoto;

  /// The stage behind is dark (onboarding, sign-in panel, What's new):
  /// the placeholder uses the faint white ink.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final brandKey = _brandKeyOf(context);
    final placeholder = ModelPhotoPlaceholder(onDark: onDark, caption: false);
    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        child: AspectRatio(
          aspectRatio: 640 / 240,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (!usePhoto)
                placeholder
              else
                ValueListenableBuilder<String?>(
                  valueListenable: BrandModelPhoto.of(brandKey),
                  builder: (context, url, _) {
                    // Still resolving: nothing yet (no stand-in flashes).
                    // Unresolved (or never resolving): the brand mark, not
                    // an empty stage.
                    if (url == null) return _brandStand(onDark);
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
                      child: LayoutBuilder(
                        builder: (context, box) {
                          // The same provider / cache key AppMedia uses,
                          // decoded at the slot's pixel width.
                          final provider = mediaProvider(
                            url,
                            decodePx: box.maxWidth.isFinite
                                ? mediaDecodePx(context, box.maxWidth)
                                : null,
                          );
                          // No photo / a failed load: the stage and its ground
                          // shadow only — never a grey camera on a hero
                          // (RV_Welcome, State_NoCar).
                          if (provider == null) return _brandStand(onDark);
                          // Owner: the real model photo at full brightness
                          // (no silhouette / filter / drawn car).
                          return Image(
                            image: provider,
                            fit: BoxFit.contain,
                            alignment: Alignment.bottomCenter,
                            gaplessPlayback: true,
                            errorBuilder: (_, _, _) => _brandStand(onDark),
                            // The ground shadow only under a painted car (alone it
                            // read as a stray grey dot).
                            frameBuilder: (context, child, frame, sync) =>
                                sync || frame != null
                                ? Stack(
                                    fit: StackFit.expand,
                                    children: [_groundShadow, child],
                                  )
                                : const SizedBox.expand(),
                          );
                        },
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The default shadow tone: near-black graphite.
const kCarShadowTone = DataColors.carShadowTone;

/// A colour matrix that paints every pixel in [tone] and keeps its alpha
/// (scaled by the tone's own alpha): a photo becomes its silhouette.
List<double> shadowMatrix(Color tone) => <double>[
  0, 0, 0, 0, tone.r * 255, //
  0, 0, 0, 0, tone.g * 255, //
  0, 0, 0, 0, tone.b * 255, //
  0, 0, 0, tone.a, 0, //
];

String _brandKeyOf(BuildContext context) {
  try {
    return context.select((ThemeCubit c) => c.state.brandKey);
  } catch (_) {
    return 'toyota';
  }
}

/// The brand's model photo for the shadow, resolved once per brand from the
/// home feed (the SWR-cached aggregate the store and home already load; no
/// new endpoint or payload).
abstract final class BrandModelPhoto {
  static final Map<String, ValueNotifier<String?>> _byBrand = {};

  static ValueNotifier<String?> of(String brandKey) {
    final existing = _byBrand[brandKey];
    if (existing != null) return existing;
    // null while resolving; '' once resolved without a photo.
    final n = _byBrand[brandKey] = ValueNotifier<String?>(null);
    if (sl.isRegistered<HomeRepository>()) {
      sl<HomeRepository>()
          .fetch(brandKey)
          .then((feed) {
            n.value = feed == null ? '' : pickShadowPhoto(feed, brandKey) ?? '';
          })
          .catchError((Object _) {
            n.value = '';
          });
    } else {
      n.value = '';
    }
    return n;
  }

  /// Tests: forget the resolved photos.
  @visibleForTesting
  static void reset() => _byBrand.clear();

  /// Tests: resolve a brand's photo up front so no feed request (and its
  /// timers) starts during a widget test.
  @visibleForTesting
  static void seed(String brandKey, [String? url]) =>
      _byBrand[brandKey] = ValueNotifier<String?>(url ?? '');
}

/// The lineup photo to silhouette: the brand's sedan when there is one
/// (the classic side profile), else its first model with a photo, else a
/// buy-online car's photo. Rows of the other brand are skipped (Toyota
/// never shows a Lexus shadow and vice versa).
String? pickShadowPhoto(HomeFeed feed, String brandKey) {
  bool brandOk(String brandEn) {
    final lexus = brandEn.toLowerCase().contains('lexus');
    return brandKey == 'lexus' ? lexus : !lexus;
  }

  final rows = feed.vehicles
      .where((v) => brandOk(v.brandEn))
      .where((v) => (v.image('en') ?? '').trim().isNotEmpty)
      .toList();
  final sedan = rows.where(
    (v) => (v.category ?? '').toLowerCase().contains('sedan'),
  );
  final pick = sedan.isNotEmpty ? sedan.first : rows.firstOrNull;
  if (pick != null) return pick.image('en');
  for (final o in feed.onlineVehicles) {
    final img = (o.image ?? '').trim();
    if (img.isNotEmpty && brandOk(o.brandEn ?? '')) return img;
  }
  return null;
}

/// A small real model photo used where a list / menu row means «cars»
/// (boards `.carthumb`): the brand's model photo at icon height, never a
/// drawn car. Falls back to the Tabler steering wheel while no photo is
/// known. Decorative.
final class ModelPhotoIcon extends StatelessWidget {
  const ModelPhotoIcon({super.key, this.size});

  final double? size;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final s = size ?? theme.size ?? 24;
    return ExcludeSemantics(
      child: ValueListenableBuilder<String?>(
        valueListenable: BrandModelPhoto.of(_brandKeyOf(context)),
        builder: (context, url, _) => SizedBox(
          width: s * 1.5,
          height: s,
          child: (url ?? '').isEmpty
              ? HjGlyphIcon(HjGlyph.steering, size: s, color: theme.color)
              : AppMedia(
                  kind: MediaKind.carThumb,
                  url: url,
                  decodeWidth: (s * 1.5).ceilToDouble(),
                ),
        ),
      ),
    );
  }
}

/// No car photo: the brand badge on the stage (never an empty hero, a
/// grey camera or a lone ground shadow).
Widget _brandStand(bool onDark) => Builder(
  builder: (context) {
    if (!_hasBrand(context)) return const SizedBox.expand();
    final scheme = Theme.of(context).colorScheme;
    // A round badge (surface disc, brand-ink mark) reads on light and dark
    // stages alike — the bare mark vanished on light heroes.
    return Center(
      child: FractionallySizedBox(
        heightFactor: 0.92,
        child: AspectRatio(
          aspectRatio: 1,
          child: DecoratedBox(
            // A hairline ring, no drop shadow (it read as a grey crescent).
            decoration: BoxDecoration(
              color: scheme.surface,
              shape: BoxShape.circle,
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: FittedBox(
                child: BrandMark(size: 96, color: brandInkOf(scheme)),
              ),
            ),
          ),
        ),
      ),
    );
  },
);

const Widget _groundShadow = Align(
  alignment: Alignment(0, 0.94),
  child: FractionallySizedBox(
    widthFactor: 0.92,
    heightFactor: 0.16,
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(colors: DataColors.carGroundShadow),
      ),
    ),
  ),
);

/// Whether the app's brand (ThemeCubit) is above (bare previews have none).
bool _hasBrand(BuildContext context) {
  try {
    context.read<ThemeCubit>();
    return true;
  } catch (_) {
    return false;
  }
}
