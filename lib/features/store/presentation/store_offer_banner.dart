import '../../../shared/media/image_dedupe.dart'
    show DistinctMediaBuilder, mediaIdentity;
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design/tokens.dart';
import '../../../core/remote_config/remote_flags.dart';
import '../../../core/theme/theme_factory.dart' show lineStrongOf;
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/app_media.dart';
import '../../../shared/widgets/app_states.dart';
import '../../offers/bloc/offers_cubit.dart';
import '../../offers/domain/offer_models.dart' show SiteOffer;
import '../../offers/domain/offer_time.dart' show OfferDayBuilder;
import '../../offers/presentation/offer_detail_sheet.dart'
    show showOfferDetailSheet;
import '../../offers/presentation/offer_thumb.dart'
    show kOfferImageAspect, kOfferImageMaxWidth;
import '../../settings/bloc/locale_cubit.dart';
import '../../settings/bloc/theme_cubit.dart';

/// How long a slide stays before the banner moves on.
const kStoreBannerInterval = Duration(seconds: 4);

/// The store's offers banner (owner-approved Store_Window): the store's
/// live brand offers as one 16:9 banner under the search — the server
/// artwork is the whole slide (no caption, badge or gradient), one slide
/// at a time, autoplaying and looping, page dots under it. The same offers
/// the old «عروض المتجر» row showed (no new data). Hidden — no gap — with
/// no offers, on an error or with the offers feature off; a 16:9 skeleton
/// while they load.
final class StoreOfferBanner extends StatelessWidget {
  const StoreOfferBanner({super.key, this.padding});

  /// Around the banner (defaults to the page gutter).
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => StoreOfferBannerBody(
    state: context.select((OffersCubit c) => c.state),
    brandDbId: context.select(
      (ThemeCubit c) => c.state.brandKey == 'lexus' ? '2' : '1',
    ),
    lang: context.watch<LocaleCubit>().state.languageCode,
    padding: padding,
  );
}

/// [StoreOfferBanner] for given offers state, brand and language.
@visibleForTesting
final class StoreOfferBannerBody extends StatelessWidget {
  const StoreOfferBannerBody({
    super.key,
    required this.state,
    required this.brandDbId,
    required this.lang,
    this.padding,
  });

  final OffersState state;
  final String brandDbId;
  final String lang;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    if (!RemoteFlags.isOn(RemoteFeature.offers)) return const SizedBox.shrink();
    final pad =
        padding ??
        EdgeInsets.fromLTRB(
          context.rs(16),
          0,
          context.rs(16),
          context.rs(Space.m),
        );
    Widget frame(Widget child) => Padding(
      padding: pad,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kOfferImageMaxWidth),
          child: child,
        ),
      ),
    );
    if (state.status == OffersStatus.loading && state.offers.isEmpty) {
      return frame(
        Shimmer(
          child: AspectRatio(
            aspectRatio: kOfferImageAspect,
            child: SkeletonBox(radius: Radii.media),
          ),
        ),
      );
    }
    if (state.status == OffersStatus.error) return const SizedBox.shrink();
    return OfferDayBuilder(
      builder: (context, now) {
        final offers = distinctBannerOffers(
          state.liveOffers(now).where((o) => o.visibleForBrand(brandDbId)),
          lang,
        ).take(10).toList();
        if (offers.isEmpty) return const SizedBox.shrink();
        // The same artwork uploaded as two files (two offers, one
        // picture) shows once; one slide while the small decodes land.
        return frame(
          DistinctMediaBuilder<SiteOffer>(
            items: offers,
            urlOf: (o) => o.image(lang) ?? o.imageAlt(lang),
            builder: (context, distinct) =>
                StoreOfferSlides(offers: distinct, lang: lang),
          ),
        );
      },
    );
  }
}

/// [offers] once each: a repeated offer id, or a second offer whose
/// artwork is the same picture under another URL ([mediaIdentity]), is
/// dropped; API order is kept. Offers without artwork are kept.
List<SiteOffer> distinctBannerOffers(Iterable<SiteOffer> offers, String lang) {
  final ids = <int>{};
  final pictures = <String>{};
  final out = <SiteOffer>[];
  for (final o in offers) {
    if (!ids.add(o.id)) continue;
    final pic = mediaIdentity(o.image(lang) ?? o.imageAlt(lang));
    if (pic.isNotEmpty && !pictures.add(pic)) continue;
    out.add(o);
  }
  return out;
}

/// The slides and their dots ([offers] non-empty). Autoplay pauses while
/// the user drags, when the page is not the current route or its tab is
/// off stage, when the app is in the background and when the system asks
/// for no animations (a manual swipe still works).
final class StoreOfferSlides extends StatefulWidget {
  const StoreOfferSlides({
    super.key,
    required this.offers,
    required this.lang,
  });

  final List<SiteOffer> offers;
  final String lang;

  @override
  State<StoreOfferSlides> createState() => _StoreOfferSlidesState();
}

final class _StoreOfferSlidesState extends State<StoreOfferSlides>
    with WidgetsBindingObserver {
  final _pages = PageController();
  Timer? _timer;
  int _page = 0;
  bool _dragging = false;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(kStoreBannerInterval, (_) => _tick());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
  }

  bool get _mayAdvance {
    if (!mounted || _dragging || !_foreground) return false;
    if (widget.offers.length < 2) return false;
    if (MediaQuery.disableAnimationsOf(context)) return false;
    if (!TickerMode.of(context)) return false;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return false;
    return _pages.hasClients;
  }

  void _tick() {
    if (!_mayAdvance) return;
    final next = (_page + 1) % widget.offers.length;
    if (next == 0) {
      _pages.jumpToPage(0);
    } else {
      _pages.animateToPage(
        next,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    WidgetsBinding.instance.removeObserver(this);
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = widget.lang;
    final offers = widget.offers;
    final n = offers.length;
    if (_page >= n) _page = 0;
    final slides = AspectRatio(
      aspectRatio: kOfferImageAspect,
      // Boards: the banner's corners are the card radius (20).
      child: ClipRRect(
        borderRadius: Corners.card,
        child: NotificationListener<ScrollNotification>(
          onNotification: (note) {
            if (note is ScrollStartNotification && note.dragDetails != null) {
              _dragging = true;
            } else if (note is ScrollEndNotification) {
              _dragging = false;
            }
            return false;
          },
          child: PageView.builder(
            key: const ValueKey('store-offer-banner'),
            controller: _pages,
            itemCount: n,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (context, i) {
              final o = offers[i];
              final image = o.image(lang);
              return Semantics(
                button: true,
                label: t.storeOfferSlideA11y(i + 1, n, o.title(lang)),
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () =>
                      showOfferDetailSheet(context, o.slug, image: image),
                  // The artwork is the slide: no caption, badge or scrim.
                  child: AppMedia(
                    kind: MediaKind.offerCover,
                    url: image,
                    altUrl: o.imageAlt(lang),
                    radius: 0,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
    if (n < 2) return slides;
    final line = lineStrongOf(scheme);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        slides,
        // Boards: a fixed 10 pt gap to the dots (not window-scaled).
        const SizedBox(height: 10),
        // One dot per offer; the current one wider, in the brand colour.
        ExcludeSemantics(
          child: Row(
            key: const ValueKey('store-offer-dots'),
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < n; i++)
                AnimatedContainer(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  // Boards: 7 pt dots, the current one 22 wide (fixed).
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _page ? 22 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: i == _page ? scheme.primary : line,
                    borderRadius: Corners.pill,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
