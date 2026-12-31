import '../../../shared/layout/text_lines.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/config/feature_switches.dart';
import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/back_header.dart';
import '../../../shared/widgets/price_pair.dart' show OfferMonthlyLine;
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/pressable.dart';
import '../../../shared/widgets/tab_slide_switcher.dart';
import '../../../shared/widgets/tab_swipe.dart';
import '../../home/presentation/widgets/home_bits.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../../settings/bloc/theme_cubit.dart';
import '../bloc/offers_cubit.dart';
import '../data/offers_repository.dart';
import '../domain/offer_models.dart';
import '../domain/offer_time.dart';
import 'offer_price_bits.dart';
import '../../../shared/widgets/hj_car_icon.dart';
import 'offer_detail_sheet.dart';
import 'offer_categories.dart';
import 'offer_thumb.dart' show kOfferImageDecodeWidth, offerHeroTags;
import '../../../shared/motion/car_hero.dart';
import '../../../shared/motion/stagger_in.dart';
import '../../../shared/widgets/covering_offers.dart' show offersCovering;
import '../../../core/utils/bidi.dart' show ltrPercent;
import '../../account/presentation/registered_home_view.dart'
    show RegisteredHomeScope;
import '../../../shared/widgets/app_media.dart';
import '../../../core/design/tokens.dart';
import '../../../core/format/app_dates.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router/routes.dart';
import '../../../shared/icons/hj_icons.dart';
import '../../../core/theme/app_palette.dart';

/// The offers page — the website's /offers, section for section: one call
/// returns all active offers + the type catalog, and each type with offers
/// becomes a section (vehicle offers, maintenance offers, …). Brand filter
/// follows the app's Toyota/Lexus switch via BrandList, like the website.
final class OffersScreen extends StatelessWidget {
  const OffersScreen({super.key, this.initialTypeId, this.initialSlug});

  /// Deep-link filter (e.g. maintenance offers quick action).
  final int? initialTypeId;

  /// Deep-link to a SPECIFIC offer (its slug) — opens that offer's sheet.
  final String? initialSlug;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => OffersCubit(
        OffersRepository(sl<ApiClient>()),
        initialTypeId: initialTypeId,
        // «لسيارتك» on maintenance rows (same match as the home tab).
        withSupportedMap: true,
      ),
      child: _OffersView(initialSlug: initialSlug),
    );
  }
}

final class _OffersView extends StatefulWidget {
  const _OffersView({this.initialSlug});

  final String? initialSlug;

  @override
  State<_OffersView> createState() => _OffersViewState();
}

final class _OffersViewState extends State<_OffersView> {
  @override
  void initState() {
    super.initState();
    // Deep-link: the offer sheet fetches by slug on its own, so open it as
    // soon as the sheet host is mounted (independent of the list load).
    final slug = widget.initialSlug;
    if (slug != null && slug.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showOfferDetailSheet(context, slug);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    // State changes only on real data changes (no clock in it).
    final state = context.select((OffersCubit c) => c.state);
    final cubit = context.read<OffersCubit>();
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final brandKey = context.select((ThemeCubit c) => c.state.brandKey);
    final wantedDbId = brandKey == 'lexus' ? '2' : '1';

    return Column(
      children: [
        SafeArea(bottom: false, child: BackHeader(title: t.offersTitle)),
        Expanded(
          child: switch (state.status) {
            OffersStatus.loading => SkeletonList(
                itemCount: 4,
                itemHeight: context.rs(140),
              ),
            OffersStatus.error => AppErrorState(
                title: t.stateErrorTitle,
                message: t.stateErrorBody,
                retryLabel: t.stateRetry,
                onRetry: cubit.load,
              ),
            // Re-filters expired offers / day captions at Riyadh midnight
            // and on resume; the garage stream fills «لسيارتك» once loaded.
            OffersStatus.ready => OfferDayBuilder(
                builder: (context, now) => _GarageListener(
                  child: _Body(
                    state: state,
                    lang: lang,
                    wantedDbId: wantedDbId,
                    now: now,
                  ),
                ),
              ),
          },
        ),
      ],
    );
  }
}

/// Website offer-type ids: vehicle offers render as a horizontal rail of
/// photo cards (mockup "عروض السيارات"); every other type is a compact row.
const int _kVehicleTypeId = 2;
const int _kMaintenanceTypeId = 3;
const int _kPartsTypeId = 4;

/// Where an offer-type name is shown — the board words each one differently.
enum OfferTypeNameUse { chip, section, label }

/// Display name for an offer type (board Offers): fixed local wording for
/// the known website type ids, the backend name for any other type.
String offerTypeDisplayName(
  AppLocalizations t,
  int? typeId,
  String backendName,
  OfferTypeNameUse use,
) {
  final names = switch (typeId) {
    _kVehicleTypeId => (
        t.offTypeCarsChip,
        t.offTypeCarsSection,
        t.offTypeCarsLabel,
      ),
    _kMaintenanceTypeId => (
        t.offTypeMaintChip,
        t.offTypeMaintSection,
        t.offTypeMaintLabel,
      ),
    _kPartsTypeId => (
        t.offTypePartsChip,
        t.offTypePartsSection,
        t.offTypePartsLabel,
      ),
    _ => null,
  };
  if (names == null) return backendName;
  return switch (use) {
    OfferTypeNameUse.chip => names.$1,
    OfferTypeNameUse.section => names.$2,
    OfferTypeNameUse.label => names.$3,
  };
}

/// Rebuilds [child] when the signed-in user's garage loads (it used to
/// piggy-back on the removed 1 s cubit tick). Guests: just [child].
final class _GarageListener extends StatefulWidget {
  const _GarageListener({required this.child});

  final Widget child;

  @override
  State<_GarageListener> createState() => _GarageListenerState();
}

final class _GarageListenerState extends State<_GarageListener> {
  StreamSubscription<Object?>? _sub;
  Object? _hubCubit;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final hub = RegisteredHomeScope.maybeHubOf(context);
    if (hub == null || hub.user == null) return;
    final c = hub.cubit;
    if (identical(c, _hubCubit)) return;
    _hubCubit = c;
    _sub?.cancel();
    var garage = c.state.home.garage;
    _sub = c.stream.listen((st) {
      if (!identical(st.home.garage, garage) && mounted) {
        garage = st.home.garage;
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Offer ids that cover one of the signed-in user's cars (the home's
/// «لسيارتك» rule). Signed-in users only; reads the shell's shared home
/// cubit (created on first read — the same single request Home makes);
/// [_GarageListener] rebuilds once the garage has loaded.
Set<int> _offersForMyCars(BuildContext context, List<Map<String, dynamic>> rows) {
  final hub = RegisteredHomeScope.maybeHubOf(context);
  if (hub == null || hub.user == null || rows.isEmpty) return const {};
  final out = <int>{};
  for (final car in hub.cubit.state.home.garage) {
    out.addAll(offersCovering(
      rows,
      type: car.type,
      groupId: car.productGroupId,
      brandId: car.brandDbId,
    ));
  }
  return out;
}

final class _Body extends StatelessWidget {
  const _Body({
    required this.state,
    required this.lang,
    required this.wantedDbId,
    required this.now,
  });

  final OffersState state;
  final String lang;
  final String wantedDbId;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<OffersCubit>();
    final allMode = state.selectedTypeId == null;
    final mine = _offersForMyCars(context, state.supportedMap);
    // Live offers only (expired / not-started never listed); offers for
    // the user's cars first; «لسيارتك» chip narrows to them.
    final sections = state.sections(wantedDbId, now: now, mine: mine);
    final live = state.liveOffers(now);
    final hasMine = live
        .any((o) => mine.contains(o.id) && o.visibleForBrand(wantedDbId));
    // Board Offers: «لسيارتك N» heads «الكل» with the rich cards of the
    // offers that cover the customer's cars (registered with cars only);
    // the type sections below list the rest.
    final mineOffers = allMode && hasMine
        ? [
            for (final o in live)
              if (mine.contains(o.id) && o.visibleForBrand(wantedDbId)) o,
          ]
        : const <SiteOffer>[];
    final mineIds = {for (final o in mineOffers) o.id};
    final mineTags =
        offerHeroTags('offers-mine', mineOffers.map((o) => o.slug));
    final activeCar = RegisteredHomeScope.maybeHubOf(context)
        ?.cubit
        .state
        .home
        .car;
    // Board Offers: each chip carries its live offer count («الكل 7»).
    int countOf(int? typeId) => live
        .where((o) =>
            o.visibleForBrand(wantedDbId) &&
            (typeId == null || o.typeId == typeId))
        .length;

    // Type chips: All + only the types that actually have offers.
    // FeatureFlags.offerExtraCategories: the board's order and words
    // (… · التمويل · الحماية · قطع الغيار); off → catalog order as before.
    final extra = FeatureSwitches.offerExtraCategories;
    final present = state.types
        .where((ty) => live.any(
            (o) => o.typeId == ty.id && o.visibleForBrand(wantedDbId)))
        .toList();
    final chipTypes = extra ? boardOrderedTypes(present) : present;
    final board = extra
        ? boardSections(t, sections, lang, allMode: allMode)
        : <BoardOfferSection>[
            for (final (type, offers) in sections)
              if (offers.any((o) => !mineIds.contains(o.id)))
                (
                  title: offerTypeDisplayName(t, type.id, type.name(lang),
                      OfferTypeNameUse.section),
                  kind: type.kind,
                  typeId: type.id,
                  offers: [
                    for (final o in offers)
                      if (!mineIds.contains(o.id)) o,
                  ],
                ),
          ];
    final selectedIndex = state.selectedTypeId == null
        ? 0
        : chipTypes.indexWhere((ty) => ty.id == state.selectedTypeId) + 1;
    final current = selectedIndex < 0 ? 0 : selectedIndex;

    // Horizontal fling moves across the type tabs (All → … ), RTL-aware.
    void goTo(int i) {
      if (i < 0 || i > chipTypes.length || i == current) return;
      cubit.selectType(i == 0 ? null : chipTypes[i - 1].id);
    }

    return TabSwipe(
      onNext: () => goTo(current + 1),
      onPrev: () => goTo(current - 1),
      // Title + chips stay pinned; only the offers content slides between
      // tabs (directional push, matching the swipe/chip direction).
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: context.rs(8)),
          FilterChipsRow(
            labels: [
              '${t.homeAll} ${countOf(null)}',
              ...chipTypes.map((ty) => '${extra
                  ? offerKindChip(t, ty, lang)
                  : offerTypeDisplayName(
                      t, ty.id, ty.name(lang), OfferTypeNameUse.chip)} '
                  '${countOf(ty.id)}'),
            ],
            selectedIndex: current,
            onSelected: (i) =>
                cubit.selectType(i == 0 ? null : chipTypes[i - 1].id),
          ),
          // Breathing room under the pinned chips: scrolled cards used to
          // run right up to the chips' bottom edge (owner 2026-11-07).
          SizedBox(height: context.rs(Space.s)),
          // «لسيارتك» is a section on «الكل» (board Offers), not a chip.
          Expanded(
            child: TabSlideSwitcher(
              index: current,
              child: RefreshIndicator(
                onRefresh: cubit.load,
                // Columns follow the REAL pane width (phone, iPad side pane,
                // unfolded Fold) — never the platform.
                child: LayoutBuilder(builder: (context, box) {
                  final cols = box.maxWidth >= 720 ? 2 : 1;
                  return CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      if (sections.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: AppEmptyState(
                            icon: HjGlyph.offer,
                            title: t.offersEmpty,
                            actionLabel: t.cartBrowse,
                            onAction: () => context.push(Routes.onlineStore),
                          ),
                        ),
                      if (mineOffers.isNotEmpty) ...[
                        SliverToBoxAdapter(
                          child: _SectionHeader(
                            title: t.offersForYourCar,
                            count: mineOffers.length,
                            subtitle: activeCar == null
                                ? null
                                : t.modelOffersFor(activeCar.carLine(lang)),
                          ),
                        ),
                        SliverPadding(
                          padding: EdgeInsetsDirectional.symmetric(
                            horizontal: context.rs(16),
                          ),
                          sliver: SliverList.separated(
                            itemCount: mineOffers.length,
                            separatorBuilder: (_, _) =>
                                SizedBox(height: context.rs(10)),
                            // Staggered entrance (80 ms apart by index).
                            itemBuilder: (context, i) => StaggerIn(
                              index: i,
                              child: MineOfferCard(
                                offer: mineOffers[i],
                                lang: lang,
                                carName: activeCar?.carTitle(lang),
                                heroTag: mineTags[i],
                              ),
                            ),
                          ),
                        ),
                      ],
                      for (final s in board) ...[
                        SliverToBoxAdapter(
                          child: _SectionHeader(
                            title: s.title,
                            count: s.offers.length,
                            onSeeAll: allMode
                                ? () => cubit.selectType(s.typeId)
                                : null,
                          ),
                        ),
                        // Board «عروض التمويل»: bank cards on a rail
                        // (FeatureFlags.offerExtraCategories).
                        if (extra && s.kind == OfferKind.finance)
                          SliverToBoxAdapter(
                            child: FinanceOfferRail(
                              offers: s.offers,
                              lang: lang,
                            ),
                          )
                        // Every offer type gets the car offers' photo
                        // card (image, countdown, «لسيارتك»): a rail on
                        // «الكل», a list / grid on its own tab.
                        else if (allMode)
                          SliverToBoxAdapter(
                            child: _OfferRail(
                              heroScope: 'offers-${s.typeId}',
                              offers: s.offers,
                              lang: lang,
                              now: now,
                              paneWidth: box.maxWidth,
                              mine: mine,
                            ),
                          )
                        else
                          _OfferGrid(
                            heroScope: 'offers-${s.typeId}',
                            offers: s.offers,
                            lang: lang,
                            now: now,
                            cols: cols,
                            asCards: true,
                            mine: mine,
                          ),
                      ],
                      // The shell adds the tab bar's clearance to padding.bottom.
                      SliverToBoxAdapter(
                          child: SizedBox(
                              height: MediaQuery.paddingOf(context).bottom +
                                  context.rs(24))),
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Mockup section header: "عروض السيارات 3" (t-head + muted count) with the
/// brand "عرض الكل" link at the end, which jumps to that type's chip.
final class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.count,
    this.onSeeAll,
    this.subtitle,
  });

  final String title;
  final int count;
  final VoidCallback? onSeeAll;

  /// Board Offers «لسيارتك»: «عروض تشمل كامري 2024 · ABC 12••».
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
          context.rs(20), context.rs(18), context.rs(10), context.rs(6)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
              Text.rich(
                TextSpan(children: [
                  TextSpan(
                    text: title,
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.title),
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface),
                  ),
                  TextSpan(
                    text: '  $count',
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        fontWeight: FontWeight.w400,
                        color: scheme.onSurfaceVariant),
                  ),
                ]),
                maxLines: context.lines(1),
                overflow: context.clip,
              ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      maxLines: context.lines(1),
                      overflow: context.clip,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            if (onSeeAll != null)
              TextButton(
                onPressed: onSeeAll,
                style: TextButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  padding: EdgeInsets.symmetric(horizontal: context.rs(10)),
                  foregroundColor: AppPalette.of(context).link,
                  textStyle: TextStyle(
                      fontFamily: kAppFontFamily,
                      fontSize: context.rf(TypeScale.label),
                      fontWeight: FontWeight.w700),
                ),
                child: Text(t.homeViewAll),
              ),
          ],
        ),
      ),
    );
  }
}

/// Horizontal rail of 300pt photo cards (mockup vehicle offers). Few items,
/// so a plain Row in a horizontal scroller keeps natural card heights.
final class _OfferRail extends StatelessWidget {
  const _OfferRail({
    required this.offers,
    required this.lang,
    required this.now,
    required this.paneWidth,
    required this.heroScope,
    this.mine = const {},
  });

  final List<SiteOffer> offers;
  final String lang;
  final DateTime now;
  final double paneWidth;

  /// Hero-tag scope: each card's image flies into the offer detail.
  final String heroScope;

  /// Offer ids that cover one of the user's cars («لسيارتك»).
  final Set<int> mine;

  @override
  Widget build(BuildContext context) {
    // 300pt like the mockup; a single offer fills the pane instead.
    final full = paneWidth - context.rs(32);
    final width = offers.length == 1 ? full : (full - 40).clamp(220.0, 300.0);
    final tags = offerHeroTags(heroScope, offers.map((o) => o.slug));
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      padding: EdgeInsetsDirectional.symmetric(horizontal: context.rs(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, o) in offers.indexed) ...[
            if (i > 0) SizedBox(width: context.rs(10)),
            // Staggered entrance (fadeIn + slideY .2, 80 ms apart).
            StaggerIn(
              index: i,
              child: SizedBox(
                width: width,
                child: OfferCard(
                  offer: o,
                  lang: lang,
                  now: now,
                  forMyCar: mine.contains(o.id),
                  heroTag: tags[i],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Vertical list (1 column) or grid (2 columns on wide panes) of either
/// photo cards or compact rows.
final class _OfferGrid extends StatelessWidget {
  const _OfferGrid({
    required this.offers,
    required this.lang,
    required this.now,
    required this.cols,
    required this.asCards,
    required this.heroScope,
    this.mine = const {},
  });

  /// Hero-tag scope: each card's image flies into the offer detail.
  final String heroScope;

  final List<SiteOffer> offers;
  final String lang;
  final DateTime now;
  final int cols;
  final bool asCards;

  /// Offer ids that cover one of the user's cars («لسيارتك» on rows).
  final Set<int> mine;

  @override
  Widget build(BuildContext context) {
    // First appearance staggers in (StaggerScope); scrolling back never
    // replays it, and Reduce Motion skips it.
    final tags = offerHeroTags(heroScope, offers.map((o) => o.slug));
    Widget item(int i) => StaggerIn(
          index: i,
          child: asCards
              ? OfferCard(
                  offer: offers[i],
                  lang: lang,
                  now: now,
                  forMyCar: mine.contains(offers[i].id),
                  heroTag: tags[i],
                )
              : OfferRow(
                  offer: offers[i],
                  lang: lang,
                  now: now,
                  forMyCar: mine.contains(offers[i].id),
                ),
        );

    return StaggerScope(child: SliverPadding(
      padding: EdgeInsetsDirectional.symmetric(horizontal: context.rs(16)),
      sliver: SliverList.separated(
        itemCount: (offers.length + cols - 1) ~/ cols,
        separatorBuilder: (_, _) => SizedBox(height: context.rs(10)),
        itemBuilder: (context, r) => cols == 1
            ? item(r)
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var k = 0; k < cols; k++) ...[
                    if (k > 0) SizedBox(width: context.rs(10)),
                    Expanded(
                      child: r * cols + k < offers.length
                          ? item(r * cols + k)
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
      ),
    ));
  }
}

/// Board Offers / HomeServiceDue prices (FeatureFlags.offerPrices). Car
/// offers: «يبدأ من ⃀ 129,900» ([from]); service offers: the struck old
/// price over the offer price, end-aligned ([stacked]). Empty while the
/// flag is off or the offer carries no price.
final class OfferPriceTag extends StatelessWidget {
  const OfferPriceTag({
    super.key,
    required this.offer,
    this.from = false,
    this.stacked = false,
  });

  final SiteOffer offer;
  final bool from;
  final bool stacked;

  /// Whether a tag would render (callers skip the gap before it).
  static bool shows(SiteOffer o, {bool from = false}) {
    if (!FeatureSwitches.offerPrices) return false;
    final p = from ? o.priceFrom : (o.priceAfter ?? o.priceFrom);
    return p != null && p > 0;
  }

  @override
  Widget build(BuildContext context) {
    if (!shows(offer, from: from)) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    if (from) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            t.homeFrom,
            style: TextStyle(
              fontSize: context.rf(TypeScale.small),
              color: scheme.onSurfaceVariant,
            ),
          ),
          SizedBox(width: context.rs(6)),
          PriceText(
            price: offer.priceFrom,
            currency: t.currency,
            contactForPrice: '',
            fontSize: context.rf(TypeScale.title),
          ),
          SizedBox(width: context.rs(6)),
          Flexible(child: VatNote(fontSize: context.rf(TypeScale.micro))),
        ],
      );
    }
    final now = offer.priceAfter ?? offer.priceFrom!;
    // The offer's own before/after pair — the same item, so truthful.
    final saving = offerSaving(offer.priceBefore, now);
    final old = saving == null
        ? null
        : StruckPrice(price: offer.priceBefore!, fontSize: context.rf(TypeScale.small));
    final price = PriceText(
      price: now,
      currency: t.currency,
      contactForPrice: '',
      fontSize: context.rf(TypeScale.bodyLarge),
    );
    // MoC: every price carries «شامل ضريبة القيمة المضافة».
    final extras = <Widget>[
      if (saving != null)
        OfferSavingLabel(
            before: offer.priceBefore, now: now, fontSize: context.rf(TypeScale.caption)),
      VatNote(fontSize: context.rf(TypeScale.micro)),
    ];
    return stacked
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [?old, price, ...extras],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: context.rs(6),
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [price, ?old],
              ),
              ...extras,
            ],
          );
  }
}

/// Board Offers «الحماية وقطع الغيار» rows: an 84pt brand square «25%» over
/// «خصم» (FeatureFlags.offerPrices; `discountPercent`, no price).
final class OfferDiscountBadge extends StatelessWidget {
  const OfferDiscountBadge({super.key, required this.offer});

  final SiteOffer offer;

  static bool shows(SiteOffer o) =>
      FeatureSwitches.offerPrices && (o.discountPercent ?? 0) > 0;

  @override
  Widget build(BuildContext context) {
    if (!shows(offer)) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final pct = offer.discountPercent!;
    final label = ltrPercent('${pct % 1 == 0 ? pct.toInt() : pct}');
    return Semantics(
      label: '$label ${t.ofDiscountWord}',
      excludeSemantics: true,
      child: Container(
        width: 84,
        height: 84,
        decoration: BoxDecoration(
          color: scheme.primary,
          borderRadius: Corners.card,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontSize: context.rf(24),
                fontWeight: FontWeight.w700,
                color: scheme.onPrimary,
              ),
            ),
            Text(
              t.ofDiscountWord,
              style: TextStyle(
                fontSize: context.rf(TypeScale.caption),
                color: scheme.onPrimary.withValues(alpha: 0.85),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Days left on an offer (Riyadh calendar days; shared helper).
int? _daysLeft(SiteOffer offer, DateTime now) =>
    offerDaysLeft(offer.endDate, now);

/// Compact offer row (mockup maintenance offers): icon tile, type label,
/// title and "N days left". The list payload carries no prices, so the
/// mockup's struck-through price column is not shown.
final class OfferRow extends StatelessWidget {
  const OfferRow({
    super.key,
    required this.offer,
    required this.lang,
    required this.now,
    this.forMyCar = false,
  });

  final SiteOffer offer;
  final String lang;
  final DateTime now;

  /// One of the user's cars is covered: board «✓ لسيارتك» replaces the
  /// type label (icon + words, never colour alone).
  final bool forMyCar;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final days = _daysLeft(offer, now);
    final caption = days == null
        ? null
        : offer.endDate!.isAfter(now)
            ? t.homeDaysLeft(days)
            : t.offersEnded;
    return Pressable(
      child: Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => showOfferDetailSheet(context, offer.slug),
          child: Container(
            constraints: const BoxConstraints(minHeight: 72),
            padding: EdgeInsetsDirectional.symmetric(
                horizontal: context.rs(14), vertical: context.rs(12)),
            decoration: softCardDecoration(context, radius: 20),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: Corners.media,
                  ),
                  child: iconGlyph(
                    offer.typeId == _kMaintenanceTypeId
                        ? Icons.calendar_today_outlined
                        : HjGlyph.offer,
                    size: IconSizes.l,
                    color: scheme.primary,
                  ),
                ),
                SizedBox(width: context.rs(12)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (forMyCar)
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.check_rounded,
                              size: 14, color: scheme.primary),
                          SizedBox(width: context.rs(4)),
                          Flexible(
                            child: Text(
                              t.offersForYourCar,
                              maxLines: context.lines(1),
                              overflow: context.clip,
                              style: TextStyle(
                                  fontSize: context.rf(TypeScale.small),
                                  fontWeight: FontWeight.w700,
                                  color: scheme.primary),
                            ),
                          ),
                        ])
                      else
                        Text(
                          offerTypeDisplayName(t, offer.typeId,
                              offer.typeName(lang), OfferTypeNameUse.label),
                          maxLines: context.lines(1),
                          overflow: context.clip,
                          style: TextStyle(
                              fontSize: context.rf(TypeScale.small),
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurfaceVariant),
                        ),
                      SizedBox(height: context.rs(2)),
                      Text(
                        offer.title(lang),
                        maxLines: context.lines(2),
                        overflow: context.clip,
                        style: TextStyle(
                            fontSize: context.rf(TypeScale.bodyLarge),
                            fontWeight: FontWeight.w700,
                            height: 1.4),
                      ),
                      if (caption != null) ...[
                        SizedBox(height: context.rs(2)),
                        Text(
                          caption,
                          style: TextStyle(
                              fontSize: context.rf(TypeScale.small),
                              color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ],
                  ),
                ),
                // Board Offers: no chevron — the whole card is the target;
                // the price column ends the row (FeatureFlags.offerPrices).
                if (OfferPriceTag.shows(offer)) ...[
                  SizedBox(width: context.rs(10)),
                  OfferPriceTag(offer: offer, stacked: true),
                ] else if (OfferDiscountBadge.shows(offer)) ...[
                  SizedBox(width: context.rs(14)),
                  OfferDiscountBadge(offer: offer),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Offer card — image, type tag, title, excerpt and the live countdown,
/// like the mockup's vehicle offer card (white card, inset photo).
final class OfferCard extends StatelessWidget {
  const OfferCard({
    super.key,
    required this.offer,
    required this.lang,
    required this.now,
    this.forMyCar = false,
    this.expand = false,
    this.heroTag,
  });

  final SiteOffer offer;
  final String lang;
  final DateTime now;

  /// Shared with the offer detail: the card's image flies into its header
  /// (as on the Home offer cards). Null: no flight.
  final String? heroTag;

  /// The customer's own car is among this offer's supported vehicles.
  final bool forMyCar;

  /// Fixed-height rail mode: the countdown anchors to the card bottom so
  /// short excerpts never leave a dead gap in the middle.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Pressable(
      child: Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => showOfferDetailSheet(
            context,
            offer.slug,
            heroTag: heroTag,
            image: offer.image(lang),
          ),
          child: Container(
            padding: EdgeInsets.all(context.rs(8)),
            // Mockup: white card on the grey page, image inset at the top.
            decoration: softCardDecoration(context, radius: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    CarHero(
                      tag: heroTag,
                      // MediaKind.offerCover: the 16:9 artwork on the dark
                      // offer stage; a missing photo leaves the stage with
                      // the faint car shadow. The detail's decode width: its
                      // header is this cached file, no reload after the hero.
                      child: AppMedia(
                        kind: MediaKind.offerCover,
                        url: offer.image(lang),
                        framed: true,
                        radius: Radii.tile,
                        decodeWidth: kOfferImageDecodeWidth,
                      ),
                    ),
                    // "FOR YOUR VEHICLE" — check + label pill, top-start.
                    if (forMyCar)
                      PositionedDirectional(
                        top: 10,
                        start: 10,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: context.rs(10),
                              vertical: context.rs(5)),
                          decoration: BoxDecoration(
                            color: scheme.surface,
                            borderRadius: Corners.pill,
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.check_rounded,
                                size: 14, color: scheme.primary),
                            SizedBox(width: context.rs(4)),
                            Text(
                              t.offersForYourCar,
                              style: TextStyle(
                                  color: scheme.primary,
                                  fontSize: context.rf(TypeScale.small),
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0),
                            ),
                          ]),
                        ),
                      ),
                  ],
                ),
                _content(context, scheme),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Type label, title, excerpt, then the countdown strip. In [expand] mode
  /// (fixed-height rail) a Spacer pushes the strip to the bottom so cards
  /// stay aligned no matter how long the excerpt is.
  Widget _content(BuildContext context, ColorScheme scheme) {
    final excerpt = offer.excerpt(lang);
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
            offerTypeDisplayName(AppLocalizations.of(context), offer.typeId,
                offer.typeName(lang), OfferTypeNameUse.label),
            maxLines: context.lines(1),
            overflow: context.clip,
            style: TextStyle(
                fontSize: context.rf(TypeScale.small),
                fontWeight: FontWeight.w700,
                color: scheme.onSurfaceVariant)),
        SizedBox(height: context.rs(4)),
        Text(
          offer.title(lang),
          maxLines: context.lines(2),
          overflow: context.clip,
          style: TextStyle(
              fontSize: context.rf(TypeScale.bodyLarge),
              fontWeight: FontWeight.w700,
              height: 1.4),
        ),
        if (excerpt.isNotEmpty) ...[
          SizedBox(height: context.rs(4)),
          Text(excerpt,
              maxLines: context.lines(1),
              overflow: context.clip,
              style: TextStyle(
                  fontSize: context.rf(TypeScale.small), color: scheme.onSurfaceVariant)),
        ],
        // Board Offers car card: «يبدأ من ⃀ 129,900» (FeatureFlags.offerPrices).
        if (OfferPriceTag.shows(offer, from: true)) ...[
          SizedBox(height: context.rs(6)),
          OfferPriceTag(offer: offer, from: true),
          // «من Y/شهرياً» — LowestMonthly of the covered model year(s).
          OfferMonthlyLine(offerId: offer.id),
        ],
        SizedBox(height: context.rs(10)),
        if (expand) const Spacer(),
        OfferCountdown(endDate: offer.endDate),
      ],
    );
    final padded = Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
          context.rs(6), context.rs(10), context.rs(6), context.rs(6)),
      child: column,
    );
    return expand ? Expanded(child: padded) : padded;
  }
}

/// The offer countdown. It owns its own clock (no cubit tick, so the lists
/// around it never rebuild every second):
///
/// * 24 h or more left → a day caption («متبقٍ 5 أيام»), refreshed at the
///   next Riyadh midnight or when the last 24 h start;
/// * under 24 h → HOUR/MIN/SEC tiles ticking every second (every minute,
///   without the seconds tile, under Reduce Motion);
/// * the timer stops while the route is hidden (TickerMode off) or the app
///   is in the background, and resyncs on return;
/// * ended → «انتهى».
/// Board Offers «لسيارتك»: the rich card — the offer's photo (inset, like
/// every other offer card; owner 2026-11-07), the type pill and
/// «✓ لسيارتك», title + excerpt, the price block when the API sends it
/// (FeatureFlags.offerPrices), «✓ يشمل سيارتك · كامري 2024», the validity
/// with «الشروط والأحكام», and the live countdown.
final class MineOfferCard extends StatelessWidget {
  const MineOfferCard({
    super.key,
    required this.offer,
    required this.lang,
    this.carName,
    this.heroTag,
  });

  final SiteOffer offer;
  final String lang;
  final String? carName;

  /// Shared with the offer detail: the photo flies into its header.
  final String? heroTag;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    Widget pill(String text, {required Color bg, required Color fg, IconData? icon}) =>
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(color: bg, borderRadius: Corners.pill),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                text,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.caption),
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
              if (icon != null) ...[
                const SizedBox(width: 3),
                Icon(icon, size: IconSizes.s, color: fg),
              ],
            ],
          ),
        );
    final excerpt = offer.excerpt(lang).trim();
    final end = offer.endDate;
    return Material(
      color: scheme.surface,
      borderRadius: Corners.card,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showOfferDetailSheet(
          context,
          offer.slug,
          heroTag: heroTag,
          image: offer.image(lang),
        ),
        child: Padding(
          padding: EdgeInsets.all(context.rs(8)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // The offer artwork, inset like OfferCard (same stage, decode
              // width and hero, so the detail opens on the cached file).
              CarHero(
                tag: heroTag,
                child: AppMedia(
                  kind: MediaKind.offerCover,
                  url: offer.image(lang),
                  framed: true,
                  radius: Radii.tile,
                  decodeWidth: kOfferImageDecodeWidth,
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                    context.rs(8), context.rs(12), context.rs(8), context.rs(8)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (offer.typeName(lang).isNotEmpty)
                    pill(
                      offer.typeName(lang),
                      bg: scheme.surfaceContainerHighest,
                      fg: scheme.onSurface,
                    ),
                  pill(
                    t.offersForYourCar,
                    bg: scheme.primary.withValues(alpha: 0.10),
                    fg: scheme.primary,
                    icon: Icons.check_rounded,
                  ),
                ],
              ),
              SizedBox(height: context.rs(10)),
              Text(
                offer.title(lang),
                style: TextStyle(
                  fontSize: context.rf(TypeScale.title),
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (excerpt.isNotEmpty) ...[
                SizedBox(height: context.rs(4)),
                Text(
                  excerpt,
                  maxLines: context.lines(2),
                  overflow: context.clip,
                  style: TextStyle(fontSize: context.rf(TypeScale.small), color: muted),
                ),
              ],
              if (OfferPriceTag.shows(offer)) ...[
                SizedBox(height: context.rs(10)),
                OfferPriceTag(offer: offer, stacked: true),
              ],
              SizedBox(height: context.rs(10)),
              Row(
                children: [
                  Icon(Icons.check_circle_outline_rounded, size: IconSizes.s, color: scheme.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      [t.offersCoversYourCar, if ((carName ?? '').isNotEmpty) carName!].join(' · '),
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        fontWeight: FontWeight.w700,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
              if (end != null) ...[
                SizedBox(height: context.rs(8)),
                Row(
                  children: [
                    Icon(Icons.event_outlined, size: IconSizes.s, color: muted),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        t.offersValidUntil(
                          formatDate(end, DatePatterns.dayMonthYear, lang),
                        ),
                        style: TextStyle(fontSize: context.rf(TypeScale.small), color: muted),
                      ),
                    ),
                    Text(
                      t.offersTerms,
                      // Links are ink, underlined (owner rule: never red);
                      // the whole card is the tap target (≥ 44 pt).
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: context.rs(10)),
                OfferCountdown(endDate: end),
              ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class OfferCountdown extends StatefulWidget {
  const OfferCountdown({super.key, required this.endDate, this.clock});

  final DateTime? endDate;

  /// Test seam (defaults to [DateTime.now]).
  final DateTime Function()? clock;

  @override
  State<OfferCountdown> createState() => _OfferCountdownState();
}

final class _OfferCountdownState extends State<OfferCountdown>
    with WidgetsBindingObserver {
  Timer? _timer;
  bool _visible = true;
  bool _foreground = true;
  bool _reduceMotion = false;

  DateTime _now() => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.of(context);
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _schedule();
  }

  @override
  void didUpdateWidget(OfferCountdown old) {
    super.didUpdateWidget(old);
    if (old.endDate != widget.endDate) _schedule();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    _foreground = s == AppLifecycleState.resumed;
    if (_foreground && mounted) setState(() {});
    _schedule();
  }

  /// One timer at a time, for the next moment the display changes.
  void _schedule() {
    _timer?.cancel();
    _timer = null;
    final end = widget.endDate;
    if (end == null || !_visible || !_foreground) return;
    final now = _now();
    final left = end.difference(now);
    if (left <= Duration.zero) return;
    final Duration wait;
    if (left >= const Duration(hours: 24)) {
      final midnight = nextRiyadhMidnight(now).difference(now);
      final last24 = left - const Duration(hours: 24);
      wait = midnight < last24 ? midnight : last24;
    } else {
      wait = _reduceMotion
          ? Duration(seconds: 60 - now.second)
          : Duration(milliseconds: 1000 - now.millisecond);
    }
    _timer = Timer(wait + const Duration(milliseconds: 5), () {
      if (!mounted) return;
      setState(() {});
      _schedule();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final end = widget.endDate;
    final now = _now();
    final remaining = end == null ? Duration.zero : end.difference(now);
    if (end == null || remaining <= Duration.zero) {
      return Text(
        t.offersEnded,
        style: TextStyle(
            fontSize: context.rf(TypeScale.small),
            fontWeight: FontWeight.w700,
            color: scheme.onSurfaceVariant),
      );
    }
    if (remaining >= const Duration(hours: 24)) {
      return Row(children: [
        Icon(Icons.schedule_rounded, size: IconSizes.s, color: scheme.onSurfaceVariant),
        SizedBox(width: context.rs(6)),
        Flexible(
          child: Text(
            t.homeDaysLeft(offerDaysLeft(end, now) ?? 0),
            style: TextStyle(
                fontSize: context.rf(TypeScale.label),
                fontWeight: FontWeight.w700,
                color: scheme.onSurface),
          ),
        ),
      ]);
    }
    final tiles = <(String, String)>[
      ('${remaining.inHours}'.padLeft(2, '0'), t.offersHour),
      ('${remaining.inMinutes % 60}'.padLeft(2, '0'), t.offersMin),
      if (!_reduceMotion)
        ('${remaining.inSeconds % 60}'.padLeft(2, '0'), t.offersSec),
    ];
    return Row(
      children: [
        for (final (i, (value, label)) in tiles.indexed) ...[
          if (i > 0) SizedBox(width: context.rs(6)),
          Expanded(
            child: Container(
              padding: EdgeInsets.symmetric(vertical: context.rs(6)),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: Corners.thumb,
              ),
              child: Column(
                children: [
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.subtitle),
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  // Board: 11 pt unit at 80% ink; its own node so the
                  // units read apart from the ticking digits.
                  Semantics(
                    container: true,
                    child: Text(
                      label,
                      maxLines: context.lines(1),
                      style: TextStyle(
                          fontSize: context.rf(TypeScale.caption),
                          color: scheme.onSurface.withValues(alpha: 0.8)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
