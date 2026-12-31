import '../../../shared/layout/text_lines.dart';
import '../../../core/theme/app_palette.dart';
import '../bloc/car_sheet_cubit.dart';
import '../../../shared/navigation/deep_link_once.dart';
import '../../../shared/widgets/hj_car_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import '../../../shared/widgets/search_outline_icon.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/injector.dart';
import '../../../core/storage/local_store.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/motion/bump_on_change.dart';
import '../../../shared/motion/car_hero.dart';
import '../../../shared/motion/stagger_in.dart';
import '../../../shared/navigation/sheet_routes.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router/routes.dart';
import '../../../shared/widgets/auth_text_field.dart' show authLineStrong;
import '../../../shared/widgets/cars_header.dart';
import '../../home/data/home_repository.dart';
import '../../home/domain/home_models.dart';
import '../../home/presentation/widgets/home_bits.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../../settings/bloc/theme_cubit.dart';
import '../../cart/bloc/cart_cubit.dart';
import '../bloc/collections_cubits.dart';
import '../bloc/online_store_cubit.dart';
import '../../vehicles/domain/car_category.dart';
import 'car_sheet.dart';
import '../../vehicles/presentation/widgets/car_card.dart';
import '../../vehicles/presentation/widgets/car_list_controls.dart';
import 'purchase_complete_screen.dart';
import 'widgets/filter_drawer.dart';
import 'widgets/online_store_states.dart';
import '../../../shared/layout/fold_layout.dart' show appLayoutOf, wideLayoutAt;
import '../../../shared/layout/fold_posture.dart' show BookPanes, FoldPosture, FoldPostureKind;
import '../../../shared/widgets/app_media.dart';
import '../../../core/design/tokens.dart';
import '../../../shared/icons/hj_icons.dart';

/// Online car store — the website's /online grid with the sidebar filters
/// moved into a trailing drawer, and the car detail as a hero bottom sheet.
final _modelsCounts = <String, Future<int?>>{};

/// The brand's catalogue size («كل الموديلات · 34» on the online store's
/// segment), from the home feed the models page also reads — served by
/// the stale-while-revalidate cache, asked once per brand and session
/// (a failed fetch is retried next time).
Future<int?> storeModelsCount(String brandKey) =>
    _modelsCounts.putIfAbsent(brandKey, () async {
      final feed = await sl<HomeRepository>().fetch(brandKey);
      if (feed == null) _modelsCounts.remove(brandKey);
      return feed?.vehicles.length;
    });

final class OnlineStoreScreen extends StatelessWidget {
  const OnlineStoreScreen({super.key, this.initialQuery, this.initialSlug});

  /// Pre-filled search (a model name from the model page).
  final String? initialQuery;

  /// A shared /online/{slug} link (r31 #32): that car opens once the list
  /// is in; a car no longer listed says so.
  final String? initialSlug;

  @override
  Widget build(BuildContext context) {
    final brandKey = context.select((ThemeCubit c) => c.state.brandKey);
    return BlocProvider(
      key: ValueKey('store-$brandKey'),
      create: (_) {
        final c = OnlineStoreCubit(sl(), brandKey: brandKey);
        final q = initialQuery?.trim() ?? '';
        if (q.isNotEmpty) c.setQuery(q);
        return c;
      },
      child: Builder(
        builder: (context) {
          final slug = (initialSlug ?? '').trim().toLowerCase();
          return DeepLinkOnce(
            active: slug.isNotEmpty,
            ready: context.select(
              (OnlineStoreCubit c) => c.state.status != StoreStatus.loading,
            ),
            open: (context) async {
              final v = context
                  .read<OnlineStoreCubit>()
                  .state
                  .vehicles
                  .where((v) => (v.slug ?? '').toLowerCase() == slug)
                  .firstOrNull;
              if (v == null) return false;
              await openCarSheet(context, v);
              return true;
            },
            child: const _StoreView(),
          );
        },
      ),
    );
  }
}

final class _StoreView extends StatelessWidget {
  const _StoreView();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final state = context.watch<OnlineStoreCubit>().state;
    final cubit = context.read<OnlineStoreCubit>();
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;

    // Search pill + round filter button (phone: under the segment; iPad:
    // in the top bar above the detail pane, iPad_StoreOnline).
    final search = Row(
      children: [
        Expanded(
          child: TextField(
            onChanged: cubit.setQuery,
            decoration: InputDecoration(
              // iPad_StoreOnline: the top-bar search reads «موديل».
              // Board StoreOnline: «ابحث عن موديل أو فئة» (iPad top bar:
              // «ابحث عن موديل»).
              hintText: MediaQuery.sizeOf(context).width >= 1000
                  ? t.storeSearchModel
                  : t.storeSearchModelOrTrim,
              prefixIcon: const SearchOutlineIcon(size: 20),
              isDense: true,
              filled: true,
              fillColor: scheme.surface,
              // StoreOnline: 1px hairline pill; focus = 2px ink
              // (never brand red — owner decision).
              // Board: a 1px --line-strong outline.
              border: OutlineInputBorder(
                borderRadius: Corners.pill,
                borderSide: BorderSide(color: authLineStrong(context)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: Corners.pill,
                borderSide: BorderSide(color: authLineStrong(context)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: Corners.pill,
                borderSide: BorderSide(color: scheme.onSurface, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 13,
              ),
            ),
          ),
        ),
        // The filter disc beside the search on every width (phone
        // included, board OnlineFilter): it opens the same filters panel
        // over the list; its count = the filters the panel has set. Not in
        // a book pane (board Duo_Half_Book_Store: the search alone).
        if (!BookPanes.inPane(context)) ...[
          SizedBox(width: context.rs(10)),
          Stack(
            clipBehavior: Clip.none,
            children: [
              Material(
                color: scheme.surface,
                // StoreOnline: a white disc with a 1px --line-strong ring.
                shape: CircleBorder(
                  side: BorderSide(color: authLineStrong(context)),
                ),
                child: InkWell(
                  key: const ValueKey('store-filter-open'),
                  customBorder: const CircleBorder(),
                  onTap: () => showEndDrawerSheet(
                    context,
                    // OnlineFilter board: a WHITE panel, grey close disc.
                    backgroundColor: scheme.surface,
                    builder: (_) => BlocProvider.value(
                      value: cubit,
                      child: const StoreFilterDrawer(),
                    ),
                  ),
                  child: SizedBox(
                    width: context.rs(46),
                    height: context.rs(46),
                    // a11y: name the control itself (the icon's own
                    // label was dropped from the web semantics tree).
                    child: Semantics(
                      button: true,
                      label: state.activeFilterCount > 0
                          ? '${t.storeFilters}, ${state.activeFilterCount}'
                          : t.storeFilters,
                      excludeSemantics: true,
                      child: const Icon(Icons.tune_rounded, size: 22),
                    ),
                  ),
                ),
              ),
              if (state.activeFilterCount > 0)
                PositionedDirectional(
                  top: -2,
                  end: -2,
                  child: IgnorePointer(
                    child: Container(
                      key: const ValueKey('store-filter-count'),
                      constraints: const BoxConstraints(minWidth: 18),
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        borderRadius: Corners.pill,
                      ),
                      child: Text(
                        '${state.activeFilterCount}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: TypeScale.micro,
                          height: 1.5,
                          fontWeight: FontWeight.w700,
                          color: scheme.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
    // StoreOnline board: «ميزانيتك الشهرية» caps, the type chips, then
    // «4 سيارات · حتى 2,000 شهريًا» with the sort — they scroll with the
    // cards (phone) or head the list column (iPad).
    final controls = <Widget>[
      if (state.status == StoreStatus.ready && state.vehicles.isNotEmpty) ...[
        // Book pane (Duo_Half_Book_Store): the board's title and chips only.
        if (state.lowest != null &&
            !BookPanes.inPane(context) &&
            CarBudgetChips.visible(state.budgetCount, state.monthlyCap)) ...[
          CarBudgetChips(
            countOf: state.budgetCount,
            selected: state.monthlyCap,
            onSelect: cubit.setMonthlyCap,
          ),
          SizedBox(height: context.rs(10)),
        ],
        _CategoryChips(state: state, onSelect: cubit.selectOnlyCategory),
        // Board StoreOnline: «عليها عروض الآن» — the cars an offer covers,
        // as a rail before the list (hidden while that chip filters).
        // Book pane (Duo_Half_Book_Store): the compact list, no rail.
        if (state.hasOffers &&
            !BookPanes.inPane(context) &&
            !state.categories.contains(OnlineStoreState.offerKey))
          _OffersNowRail(
            state: state,
            lang: lang,
            onAll: () => cubit.selectOnlyCategory(OnlineStoreState.offerKey),
          ),
        if (!BookPanes.inPane(context))
        CarResultLine(
          count: state.filtered.length,
          cap: state.monthlyCap,
          sort: state.sort,
          onSort: cubit.setSort,
        ),
      ],
    ];
    final top = <Widget>[
      // Mockup: back chevron + big "Cars" title, segment (online | all
      // models), then search + round filter button.
      // StoreOnline board: «كل الموديلات · 34» — the catalogue count from
      // the (disk-cached) home feed the models page reads.
      FutureBuilder<int?>(
        future: storeModelsCount(
          context.select((ThemeCubit c) => c.state.brandKey),
        ),
        builder: (context, models) => CarsHeader(
          online: true,
          subtitle: state.status == StoreStatus.ready
              ? t.storeModelsCount(state.filtered.length)
              : null,
          // The tab counts every online car (board «اشترِ أونلاين · 12»
          // also under active filters); hidden until the list has data.
          count: state.status == StoreStatus.ready && state.vehicles.isNotEmpty
              ? state.vehicles.length
              : null,
          otherCount: (models.data ?? 0) > 0 ? models.data : null,
          // StoreOnlineEmpty / Error / Loading boards have no favourites
          // button; the full list (StoreOnline) does.
          showFavorites:
              state.status == StoreStatus.ready && state.filtered.isNotEmpty,
        ),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(
          context.rs(16),
          0,
          context.rs(16),
          context.rs(12),
        ),
        child: search,
      ),
      // StoreOnline: category chips — "All · n" then each body type.
      // StoreOnlineEmpty: no match → the active filters as ink pills.
      if (state.status == StoreStatus.ready &&
          state.filtered.isEmpty &&
          state.hasActiveFilters)
        ActiveFilterChips(state: state),
    ];
    // Fold / iPad (Fold_ / iPad_StoreOnlineEmpty): filters beside the
    // empty result.
    if (state.status == StoreStatus.ready &&
        state.filtered.isEmpty &&
        wideLayoutAt(context, MediaQuery.sizeOf(context).width)) {
      // iPad_StoreOnlineEmpty (beside the sidebar): the large title and
      // «اشترِ أونلاين · 12 سيارة» only — the filters pane and «مسح كل
      // الفلاتر» (which also clears the search) replace the segment and
      // the search row.
      final large =
          MediaQuery.sizeOf(context).width >= 1000 &&
          appLayoutOf(context).hasSideNav;
      return SafeArea(
        bottom: false,
        child: OnlineStoreEmptyWide(
          top: large
              ? [
                  CarsHeader(
                    online: true,
                    showFavorites: false,
                    showSegment: false,
                    largeSubtitle: state.vehicles.isEmpty
                        ? null
                        : '${t.storeBuyOnline} · '
                              '${t.ghCarsCount(state.vehicles.length)}',
                  ),
                ]
              : top,
          state: state,
        ),
      );
    }
    // iPad (mockup iPad_StoreOnline): header, segment, search and the car
    // list share one column; the car sheet fills the rest as a full-height
    // detail pane.
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    if (wide &&
        state.status == StoreStatus.ready &&
        state.filtered.isNotEmpty) {
      return SafeArea(
        bottom: false,
        child: _StoreSplit(
          vehicles: state.filtered,
          lang: lang,
          // iPad_StoreOnline: title, segment, chips and the count over the
          // list; the search sits in the top bar above the detail pane.
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              top.first,
              ...top.skip(2),
              ...controls,
              const _PendingPurchaseBanner(),
            ],
          ),
          detailTop: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: SizedBox(width: 340, child: search),
          ),
        ),
      );
    }
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          ...top,
          // Post-deposit continuation shortcut — a paid reservation stays
          // reachable here (website "My bookings → Complete order" parity).
          const _PendingPurchaseBanner(),
          Expanded(
            child: switch (state.status) {
              StoreStatus.loading => const OnlineStoreLoadingGrid(),
              StoreStatus.error => StoreStateScroll(
                top: 98,
                child: StoreStateMessage(
                  icon: Icons.wifi_off_rounded,
                  title: t.stateErrorTitle,
                  message: t.stateErrorBody,
                  actionLabel: t.stateRetry,
                  onAction: cubit.load,
                ),
              ),
              // No online cars at all is not "no match": say so and point
              // to the catalogue instead of offering to clear filters.
              StoreStatus.ready when state.vehicles.isEmpty => StoreStateScroll(
                top: 48,
                child: StoreStateMessage(
                  icon: const HjCarIcon(),
                  title: t.storeNoOnlineCars,
                  message: t.storeNoOnlineCarsBody,
                  actionLabel: t.storeAllModels,
                  onAction: () => context.pushReplacement(Routes.models),
                ),
              ),
              StoreStatus.ready =>
                state.filtered.isEmpty
                    ? StoreStateScroll(
                        top: 78,
                        child: StoreStateMessage(
                          icon: Icons.search_off_rounded,
                          title: t.storeOnlineNoResults,
                          message: t.storeOnlineNoResultsBody,
                          actionLabel: t.storeClearFilters,
                          onAction: cubit.clearFilters,
                        ),
                      )
                    : LayoutBuilder(
                        builder: (context, box) => box.maxWidth >= 900
                            // iPad (mockup StoreOnline): car list + the full
                            // car sheet as a detail pane.
                            ? _StoreSplit(vehicles: state.filtered, lang: lang)
                            : RefreshIndicator(
                                onRefresh: cubit.load,
                                child: StaggerScope(
                                  child: CustomScrollView(
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    cacheExtent: 900,
                                    slivers: [
                                      // The type chips + count/sort stay
                                      // pinned while the cards scroll; at
                                      // the large text sizes they scroll
                                      // away (they would fill the screen).
                                      if (context.largeText)
                                        SliverToBoxAdapter(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: controls,
                                          ),
                                        )
                                      else
                                        PinnedHeaderSliver(
                                          key: const ValueKey(
                                            'store-online-pinned-filters',
                                          ),
                                          child: ColoredBox(
                                            color: Theme.of(context)
                                                .scaffoldBackgroundColor,
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: controls,
                                            ),
                                          ),
                                        ),
                                      SliverPadding(
                                        padding: EdgeInsets.fromLTRB(
                                          context.rs(16),
                                          0,
                                          context.rs(16),
                                          MediaQuery.paddingOf(context).bottom +
                                              context.rs(16),
                                        ),
                                        // Board Duo_Half_Book_Store: in the book
                                        // posture the store pane lists compact
                                        // rows (name, «من» price, its offer).
                                        sliver: FoldPosture.of(context).kind ==
                                                    FoldPostureKind.book ||
                                                BookPanes.inPane(context)
                                            ? SliverList.separated(
                                                itemCount: state.filtered.length,
                                                separatorBuilder: (_, _) =>
                                                    SizedBox(
                                                      height: context.rs(10),
                                                    ),
                                                itemBuilder: (context, i) =>
                                                    _CompactCarRow(
                                                      vehicle:
                                                          state.filtered[i],
                                                      lang: lang,
                                                    ),
                                              )
                                        // CAR_CARD_SPEC: equal cards, columns follow
                                        // the real width.
                                            : SliverCarCardGrid(
                                          mainAxisSpacing: context.rs(12),
                                          crossAxisSpacing: context.rs(12),
                                          itemCount: state.filtered.length,
                                          itemBuilder: (context, i) {
                                            final v = state.filtered[i];
                                            // MOTION_V49 #10: screen-scoped, unique hero tag.
                                            final heroTag = carHeroTags(
                                              'online',
                                              state.filtered
                                                  .take(i + 1)
                                                  .map((e) => e.slug),
                                            ).last;
                                            return Padding(
                                              padding: EdgeInsets.zero,
                                              child: RepaintBoundary(
                                                // First appearance only — no replay on scroll.
                                                child: StaggerIn(
                                                  index: i,
                                                  child: StoreCarCard(
                                                    vehicle: v,
                                                    lang: lang,
                                                    heroTag: heroTag,
                                                  ),
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                      ),
            },
          ),
        ],
      ),
    );
  }
}

/// "Continue your car purchase" strip — shown while a deposit-paid
/// reservation's continuation (protection & next steps) is pending. Tapping
/// resumes the complete-purchase screen; the close icon dismisses it.
final class _PendingPurchaseBanner extends StatefulWidget {
  const _PendingPurchaseBanner();

  @override
  State<_PendingPurchaseBanner> createState() => _PendingPurchaseBannerState();
}

final class _PendingPurchaseBannerState extends State<_PendingPurchaseBanner> {
  Map<String, dynamic>? _pending;

  @override
  void initState() {
    super.initState();
    _pending = sl<LocalStore>().pendingCarPurchase;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final guid = '${_pending?['guid'] ?? ''}';
    if (guid.isEmpty) return const SizedBox.shrink();
    final carName = '${_pending?['carName'] ?? ''}';

    // StoreOnline board: white card — document icon (brand), «أكمل شراء
    // <car>» + «دفعت العربون · الخطوة التالية: الحماية», chevron; the
    // close button keeps the existing dismiss.
    final title = carName.isNotEmpty && carName != 'null'
        ? t.cpcResumeTitle(carName)
        : t.cpcResumeBanner;
    // StoreOnline board: no × on the card — a swipe (or the screen
    // reader's «close» action) still dismisses it.
    return _dismissible(
      context,
      guid,
      Padding(
        padding: EdgeInsets.fromLTRB(
          context.rs(16),
          context.rs(4),
          context.rs(16),
          context.rs(8),
        ),
        child: Material(
          color: scheme.surface,
          borderRadius: Corners.card,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => PurchaseCompleteScreen.open(context, guid),
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                context.rs(16),
                context.rs(12),
                context.rs(12),
                context.rs(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.description_outlined,
                    size: IconSizes.l,
                    color: scheme.primary,
                  ),
                  SizedBox(width: context.rs(12)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: context.lines(2),
                          overflow: context.clip,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.body),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          t.cpcResumeSub,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    // Forward chevron: auto-mirrors to «‹» in RTL.
                    Icons.chevron_right_rounded,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _dismiss() {
    setState(() => _pending = null);
    sl<LocalStore>().clearPendingCarPurchase().ignore();
  }

  Widget _dismissible(BuildContext context, String guid, Widget child) =>
      Dismissible(
        key: ValueKey('pending-purchase-$guid'),
        onDismissed: (_) => _dismiss(),
        child: Semantics(
          customSemanticsActions: {
            CustomSemanticsAction(
              label: MaterialLocalizations.of(context).closeButtonTooltip,
            ): _dismiss,
          },
          child: child,
        ),
      );
}

/// Grid card — the website's /online card: heart, AVAILABLE ONLINE badge,
/// year, image (Hero), brand, name/trim, FROM price + VAT note, Add to cart,
/// color dots. Tapping opens the purchase sheet.
/// Board StoreOnline card badge: white chip, brand-ink 11pt bold, radius 6.
final class StoreCarBadge extends StatelessWidget {
  const StoreCarBadge({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final light = Theme.of(context).brightness == Brightness.light;
    final ink = light
        ? Color.alphaBlend(
            MediaInk.scrim.withValues(alpha: 0.17),
            scheme.primary,
          )
        : scheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(
            color: AppPalette.of(context).shadow,
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: context.rf(TypeScale.caption),
          fontWeight: FontWeight.w700,
          color: ink,
        ),
      ),
    );
  }
}

/// Board StoreOnline «عليها عروض الآن»: the offer-covered cars as a rail
/// of the same car cards, «الكل» selects the «عليها عرض» chip.
final class _OffersNowRail extends StatelessWidget {
  const _OffersNowRail({
    required this.state,
    required this.lang,
    required this.onAll,
  });

  final OnlineStoreState state;
  final String lang;
  final VoidCallback onAll;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cars = state.vehicles.where(state.hasOffer).toList();
    return Padding(
      padding: EdgeInsets.only(top: context.rs(14), bottom: context.rs(6)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsetsDirectional.only(
              start: context.rs(16),
              end: context.rs(6),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      t.storeOffersNow,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.title),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    foregroundColor: AppPalette.of(context).link,
                  ),
                  onPressed: onAll,
                  child: Text(t.homeAll),
                ),
              ],
            ),
          ),
          SizedBox(
            height: carCardExtent(context, context.rs(220)),
            child: ListView.separated(
              padding: EdgeInsets.symmetric(horizontal: context.rs(16)),
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: cars.length,
              separatorBuilder: (_, _) => SizedBox(width: context.rs(10)),
              // Staggered entrance (fadeIn + slideY .2, 80 ms apart).
              itemBuilder: (context, i) => StaggerIn(
                index: i,
                child: SizedBox(
                  width: context.rs(220),
                  child: StoreCarCard(
                    vehicle: cars[i],
                    lang: lang,
                    heroTag: carHeroTag('online-offer', cars[i].slug),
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

/// Board Duo_Half_Book_Store: one compact store row — the name, «من ﷼ X»
/// and the car's offer tag, the car thumb at the end; opens the car.
final class _CompactCarRow extends StatelessWidget {
  const _CompactCarRow({required this.vehicle, required this.lang});

  final OnlineVehicle vehicle;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final data = CarCardData.online(vehicle, lang);
    final tag = carHeroTag('online-row', vehicle.slug);
    return Semantics(
      button: true,
      label: data.name,
      child: Material(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(Radii.tile),
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.tile),
          onTap: () => openCarSheet(context, vehicle, heroTag: tag),
          child: Padding(
            padding: EdgeInsets.all(context.rs(8)),
            child: Row(
              children: [
                SizedBox(width: context.rs(8)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data.name,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.body),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (data.price != null)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${t.storeFromShort} ',
                              style: TextStyle(
                                fontSize: context.rf(TypeScale.small),
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            PriceText(
                              price: data.price,
                              currency: '',
                              contactForPrice: '',
                              fontSize: context.rf(TypeScale.small),
                              color: scheme.onSurfaceVariant,
                            ),
                          ],
                        )
                      else
                        Text(
                          t.homeContactForPrice,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      if (data.badge.trim().isNotEmpty)
                        Text(
                          data.badge,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
                SizedBox(width: context.rs(10)),
                Container(
                  width: context.rs(96),
                  height: context.rs(64),
                  decoration: BoxDecoration(
                    gradient: photoStageGradient(context),
                    borderRadius: Corners.control,
                  ),
                  padding: const EdgeInsets.all(6),
                  child: Hero(
                    tag: tag,
                    child: AppMedia(
                      kind: MediaKind.carThumb,
                      url: data.image,
                      decodeWidth: 220,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class StoreCarCard extends StatelessWidget {
  const StoreCarCard({
    super.key,
    required this.vehicle,
    required this.lang,
    this.heroTag,
  });

  final OnlineVehicle vehicle;
  final String lang;

  /// Shared-element tag (MOTION_V49 #10); defaults to `car-online-<slug>`.
  final String? heroTag;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final slug = vehicle.slug ?? '';
    final favorited = context.select(
      (FavoritesCubit c) => c.state.contains(slug),
    );
    final inCart = context.select(
      (CartCubit c) => c.state.any((i) => i.slug == slug),
    );
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tag = heroTag ?? carHeroTag('online', vehicle.slug);
    // The one car card (CarCard) — same as «كل الموديلات»; the heart sits
    // in the stage's top-end corner inside a 44pt target.
    final heart = Semantics(
      button: true,
      toggled: favorited,
      label: favorited ? t.a11yRemoveFavorite : t.pfFavorites,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => context.read<FavoritesCubit>().toggle(slug),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: Container(
              width: context.rs(30),
              height: context.rs(30),
              decoration: BoxDecoration(
                color: MediaInk.onMedia.withValues(alpha: isDark ? 0.1 : 0.92),
                shape: BoxShape.circle,
              ),
              // Heart pop when it fills (toggle fires the haptic).
              child: BumpOnChange(
                value: favorited ? 1 : 0,
                scale: 1.2,
                child: Icon(
                  favorited
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  size: IconSizes.s,
                  color: favorited ? scheme.primary : scheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return CarCard(
      data: CarCardData.online(vehicle, lang),
      heroTag: tag,
      fillHeight: true,
      trailing: heart,
      onTap: () => openCarSheet(context, vehicle, heroTag: tag),
      footer: inCart
          ? Text(
              t.cartAdded,
              style: TextStyle(
                fontSize: context.rf(TypeScale.micro),
                color: scheme.primary,
                fontWeight: FontWeight.w700,
              ),
            )
          : null,
    );
  }
}

/// A car's identity for the split's selection: its slug, else its product
/// id, else its name.
String onlineVehicleId(OnlineVehicle v) =>
    v.slug ?? (v.productId != null ? '#${v.productId}' : v.name('en'));

/// The row to show as selected in a list of [ids] for [selectedId]: that
/// car while it is listed, else the first (a filter hid it).
int splitSelectionIndex(List<String> ids, String? selectedId) {
  final i = selectedId == null ? -1 : ids.indexOf(selectedId);
  return i < 0 ? 0 : i;
}

/// Wide-pane online store: a compact car list on the start side and the
/// selected car's full purchase sheet beside it. The pane has its own
/// Navigator so the sheet's back/close stay inside it.
final class _StoreSplit extends StatefulWidget {
  const _StoreSplit({
    required this.vehicles,
    required this.lang,
    this.header,
    this.detailTop,
  });

  final List<OnlineVehicle> vehicles;
  final String lang;

  /// Shown above the detail pane (iPad: the search bar).
  final Widget? detailTop;

  /// Shown above the car list (iPad: title, segment and search).
  final Widget? header;

  @override
  State<_StoreSplit> createState() => _StoreSplitState();
}

final class _StoreSplitState extends State<_StoreSplit> {
  /// The selected car BY ID (NAV_AUDIT #17): a filter that reorders the
  /// list, or a rotation that remounts the split, keeps the same car.
  /// Kept in the route's PageStorage so both split layouts (window ≥ 1000
  /// and pane ≥ 900) and a remount after rotate / fold / Stage Manager
  /// share it.
  String? _selectedId;

  static const _storageId = 'online-store-split-selected';

  @override
  void initState() {
    super.initState();
    _selectedId =
        PageStorage.maybeOf(context)?.readState(context, identifier: _storageId)
            as String?;
  }

  void _select(OnlineVehicle v) {
    setState(() => _selectedId = onlineVehicleId(v));
    PageStorage.maybeOf(
      context,
    )?.writeState(context, _selectedId, identifier: _storageId);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final brandKey = context.select((ThemeCubit c) => c.state.brandKey);
    final i = splitSelectionIndex([
      for (final c in widget.vehicles) onlineVehicleId(c),
    ], _selectedId);
    final v = widget.vehicles[i];
    // At large text the header scrolls with the list (one scroll), so the
    // cards keep their height instead of collapsing under a tall header.
    final inlineHeader = widget.header != null && context.largeText;
    final lead = inlineHeader ? 1 : 0;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: context.largeText ? 380 : (widget.header == null ? 340 : 316),
          child: Column(
            children: [
              // The header (title, segment, chips, a pending-purchase
              // banner) never pushes the list off a short pane: past half
              // the height it scrolls on its own.
              if (widget.header != null && !inlineHeader)
                Flexible(
                  child: SingleChildScrollView(child: widget.header),
                ),
              Expanded(
                child: ListView.separated(
                  // NAV_AUDIT #9: the list keeps its scroll across a
                  // rotate / fold / Stage Manager resize (PageStorage).
                  key: const PageStorageKey('online-store-split-list'),
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 0, 40),
                  itemCount: widget.vehicles.length + lead,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, n) {
                    if (n < lead) return widget.header!;
                    final k = n - lead;
                    final c = widget.vehicles[k];
                    final selected = k == i;
                    // Staggered entrance (fadeIn + slideY .2, 80 ms apart).
                    return StaggerIn(
                      index: k,
                      child: Semantics(
                      selected: selected,
                      button: true,
                      child: Material(
                        color: scheme.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: Corners.card,
                          side: BorderSide(
                            color: selected
                                ? scheme.onSurface
                                : Colors.transparent,
                            width: 1.6,
                          ),
                        ),
                        child: InkWell(
                          borderRadius: Corners.card,
                          onTap: () => _select(c),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        c.name(widget.lang),
                                        maxLines: context.lines(1),
                                        overflow: context.clip,
                                        style: const TextStyle(
                                          fontSize: TypeScale.bodyLarge,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      // iPad_StoreOnline: «من ⃀ X».
                                      if (c.minPrice != null)
                                        Row(
                                          children: [
                                            Text(
                                              '${AppLocalizations.of(context).csFinanceFrom} ',
                                              style: TextStyle(
                                                fontSize: TypeScale.small,
                                                color: scheme.onSurfaceVariant,
                                              ),
                                            ),
                                            Text.rich(
                                              TextSpan(
                                                children: [
                                                  riyalSpan(
                                                    fontSize: TypeScale.small,
                                                    color:
                                                        scheme.onSurfaceVariant,
                                                  ),
                                                  const TextSpan(text: ' '),
                                                  TextSpan(
                                                    text: formatPrice(
                                                      c.minPrice!,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              textDirection: TextDirection.ltr,
                                              style: TextStyle(
                                                fontSize: TypeScale.small,
                                                color: scheme.onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  width: 96,
                                  height: 56,
                                  child: AppMedia(
                                    kind: MediaKind.carThumb,
                                    url: c.image,
                                    decodeWidth: 96,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Column(
            children: [
              if (widget.detailTop != null)
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 0),
                  child: widget.detailTop,
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 16),
                  child: Material(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(28),
                    clipBehavior: Clip.antiAlias,
                    // Own semantics container: the pane route's BlockSemantics
                    // would otherwise drop the car list (painted before it) from
                    // the accessibility tree.
                    child: Semantics(
                      container: true,
                      explicitChildNodes: true,
                      child: Navigator(
                        key: ValueKey('pane-${v.slug}-$brandKey'),
                        onGenerateRoute: (_) => MaterialPageRoute<void>(
                          builder: (_) => BlocProvider(
                            create: (_) =>
                                CarSheetCubit(sl(), v, brandKey: brandKey),
                            child: CarSheet(vehicle: v),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// StoreOnline type chips: «الكل · N», the body types, «هايبرد», «عليها
/// عرض» — each with its count; one at a time (the selected one in ink).
final class _CategoryChips extends StatelessWidget {
  const _CategoryChips({required this.state, required this.onSelect});

  final OnlineStoreState state;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final selected = state.categories.length == 1
        ? state.categories.first
        : null;
    // Board StoreOnline: the type chips only (no «الكل»); tapping the
    // selected chip clears it.
    final keys = <String?>[
      ...state.availableCategories,
      // Board: «هايبرد» after the body types (unless one already is).
      if (state.hasHybrid &&
          !state.availableCategories.any(
            (c) => carCategoryLabel(t, c) == t.catHybrid,
          ))
        OnlineStoreState.hybridKey,
      if (state.hasOffers) OnlineStoreState.offerKey,
    ];
    String label(String? k) => switch (k) {
      null => t.homeAll,
      OnlineStoreState.hybridKey => t.catHybrid,
      OnlineStoreState.offerKey => t.clHasOffer,
      _ => carCategoryLabel(t, k),
    };
    Object? icon(String? k) => switch (k) {
      null => null,
      OnlineStoreState.hybridKey => Icons.bolt_rounded,
      OnlineStoreState.offerKey => HjGlyph.offer,
      _ => null,
    };
    return Padding(
      padding: EdgeInsets.only(bottom: context.rs(4)),
      child: CarChoiceChips(
        chips: [
          for (final k in keys)
            (
              label: label(k),
              icon: icon(k),
              count: k == null
                  ? state.copyWith(categories: const {}).filtered.length
                  : state.typeCount(k),
            ),
        ],
        selected: keys.indexOf(selected),
        onSelected: (i) => onSelect(keys[i] == selected ? null : keys[i]),
      ),
    );
  }
}
