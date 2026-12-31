import '../../../shared/widgets/condensed_list.dart' show CollapsibleSection;
import '../../../shared/navigation/shell_nav.dart' show ShellNav;
import '../../../shared/layout/text_lines.dart';
import '../../../core/theme/app_palette.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../core/utils/bidi.dart' show metaLine;
import '../../../shared/widgets/action_pair.dart' show FirstFitLabel;
import '../../../shared/widgets/board_checkbox.dart';
import 'package:flutter/semantics.dart';
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/di/injector.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/layout/fold_layout.dart';
import '../../../shared/widgets/car_benefits.dart';
import '../../../shared/navigation/sheet_routes.dart';
import '../../home/domain/home_models.dart';
import '../../vehicles/presentation/model_sheet.dart' show openModelSheet;
import '../../../shared/data/car_signals.dart';
import '../../vehicles/domain/key_specs.dart';
import '../../vehicles/domain/specs_matrix.dart' show buildSpecsMatrix;
import '../../vehicles/presentation/widgets/car_specs.dart';
import '../../../shared/data/lowest_monthly.dart';
import '../../../shared/widgets/price_pair.dart';
import '../../home/presentation/widgets/home_bits.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../../settings/bloc/theme_cubit.dart';
import '../../cart/bloc/cart_cubit.dart';
import '../../cart/domain/cart_item.dart';
import '../bloc/car_sheet_cubit.dart';
import '../bloc/online_store_cubit.dart' show OnlineStoreState;
import '../../vehicles/domain/car_category.dart';
import '../../vehicles/presentation/widgets/car_page.dart';
import '../../vehicles/presentation/widgets/car_finance_card.dart';
import '../domain/online_store_models.dart' show BankOffer;
import '../bloc/collections_cubits.dart' show FavoritesCubit;
import 'widgets/method_forms.dart';
import '../../../shared/motion/bump_on_change.dart';
import '../../../shared/motion/haptic_theme.dart';
import '../../../shared/motion/fly_to_cart.dart';
import '../../../shared/motion/car_hero.dart';
import '../../../shared/motion/motion_tokens.dart';
import '../../../shared/share/platform_share.dart';
import '../../../shared/share/site_links.dart';
import '../../../core/analytics/funnel_events.dart';
import '../../../core/design/tokens.dart';

/// Opens the purchase bottom sheet for a car — NZ-style sheet (92% height,
/// 300ms slide) with the card image flying in via Hero.
///
/// [heroTag] is the tapped card's [CarHero] tag (screen-scoped, see
/// [carHeroTag]); callers without one keep the legacy `car-<slug>` tag.
///
/// [color] preselects that paint; [buyNow] opens straight on the purchase
/// steps («كيف تود شراء هذه السيارة؟») for this unit — the model page's
/// «اشترِ الآن», so the customer never detours through the store list.
Future<void> openCarSheet(
  BuildContext context,
  OnlineVehicle vehicle, {
  String? heroTag,
  CarColor? color,
  bool buyNow = false,
}) {
  CarSheetCubit cubit(BuildContext _, String brandKey) {
    final c = CarSheetCubit(sl(), vehicle, brandKey: brandKey);
    if (color != null) c.selectColor(color);
    if (buyNow) c.goToMethods();
    return c;
  }

  FunnelEvents.carView(
    context,
    kind: 'online',
    slug: vehicle.slug,
    model: vehicle.groupEn,
    year: vehicle.year,
  );
  final brandKey = context.read<ThemeCubit>().state.brandKey;
  // The stage photo starts decoding now so it is ready when the hero lands.
  precacheCarImage(context, vehicle.image, MediaQuery.sizeOf(context).width);
  final tag = heroTag ?? 'car-${vehicle.slug}';
  // Fold_OnlineCar: an open foldable shows the car as a two-pane page
  // inside the shell (bottom bar stays), not a sheet. Duo_Inner_OnlineCar:
  // beside the app's own column the car is a full page too (column stays).
  // iPad_OnlineCar: beside the iPad's side navigation the car is a full
  // two-column page too, not a centred card.
  final iPadPage =
      (ShellNav.kindOf(context)?.isSide ?? false) &&
      !ShellNav.appColumnOf(context) &&
      MediaQuery.sizeOf(context).width >= 760;
  if (isFoldOpen(context) || ShellNav.appColumnOf(context) || iPadPage) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (c) => cubit(c, brandKey),
          child: Scaffold(
            body: SafeArea(
              bottom: false,
              child: CarSheet(vehicle: vehicle, heroTag: tag, page: true),
            ),
          ),
        ),
      ),
    );
  }
  // Phone boards (OnlineCar, BuyReserve, BuyDeposit, BuyCallback,
  // CallbackSent): a full page over the tab bar. «كيف تود شراء هذه
  // السيارة؟» (CarHowToBuy) still rises as a sheet over it.
  if (carOpensAsPage(context)) {
    return Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        // Duo_Half_Book_OnlineCar: the car page spans the book (two
        // columns split at the crease by the page's own width).
        builder: (_) => BlocProvider(
          create: (c) => cubit(c, brandKey),
          child: Scaffold(
            body: CarSheet(vehicle: vehicle, heroTag: tag, page: true),
          ),
        ),
      ),
    );
  }
  return showHeroBottomSheet(
    context,
    // MOTION_V49 #10: shared-element open (420 ms, body rises 8 px).
    sharedElement: true,
    // Principle 8: ≥ 600 wide and flat, a centred card ≤ 640 wide
    // (the Hero still flies into it); phones keep the bottom sheet.
    centredOnWide: true,
    // Phone boards (OnlineCar, CarHowToBuy, BuyReserve…): the sheet leaves
    // only a thin strip of the dimmed store on top.
    heightFactor: MediaQuery.sizeOf(context).width < 600 ? 0.94 : 0.8,
    builder: (_) => BlocProvider(
      create: (c) => cubit(c, brandKey),
      child: CarSheet(vehicle: vehicle, heroTag: tag),
    ),
  );
}

/// Whether the car opens as a full page (phones: width < 600, folds
/// excluded — an open fold has its own two-pane page) instead of a sheet.
bool carOpensAsPage(BuildContext context) =>
    !isFoldOpen(context) && opensAsPhonePage(context);

final class CarSheet extends StatelessWidget {
  const CarSheet({
    super.key,
    required this.vehicle,
    this.heroTag,
    this.page = false,
  });

  final OnlineVehicle vehicle;

  /// Shown as a page (open foldable), not a sheet: no grabber.
  final bool page;

  /// Shared-element tag of the stage image; null when embedded (iPad pane).
  final String? heroTag;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CarSheetCubit>().state;
    // The car shown NOW: [vehicle] is the one this page opened on; a trim
    // switch changes it in place in the cubit (CarSheetCubit.switchTrim).
    final vehicle = context.read<CarSheetCubit>().vehicle;
    final m = MotionTheme.of(context);
    // Phone page: the overview runs under the status bar (its stage pads
    // itself), the purchase steps sit below it, and «كيف تود الشراء»
    // rises as a sheet over the car instead of replacing it.
    final phonePage = page && carOpensAsPage(context);
    final methodsOpen = phonePage && state.page == SheetPage.methods;
    final shown = methodsOpen ? SheetPage.overview : state.page;
    Widget step(Widget child) => phonePage && shown != SheetPage.overview
        ? SafeArea(bottom: false, child: child)
        : child;
    final column = Column(
      children: [
        // iPad pane (embedded, no hero tag): no grabber.
        if (heroTag != null && !page) const SheetHandle(),
        Expanded(
          child: AnimatedSwitcher(
            duration: m.base,
            switchInCurve: m.standard,
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.04, 0),
                  end: Offset.zero,
                ).animate(anim),
                child: child,
              ),
            ),
            child: step(switch (shown) {
              SheetPage.overview => _Overview(
                key: const ValueKey('overview'),
                vehicle: vehicle,
                heroTag: heroTag,
                page: phonePage,
              ),
              SheetPage.methods => _MethodsPage(
                key: const ValueKey('methods'),
                vehicle: vehicle,
              ),
              SheetPage.form => MethodFormPage(
                key: const ValueKey('form'),
                vehicle: vehicle,
              ),
              SheetPage.success => SheetSuccess(
                key: const ValueKey('success'),
                vehicle: vehicle,
              ),
            }),
          ),
        ),
      ],
    );
    // The scope pairs the stage photo with the header's add button for the
    // cart flight (one per car page / iPad pane).
    if (!phonePage) return FlyToCartScope(child: column);
    final cubit = context.read<CarSheetCubit>();
    return FlyToCartScope(
      child: PopScope(
      // System back closes the methods sheet first, like its scrim.
      canPop: !methodsOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && methodsOpen) cubit.backToOverview();
      },
      child: Stack(
        children: [
          Positioned.fill(child: column),
          Positioned.fill(
            child: _MethodsSheetOverlay(
              open: methodsOpen,
              onDismiss: cubit.backToOverview,
              child: _MethodsPage(vehicle: vehicle),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

/// Phone page: «كيف تود شراء هذه السيارة؟» (CarHowToBuy board) as a sheet
/// over the car page — dimmed page above, rounded top, grabber — sliding
/// up when [open]; a tap on the dim closes it ([onDismiss]).
final class _MethodsSheetOverlay extends StatelessWidget {
  const _MethodsSheetOverlay({
    required this.open,
    required this.onDismiss,
    required this.child,
  });

  final bool open;
  final VoidCallback onDismiss;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final m = MotionTheme.of(context);
    return IgnorePointer(
      ignoring: !open,
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedOpacity(
              opacity: open ? 1 : 0,
              duration: m.base,
              child: Semantics(
                label: MaterialLocalizations.of(
                  context,
                ).modalBarrierDismissLabel,
                button: true,
                child: GestureDetector(
                  onTap: onDismiss,
                  child: ColoredBox(
                    color: MediaInk.scrim.withValues(alpha: 0.55),
                  ),
                ),
              ),
            ),
          ),
          AnimatedSlide(
            offset: open ? Offset.zero : const Offset(0, 1),
            duration: m.base,
            curve: m.standard,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                // Same height as the phone car sheet it replaces.
                heightFactor: 0.94,
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                  child: Material(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    child: SafeArea(
                      top: false,
                      child: Column(
                        children: [
                          const SheetHandle(),
                          // Built only while open: nothing to read or
                          // focus behind the page when closed.
                          Expanded(child: open ? child : const SizedBox()),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sheet top bar: back chevron + centered title + trailing dots.
final class SheetTopBar extends StatelessWidget {
  const SheetTopBar({
    super.key,
    required this.title,
    required this.onBack,
    this.trailing,
  });

  final String title;
  final VoidCallback onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.rs(10)),
      child: Row(
        children: [
          IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: onBack,
            // CarHowToBuy board: a plain chevron (no round button).
            style: IconButton.styleFrom(fixedSize: const Size(44, 44)),
            icon: Icon(
              Icons.chevron_left_rounded,
              size: IconSizes.l,
              color: scheme.onSurface,
            ),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: context.lines(1),
              overflow: context.clip,
              style: TextStyle(
                fontSize: context.rf(TypeScale.title),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          trailing ?? const SizedBox(width: 48),
        ],
      ),
    );
  }
}

/* ───────────── Overview — THE car page (car_page.dart) ───────────── */

/// The online car page: the one [CarPage] journey shared with the model
/// page (OnlineCar_Full order — stage + colours, benefits strip, this
/// car's real photos, name, trims, price, availability, benefits, specs,
/// sticky bar). The purchase methods open from the bar's action.
final class _Overview extends StatefulWidget {
  const _Overview({
    super.key,
    required this.vehicle,
    this.heroTag,
    this.page = false,
  });

  final OnlineVehicle vehicle;
  final String? heroTag;

  /// Phone page (OnlineCar board): the stage runs up under the status bar.
  final bool page;

  @override
  State<_Overview> createState() => _OverviewState();
}

final class _OverviewState extends State<_Overview> {
  OnlineVehicle get vehicle => widget.vehicle;
  Future<HomeFeed?>? _feed;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _warmColours();
    if (_feed == null) {
      try {
        _feed = carFeed(context.read<ThemeCubit>().state.brandKey);
      } catch (_) {
        // No injector (tests, previews): no trims / model link.
        _feed = Future.value();
      }
    }
  }

  /// A trim switch keeps this state (scroll, viewer) and swaps the car:
  /// warm the new car's colours too.
  @override
  void didUpdateWidget(_Overview old) {
    super.didUpdateWidget(old);
    if (old.vehicle.slug != widget.vehicle.slug) _warmColours();
  }

  /// MOTION_V49 #11: warm every colour's swatch and stage photo so a paint
  /// change never flashes an empty frame.
  void _warmColours() {
    final width = MediaQuery.sizeOf(context).width;
    for (final c in vehicle.uniqueColors) {
      precacheCarImage(context, c.image, 30);
      precacheCarImage(
        context,
        context.read<CarSheetCubit>().state.photoFor(
          vehicle,
          c,
          context.read<LocaleCubit>().state.languageCode,
        ),
        width,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<HomeFeed?>(
      future: _feed,
      builder: (context, snap) => _page(context, snap.data),
    );
  }

  Widget _page(BuildContext context, HomeFeed? feed) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<CarSheetCubit>();
    final state = context.watch<CarSheetCubit>().state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;
    final detail = state.detail;
    final foldOpen = isFoldOpen(context);
    final compact = !foldOpen && MediaQuery.sizeOf(context).width < 600;
    // iPad_StoreOnline pane (no hero tag): the list has back / heart.
    final embedded = widget.heroTag == null;

    // Board Specs: «المواصفات · <car>» — the trim chips, the headline
    // specs, the grouped specs with search and «قارن الفئات», the car's
    // sticky bar (assigned below, once built).
    late final Widget specsBar;
    late final Widget? specsPageTrims;
    late final Widget specsPageKeySpecs;
    late final List<SpecGroup> specsGroups;
    late final VoidCallback? openCompare;
    void openSpecs() => Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        settings: const RouteSettings(name: carSpecsRouteName),
        builder: (page) => Scaffold(
          appBar: AppBar(
            title: Text(
              '${t.tabSpecs} · ${vehicle.name(lang)}',
              style: TextStyle(
                fontSize: page.rf(TypeScale.title),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          body: ListView(
            padding: EdgeInsets.fromLTRB(
              page.rs(Space.l),
              page.rs(Space.s),
              page.rs(Space.l),
              page.rs(Space.xxl),
            ),
            children: [
              ?specsPageTrims,
              specsPageKeySpecs,
              SizedBox(height: page.rs(Space.l)),
              CarFullSpecs(
                groups: specsGroups,
                onCompare: openCompare,
                search: true,
              ),
            ],
          ),
          bottomNavigationBar: specsBar,
        ),
      ),
    );

    // ── 1. stage + colours ──
    final colors = vehicle.uniqueColors;
    final colorIndex = colors
        .indexWhere((c) => c.exteriorCode == state.color?.exteriorCode)
        .clamp(0, colors.isEmpty ? 0 : colors.length - 1);
    final modelPhotos = state.modelPhotos(vehicle, lang);
    final stagePhoto = state.photoFor(vehicle, state.color, lang);
    final top = embedded
        ? null
        : Row(
            children: [
              CarStageButton(
                icon: Icons.chevron_left_rounded,
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onTap: () => Navigator.of(context).maybePop(),
              ),
              const Spacer(),
              // The cart stays one tap away (the board's sticky bar has
              // only the CTA): a 44-pt round button beside share.
              if (state.detail?.buyOnline ?? true) ...[
                _CartButton(vehicle: vehicle, round: true),
                SizedBox(width: context.rs(Space.s + 2)),
              ],
              Builder(
                builder: (button) => CarStageButton(
                  icon: Icons.ios_share_rounded,
                  tooltip: t.modelShare,
                  onTap: () => shareLink(
                    button,
                    title: '${vehicle.name(lang)} ${vehicle.year ?? ''}'.trim(),
                    url: onlineCarUrl(
                      context.read<ThemeCubit>().state.brandKey,
                      vehicle.slug,
                    ),
                  ),
                ),
              ),
              if ((vehicle.slug ?? '').isNotEmpty) ...[
                SizedBox(width: context.rs(Space.s + 2)),
                Builder(
                  builder: (context) {
                    final slug = vehicle.slug!;
                    final fav = context.select(
                      (FavoritesCubit c) => c.state.contains(slug),
                    );
                    // Heart pop when it fills (the toggle fires the haptic).
                    return BumpOnChange(
                      value: fav ? 1 : 0,
                      scale: 1.2,
                      child: CarStageButton(
                        icon: fav
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        iconColor: scheme.primary,
                        tooltip: fav ? t.a11yRemoveFavorite : t.pfFavorites,
                        selected: fav,
                        onTap: () =>
                            context.read<FavoritesCubit>().toggle(slug),
                      ),
                    );
                  },
                ),
              ],
            ],
          );
    // Colour sync: the chosen colour's photos first, then the interior
    // gallery photos (no other colour's photos); each
    // grouped by what the data says it is (colour photo / gallery type).
    final code = state.color?.exteriorCode;
    final colourUrls = {
      for (final ci in state.colorImages)
        if ((ci.imageUrl ?? '').isNotEmpty) ci.imageUrl!.trim(): ci.colorCode,
    };
    final galleryType = {
      for (final g in state.gallery)
        if ((g.image ?? '').isNotEmpty) g.image!.trim(): g.type,
    };
    // A gallery photo the data types as the cabin (colour-neutral).
    bool interior(String u) =>
        !colourUrls.containsKey(u) &&
        galleryGroupLabel(t, galleryType[u]) == t.galGroupInterior;
    final stagePhotos = code == null
        ? <String>[?stagePhoto, for (final u in modelPhotos) if (u != stagePhoto) u]
        : <String>[
            ?stagePhoto,
            // Owner 2026-12-03: a stock car in one paint shows only that
            // paint's photos and the interior — no other colour, and no
            // exterior gallery shot (they are often another paint).
            for (final u in modelPhotos)
              if (u != stagePhoto && colourUrls[u] == code) u,
            for (final u in modelPhotos)
              if (u != stagePhoto && interior(u)) u,
          ];
    final stageGroups = [
      for (final u in stagePhotos)
        colourUrls.containsKey(u)
            ? t.galColorsTab
            : galleryGroupLabel(
                t,
                galleryType[u],
                modelName: vehicle.name(lang),
              ),
    ];
    final gallery = CarGalleryStage(
      photos: stagePhotos,
      groups: stageGroups.any((g) => g != null) ? stageGroups : null,
      height: context.rs(compact ? 250 : 290),
      topInset: widget.page && !foldOpen
          ? MediaQuery.paddingOf(context).top
          : 0,
      top: top,
      // MOTION_V49 #10 lands here; #11 crossfades the photo (keyed by the
      // colour) inside the hero, never a wipe.
      // The stage photo flies into the cart on «أضف للسلة» (FlyToCart).
      // Outside the hero: the flight shuttle must not copy a GlobalKey.
      stage: FlyToCartSource(
        child: CarHero(
          tag: widget.heroTag,
          child: CarStagePhoto(url: stagePhoto),
        ),
      ),
    );
    final swatches = colors.isEmpty
        ? null
        : CarSwatchBar(
            colors: colors,
            selected: colorIndex,
            onSelect: (i) => cubit.selectColor(colors[i]),
            caption: t.cpColorInPrice,
            lang: lang,
          );

    // ── 3. this car's real photos (car-images feed by product + SN;
    // fallback: the stock detail) — after the detail and the feed land.
    // Feed not served and no stock photo → no section (the OnlineCar
    // board): «ستتوفر صور السيارة قريبًا» only where the feed can keep it ──
    // Shown as soon as the stock detail (its chassis) and the feed answer —
    // never after the bank offers, which can take ~20 s (the section used
    // to wait for them). The detail fallback also needs the model photos
    // (to tell this car's own photos from them).
    final carImages = state.carImages;
    final realPhotos =
        !state.detailLoaded ||
            carImages == null ||
            (!carImages.available &&
                (!state.photosLoaded || state.realPhotos(vehicle).isEmpty))
        ? null
        : CarRealPhotosSection(
            real: state.realPhotos(vehicle),
            // The same colour-true set as the strip.
            model: stagePhotos,
            stockNumber: detail?.sn,
            carLabel: metaLine([
              '${vehicle.name(lang)} ${vehicle.year ?? ''}'.trim(),
              vehicle.subtitle(lang).trim(),
            ]),
            sets: [
              for (final g in state.realPhotoSets(vehicle))
                (
                  sn: g.sn,
                  color: carRealColorOf(g.colorId, vehicle.colors),
                  images: g.images,
                ),
            ],
          );

    // ── 4/5/7. name, sibling trims, stock ──
    final siblings = _trimSiblings(vehicle, feed?.onlineVehicles ?? const []);
    final model = modelOfOnline(vehicle, feed?.vehicles ?? const []);
    final subtitle = metaLine([
      if ((model?.category ?? '').isNotEmpty)
        carCategoryLabel(t, model!.category!),
      if (OnlineStoreState.isHybrid(vehicle)) t.catHybrid,
      if (siblings.length < 2) vehicle.subtitle(lang).trim(),
      (vehicle.year ?? '').trim(),
    ]);
    // «عن الموديل»: the model description (stock detail, else the
    // catalogue model) + the model's full page when matched.
    final about = [
      detail?.description(lang) ?? '',
      model?.description(lang) ?? '',
    ].firstWhere((s) => s.isNotEmpty, orElse: () => '');
    final title = CarPageTitle(
      name: vehicle.name(lang),
      subtitle: subtitle,
      trailing: model == null && about.isEmpty
          ? null
          : CarPageLink(
              key: const ValueKey('car-about-link'),
              label: t.carAboutModel,
              onTap: () => showCarAboutSheet(
                context,
                name: '${vehicle.name(lang)} ${vehicle.year ?? ''}'.trim(),
                description: about,
                onOpenModel: model == null
                    ? null
                    : () => openModelSheet(context, model),
              ),
            ),
    );
    final trims = siblings.length < 2
        ? null
        : CarTrimChips(
            trims: [
              for (final s in siblings)
                (
                  label: s.car.subtitle(lang).trim().isEmpty
                      ? (s.car.year ?? '')
                      : s.car.subtitle(lang).trim(),
                  // Stock cars sell online at their own price.
                  price: onlineUnitPrice(s.car),
                  finance: FinanceCarKey.online(s.car),
                  selected: _sameTrim(s.car, vehicle),
                  onTap: () => _switchTo(context, s.car),
                ),
            ],
          );
    specsPageTrims = siblings.length < 2
        ? null
        : CarTrimChips(
            trims: [
              for (final s in siblings)
                (
                  label: s.car.subtitle(lang).trim().isEmpty
                      ? (s.car.year ?? '')
                      : s.car.subtitle(lang).trim(),
                  price: onlineUnitPrice(s.car),
                  finance: FinanceCarKey.online(s.car),
                  selected: _sameTrim(s.car, vehicle),
                  onTap: () {
                    Navigator.of(context, rootNavigator: true).pop();
                    _switchTo(context, s.car);
                  },
                ),
            ],
          );
    final mine = siblings.where((s) => _sameTrim(s.car, vehicle));
    final stock = mine.isEmpty ? 1 : mine.first.count;
    final online = detail?.buyOnline ?? true;
    final availability = CarAvailabilityLine(
      text: online ? t.carOnlineStock(stock) : t.cpNotOnline,
      available: online,
    );

    // ── 6. price: buyable online → the price the checkout charges (one
    // story with «متوفر أونلاين» and «اشترِ الآن»); showroom only → the
    // listed price when shown, else on request ──
    final price = online
        ? onlineUnitPrice(vehicle)
        : (vehicle.showPrice ? vehicle.minPrice : null);
    final financeKey = FinanceCarKey.online(vehicle).withPrice(price);
    final priceBlock = LowestMonthlyBuilder(
      builder: (context, s) => CarPriceBlock(
        price: price,
        finance: financeKey,
        lowest: price == null
            ? null
            : carLowestMonthly(s, vehicle, state.banks),
        onRequestNote: online ? t.cpOnlineNoPrice : t.cpShowroomOnly,
        // The online-purchase line: the deposit the wizard charges (the
        // same reservation-settings source), never the finance minimum.
        reservationDeposit: online
            ? context.read<CarSheetCubit>().downPayment
            : null,
        monthlyRow: false,
      ),
    );
    // Board OnlineCar `.cfg-fin`: the inline calculator after the specs; a
    // car with no price gets the general calculator (price typed).
    final financeCard = LowestMonthlyBuilder(
      builder: (context, s) => CarFinanceCard(
        finance: financeKey,
        lowest: price == null
            ? null
            : carLowestMonthly(s, vehicle, state.banks),
      ),
    );

    // ── 6b/9. specs: this unit's headline specs under the price, its full
    // specs grouped as the data sends them, «قارن الفئات» across the
    // model's trims (equipments of every trim) ──
    final keySpecs = CarKeySpecs(
      specs: keySpecsOf(
        lines: trimSpecLines(state.specs, null, lang),
        hp: detail?.hp,
        cylinders: detail?.cylinders,
        seats: detail?.seatsNumber,
        fuel: detail?.petrol,
        hybrid: OnlineStoreState.isHybrid(vehicle),
        hybridLabel: t.catHybrid,
        cylindersLabel: t.ksCylinders,
      ),
    );
    final groups = specGroupsFor(buildSpecsMatrix(state.specs, lang), null);
    final allMatrix = buildSpecsMatrix(state.allSpecs, lang);
    final compareTrims = <({String slug, String name})>[];
    for (final r in state.allSpecs) {
      final slug = (r.trimSlug ?? '').trim();
      if (slug.isEmpty || compareTrims.any((x) => x.slug == slug)) continue;
      final name = (r.trimName ?? '').trim();
      compareTrims.add((slug: slug, name: name.isEmpty ? slug : name));
    }
    final online0 = feed?.onlineVehicles ?? const <OnlineVehicle>[];
    final comparePrices = <String, double?>{
      for (final x in compareTrims)
        for (final o in online0)
          if (o.slug == x.slug) x.slug: onlineUnitPrice(o),
    };
    specsPageKeySpecs = keySpecs;
    specsGroups = groups;
    openCompare = compareTrims.length < 2
        ? null
        : () => showTrimCompareSheet(
            context,
            sections: allMatrix,
            trims: compareTrims,
            carName: vehicle.name(lang),
            // Board TrimCompare: each trim's price under its name and in
            // the «السعر» row; a trim the store does not sell online shows
            // «السعر عند الطلب» (never an invented figure).
            prices: comparePrices.isEmpty
                ? const {}
                : {for (final x in compareTrims) x.slug: comparePrices[x.slug]},
            bottom: specsBar,
          );
    final specs = groups.isEmpty
        ? null
        : CarFullSpecs(
            groups: groups,
            onCompare: openCompare,
            // The specs page with its trim segments and the buy action.
            trailing: Align(
              alignment: AlignmentDirectional.centerStart,
              child: CarPageLink(label: t.specsShowAll, onTap: openSpecs),
            ),
          );

    // ── sticky bar: price + monthly + «احجز أونلاين» (→ how to buy) ──
    // On the specs / compare pages the CTA first returns to the car page.
    Widget barOf({bool fromPage = false}) => LowestMonthlyBuilder(
      builder: (context, s) => CarStickyBar(
        price: price,
        finance: financeKey,
        lowest: price == null
            ? null
            : carLowestMonthly(s, vehicle, state.banks),
        onRequestNote: online ? t.cpBuyOnlineSub : t.cpNotOnline,
        // Owner rule: «اشترِ الآن» only beside a real price; a car with
        // no price shows the contact action instead.
        ctaLabel: online && price != null ? t.cpBuyNow : t.csNextCallback,
        onCta: () {
          if (fromPage) {
            Navigator.of(context, rootNavigator: true).popUntil(
              (r) => !carSpecsRoutes.contains(r.settings.name),
            );
          }
          // r31 #28: the buy step needs the real settings (deposit,
          // cities) — never defaults; reload and say so.
          if (state.loadFailed) {
            ScaffoldMessenger.maybeOf(context)?.showSnackBar(
              SnackBar(
                content: Text(t.stateErrorTitle),
                action: SnackBarAction(
                  label: t.stateRetry,
                  onPressed: cubit.retryLoad,
                ),
              ),
            );
            cubit.retryLoad();
            return;
          }
          if (!online || price == null) {
            cubit.selectMethod(PurchaseMethod.contact);
          }
          cubit.goToMethods();
        },
        // Board OnlineCar: the sticky bar holds only the price and the CTA;
        // «أضف للسلة» moved to the stage header (round button).
      ),
    );
    final bar = barOf();
    specsBar = barOf(fromPage: true);

    // Open fold, or a page / iPad pane ≥ 760 wide (iPad_OnlineCar): two
    // columns — decided by the space the page really gets.
    return LayoutBuilder(
      builder: (context, box) {
        final twoPane = foldOpen || box.maxWidth >= 760;
        return CarPage(
          twoPane: twoPane,
          gallery: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: pageStageColors(context),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [gallery, ?swatches],
            ),
          ),
          // Boards OnlineCar / ModelDetail_Stock: the title goes straight to the
          // trim chips — the car's offers are listed under «عروض الشراء».
          realPhotos: realPhotos,
          title: title,
          trims: trims,
          price: priceBlock,
          keySpecs: keySpecs,
          availability: availability,
          benefits: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CarBenefitsSection(
            type: vehicle.type,
            groupId: vehicle.carGroupId,
            brandId: vehicle.brandId,
        year: vehicle.year,
            lang: lang,
          ),
          CarGeneralOffers(lang: lang),
        ],
      ),
          specs: specs,
          // Owner 11-09: the calculator is one row (the sticky bar
      // already carries the monthly); it opens in place.
      finance: CollapsibleSection(
        key: const ValueKey('car-finance-collapsible'),
        title: AppLocalizations.of(context).fhCalcTitle,
        titleStyle: TextStyle(
          fontSize: context.rf(TypeScale.bodyLarge),
          fontWeight: FontWeight.w800,
        ),
        child: financeCard,
      ),
          bar: bar,
        );
      },
    );
  }
}

/// One trim among the online stock of this model: a representative car
/// and how many stock cars share that trim.
typedef _TrimSibling = ({OnlineVehicle car, int count});

/// The same trim: same ERP product, else the same trim description.
bool _sameTrim(OnlineVehicle a, OnlineVehicle b) {
  final pa = (a.productId ?? '').trim(), pb = (b.productId ?? '').trim();
  if (pa.isNotEmpty && pb.isNotEmpty) return pa == pb;
  return a.slug == b.slug;
}

/// The online stock of [car]'s model (same group + year), one entry per
/// trim (this car stands for its own trim), cheapest first.
List<_TrimSibling> _trimSiblings(
  OnlineVehicle car,
  List<OnlineVehicle> online,
) {
  final g = (car.carGroupId ?? '').trim();
  final y = (car.year ?? '').trim();
  final same = g.isEmpty
      ? [car]
      : [
          for (final v in online)
            if ((v.carGroupId ?? '').trim() == g &&
                (y.isEmpty || (v.year ?? '').trim() == y))
              v,
        ];
  if (!same.any((v) => v.slug == car.slug)) same.add(car);
  final out = <_TrimSibling>[];
  for (final v in same) {
    final i = out.indexWhere((s) => _sameTrim(s.car, v));
    if (i < 0) {
      out.add((car: v, count: 1));
    } else {
      final keep = _sameTrim(v, car) && v.slug == car.slug ? v : out[i].car;
      out[i] = (car: keep, count: out[i].count + 1);
    }
  }
  out.sort(
    (a, b) => (a.car.minPrice ?? double.infinity).compareTo(
      b.car.minPrice ?? double.infinity,
    ),
  );
  return out;
}

/// Shows [other] (a sibling trim) in place: the same page and route, only
/// the car's data changes (CarSheetCubit.switchTrim). It used to replace
/// the whole route, so every trim tap slid a new page in (owner
/// 2026-11-07: «عايز بس الداتا تتغير»). Works the same in a sheet, a phone
/// page, an iPad pane and a fold.
void _switchTo(BuildContext context, OnlineVehicle other) {
  final cubit = context.read<CarSheetCubit>();
  if (_sameTrim(other, cubit.vehicle)) return;
  cubit.switchTrim(other);
}

/* ───────────── Methods page — the website's three-way checkout ───────────── */

/// The website's OnlineCheckout method picker, 1:1: three selectable cards
/// (Quick reservation — BEST CHOICE, down payment + "Refundable"; Apply for
/// finance — FREE; Request a callback — FREE) each with its benefit bullet
/// list, then the T&C checkbox (tappable policy links) and Continue. Cars not
/// buyable online collapse to the callback card only, like the website.
final class _MethodsPage extends StatelessWidget {
  const _MethodsPage({super.key, required this.vehicle});

  final OnlineVehicle vehicle;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<CarSheetCubit>();
    final state = context.watch<CarSheetCubit>().state;
    final scheme = Theme.of(context).colorScheme;

    // Website: cars NOT available online only offer the callback method.
    final availableOnline = state.detail?.buyOnline ?? true;
    if (!availableOnline && state.method != PurchaseMethod.contact) {
      // Keep the cubit selection legal for the collapsed card set.
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => cubit.selectMethod(PurchaseMethod.contact),
      );
    }

    final downPayment = Text.rich(
      TextSpan(
        children: [
          TextSpan(
            children: [
              riyalSpan(
                fontSize: context.rf(TypeScale.label),
                color: scheme.onSurface,
              ),
              TextSpan(text: formatPrice(cubit.downPayment)),
            ],
          ),
          TextSpan(
            text: '\n${t.methodRefundable}',
            style: TextStyle(
              fontSize: context.rf(9.5),
              // Board: the «مستردة» caption is grey regular.
              fontWeight: FontWeight.w400,
              fontStyle: FontStyle.normal,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      textAlign: TextAlign.end,
      textDirection: TextDirection.ltr,
      style: TextStyle(
        fontSize: context.rf(TypeScale.label),
        fontWeight: FontWeight.w800,
        fontStyle: FontStyle.normal,
        color: scheme.onSurface,
      ),
    );

    Widget free() => _FreeBadge(text: t.methodFree);
    // BuyCar_Method: cash with a deposit is step 1 of the 4-step flow.
    final cashStep = state.method == PurchaseMethod.reserve && availableOnline;
    final guest = context.select(
      (AuthBloc b) => b.state.status != AuthStatus.authenticated,
    );

    return Column(
      children: [
        // BuyCar_Method: «اشترِ هذه السيارة», step 1 of 4.
        SheetTopBar(title: t.wzTitle, onBack: cubit.backToOverview),
        if (availableOnline) WizardStepper(step: 1, label: t.wzStepCar),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              context.rs(16),
              context.rs(8),
              context.rs(16),
              context.rs(16),
            ),
            children: [
              // CarHowToBuy: the car being bought sits under the title.
              Padding(
                padding: EdgeInsets.only(bottom: context.rs(4)),
                child: SheetCarCard(
                  vehicle: vehicle,
                  color: state.color,
                  inShowroom: !availableOnline,
                  margin: EdgeInsets.only(bottom: context.rs(8)),
                ),
              ),
              // CarHowToBuyContact: why only the callback is offered.
              if (!availableOnline)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    context.rs(4),
                    0,
                    context.rs(4),
                    context.rs(12),
                  ),
                  child: Text(
                    t.methodsNotOnline,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.label),
                      height: 1.6,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              if (availableOnline) ...[
                MethodCard(
                  method: PurchaseMethod.reserve,
                  selected: state.method == PurchaseMethod.reserve,
                  title: t.wzCash,
                  badge: t.methodReserveBadge,
                  // Signed-in buyers don't need the «requires sign-in» tag.
                  authBadge: guest ? t.methodNeedsSignIn : null,
                  price: downPayment,
                  bullets: state.method == PurchaseMethod.reserve
                      ? [
                          t.methodReserveB1,
                          t.methodReserveB2,
                          t.methodReserveB3,
                        ]
                      : const [],
                  onTap: () => cubit.selectMethod(PurchaseMethod.reserve),
                ),
                MethodCard(
                  method: PurchaseMethod.finance,
                  selected: state.method == PurchaseMethod.finance,
                  title: t.wzFinance,
                  price: free(),
                  // BuyCar_Method: unselected methods are compact rows.
                  bullets: state.method == PurchaseMethod.finance
                      ? [
                          t.methodFinanceB1,
                          t.methodFinanceB2,
                          t.methodFinanceB3,
                        ]
                      : const [],
                  onTap: () => cubit.selectMethod(PurchaseMethod.finance),
                ),
              ],
              MethodCard(
                method: PurchaseMethod.contact,
                selected: state.method == PurchaseMethod.contact,
                title: t.wzCallback,
                price: free(),
                bullets: state.method == PurchaseMethod.contact
                    ? [t.methodContactB1, t.methodContactB2]
                    : const [],
                onTap: () => cubit.selectMethod(PurchaseMethod.contact),
              ),
            ],
          ),
        ),
        Container(
          // Board bar: 12pt + any unconsumed bottom inset.
          padding: EdgeInsets.fromLTRB(
            context.rs(16),
            context.rs(12),
            context.rs(16),
            context.rs(12) + MediaQuery.paddingOf(context).bottom,
          ),
          decoration: BoxDecoration(
            color: scheme.surface,
            border: Border(top: BorderSide(color: scheme.outlineVariant)),
          ),
          child: Column(
            children: [
              if (!cashStep)
                Row(
                  children: [
                    // The box carries the whole sentence for screen readers
                    // (the links stay separately focusable).
                    Semantics(
                      container: true,
                      label:
                          '${t.termsPrefix}${t.linkTerms}${t.termsJoin}${t.linkPrivacy}${t.termsSuffix}',
                      // Board: a 24pt box, 12pt from the sentence; the row
                      // stays 44pt tall and the sentence toggles it too.
                      child: SizedBox(
                        width: 36,
                        height: 44,
                        child: BoardCheckbox(
                          value: state.accepted,
                          onChanged: (v) => cubit.toggleAccepted(v ?? false),
                        ),
                      ),
                    ),
                    // Tapping the sentence (outside its links) toggles the box.
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => cubit.toggleAccepted(!state.accepted),
                        child: const TermsText(),
                      ),
                    ),
                  ],
                ),
              if (!cashStep) SizedBox(height: context.rs(8)),
              FilledButton(
                onPressed: cashStep
                    ? cubit.continueToCashDetails
                    : state.accepted
                    ? cubit.continueToForm
                    : null,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  textStyle: TextStyle(
                    fontFamily: kAppFontFamily,
                    fontSize: context.rf(TypeScale.subtitle),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                // BuyCar_Method: the cash CTA names the deposit.
                // One line always: the amount drops at large text (the
                // card above names it).
                child: state.method == PurchaseMethod.reserve && availableOnline
                    ? FirstFitLabel([
                        '${t.wzReserveCta} ${formatPrice(cubit.downPayment)}',
                        t.wzReserveCta,
                      ])
                    : Text(t.sheetContinue),
              ),
              // Disabled CTA explains itself (CarHowToBuyContact).
              if (!state.accepted && !cashStep)
                Padding(
                  padding: EdgeInsets.only(top: context.rs(6)),
                  child: Text(
                    t.methodsAcceptHint,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.small),
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    ).animate().fadeIn(duration: MotionTheme.of(context).quick);
  }
}

final class _FreeBadge extends StatelessWidget {
  const _FreeBadge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      // Mockup CarHowToBuy «مجانًا»: 3×9 padding, 11px bold on --surface2.
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: Corners.pill,
      ),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: context.rf(TypeScale.caption),
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
          color: scheme.onSurface,
        ),
      ),
    );
  }
}

/// "I have read the [terms & conditions] and [privacy policy]." — the
/// website's checkbox label with both policies as tappable links.
final class TermsText extends StatelessWidget {
  const TermsText({super.key});

  static const _termsUrl = 'https://hassanjameel.com.sa/website-policy';
  static const _privacyUrl = 'https://hassanjameel.com.sa/privacy';

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    TextStyle link() => TextStyle(
      color: AppPalette.of(context).link,
      fontWeight: FontWeight.w700,
      decoration: TextDecoration.underline,
      decorationColor: AppPalette.of(context).link,
    );
    return Text.rich(
      TextSpan(
        // Board CarHowToBuy bar: an ink sentence on ONE line (t-label 13pt;
        // 12.5 here, the app face sets a hair wider than the board's).
        style: TextStyle(
          fontSize: context.rf(12.5),
          height: 1.5,
          color: scheme.onSurface,
        ),
        children: [
          TextSpan(text: t.termsPrefix),
          TextSpan(
            text: t.linkTerms,
            style: link(),
            recognizer: TapGestureRecognizer()
              ..onTap = () => launchUrl(
                Uri.parse(_termsUrl),
                mode: LaunchMode.externalApplication,
              ),
          ),
          TextSpan(text: t.termsJoin),
          TextSpan(
            text: t.linkPrivacy,
            style: link(),
            recognizer: TapGestureRecognizer()
              ..onTap = () => launchUrl(
                Uri.parse(_privacyUrl),
                mode: LaunchMode.externalApplication,
              ),
          ),
          TextSpan(text: t.termsSuffix),
        ],
      ),
    );
  }
}

/// MOTION_V49 #17 — add the car to the cart. Fixed 52pt square: the icon
/// crossfades from «add» to a check (shape, not only colour, carries the
/// state) over `quick` on `ease.standard`; the tap fires the `selection`
/// haptic and announces «تمت الإضافة إلى السلة». Reduced motion: the check
/// shows at once; the announcement still plays.
/// The car page header's round «add to cart» button (board OnlineCar /
/// ModelDetail_Stock) for an online unit.
final class CarStageCartButton extends StatelessWidget {
  const CarStageCartButton({super.key, required this.vehicle});

  final OnlineVehicle vehicle;

  @override
  Widget build(BuildContext context) =>
      _CartButton(vehicle: vehicle, round: true);
}

/// The car page header's heart (board OnlineCar / ModelDetail_Stock) for
/// an online unit's slug.
final class CarStageFavButton extends StatelessWidget {
  const CarStageFavButton({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final fav = context.select((FavoritesCubit c) => c.state.contains(slug));
    // Heart pop when it fills (the toggle fires the haptic).
    return BumpOnChange(
      value: fav ? 1 : 0,
      scale: 1.2,
      child: CarStageButton(
        icon: fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
        iconColor: scheme.primary,
        tooltip: fav ? t.a11yRemoveFavorite : t.pfFavorites,
        selected: fav,
        onTap: () => context.read<FavoritesCubit>().toggle(slug),
      ),
    );
  }
}

final class _CartButton extends StatelessWidget {
  const _CartButton({required this.vehicle, this.round = false});

  final OnlineVehicle vehicle;

  /// 44pt white circle (OnlineCar header) instead of the 52pt square.
  final bool round;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final m = MotionTheme.of(context);
    final slug = vehicle.slug ?? '';
    final inCart = context.select(
      (CartCubit c) => c.state.any((i) => i.slug == slug),
    );
    final label = inCart ? t.pcInCart : t.pcAddToCart;
    return Semantics(
      // Own node: without it the label merged into the whole sheet (seen
      // in the iOS accessibility tree as a 402x699 "add to cart" button).
      container: true,
      button: true,
      enabled: !inCart,
      label: label,
      excludeSemantics: true,
      onTap: inCart ? null : () => _add(context),
      child: Tooltip(
        message: inCart ? '\u2713 $label' : label,
        excludeFromSemantics: true,
        child: SizedBox(
          width: round ? 48 : context.rs(52),
          height: round ? 48 : context.rs(52),
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              shape: round ? const CircleBorder() : null,
              // Round: the finance pill's hairline beside it.
              side: round
                  ? BorderSide(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    )
                  : null,
              backgroundColor: round
                  ? Theme.of(context).colorScheme.surface
                  : null,
              foregroundColor: round
                  ? Theme.of(context).colorScheme.onSurface
                  : null,
            ),
            onPressed: inCart ? () {} : () => _add(context),
            child: AnimatedSwitcher(
              duration: m.quick,
              switchInCurve: m.standard,
              switchOutCurve: m.standard,
              child: Icon(
                inCart ? Icons.check_rounded : Icons.add_shopping_cart_rounded,
                key: ValueKey(inCart),
                size: 22,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _add(BuildContext context) {
    final message = AppLocalizations.of(context).cartAdded;
    final direction = Directionality.of(context);
    final view = View.of(context);
    HapticTheme.fire(MotionEvent.addToCart);
    // The car's photo flies into the cart (FlyToCart).
    FlyToCart.launch(context, kind: CartFlyKind.vehicles);
    context.read<CartCubit>().add(CartItem.fromVehicle(vehicle));
    SemanticsService.sendAnnouncement(view, message, direction);
  }
}

/// The car page's LowestMonthly: always the rule's computeFinance figure.
/// The API's own bank-offer monthly must agree within 1 SAR (same bank and
/// term); a mismatch is logged (debugPrint, once) and never shown.
LowestMonthlyResult? carLowestMonthly(
  LowestMonthly? service,
  OnlineVehicle vehicle,
  List<BankOffer> offers,
) {
  final r = service?.of(
    FinanceCarKey.online(vehicle).withPrice(onlineUnitPrice(vehicle)),
  );
  if (r == null) return null;
  for (final o in offers) {
    final id = (o.bankId ?? '').trim();
    if (id.isEmpty) continue;
    final q = r.quotes.where((q) => (q.bank.bankId ?? '').trim() == id);
    if (q.isEmpty) continue;
    final key = '${vehicle.slug}|$id|${o.monthlyInstallment}';
    if (_apiChecked.add(key)) {
      apiMonthlyAgrees(
        apiMonthly: o.monthlyInstallment,
        apiTerm: o.financePeriodMonths,
        quote: q.first,
        bankId: id,
      );
    }
  }
  return r;
}

final _apiChecked = <String>{};
