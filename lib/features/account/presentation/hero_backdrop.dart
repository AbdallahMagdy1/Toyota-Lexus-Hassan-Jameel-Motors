import 'package:flutter/material.dart';

import '../../../core/di/injector.dart';
import '../../../core/theme/app_palette.dart' show MediaInk;
import '../../../core/utils/media_url.dart' show isVideoUrl;
import '../../../shared/widgets/app_media.dart';
import '../../../shared/widgets/slide_media.dart';
import '../../home/data/home_repository.dart';
import '../../home/domain/home_models.dart' show SliderVehicle;
import '../../onboarding/data/onboarding_repository.dart';
import '../../onboarding/domain/onboarding_slide.dart';
import '../domain/account_models.dart';

/// Whether the phone hero currently shows a backdrop photo — the pinned
/// header (drawn outside the hero) reads it to go on-image too.
final heroPhotoOn = ValueNotifier<bool>(false);

/// The server's home-hero backdrop (owner, build 35: «رجّعوا صورة المعرض»):
/// the dashboard 'garage_bg' photo for every car → the 'car_bg' slide for
/// the car's model → the model's shared Background from the guest feed.
///
/// One loader per brand, shared by the phone hero and the wide dashboard
/// card, so both layouts show the same photo.
final class HeroBackdrops extends ChangeNotifier {
  HeroBackdrops._(this.brandKey);

  final String brandKey;

  static final Map<String, HeroBackdrops> _byBrand = {};

  /// The loader for [brandKey] (fetches once, then serves the cache).
  static HeroBackdrops of(String brandKey) =>
      _byBrand.putIfAbsent(brandKey, () => HeroBackdrops._(brandKey).._load());

  /// Tests: forget every loaded brand.
  @visibleForTesting
  static void debugReset() => _byBrand.clear();

  String? _garageBg;
  List<OnboardingSlide> _carBgs = const [];
  List<SliderVehicle> _feed = const [];

  void _load() {
    sl<OnboardingRepository>()
        .fetch(brandKey, placement: 'garage_bg')
        .then((s) {
          _garageBg = s
              .map((x) => x.mediaUrl)
              .where((u) => (u ?? '').trim().isNotEmpty)
              .firstOrNull;
          notifyListeners();
        })
        .catchError((Object _) {});
    sl<OnboardingRepository>()
        .fetch(brandKey, placement: 'car_bg')
        .then((s) {
          _carBgs = s;
          notifyListeners();
        })
        .catchError((Object _) {});
    sl<HomeRepository>()
        .fetch(brandKey)
        .then((feed) {
          _feed = feed?.vehicles ?? const [];
          notifyListeners();
        })
        .catchError((Object _) {});
  }

  /// The backdrop for [car], or null (then the neutral stage is drawn).
  String? forCar(GarageCar car, String lang) {
    final g = _garageBg;
    if (g != null) return g;
    final name = (car.groupEn ?? car.displayName('en')).toLowerCase();
    final hay = '$name ${car.year ?? ''}';
    OnboardingSlide? best;
    for (final s in _carBgs) {
      final key = (s.titleEn ?? '').trim().toLowerCase();
      if (key.isEmpty || (s.mediaUrl ?? '').trim().isEmpty) continue;
      if (hay.contains(key) &&
          (best == null || key.length > (best.titleEn ?? '').trim().length)) {
        best = s;
      }
    }
    if (best != null) return best.mediaUrl;
    return _modelBg(car, lang);
  }

  String? _modelBg(GarageCar car, String lang) {
    if (_feed.isEmpty) return null;
    final gid = (car.productGroupId ?? '').trim();
    var matches = gid.isEmpty
        ? const <SliderVehicle>[]
        : _feed.where((v) => (v.carGroupId ?? '').trim() == gid).toList();
    if (matches.isEmpty) {
      final name = (car.groupEn ?? car.modelEn ?? '').trim().toLowerCase();
      if (name.isNotEmpty) {
        matches = _feed.where((v) {
          final g = v.groupEn.trim().toLowerCase();
          return g.isNotEmpty && (name.contains(g) || g.contains(name));
        }).toList();
      }
    }
    if (matches.isEmpty) return null;
    final y = (car.year ?? '').trim();
    final url =
        matches
            .where((v) => y.isNotEmpty && (v.year ?? '').trim() == y)
            .map((v) => v.background(lang))
            .nonNulls
            .firstOrNull ??
        matches.map((v) => v.background(lang)).nonNulls.firstOrNull;
    return (url ?? '').trim().isEmpty ? null : url;
  }
}

/// The photo full-bleed with the top scrim (MediaInk.scrim 45% → 0) behind
/// the header, so white logos, name and car line pass contrast on any
/// photo. The car is drawn above this layer by the caller.
final class HeroBackdropLayer extends StatelessWidget {
  const HeroBackdropLayer({
    super.key,
    required this.url,
    this.decodeWidth,
    this.bottomScrim = false,
  });

  /// Also darken the foot (the wide card's stage strip sits there).
  final bool bottomScrim;

  final String url;
  final double? decodeWidth;

  /// Scrim strength at the top edge.
  /// The header band (logos, car name, plate, km) sits on a strong scrim
  /// so no text reads against the car: [scrimTop] at the top, holding
  /// [scrimBand] through the title, clear from [bandEnd].
  static const double scrimTop = 0.8;
  static const double scrimBand = 0.62;
  static const double bandEnd = 0.62;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      if (isVideoUrl(url))
        SlideMedia(mediaType: 'video', mediaUrl: url, fit: BoxFit.cover)
      else
        AppMedia(
          kind: MediaKind.backdrop,
          url: url,
          decodeWidth: decodeWidth ?? 420,
        ),
      IgnorePointer(
        child: DecoratedBox(
          key: const ValueKey('hero-backdrop-scrim'),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                MediaInk.scrim.withValues(alpha: scrimTop),
                MediaInk.scrim.withValues(alpha: scrimBand),
                MediaInk.scrim.withValues(alpha: 0),
                if (bottomScrim) MediaInk.scrim.withValues(alpha: 0.6),
              ],
              stops: bottomScrim
                  ? const [0, 0.38, bandEnd, 1]
                  : const [0, 0.38, bandEnd],
            ),
          ),
        ),
      ),
    ],
  );
}
