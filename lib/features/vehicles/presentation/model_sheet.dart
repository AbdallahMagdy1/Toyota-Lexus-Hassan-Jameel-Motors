import '../../../shared/widgets/condensed_list.dart' show CollapsibleSection;
import 'widgets/car_page_rails.dart';
import '../../../shared/layout/text_lines.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/motion.dart';
import 'package:flutter/material.dart';

import '../../../core/utils/bidi.dart' show metaLine;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/analytics/funnel_events.dart';
import '../../../core/config/feature_flags.dart';
import '../../../core/di/injector.dart';
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/motion/fly_to_cart.dart';
import '../../../shared/motion/stagger_in.dart';
import '../../../shared/navigation/sheet_routes.dart';
import '../../../shared/navigation/shell_nav.dart';
import '../../home/domain/home_models.dart';
import '../../../shared/navigation/sheet_exit.dart';
import '../../../app/router/routes.dart';
import '../../../shared/data/car_signals.dart';
import '../../../shared/data/lowest_monthly.dart';
import '../../../shared/widgets/price_pair.dart';
import '../../home/presentation/widgets/home_bits.dart';
import '../../../shared/widgets/app_dropdown.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/tab_slide_switcher.dart';
import '../../../shared/widgets/tab_swipe.dart';
import '../../../shared/widgets/car_benefits.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../online_store/bloc/method_form_cubits.dart'
    show ContactFormCubit;
import '../../online_store/data/online_store_repository.dart';
import '../../online_store/presentation/car_sheet.dart'
    show CarStageCartButton, CarStageFavButton, openCarSheet;
import '../../online_store/domain/online_store_models.dart' show FormSettings;
import '../../online_store/presentation/widgets/method_forms.dart'
    show ContactForm;
import '../../settings/bloc/locale_cubit.dart';
import '../bloc/model_sheet_cubit.dart';
import '../domain/car_category.dart';
import '../domain/car_page_offer.dart';
import '../domain/specs_matrix.dart';
import '../domain/trim_names.dart';
import '../domain/vehicle_models.dart' show VehicleTrim;
import 'widgets/car_page.dart';
import 'widgets/car_finance_card.dart';
import 'widgets/car_specs.dart';
import '../domain/key_specs.dart';
import 'widgets/model_extras.dart';
import '../../../shared/share/platform_share.dart';
import '../../../shared/share/site_links.dart';
import '../../settings/bloc/theme_cubit.dart';
import '../../../shared/widgets/image_gallery_viewer.dart';
import '../../../shared/widgets/app_media.dart';
import '../../../core/design/tokens.dart';

/// Opens the model detail sheet — the website vehicle page as a bottom
/// sheet: Overview / Gallery / Specs / Features / Comparison.
Future<void> openModelSheet(BuildContext context, SliderVehicle vehicle) {
  FunnelEvents.carView(
    context,
    kind: 'model',
    slug: vehicle.slug,
    model: vehicle.groupEn,
    year: vehicle.year,
  );
  // ModelDetail board (phone): a full page — the hero stage at the very
  // top with round back / share buttons over it, no sheet grabber.
  // Beside the side rail / sidebar (iPad, unfolded folds, 690–1180, a
  // narrowed fold pane): a page in the shell's navigator, so the rail
  // stays beside it — on a wide page the stage and summary in one pane,
  // the tabs in the other.
  final kind = ShellNav.kindOf(context);
  if (kind == ShellNavKind.rail || kind == ShellNavKind.sidebar) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) => ModelSheetCubit(sl(), vehicle),
          child: Scaffold(
            body: ModelSheet(vehicle: vehicle, fullPage: true),
          ),
        ),
      ),
    );
  }
  if (MediaQuery.sizeOf(context).width < 600) {
    return Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) => ModelSheetCubit(sl(), vehicle),
          child: Scaffold(
            body: ModelSheet(vehicle: vehicle, fullPage: true),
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
    // ModelDetail board: near full height on phones.
    heightFactor: MediaQuery.sizeOf(context).width < 600 ? 0.94 : 0.8,
    builder: (_) => BlocProvider(
      create: (_) => ModelSheetCubit(sl(), vehicle),
      child: ModelSheet(vehicle: vehicle),
    ),
  );
}

/// Callback-request form for models NOT sold in the online store — hosts
/// the store's existing ContactForm (same cubit, same submit cycle) over a
/// vehicle record built from the catalog model.
Future<void> _openModelCallbackForm(
    BuildContext context, SliderVehicle v) async {
  final repo = sl<OnlineStoreRepository>();
  // Backlog #59: the sheet opens at once with a skeleton of the form while
  // the form settings load (it used to wait for them with no feedback, so a
  // slow network read as a dead tap and drew double taps).
  // r31 #28: strict — a failed load says so with a retry, it no longer
  // shows the default form as if the settings were real.
  var settingsFuture = repo.formSettings(strict: true);
  final lang = sl<LocaleCubit>().state.languageCode;
  final vehicle = OnlineVehicle(
    slug: v.slug,
    year: v.year,
    brandEn: v.brandEn,
    groupEn: v.groupEn,
    groupAr: v.groupAr,
    minPrice: v.minPrice,
    image: v.image(lang),
    brandId: v.brandId,
    carGroupId: v.carGroupId,
    type: v.type,
    showPrice: v.showPrice,
  );
  final t = AppLocalizations.of(context);
  await showAppModalSheet<void>(
    context,
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    builder: (sheetCtx) => StatefulBuilder(
      builder: (sheetCtx, setSheet) => FutureBuilder<FormSettings>(
      future: settingsFuture,
      builder: (sheetCtx, snap) {
        final settings = snap.data;
        if (snap.hasError) {
          return SizedBox(
            height: MediaQuery.sizeOf(sheetCtx).height * 0.5,
            child: Center(
              child: AppErrorState(
                key: const ValueKey('quote-settings-error'),
                title: t.stateErrorTitle,
                message: t.stateErrorBody,
                retryLabel: t.stateRetry,
                onRetry: () => setSheet(
                  () => settingsFuture = repo.formSettings(strict: true),
                ),
              ),
            ),
          );
        }
        if (settings == null) {
          return SizedBox(
            height: MediaQuery.sizeOf(sheetCtx).height * 0.82,
            child: const QuoteFormSkeleton(),
          );
        }
        return BlocProvider(
      create: (_) => ContactFormCubit(repo, vehicle, settings,
          lang: lang, user: sl<AuthBloc>().state.user),
      child: SizedBox(
        height: MediaQuery.sizeOf(sheetCtx).height * 0.82,
        child: Column(children: [
          const SheetHandle(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
            child: Column(children: [
              Text(t.methodContactTitle,
                  style: const TextStyle(
                      fontSize: TypeScale.subtitle, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(
                '${v.name(lang)} ${v.year ?? ''}'.trim(),
                style: TextStyle(
                  fontSize: 11.5,
                  color: Theme.of(sheetCtx)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6),
                ),
              ),
            ]),
          ),
          Expanded(
            child: ContactForm(
              onSuccess: (reference) {
                Navigator.of(sheetCtx, rootNavigator: true).pop();
                // CallbackSent board: a real success page, not a snackbar.
                if (context.mounted) {
                  QuoteSentPage.open(
                    context,
                    reference: reference,
                    // Board QuoteSent: the model the quote is for.
                    car: (
                      name: v.name(lang),
                      year: v.year,
                      image: v.image(lang),
                    ),
                  );
                }
              },
            ),
          ),
        ]),
      ),
        );
      },
    ),
    ),
  );
}

/// Backlog #59: the quote form's shape while its settings load — the
/// handle, the title lines, four fields and the submit button, breathing
/// after 200 ms (MOTION_V49 #5). Announced as loading.
final class QuoteFormSkeleton extends StatelessWidget {
  const QuoteFormSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Semantics(
      label: t.quoteFormLoading,
      liveRegion: true,
      child: ExcludeSemantics(
        child: Column(
          children: [
            const SheetHandle(),
            BreathingSkeleton(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Column(
                  children: [
                    const SkeletonLine(widthFactor: .5, height: 16),
                    const SizedBox(height: 8),
                    const SkeletonLine(widthFactor: .35),
                    const SizedBox(height: 24),
                    for (var i = 0; i < 4; i++) ...[
                      const SkeletonBox(height: 52),
                      const SizedBox(height: 14),
                    ],
                    const SizedBox(height: 10),
                    const SkeletonBox(height: 52),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The model page — THE car page (car_page.dart), the same journey as an
/// online car: stage + colours, benefits strip, name, trims (each with its
/// lowest monthly), price, online availability, benefits, specs and the
/// sticky bar. Gallery / full specs / features / comparison open from the
/// specs section («المواصفات الكاملة») as their own page.
final class ModelSheet extends StatefulWidget {
  const ModelSheet({
    super.key,
    required this.vehicle,
    this.fullPage = false,
    this.feed,
  });

  final SliderVehicle vehicle;

  /// The home feed (online stock) to read; null → the brand's cached feed.
  /// Tests pass fixture stock here.
  final Future<HomeFeed?>? feed;

  /// Phone full page: no grabber; the stage runs under the status bar and
  /// carries the back / share buttons.
  final bool fullPage;

  @override
  State<ModelSheet> createState() => _ModelSheetState();
}

final class _ModelSheetState extends State<ModelSheet> {
  Future<HomeFeed?>? _feed;

  SliderVehicle get vehicle => widget.vehicle;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_feed != null) return;
    if (widget.feed != null) {
      _feed = widget.feed;
      return;
    }
    try {
      _feed = carFeed(context.read<ThemeCubit>().state.brandKey);
    } catch (_) {
      // No injector (tests, previews): no online-stock line.
      _feed = Future.value();
    }
  }

  /// Leaves this page (sheet or pushed page) and opens [location] in the
  /// shell, so the destination is never hidden under this route.
  void _go(String location) {
    goFromSheet(context, location, push: true);
  }

  @override
  Widget build(BuildContext context) {
    final page = FutureBuilder<HomeFeed?>(
      future: _feed,
      // The scope pairs the stage photo with the header's cart button.
      builder: (context, snap) =>
          FlyToCartScope(child: _page(context, snap.data)),
    );
    if (widget.fullPage) return page;
    return Column(
      children: [
        const SheetHandle(),
        Expanded(child: page),
      ],
    );
  }

  Widget _page(BuildContext context, HomeFeed? feed) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<ModelSheetCubit>();
    final state = context.watch<ModelSheetCubit>().state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final d = state.detail ?? vehicle;

    // ── 1. stage + colours ──
    final image = state.imageFor(vehicle.image(lang));
    // Colour sync: the chosen colour's own photos lead (stage + strip),
    // then the model gallery, grouped by the type the data sends.
    final selCode =
        state.color?.exteriorCode ?? state.color?.colorId.split('/').first;
    final colourShots = <String>[
      for (final ci in state.colorImages)
        if ((ci.imageUrl ?? '').isNotEmpty && ci.colorCode == selCode)
          ci.imageUrl!,
    ];
    final photoGroups = <String, String?>{};
    void addPhoto(String? u, String? group) {
      if ((u ?? '').isEmpty || photoGroups.containsKey(u)) return;
      photoGroups[u!] = group;
    }

    addPhoto(image, colourShots.contains(image) ? t.galColorsTab : null);
    for (final u in colourShots) {
      addPhoto(u, t.galColorsTab);
    }
    // Owner b35: the strip under the hero follows the chosen colour — the
    // model gallery (other colours, angles) is its own «الصور» section.
    final galleryShots = <GalleryImage>[
      for (final g in state.gallery)
        if ((g.image ?? '').isNotEmpty && !photoGroups.containsKey(g.image))
          GalleryImage(
            url: g.image!,
            caption: galleryGroupLabel(
              t,
              g.type,
              modelName: vehicle.name(lang),
            ),
          ),
    ];
    if (colourShots.isEmpty) {
      // No per-colour photos: the stage strip keeps the model gallery.
      for (final g in galleryShots) {
        addPhoto(g.url, g.caption);
      }
    }
    final photos = photoGroups.keys.toList();
    final photoGroupList = photoGroups.values.any((g) => g != null)
        ? photoGroups.values.toList()
        : null;
    // ── the online unit this page sells (same trim + colour, else the
    // closest one) — the page's price and «اشترِ الآن» follow it ──
    final stock = onlineStockOf(vehicle, feed?.onlineVehicles ?? const []);
    final multiTrim = state.trims.length >= 2;
    final selColor = state.color;
    final match = closestOnlineUnit(
      stock,
      trimSlug: multiTrim ? state.activeTrim?.slug : null,
      exteriorCode:
          selColor?.exteriorCode ?? selColor?.colorId.split('/').first,
    );
    final offer = carPageOffer(
      vehicle: vehicle,
      trims: state.trims,
      trimIndex: state.trimIndex,
      stock: stock,
      match: match,
    );

    final top = !widget.fullPage
        ? null
        : Row(
            children: [
              CarStageButton(
                icon: Icons.chevron_left_rounded,
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onTap: () => Navigator.of(context).maybePop(),
              ),
              const Spacer(),
              // Board ModelDetail_Stock: a model sold online carries the
              // online unit's cart and heart beside share.
              if (match != null) ...[
                CarStageCartButton(vehicle: match.car),
                SizedBox(width: context.rs(Space.s + 2)),
              ],
              // The system share sheet with the model's website page (the
              // button's own context anchors the iPad popover).
              Builder(
                builder: (button) => CarStageButton(
                  icon: Icons.ios_share_rounded,
                  tooltip: t.modelShare,
                  onTap: () => shareLink(
                    button,
                    title: '${vehicle.name(lang)} ${vehicle.year ?? ''}'.trim(),
                    url: modelPageUrl(
                      context.read<ThemeCubit>().state.brandKey,
                      slug: vehicle.slug,
                      category: vehicle.category,
                      groupEn: vehicle.groupEn,
                      year: vehicle.year,
                    ),
                  ),
                ),
              ),
              if (match != null && (match.car.slug ?? '').isNotEmpty) ...[
                SizedBox(width: context.rs(Space.s + 2)),
                CarStageFavButton(slug: match.car.slug!),
              ],
            ],
          );
    final colors = [
      for (final c in state.colors)
        // The full «exterior/interior» name: the bar shows the exterior
        // and «المقصورة: …»; the colour code is the identity.
        CarColor(
          colorId: c.colorId,
          nameEn: c.nameEn,
          nameAr: c.nameAr,
          image: c.exteriorImage,
        ),
    ];
    final stage = DecoratedBox(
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
        children: [
          CarGalleryStage(
            photos: photos,
            groups: photoGroupList,
            morePhotos: colourShots.isEmpty ? const [] : galleryShots,
            height: context.rs(250),
            topInset: widget.fullPage ? MediaQuery.paddingOf(context).top : 0,
            top: top,
            // The stage photo flies into the cart from the header's
            // cart button (FlyToCart); outside the hero, which must not
            // carry a GlobalKey into its flight shuttle.
            stage: FlyToCartSource(
              child: Hero(
                tag: 'model-${vehicle.slug}',
                child: CarStagePhoto(url: image, altUrl: vehicle.imageAlt(lang)),
              ),
            ),
          ),
          if (colors.isNotEmpty)
            CarSwatchBar(
              colors: colors,
              selected: state.colorIndex,
              onSelect: cubit.setColorIndex,
              caption: t.cpColorsCount(colors.length),
              lang: lang,
            ),
        ],
      ),
    );

    // ── 4/5. name + trims ──
    final title = CarPageTitle(
      name: vehicle.name(lang),
      subtitle: metaLine([
        if ((vehicle.category ?? '').isNotEmpty)
          carCategoryLabel(t, vehicle.category!)
        else
          vehicle.brandEn,
        if (vehicle.hybrid) t.catHybrid,
        (vehicle.year ?? '').trim(),
      ]),
      // «عن الموديل»: the model description (moved off the short page).
      trailing: d.description(lang).isEmpty
          ? null
          : CarPageLink(
              key: const ValueKey('car-about-link'),
              label: t.carAboutModel,
              onTap: () => showCarAboutSheet(
                context,
                name: '${vehicle.name(lang)} ${vehicle.year ?? ''}'.trim(),
                description: d.description(lang),
              ),
            ),
    );
    final trimNames = shortTrimNames(state.trims, lang);
    final trims = !multiTrim
        ? null
        : CarTrimChips(
            trims: [
              for (final (i, trim) in state.trims.indexed)
                (
                  label: trimNames[trim.slug] ?? trim.name(lang),
                  // A trim with online stock shows its online price.
                  price:
                      onlineTrimPrice(stock, trim.slug) ??
                      (vehicle.showPrice ? trim.minPrice : null),
                  finance: trimFinanceKey(trim, vehicle),
                  selected: i == state.trimIndex,
                  onTap: () => cubit.selectTrim(i),
                ),
            ],
          );

    // ── 6. price: the online unit's, else the chosen trim's, else «يبدأ
    // من» the model's; none → on request ──
    final price = offer.price;
    final finance = match != null
        ? FinanceCarKey.online(match.car).withPrice(price)
        : offer.fromModel
        ? FinanceCarKey.model(vehicle)
        : trimFinanceKey(state.activeTrim!, vehicle);
    final priceBlock = CarPriceBlock(
      price: price,
      finance: finance,
      showFrom: offer.showFrom,
      onRequestNote: match != null ? t.cpOnlineNoPrice : t.cpShowroomOnly,
      downPayment: match?.car.miniDownPayment,
      // Board ModelDetail_Stock: the monthly lives in the inline
      // calculator after the specs (its «قارن N بنوك» sheet carries
      // «اطلب التمويل», r31 #19) and in the sticky bar.
      monthlyRow: false,
    );
    // A model with no shown price: the general calculator (price typed).
    final financeCard = CarFinanceCard(
      finance: (price ?? 0) <= 0
          ? finance.withPrice(null)
          : finance.price == null
          ? finance.withPrice(price)
          : finance,
    );

    // ── 7. availability: which unit (when not the exact pick) + the list ──
    void openStock() => _go(
      Uri(
        path: Routes.onlineStore,
        queryParameters: {'q': (stock.first.groupEn ?? '').trim()},
      ).toString(),
    );
    final unitColor = match?.color == null
        ? ''
        : carColorName(match!.color!, lang);
    final unitTrim = match == null ? '' : match.car.subtitle(lang).trim();
    final availability = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (match != null) ...[
          if (!match.exactTrim && unitTrim.isNotEmpty && unitColor.isNotEmpty)
            CarAvailabilityLine(
              key: const ValueKey('car-unit-note'),
              text: t.cpAvailableAsTrim(unitTrim, unitColor),
            )
          else if (!match.exactColor && unitColor.isNotEmpty)
            CarAvailabilityLine(
              key: const ValueKey('car-unit-note'),
              text: t.cpAvailableInColor(unitColor),
            ),
          CarAvailabilityLine(
            key: const ValueKey('car-online-list-link'),
            text: t.cpViewOnlineCars(stock.length),
            onTap: openStock,
          ),
        ],
        // «غير متاحة أونلاين» already sits under the sticky bar's price
        // (its note), so the page does not repeat it.
        if (stock.isEmpty &&
            FeatureFlags.notifyWhenOnline &&
            (vehicle.slug ?? '').isNotEmpty) ...[
          SizedBox(height: context.rs(Space.s)),
          NotifyWhenOnlineCard(slug: vehicle.slug!),
        ],
      ],
    );

    // ── 6b/9. specs: the headline specs under the price and the full
    // specs, both following the chosen trim; «قارن الفئات» when the data
    // has more than one trim ──
    final matrix = buildSpecsMatrix(state.equipments, lang);
    final inMatrix = trimsInMatrix(state.trims, state.equipments)
        .where((x) => (x.slug ?? '').isNotEmpty)
        .toList();
    final activeSlug =
        inMatrix.any((x) => x.slug == state.activeTrim?.slug)
        ? state.activeTrim?.slug
        : (inMatrix.isEmpty ? null : inMatrix.first.slug);
    final specTrim = state.activeTrim;
    final keySpecs = CarKeySpecs(
      specs: keySpecsOf(
        lines: trimSpecLines(state.equipments, activeSlug, lang),
        hp: specTrim?.hp ?? d.hp,
        cylinders: specTrim?.cylinders ?? d.cylinders,
        seats: specTrim?.seatsNumber ?? d.seatsNumber,
        fuel: specTrim?.petrol ?? d.petrol,
        hybrid: specTrim?.hybrid ?? vehicle.hybrid,
        hybridLabel: t.catHybrid,
        cylindersLabel: t.ksCylinders,
      ),
    );
    // ── highlights: the feature cards with a photo (the website's «اكتشف
    // المزايا»), else the plain features with a photo ──
    final highlights = <CarHighlight>[
      for (final c in state.featureCards)
        if ((c.image ?? '').trim().isNotEmpty && c.title(lang).trim().isNotEmpty)
          (image: c.image!, title: c.title(lang), body: c.description(lang)),
    ];
    if (highlights.isEmpty) {
      for (final f in state.features) {
        if ((f.image ?? '').trim().isNotEmpty && f.title(lang).trim().isNotEmpty) {
          highlights.add(
            (image: f.image!, title: f.title(lang), body: f.description(lang)),
          );
        }
      }
    }

    final groups = specGroupsFor(matrix, activeSlug);
    final specs = groups.isEmpty
        ? null
        : CarFullSpecs(
            groups: groups,
            onCompare: inMatrix.length < 2
                ? null
                : () => showTrimCompareSheet(
                    context,
                    carName: vehicle.name(lang),
                    sections: matrix,
                    trims: [
                      for (final x in inMatrix)
                        (
                          slug: x.slug!,
                          name: trimNames[x.slug] ?? x.name(lang),
                        ),
                    ],
                  ),
            // The «Features» carousel carries «View all»; without one the
            // link stays here.
            trailing: highlights.isNotEmpty
                ? null
                : Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: CarPageLink(
                      label: t.tabFeatures,
                      onTap: () =>
                          _ModelDetailsPage.open(context, vehicle, tab: 3),
                    ),
                  ),
          );

    // ── sticky bar: a unit online → its price + «اشترِ الآن» straight
    // into the purchase steps for that unit; none → the quote request ──
    final bar = CarStickyBar(
      price: price,
      finance: finance,
      onRequestNote: match != null ? t.cpBuyOnlineSub : t.cpNotOnline,
      // «اشترِ الآن» only beside a real price (owner rule).
      ctaLabel: match != null && price != null
          ? t.cpBuyNow
          : t.modelRequestQuote,
      onCta: match != null && price != null
          ? () => openCarSheet(
              context,
              match.car,
              color: match.color,
              buyNow: true,
            )
          : () => _openModelCallbackForm(context, vehicle),
    );

    return CarPage(
      // Wide page (beside the rail / sidebar): the car in one pane, the
      // rest beside it — never one stretched column.
      twoPane: widget.fullPage && MediaQuery.sizeOf(context).width >= 900,
      gallery: stage,
      // Boards OnlineCar / ModelDetail_Stock: the title goes straight to the
      // trim chips — the car's offers are listed under «عروض الشراء».
      title: title,
      trims: trims,
      price: priceBlock,
      keySpecs: keySpecs,
      availability: match == null &&
              !(stock.isEmpty &&
                  FeatureFlags.notifyWhenOnline &&
                  (vehicle.slug ?? '').isNotEmpty)
          ? null
          : availability,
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
      highlights: highlights.isEmpty
          ? null
          : CarHighlightsRail(
              title: t.tabFeatures,
              items: highlights,
              allLabel: t.homeViewAll,
              onAll: () => _ModelDetailsPage.open(context, vehicle, tab: 3),
            ),
      photos: colourShots.isEmpty || galleryShots.isEmpty
          ? null
          : CarPhotosRail(title: t.tabGallery, photos: galleryShots),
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
  }
}

/// «المواصفات الكاملة» of a model: its gallery, specs, features and trim
/// comparison as tabs on their own page (the car page stays short).
final class _ModelDetailsPage extends StatelessWidget {
  const _ModelDetailsPage({required this.vehicle});

  final SliderVehicle vehicle;

  static Future<void> open(
    BuildContext context,
    SliderVehicle vehicle, {
    int tab = 2,
  }) {
    final cubit = context.read<ModelSheetCubit>()..setTab(tab);
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: _ModelDetailsPage(vehicle: vehicle),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<ModelSheetCubit>();
    final state = context.watch<ModelSheetCubit>().state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;
    // Tab ids keep the cubit's numbering (1 gallery … 4 comparison).
    final tabs = [t.tabGallery, t.tabSpecs, t.tabFeatures, t.tabComparison];
    final sel = (state.tab - 1).clamp(0, tabs.length - 1);
    final tabBar = Padding(
      padding: EdgeInsets.fromLTRB(
        context.rs(12),
        context.rs(5),
        context.rs(12),
        context.rs(5),
      ),
      child: Container(
        height: context.rs(44),
        padding: EdgeInsets.all(context.rs(3)),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: Corners.pill,
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth / tabs.length;
            return Stack(
              children: [
                AnimatedPositionedDirectional(
                  duration: context.motion(const Duration(milliseconds: 260)),
                  curve: Curves.easeOutCubic,
                  start: w * sel,
                  top: 0,
                  bottom: 0,
                  width: w,
                  child: Container(
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: Corners.pill,
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (var i = 0; i < tabs.length; i++)
                      Expanded(
                        child: Semantics(
                          button: true,
                          selected: i == sel,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => cubit.setTab(i + 1),
                            child: Center(
                              child: Text(
                                tabs[i],
                                maxLines: context.lines(1),
                                overflow: context.clip,
                                style: TextStyle(
                                  fontSize: context.rf(TypeScale.small),
                                  fontWeight: i == sel
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: i == sel
                                      ? scheme.onSurface
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: context.rs(4)),
              child: Row(
                children: [
                  IconButton(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).backButtonTooltip,
                    onPressed: () => Navigator.of(context).maybePop(),
                    style: IconButton.styleFrom(
                      fixedSize: const Size(TapTarget.min, TapTarget.min),
                    ),
                    icon: const Icon(
                      Icons.chevron_left_rounded,
                      size: IconSizes.l,
                    ),
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        vehicle.name(lang),
                        maxLines: context.lines(1),
                        overflow: context.clip,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.title),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            tabBar,
            Expanded(
              child: AnimatedSwitcher(
                duration: context.motion(const Duration(milliseconds: 220)),
                child: switch (sel) {
                  0 => const _GalleryTab(key: ValueKey(1)),
                  1 => _SpecsTab(key: const ValueKey(2), vehicle: vehicle),
                  2 => const _FeaturesTab(key: ValueKey(3)),
                  _ => const _ComparisonTab(key: ValueKey(4)),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
/// Website-style underlined text sub-tabs (INTERIOR / EXTERIOR / DESIGN…).
final class _SubTabs extends StatelessWidget {
  const _SubTabs({
    required this.labels,
    required this.index,
    required this.onChanged,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: context.rs(38),
      child: Center(
        child: ListView.separated(
          shrinkWrap: true,
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: context.rs(20)),
          itemCount: labels.length,
          separatorBuilder: (_, _) => SizedBox(width: context.rs(22)),
          itemBuilder: (context, i) {
            final selected = i == index;
            return Semantics(button: true, child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(i),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedDefaultTextStyle(
                    duration: context.motion(const Duration(milliseconds: 200)),
                    style: TextStyle(
                      fontFamily: kAppFontFamily,
                      fontSize: context.rf(TypeScale.small),
                      letterSpacing: 0,
                      fontWeight:
                          selected ? FontWeight.w700 : FontWeight.w600,
                      color: selected
                          ? scheme.onSurface
                          : scheme.onSurfaceVariant,
                    ),
                    child: Text(labels[i].toUpperCase(), maxLines: context.lines(1)),
                  ),
                  SizedBox(height: context.rs(4)),
                  AnimatedContainer(
                    duration: context.motion(const Duration(milliseconds: 200)),
                    curve: Curves.easeOut,
                    height: 2.2,
                    width: selected ? context.rs(26) : 0,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ],
              ),
            ));
          },
        ),
      ),
    );
  }
}

final class _GalleryTab extends StatefulWidget {
  const _GalleryTab({super.key});

  @override
  State<_GalleryTab> createState() => _GalleryTabState();
}

final class _GalleryTabState extends State<_GalleryTab> {
  int _type = 0;

  /// Known gallery types get proper labels; anything else shows verbatim.
  /// The live data uses 'inner' / 'outer'.
  String _typeLabel(String raw, bool isAr) {
    final k = raw.trim().toLowerCase();
    if (k.contains('inner') || k.contains('interior') || k.contains('داخل')) {
      return isAr ? 'الداخلية' : 'INTERIOR';
    }
    if (k.contains('outer') || k.contains('exterior') || k.contains('خارج')) {
      return isAr ? 'الخارجية' : 'EXTERIOR';
    }
    return raw.trim();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final isAr = context.watch<LocaleCubit>().state.languageCode == 'ar';
    final state = context.watch<ModelSheetCubit>().state;
    if (state.loading) {
      return const SkeletonGrid(itemCount: 4, aspectRatio: 1.25);
    }
    final lang = isAr ? 'ar' : 'en';
    final items =
        state.gallery.where((g) => (g.image ?? '').isNotEmpty).toList();

    // Every colour's photos (all angles), named — the gallery photos carry
    // no colour, the colour catalogue does.
    final seen = <String>{};
    final colorShots = [
      for (final c in state.colors)
        if ((c.exteriorCode ?? '').isNotEmpty)
          for (final ci in state.colorImages)
            if (ci.colorCode == c.exteriorCode &&
                (ci.imageUrl ?? '').isNotEmpty &&
                seen.add(ci.imageUrl!))
              GalleryImage(
                url: ci.imageUrl!,
                caption: c.exteriorName(lang),
                swatchUrl: c.exteriorImage,
              ),
    ];
    if (items.isEmpty && colorShots.isEmpty) {
      return _Empty(text: t.modelsNoData);
    }

    // Distinct types in arrival order → the website's grade / INTERIOR /
    // EXTERIOR sub-tabs; then «الألوان» when there are colour photos.
    final types = <String>[];
    for (final g in items) {
      final ty = (g.type ?? '').trim();
      if (ty.isNotEmpty &&
          !types.any((e) => e.toLowerCase() == ty.toLowerCase())) {
        types.add(ty);
      }
    }
    final photoTabs = types.length >= 2
        ? [for (final ty in types) _typeLabel(ty, isAr)]
        : (items.isNotEmpty ? [t.galPhotosTab] : <String>[]);
    final labels = [...photoTabs, if (colorShots.isNotEmpty) t.galColorsTab];
    final hasTabs = labels.length >= 2;
    final sel = _type.clamp(0, labels.length - 1);
    final colorsTab = colorShots.isNotEmpty && sel == labels.length - 1;

    final List<GalleryImage> shown;
    if (colorsTab) {
      shown = colorShots;
    } else {
      final photos = types.length >= 2
          ? items
              .where((g) =>
                  (g.type ?? '').trim().toLowerCase() ==
                  types[sel].toLowerCase())
              .toList()
          : items;
      final caption = types.length >= 2 ? photoTabs[sel] : null;
      shown = [
        for (final g in photos) GalleryImage(url: g.image!, caption: caption),
      ];
    }

    void open(int i) =>
        showImageGalleryViewer(context, images: shown, initialIndex: i);

    final grid = GridView.builder(
      key: ValueKey('gal-$sel'),
      shrinkWrap: _InPageScroll.of(context),
      physics: _tabPhysics(context),
      padding: EdgeInsets.all(context.rs(16)),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: context.rs(10),
        crossAxisSpacing: context.rs(10),
        // Colour tiles carry their name under the photo.
        childAspectRatio: colorsTab ? 0.98 : 1.25,
      ),
      itemCount: shown.length,
      itemBuilder: (context, i) => RepaintBoundary(
        child: Semantics(
          button: true,
          label: shown[i].caption,
          child: GestureDetector(
            onTap: () => open(i),
            child: colorsTab
                ? _ColorShotTile(image: shown[i])
                : ClipRRect(
                    borderRadius: Corners.media,
                    child: AppMedia(kind: MediaKind.carPhoto, url: shown[i].url, decodeWidth: 300),
                  ),
          ),
        ).staggerIn(i),
      ),
    );

    if (!hasTabs) return grid;
    return Column(children: [
      SizedBox(height: context.rs(4)),
      _SubTabs(
        labels: labels,
        index: sel,
        onChanged: (i) => setState(() => _type = i),
      ),
      _fillOrFit(
        context,
        TabSwipe(
          onNext: () => setState(
              () => _type = (sel + 1).clamp(0, labels.length - 1)),
          onPrev: () => setState(
              () => _type = (sel - 1).clamp(0, labels.length - 1)),
          child: TabSlideSwitcher(index: sel, child: grid),
        ),
      ),
    ]);
  }
}

/// A colour photo with its swatch and name under it.
final class _ColorShotTile extends StatelessWidget {
  const _ColorShotTile({required this.image});

  final GalleryImage image;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: Corners.media,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: AppMedia(kind: MediaKind.carPhoto, url: image.url, decodeWidth: 300)),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.rs(10),
              vertical: context.rs(8),
            ),
            child: Row(
              children: [
                Container(
                  width: 16,
                  height: 16,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: (image.swatchUrl ?? '').isEmpty
                      ? null
                      : AppMedia(kind: MediaKind.swatch, url: image.swatchUrl),
                ),
                SizedBox(width: context.rs(6)),
                Expanded(
                  child: Text(
                    image.caption ?? '',
                    maxLines: context.lines(1),
                    overflow: context.clip,
                    style: TextStyle(
                      fontSize: context.rf(12.5),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/* ───────────────────────────── Specs ───────────────────────────── */

final class _SpecsTab extends StatelessWidget {
  const _SpecsTab({super.key, required this.vehicle});

  final SliderVehicle vehicle;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final state = context.watch<ModelSheetCubit>().state;
    final scheme = Theme.of(context).colorScheme;
    if (state.loading) {
      return SkeletonList(itemCount: 4, itemHeight: context.rs(64));
    }

    final d = state.detail ?? vehicle;
    final stats = <(String, String)>[
      if (d.year != null) (t.specYear, d.year!),
      if (d.hp != null) (t.specHp, '${d.hp!.round()}'),
      if (d.cylinders != null) (t.specCylinders, '${d.cylinders}'),
      if (d.seatsNumber != null) (t.specSeats, '${d.seatsNumber}'),
      if (d.petrol != null && d.petrol!.isNotEmpty) (t.specFuel, d.petrol!),
    ];

    return ListView(
      shrinkWrap: _InPageScroll.of(context),
      physics: _tabPhysics(context),
      padding: EdgeInsets.all(context.rs(20)),
      children: [
        // Stat tiles.
        Wrap(
          spacing: context.rs(10),
          runSpacing: context.rs(10),
          children: [
            for (final s in stats)
              Container(
                width: (MediaQuery.sizeOf(context).width - context.rs(60)) / 2,
                padding: EdgeInsets.all(context.rs(14)),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
                  borderRadius: Corners.media,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.$2,
                        style: TextStyle(
                            fontSize: context.rf(18),
                            fontWeight: FontWeight.w700)),
                    Text(
                      s.$1,
                      style: TextStyle(
                        fontSize: context.rf(10.5),
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        // Per-trim specification matrix (website buildSpecsMatrix).
        if (state.equipments.isNotEmpty && state.trims.isNotEmpty) ...[
          SizedBox(height: context.rs(22)),
          Text(t.modelsSpecsFor,
              style: TextStyle(
                  fontSize: context.rf(TypeScale.subtitle), fontWeight: FontWeight.w700)),
          SizedBox(height: context.rs(10)),
          const _SpecsMatrixView(),
        ],
        if (stats.isEmpty && state.trims.isEmpty) _Empty(text: t.modelsNoData),
      ],
    ).animate().fadeIn(duration: 240.ms);
  }
}

/// Trim chips + one-trim spec sections, from the shared matrix transform.
final class _SpecsMatrixView extends StatefulWidget {
  const _SpecsMatrixView();

  @override
  State<_SpecsMatrixView> createState() => _SpecsMatrixViewState();
}

final class _SpecsMatrixViewState extends State<_SpecsMatrixView> {
  int _trim = 0;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ModelSheetCubit>().state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;

    final trims = trimsInMatrix(state.trims, state.equipments);
    if (trims.isEmpty) return const SizedBox.shrink();
    final trim = trims[_trim.clamp(0, trims.length - 1)];
    final sections = buildSpecsMatrix(
        state.equipments.where((e) => e.trimSlug == trim.slug).toList(), lang);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: context.rs(36),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: trims.length,
            separatorBuilder: (_, _) => SizedBox(width: context.rs(7)),
            itemBuilder: (context, i) {
              final selected = i == _trim;
              return Semantics(button: true, child: GestureDetector(
                onTap: () => setState(() => _trim = i),
                child: AnimatedContainer(
                  duration: context.motion(const Duration(milliseconds: 180)),
                  padding:
                      EdgeInsets.symmetric(horizontal: context.rs(14)),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? scheme.primary : Colors.transparent,
                    borderRadius: Corners.pill,
                    border: Border.all(
                      color: selected
                          ? scheme.primary
                          : scheme.outline.withValues(alpha: 0.7),
                    ),
                  ),
                  child: Text(
                    _trimLabel(state, trims[i], lang),
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.caption),
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? scheme.onPrimary
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ));
            },
          ),
        ),
        SizedBox(height: context.rs(12)),
        for (final section in sections) ...[
          _SectionHeader(title: section.title),
          SizedBox(height: context.rs(6)),
          Container(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
              borderRadius: Corners.media,
            ),
            child: Column(
              children: [
                for (var i = 0; i < section.rows.length; i++)
                  Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: context.rs(13),
                        vertical: context.rs(9)),
                    decoration: BoxDecoration(
                      border: i == 0
                          ? null
                          : Border(
                              top: BorderSide(
                                  color: scheme.outline
                                      .withValues(alpha: 0.25))),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            section.rows[i].label,
                            style: TextStyle(
                                fontSize: context.rf(11.5), height: 1.4),
                          ),
                        ),
                        SizedBox(width: context.rs(10)),
                        _SpecValue(
                            value:
                                section.rows[i].values[trim.slug] ?? '—'),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: context.rs(12)),
        ],
      ],
    );
  }
}

final class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          width: 3.5,
          height: 15,
          decoration: BoxDecoration(
            color: scheme.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        SizedBox(width: context.rs(7)),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
                fontSize: context.rf(12.5), fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/// Comparison-table marks (the insurance-app reference): included = solid
/// GREEN circle with a white check, missing = soft RED circle with a cross,
/// anything else = the value text.

final class _SpecValue extends StatelessWidget {
  const _SpecValue({required this.value, this.center = false});

  final String value;

  /// Comparison columns center their cells; the single-trim list trails.
  final bool center;

  @override
  Widget build(BuildContext context) {
    final v = value.trim();
    final lower = v.toLowerCase();
    if (v == '✓' || lower == 'yes' || lower == 'check') {
      return Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: AppPalette.of(context).success,
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.check_rounded, size: 14, color: AppPalette.of(context).onStatus),
      );
    }
    if (v.isEmpty || v == '—') {
      return Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: AppPalette.of(context).danger.withValues(alpha: 0.14),
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.close_rounded,
            size: 13, color: AppPalette.of(context).danger.withValues(alpha: 0.9)),
      );
    }
    return ConstrainedBox(
      constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.4),
      child: Text(
        v,
        textAlign: center ? TextAlign.center : TextAlign.end,
        style: TextStyle(
            fontSize: context.rf(TypeScale.caption),
            fontWeight: FontWeight.w700,
            height: 1.35),
      ),
    );
  }
}

/* ───────────────────────────── Features ───────────────────────────── */

final class _FeaturesTab extends StatefulWidget {
  const _FeaturesTab({super.key});

  @override
  State<_FeaturesTab> createState() => _FeaturesTabState();
}

final class _FeaturesTabState extends State<_FeaturesTab> {
  int _cat = 0;

  Widget _card(BuildContext context, ColorScheme scheme, int i,
      {required String? image,
      required String title,
      required String description}) {
    return RepaintBoundary(
      child: Container(
        margin: EdgeInsets.only(bottom: context.rs(12)),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: Corners.tile,
          border: Border.all(color: scheme.outline.withValues(alpha: 0.6)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if ((image ?? '').isNotEmpty)
              AppMedia(kind: MediaKind.contentCover, url: image, decodeWidth: 400),
            Padding(
              padding: EdgeInsets.all(context.rs(14)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontSize: context.rf(TypeScale.body),
                          fontWeight: FontWeight.w700)),
                  if (description.isNotEmpty) ...[
                    SizedBox(height: context.rs(4)),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        height: 1.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      // Staggered entrance (fadeIn + slideY .2, 80 ms apart).
      ).staggerIn(i),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final state = context.watch<ModelSheetCubit>().state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;
    if (state.loading) {
      return SkeletonList(itemCount: 4, itemHeight: context.rs(72));
    }

    // The website's categorized "اكتشف المزايا" cards drive sub-tabs —
    // VehicleFeaturesSection parity: only cards WITH an image, tabs from
    // the distinct non-empty categories in arrival order, localized via
    // the same known-category label map. Old servers return none → flat.
    final cards =
        state.featureCards.where((c) => (c.image ?? '').isNotEmpty).toList();
    if (cards.isNotEmpty) {
      final isAr = lang == 'ar';
      final cats = <String>[];
      for (final c in cards) {
        final cat = (c.category ?? '').trim();
        if (cat.isNotEmpty &&
            !cats.any((e) => e.toLowerCase() == cat.toLowerCase())) {
          cats.add(cat);
        }
      }
      final hasTabs = cats.isNotEmpty;
      final sel = hasTabs ? _cat.clamp(0, cats.length - 1) : 0;
      final shown = hasTabs
          ? cards
              .where((c) =>
                  (c.category ?? '').trim().toLowerCase() ==
                  cats[sel].toLowerCase())
              .toList()
          : cards;

      // The website's CAT_LABELS map — known categories localized, unknown
      // ones shown verbatim (VehicleFeaturesSection parity).
      String catLabel(String key) {
        const labels = <String, (String, String)>{
          'exterior': ('Exterior', 'المزايا الخارجية'),
          'interior': ('Interior', 'المزايا الداخلية'),
          'performance': ('Performance', 'الأداء والقوة'),
          'safety': ('Safety', 'الأمان'),
          'technology': ('Technology', 'التكنولوجيا والتطور'),
          'convenience': ('Convenience', 'الراحة'),
          'hybrid': ('Hybrid', 'الهايبرد'),
        };
        final e = labels[key.toLowerCase()];
        return e == null ? key : (isAr ? e.$2 : e.$1);
      }

      final list = ListView.builder(
        key: ValueKey('feat-$sel'),
        shrinkWrap: _InPageScroll.of(context),
        physics: _tabPhysics(context),
        padding: EdgeInsets.all(context.rs(16)),
        itemCount: shown.length,
        itemBuilder: (context, i) => _card(
          context, scheme, i,
          image: shown[i].image,
          title: shown[i].title(lang),
          description: shown[i].description(lang),
        ),
      );

      if (!hasTabs) return list;
      return Column(children: [
        SizedBox(height: context.rs(4)),
        _SubTabs(
          labels: [for (final c in cats) catLabel(c)],
          index: sel,
          onChanged: (i) => setState(() => _cat = i),
        ),
        _fillOrFit(
          context,
          TabSwipe(
            onNext: () =>
                setState(() => _cat = (sel + 1).clamp(0, cats.length - 1)),
            onPrev: () =>
                setState(() => _cat = (sel - 1).clamp(0, cats.length - 1)),
            child: TabSlideSwitcher(index: sel, child: list),
          ),
        ),
      ]);
    }

    if (state.features.isEmpty) return _Empty(text: t.modelsNoData);
    return ListView.builder(
      shrinkWrap: _InPageScroll.of(context),
      physics: _tabPhysics(context),
      padding: EdgeInsets.all(context.rs(16)),
      itemCount: state.features.length,
      itemBuilder: (context, i) => _card(
        context, scheme, i,
        image: state.features[i].image,
        title: state.features[i].title(lang),
        description: state.features[i].description(lang),
      ),
    );
  }
}

/* ─────────────────────────── Comparison ─────────────────────────── */

final class _ComparisonTab extends StatefulWidget {
  const _ComparisonTab({super.key});

  @override
  State<_ComparisonTab> createState() => _ComparisonTabState();
}

final class _ComparisonTabState extends State<_ComparisonTab> {
  bool _diffsOnly = false;

  @override
  void initState() {
    super.initState();
    final n = context.read<ModelSheetCubit>().state.trims.length;
    FunnelEvents.carCompare(kind: 'model', trims: n);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<ModelSheetCubit>();
    final state = context.watch<ModelSheetCubit>().state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;
    if (state.loading) {
      return SkeletonList(itemCount: 5, itemHeight: context.rs(56));
    }

    final trims = trimsInMatrix(state.trims, state.equipments);
    if (trims.length < 2 || state.equipments.isEmpty) {
      return _Empty(text: t.modelsNoData);
    }

    final ia = state.trimA.clamp(0, trims.length - 1);
    var ib = state.trimB.clamp(0, trims.length - 1);
    if (ib == ia) ib = (ia + 1) % trims.length;
    final a = trims[ia];
    final b = trims[ib];
    final slugs = [a.slug ?? '', b.slug ?? ''];

    // The better-priced column gets the reference's "recommended" ring +
    // a soft tint down its whole column (only when both prices are real).
    final pa = a.minPrice ?? 0.0, pb = b.minPrice ?? 0.0;
    final int? star =
        (pa > 0 && pb > 0 && pa != pb) ? (pa < pb ? 0 : 1) : null;

    // The matrix spans every trim of the model: keep only rows at least one
    // of the two compared trims has (a spec of a third trim showed ✗ / ✗),
    // and with «differences only» only the rows where they differ.
    final matrix = buildSpecsMatrix(state.equipments, lang);
    bool shown(SpecRow r) =>
        r.inAny(slugs) && (!_diffsOnly || r.differsAcross(slugs));
    final sections = [
      for (final s in matrix)
        if (s.rows.any(shown))
          SpecSection(title: s.title, rows: s.rows.where(shown).toList()),
    ];

    List<AppDropdownItem<int>> trimItems() => [
          for (var i = 0; i < trims.length; i++)
            AppDropdownItem(
              value: i,
              label: _trimLabel(state, trims[i], lang),
              iconWidget: const Icon(Icons.layers_outlined),
            ),
        ];

    return ListView(
      shrinkWrap: _InPageScroll.of(context),
      physics: _tabPhysics(context),
      padding: EdgeInsets.all(context.rs(16)),
      children: [
        Text(
          t.modelsCompareHint,
          style: TextStyle(
            fontSize: context.rf(11.5),
            color: scheme.onSurfaceVariant,
          ),
        ),
        SizedBox(height: context.rs(12)),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AppDropdown<int>(
                label: '${t.modelsChooseTrim} 1',
                value: ia,
                items: trimItems(),
                onChanged: cubit.setTrimA,
              ),
            ),
            SizedBox(width: context.rs(10)),
            Expanded(
              child: AppDropdown<int>(
                label: '${t.modelsChooseTrim} 2',
                value: ib,
                items: trimItems(),
                onChanged: cubit.setTrimB,
              ),
            ),
          ],
        ),
        SizedBox(height: context.rs(12)),
        // ── Column headers (the insurance-reference cards): icon + trim
        // name + price per column; the better-priced column is ringed in
        // the brand color and keeps a soft tint down its whole column. ──
        Row(children: [
          const Spacer(flex: 5),
          for (final (col, trim) in [(0, a), (1, b)]) ...[
            SizedBox(width: context.rs(6)),
            Expanded(
              flex: 4,
              child: AnimatedContainer(
                duration: context.motion(const Duration(milliseconds: 220)),
                padding: EdgeInsets.symmetric(
                    horizontal: context.rs(8), vertical: context.rs(10)),
                decoration: BoxDecoration(
                  color: col == star
                      ? scheme.surfaceContainerHighest
                      : scheme.surfaceContainerHighest.withValues(alpha: 0.35),
                  borderRadius: Corners.media,
                  border: Border.all(
                    color: col == star
                        ? scheme.primary
                        : scheme.outline.withValues(alpha: 0.5),
                    width: col == star ? 1.6 : 1,
                  ),
                ),
                child: Column(children: [
                  Icon(Icons.layers_outlined,
                      size: 18,
                      color: col == star
                          ? scheme.primary
                          : scheme.onSurfaceVariant),
                  SizedBox(height: context.rs(4)),
                  Text(
                    _trimLabel(state, trim, lang),
                    maxLines: context.lines(2),
                    overflow: context.clip,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.micro),
                        height: 1.25,
                        fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: context.rs(4)),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: PriceText(
                        price: trim.minPrice,
                        currency: t.currency,
                        contactForPrice: t.homeContactForPrice,
                        fontSize: context.rf(11.5),
                        color: col == star ? scheme.primary : null),
                  ),
                  // Same LowestMonthly as the trim card / calculator.
                  if ((trim.minPrice ?? 0) > 0)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: PricePair.monthly(
                        car: trimFinanceKey(trim, cubit.vehicle),
                      ),
                    ),
                ]),
              ),
            ),
          ],
        ]),
        SizedBox(height: context.rs(10)),
        // إظهار الاختلافات فقط
        InkWell(
          borderRadius: Corners.control,
          onTap: () => setState(() => _diffsOnly = !_diffsOnly),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: context.rs(6)),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: context.motion(const Duration(milliseconds: 180)),
                  width: 21,
                  height: 21,
                  decoration: BoxDecoration(
                    color: _diffsOnly ? scheme.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                      color: _diffsOnly
                          ? scheme.primary
                          : scheme.outline.withValues(alpha: 0.9),
                      width: 1.4,
                    ),
                  ),
                  child: _diffsOnly
                      ? Icon(Icons.check_rounded,
                          size: 14, color: scheme.onPrimary)
                      : null,
                ),
                SizedBox(width: context.rs(8)),
                Text(
                  t.modelsDiffsOnly,
                  style: TextStyle(
                      fontSize: context.rf(TypeScale.small),
                      fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: context.rs(8)),
        // ── Website "Compare side by side" tables: numbered section title,
        // then a bordered 3-column table — spec label | trim A | trim B —
        // with a sticky-style header row and diff rows softly tinted. ──
        for (final (si, section) in sections.indexed) ...[
          Padding(
            padding: EdgeInsets.fromLTRB(
                context.rs(2), context.rs(10), context.rs(2), context.rs(8)),
            child: Row(children: [
              Text(
                '0${si + 1}',
                style: TextStyle(
                  fontSize: context.rf(TypeScale.micro),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                  color: scheme.primary,
                ),
              ),
              SizedBox(width: context.rs(8)),
              Expanded(
                child: Text(
                  section.title,
                  style: TextStyle(
                      fontSize: context.rf(14.5),
                      fontWeight: FontWeight.w700),
                ),
              ),
            ]),
          ),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? scheme.surface
                  : scheme.surface,
              borderRadius: Corners.media,
              border: Border.all(
                  color: scheme.outline.withValues(alpha: 0.5)),
            ),
            child: Column(
              children: [
                for (var i = 0; i < section.rows.length; i++)
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Criterion label.
                        Expanded(
                          flex: 5,
                          child: Container(
                            padding: EdgeInsetsDirectional.fromSTEB(
                                context.rs(12),
                                context.rs(10),
                                context.rs(8),
                                context.rs(10)),
                            decoration: BoxDecoration(
                              border: i == 0
                                  ? null
                                  : Border(
                                      top: BorderSide(
                                          color: scheme.outline
                                              .withValues(alpha: 0.3))),
                            ),
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                section.rows[i].label,
                                style: TextStyle(
                                  fontSize: context.rf(10.5),
                                  height: 1.35,
                                  color: scheme.onSurface
                                      .withValues(alpha: 0.65),
                                ),
                              ),
                            ),
                          ),
                        ),
                        // Two value columns — centered marks, hairline
                        // separators, the starred column softly tinted
                        // top-to-bottom (the reference's highlight).
                        for (final (col, trim) in [(0, a), (1, b)])
                          Expanded(
                            flex: 4,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: context.rs(4),
                                  vertical: context.rs(10)),
                              decoration: BoxDecoration(
                                color: col == star
                                    ? scheme.primary
                                        .withValues(alpha: 0.06)
                                    : null,
                                border: BorderDirectional(
                                  start: BorderSide(
                                      color: scheme.outline
                                          .withValues(alpha: 0.35)),
                                  top: i == 0
                                      ? BorderSide.none
                                      : BorderSide(
                                          color: scheme.outline
                                              .withValues(alpha: 0.3)),
                                ),
                              ),
                              child: Center(
                                child: _SpecValue(
                                    center: true,
                                    value: section.rows[i]
                                            .values[trim.slug] ??
                                        '—'),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: context.rs(8)),
        ],
        // ── Price footer, per the reference's bottom price row ──
        SizedBox(height: context.rs(4)),
        Container(
          padding: EdgeInsets.symmetric(
              horizontal: context.rs(12), vertical: context.rs(12)),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
            borderRadius: Corners.media,
            border:
                Border.all(color: scheme.outline.withValues(alpha: 0.5)),
          ),
          child: Row(children: [
            Expanded(
              flex: 5,
              child: Text(
                t.modelsPrice,
                style: TextStyle(
                    fontSize: context.rf(TypeScale.caption),
                    fontWeight: FontWeight.w700),
              ),
            ),
            for (final (col, trim) in [(0, a), (1, b)])
              Expanded(
                flex: 4,
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: PriceText(
                        price: trim.minPrice,
                        currency: t.currency,
                        contactForPrice: t.homeContactForPrice,
                        fontSize: context.rf(12.5),
                        color: col == star ? scheme.primary : null),
                  ),
                ),
              ),
          ]),
        ),
      ],
    ).animate().fadeIn(duration: 240.ms);
  }
}

final class _Empty extends StatelessWidget {
  const _Empty({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    // r31 #28: «couldn't load» is not «no data» — error + retry.
    ModelSheetCubit? cubit;
    try {
      cubit = context.read<ModelSheetCubit>();
    } catch (_) {}
    final failed = cubit != null &&
        context.select((ModelSheetCubit c) => c.state.failure != null);
    if (failed) {
      final t = AppLocalizations.of(context);
      return AppErrorState(
        key: const ValueKey('model-tab-error'),
        title: t.stateErrorTitle,
        message: t.stateErrorBody,
        retryLabel: t.stateRetry,
        onRetry: cubit.retry,
        compact: true,
      );
    }
    return AppEmptyState(
      icon: const Icon(Icons.info_outline_rounded),
      title: text,
      compact: true,
    );
  }
}

/// Marks the tab content as laid out inside the page's single scroll
/// (phones): lists take their own height instead of filling a viewport.
/// Absent on the wide two-pane page, where each tab scrolls by itself.
final class _InPageScroll extends InheritedWidget {
  const _InPageScroll({required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_InPageScroll>() != null;

  @override
  bool updateShouldNotify(_InPageScroll oldWidget) => false;
}

/// A tab list's physics: the page scrolls it when it is in the page scroll.
ScrollPhysics? _tabPhysics(BuildContext context) =>
    _InPageScroll.of(context) ? const NeverScrollableScrollPhysics() : null;

/// [child] at its own height in the page scroll, else filling the pane.
Widget _fillOrFit(BuildContext context, Widget child) =>
    _InPageScroll.of(context) ? child : Expanded(child: child);

String _trimLabel(ModelSheetState state, VehicleTrim trim, String lang) =>
    shortTrimNames(state.trims, lang)[trim.slug] ?? trim.name(lang);

/// A trim's bank price-list identity: its slug + the model year (no type
/// fallback — that would price every trim as the model's cheapest row).
FinanceCarKey trimFinanceKey(VehicleTrim trim, SliderVehicle model) =>
    FinanceCarKey(slug: trim.slug, year: model.year, price: trim.minPrice);

/// The base trim (lowest priced) the «+X · +Y/شهر» deltas compare to.
FinanceCarKey? baseTrimKey(List<VehicleTrim> trims, SliderVehicle model) {
  VehicleTrim? base;
  for (final t in trims) {
    final p = t.minPrice ?? 0;
    if (p > 0 && (base == null || p < (base.minPrice ?? 0))) base = t;
  }
  return base == null ? null : trimFinanceKey(base, model);
}
