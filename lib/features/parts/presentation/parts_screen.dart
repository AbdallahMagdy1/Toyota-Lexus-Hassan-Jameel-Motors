import '../../../shared/layout/text_lines.dart';
import '../../../core/theme/app_palette.dart';
import 'dart:math' as math;

import '../../../shared/navigation/deep_link_once.dart';
import '../../../shared/layout/fold_posture.dart' show BookStartPane;
import 'package:flutter/material.dart';
import '../../../shared/icons/hj_icons.dart';
import '../../../shared/widgets/search_outline_icon.dart';
import 'package:flutter/semantics.dart' show SemanticsService;
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/config/feature_flags.dart';
import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/motion.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/layout/fold_layout.dart';
import '../../../shared/layout/fold_posture.dart' show NarrowedWindow;
import '../../../shared/widgets/app_states.dart';
import '../../../shared/navigation/sheet_routes.dart';
import '../../../shared/widgets/back_header.dart';
import '../../../shared/widgets/auth_text_field.dart' show authLineStrong;
import '../../../shared/widgets/segment_style.dart';
import '../../account/bloc/active_car_cubit.dart';
import '../../account/data/account_repository.dart';
import '../../offers/presentation/offer_detail_sheet.dart'
    show showOfferDetailSheet;
import '../../protection/presentation/protection_packages_view.dart'
    show StickyBarOverlay;
import '../../auth/bloc/auth_bloc.dart';
import '../../home/data/home_repository.dart';
import '../../home/domain/home_models.dart' show SliderVehicle;
import '../../home/presentation/widgets/home_bits.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../../offers/domain/offer_time.dart' show riyadhDaysUntil;
import '../../settings/bloc/theme_cubit.dart';
import '../bloc/parts_cart_cubit.dart';
import '../bloc/parts_cubit.dart';
import '../data/parts_repository.dart';
import '../domain/parts_cart_models.dart';
import '../domain/parts_models.dart';
import 'part_availability_section.dart';
import '../../../core/config/feature_switches.dart';
import 'parts_home_extras.dart';
import 'parts_counts.dart';
import '../../../shared/motion/haptic_theme.dart';
import '../../../shared/motion/fly_to_cart.dart';
import '../../../shared/motion/motion_tokens.dart';
import '../../../shared/motion/stagger_in.dart';
import '../../../shared/widgets/value_crossfade.dart';
import '../../../shared/widgets/pressable.dart';
import '../../../shared/widgets/hj_car_icon.dart';
import '../../../shared/widgets/car_image_fallback.dart';
import '../../../shared/widgets/brand_logo.dart';
import '../../../shared/navigation/bottom_nav.dart' show HideTabBarWhile;
import '../../../shared/navigation/shell_nav.dart';
import '../../../shared/widgets/app_media.dart';
import '../../../core/design/tokens.dart';
import '../../../shared/contact/contact_links.dart';

/// Genuine spare parts — the website's /parts page for mobile: dashboard
/// banner, category chips (main → sub), debounced free-text search, sort and
/// the paged parts grid.
final class PartsScreen extends StatelessWidget {
  const PartsScreen({super.key, this.initialGuid});

  /// A shared /parts/{guid} link (r31 #32): that part's page opens over
  /// the parts list; a part that is gone says so.
  final String? initialGuid;

  @override
  Widget build(BuildContext context) {
    final brandKey = context.select((ThemeCubit c) => c.state.brandKey);
    return BlocProvider(
      key: ValueKey('parts-$brandKey'),
      create: (_) => PartsCubit(
        PartsRepository(sl<ApiClient>()),
        brandDbId: brandKey == 'lexus' ? 2 : 1,
        brandKey: brandKey,
        account: AccountRepository(sl<ApiClient>()),
        userId: sl<AuthBloc>().state.user?.userId,
        activeVin: sl<ActiveCarCubit>().state,
        lang: context.read<LocaleCubit>().state.languageCode,
      ),
      child: DeepLinkOnce(
        active: (initialGuid ?? '').trim().isNotEmpty,
        ready: true,
        open: (context) async {
          final lang = context.read<LocaleCubit>().state.languageCode;
          final part = await PartsRepository(
            sl<ApiClient>(),
          ).partByGuid(initialGuid!);
          if (part == null || !context.mounted) return false;
          showPartDetailSheet(context, part: part, lang: lang);
          return true;
        },
        child: const _PartsView(),
      ),
    );
  }
}

final class _PartsView extends StatelessWidget {
  const _PartsView();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final state = context.watch<PartsCubit>().state;
    final cubit = context.read<PartsCubit>();
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;

    // Mockup PartsGuest: no car to scope by → pick the model + year first.
    if (state.picking && state.status != PartsStatus.loading) {
      return const _GuestCarPicker();
    }

    // iPad / unfolded (mockup): categories as a side pane beside the list.
    // Fold_Parts: the same split as two equal panes at the hinge.
    // One layout per window (fold_layout.dart): rail / sidebar and the
    // flat fold get the category pane; phones (and a half-open fold's
    // pane) the phone catalogue.
    final fold = isFoldOpen(context);
    final wide = appLayoutOf(context).hasSideNav || fold;
    // iPad_Rail_Parts (840–1099 landscape): the categories as a chip row
    // over the list and the detail panes (no category column).
    final railChips = _railChips(context, state);
    final detailPane = _detailPaneShown(context, state);
    // Every other wide window (unfolded folds, iPad portrait, the rail in
    // portrait, 1100–1179): the picked part opens in the list's own pane
    // (Fold_Parts «اختيار قطعة يفتح تفاصيلها في هذه اللوحة»), back returns
    // to the list — the same inline detail as the iPad's third pane,
    // never a sheet.
    final inlineOpen = _inlineDetail(context, state) && state.selectedPart != null;
    final searchField = TextField(
      controller: cubit.searchCtrl,
      focusNode: cubit.searchFocus,
      decoration: InputDecoration(
        hintText: t.partsSearchHint,
        prefixIcon: const SearchOutlineIcon(size: 20),
        filled: true,
        fillColor: scheme.surface,
        border: OutlineInputBorder(
          borderRadius: Corners.pill,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: Corners.pill,
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
    );
    // Fold_Parts: the back header tops the categories pane; the list pane
    // carries the chosen category's name instead.
    final foldCats = fold && state.filters.mainCategories.isNotEmpty;
    final page = LayoutBuilder(
      builder: (context, pageBox) {
        // iPad (not the fold): the search moves up into the header row,
        // beside the sort and cart buttons (mockup iPad_Parts) — only while
        // the list column has room for it (≥ 560); a narrower column (1180
        // with the detail pane, large text) keeps it in the list's top row.
        // iPad (sidebar layout, not the fold): the header row spans all
        // three panes (built below, outside this column).
        final searchInHeader = wide && !fold && !railChips;
        return Column(
          children: [
            if (foldCats)
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 8),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Semantics(
                        header: true,
                        container: true,
                        child: Text(
                          state.filters.mainCategories
                                  .where((c) => c.id == state.catId)
                                  .firstOrNull
                                  ?.name(lang) ??
                              t.homeAll,
                          style: const TextStyle(
                            fontSize: TypeScale.display,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              )
            else if (wide && !fold)
              const SizedBox.shrink()
            else
              SafeArea(
                bottom: false,
                // Mockup PartsCategory (phone): the picked category names
                // the page, and back returns to the category grid.
                // iPad_Parts: the 56px header row sits 16px down, like
                // the sidebar's inset.
                child: Padding(
                  padding: EdgeInsets.only(top: searchInHeader ? 14 : 0),
                  child: BackHeader(
                    title: !wide && state.catId != null
                        ? (state.filters.mainCategories
                                  .where((c) => c.id == state.catId)
                                  .firstOrNull
                                  ?.name(lang) ??
                              t.ghSpareParts)
                        : t.ghSpareParts,
                    onBack: !wide && state.catId != null
                        ? () => cubit.selectCategory(null)
                        : null,
                    trailing: searchInHeader
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: (pageBox.maxWidth * 0.36).clamp(
                                  180.0,
                                  300.0,
                                ),
                                child: searchField,
                              ),
                              const SizedBox(width: 8),
                              _SortButton(sort: state.sort),
                              const _CartButton(),
                            ],
                          )
                        : const _CartButton(),
                  ),
                ),
              ),
            Expanded(
              child: state.status == PartsStatus.loading
                  ? Shimmer(
                      child: SingleChildScrollView(
                        physics: const NeverScrollableScrollPhysics(),
                        child: Column(
                          children: [
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                context.rs(20),
                                context.rs(16),
                                context.rs(20),
                                context.rs(16),
                              ),
                              child: SkeletonBox(
                                width: double.infinity,
                                height: context.rs(150),
                                radius: 20,
                              ),
                            ),
                            const SkeletonGrid(itemCount: 4, aspectRatio: 0.72),
                          ],
                        ),
                      ),
                    )
                  : NotificationListener<ScrollNotification>(
                      onNotification: (n) {
                        if (n.metrics.extentAfter < 400) cubit.loadMore();
                        return false;
                      },
                      child: RefreshIndicator(
                        onRefresh: cubit.refresh,
                        child: CustomScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          slivers: [
                            // Mockup: no hero — the "matched to my car" card
                            // leads (registered user with a car).
                            // iPad: the card sits above the category pane.
                            // Board PartsCategory: only the match pill (no
                            // car card) once a category is open on a phone.
                            if (state.myCarName != null &&
                                (wide || state.catId == null) &&
                                !(wide &&
                                    state.filters.mainCategories.isNotEmpty))
                              SliverToBoxAdapter(
                                child: _MyCarCard(
                                  carName: state.myCarName!,
                                  plate: state.myCarPlate,
                                  on: state.myCarOnly,
                                  onChanged: cubit.toggleMyCar,
                                  onChangeCar: cubit.canPickCar
                                      ? cubit.reopenPicker
                                      : null,
                                ),
                              ),
                            // Mockup: a plain white search field + sort.
                            if (!searchInHeader &&
                                !foldCats &&
                                (wide || state.catId == null))
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    context.rs(16),
                                    context.rs(16),
                                    context.rs(16),
                                    0,
                                  ),
                                  // Phone (mockup Parts): one full-width outlined
                                  // pill; the sort moves down to the results row.
                                  child: wide
                                      ? Row(
                                          children: [
                                            Expanded(child: searchField),
                                            SizedBox(width: context.rs(8)),
                                            _SortButton(sort: state.sort),
                                          ],
                                        )
                                      : _PhoneSearchField(
                                          controller: cubit.searchCtrl,
                                          focusNode: cubit.searchFocus,
                                          hint: t.partsSearchHint,
                                        ),
                                ),
                              ),
                            // Mockup: the main categories as an icon grid
                            // (tap = filter), shown until one is picked.
                            if (!wide &&
                                state.catId == null &&
                                state.filters.mainCategories.isNotEmpty)
                              SliverToBoxAdapter(
                                child: _CategoryGrid(
                                  categories: state.filters.mainCategories,
                                  counts: state.categoryCounts,
                                  lang: lang,
                                  onTap: cubit.selectCategory,
                                  total: state.totalCount,
                                  forMyCar:
                                      state.myCarOnly &&
                                      state.myCarName != null,
                                  onAll: () {
                                    final ctx = _resultsKey.currentContext;
                                    if (ctx == null) return;
                                    Scrollable.ensureVisible(
                                      ctx,
                                      duration: context.reduceMotion
                                          ? Duration.zero
                                          : const Duration(milliseconds: 400),
                                      curve: Curves.easeOutCubic,
                                    );
                                  },
                                ),
                              ),
                            // Board Parts: the due maintenance kit and the
                            // offer on the car's parts (FeatureFlags.
                            // partsMaintenanceKit / partOffers; both off →
                            // not built, no request).
                            if (!wide &&
                                state.catId == null &&
                                state.myCarModelCode != null &&
                                (FeatureSwitches.partsMaintenanceKit ||
                                    PartDetailFlags.offers))
                              SliverToBoxAdapter(
                                child: PartsHomeExtrasSection(
                                  key: ValueKey(
                                    'parts-extras-${state.myCarModelCode}',
                                  ),
                                  showKit: FeatureSwitches.partsMaintenanceKit,
                                  showOffer: PartDetailFlags.offers,
                                  lang: lang,
                                  load: () => PartsRepository(sl<ApiClient>())
                                      .homeExtras(
                                        modelCode: state.myCarModelCode!,
                                        vin: sl<ActiveCarCubit>().state,
                                        brand:
                                            context
                                                    .read<ThemeCubit>()
                                                    .state
                                                    .brandKey ==
                                                'lexus'
                                            ? 2
                                            : 1,
                                      ),
                                ),
                              ),
                            // Mockup: "in your cart" summary + checkout —
                            // real cart contents only, hidden when empty.
                            if (!wide && state.catId == null)
                              const SliverToBoxAdapter(
                                child: _CartSummaryCard(),
                              ),
                            // Mockup PartsCategory: the "matched to my car"
                            // toggle chip leads the category view.
                            // Wide panes keep the toggle in the list pane
                            // (the car pill there only changes the car).
                            // Board iPad_Parts has no toggle chip: the car
                            // pill names the fit, sub-category chips follow.
                            if (!wide && state.catId != null)
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    context.rs(16),
                                    context.rs(12),
                                    context.rs(16),
                                    0,
                                  ),
                                  // Mockup: match chip at the start, the
                                  // sort (with its label) at the end.
                                  // Flexible + Spacer split the row in
                                  // halves and clipped the chip.
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      if (state.myCarName != null)
                                        Flexible(
                                          child: PartsMatchChip(
                                            label: t.partsMatchedChip(
                                              state.myCarName!,
                                            ),
                                            on: state.myCarOnly,
                                            onTap: () => cubit.toggleMyCar(
                                              !state.myCarOnly,
                                            ),
                                          ),
                                        ),
                                      const SizedBox(width: 8),
                                      if (!wide)
                                        _SortButton(
                                          sort: state.sort,
                                          labelled: true,
                                        ),
                                    ],
                                  ),
                                ),
                              ),

                            // ── Sub-category chips ──
                            // Boards iPad_Parts / Fold_Parts: the category
                            // pane (or the rail chip row) picks the main
                            // category; the list pane only shows its subs.
                            // Owner 11-09: the filter chips stay reachable
                            // over the long, paged list (pinned).
                            if (state.filters.subsOf(state.catId).isNotEmpty)
                              PinnedHeaderSliver(
                                child: ColoredBox(
                                  key: const ValueKey('parts-pinned-filters'),
                                  color: Theme.of(
                                    context,
                                  ).scaffoldBackgroundColor,
                                  child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: context.rs(4),
                                  ),
                                  child: FilterChipsRow(
                                    // PartsCategory «الكل · 18 · الفحمات ·
                                    // 4» (FeatureFlags.partsCategoryCounts).
                                    labels: [
                                      partsChipLabel(
                                        t.homeAll,
                                        state.categoryCounts[state.catId],
                                      ),
                                      ...state.filters
                                          .subsOf(state.catId)
                                          .map(
                                            (c) => partsChipLabel(
                                              c.name(lang),
                                              state.categoryCounts[c.id],
                                            ),
                                          ),
                                    ],
                                    selectedIndex: state.subCatId == null
                                        ? 0
                                        : state.filters
                                                  .subsOf(state.catId)
                                                  .indexWhere(
                                                    (c) =>
                                                        c.id == state.subCatId,
                                                  ) +
                                              1,
                                    onSelected: (i) => cubit.selectSubCategory(
                                      i == 0
                                          ? null
                                          : state.filters
                                                .subsOf(state.catId)[i - 1]
                                                .id,
                                    ),
                                  ),
                                ),
                                ),
                              ),

                            // ── In-stock toggle + count ──
                            SliverToBoxAdapter(
                              child: Padding(
                                // iPad_Parts: the row sits level with the
                                // car pill in the category pane.
                                padding: EdgeInsets.fromLTRB(
                                  context.rs(20),
                                  searchInHeader ? 19 : context.rs(8),
                                  context.rs(20),
                                  0,
                                ),
                                child: Row(
                                  key: _resultsKey,
                                  children: [
                                    if (!wide && state.catId == null) ...[
                                      _SortButton(sort: state.sort),
                                      const SizedBox(width: 4),
                                    ],
                                    Expanded(
                                      child: Text(
                                        !wide && state.catId != null
                                            // Generated as (cat, count):
                                            // «18 قطعة في الفرامل».
                                            ? t.partsCountInCat(
                                                state.filters.mainCategories
                                                        .where(
                                                          (c) =>
                                                              c.id ==
                                                              state.catId,
                                                        )
                                                        .firstOrNull
                                                        ?.name(lang) ??
                                                    '',
                                                formatPrice(
                                                  state.totalCount.toDouble(),
                                                ),
                                              )
                                            : state.myCarOnly &&
                                                  state.myCarName != null
                                            ? t.partsCountForCar(
                                                formatPrice(
                                                  state.totalCount.toDouble(),
                                                ),
                                              )
                                            : t.partsResults(state.totalCount),
                                        style: TextStyle(
                                          fontSize: context.rf(wide ? 11 : 13),
                                          color: scheme.onSurface.withValues(
                                            alpha: 0.55,
                                          ),
                                        ),
                                      ),
                                    ),
                                    // r31 #40: wraps at large text.
                                    Flexible(
                                      child: Text(
                                        // Board PartsCategory: «المتوفر فقط».
                                        wide
                                            ? t.partsInStockOnly
                                            : t.partsInStockOnlyPhone,
                                        style: TextStyle(
                                          fontSize: context.rf(
                                            TypeScale.caption,
                                          ),
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    Directionality(
  // Board `.toggle`: ON = knob on the physical right, in Arabic too.
  textDirection: TextDirection.ltr,
  child: Switch(
                                      value: state.inStockOnly,
                                      onChanged: cubit.toggleInStock,
                                    ),
),
                                  ],
                                ),
                              ),
                            ),

                            // ── Grid ──
                            if (state.searching)
                              const SliverToBoxAdapter(
                                child: SkeletonGrid(
                                  itemCount: 4,
                                  aspectRatio: 0.72,
                                ),
                              )
                            else if (state.items.isEmpty &&
                                state.searchFailure != null)
                              // A failed search is "couldn't load", never
                              // «لا توجد قطع» (the part may well exist).
                              SliverToBoxAdapter(
                                child: AppErrorState(
                                  title: t.partsSearchFailed,
                                  retryLabel: t.stateRetry,
                                  onRetry: cubit.refresh,
                                  compact: true,
                                ),
                              )
                            else if (state.items.isEmpty)
                              SliverToBoxAdapter(
                                child: PartsNoResults(
                                  query: cubit.searchCtrl.text,
                                  carName: state.myCarOnly
                                      ? state.myCarName
                                      : null,
                                  onClearFilters: cubit.hasNarrowingFilters
                                      ? cubit.clearFilters
                                      : null,
                                ),
                              )
                            else
                              SliverPadding(
                                padding: EdgeInsets.fromLTRB(
                                  context.rs(16),
                                  context.rs(10),
                                  context.rs(16),
                                  0,
                                ),
                                // Staggered entrance (80 ms apart by index);
                                // a new result set (another first part)
                                // plays it again, the next page does not.
                                sliver: StaggerScope(
                                  key: ValueKey(
                                    state.items.firstOrNull?.guid ??
                                        state.items.firstOrNull?.productNo,
                                  ),
                                  child: SliverList.separated(
                                  itemCount: state.items.length,
                                  // Mockup iPad_Parts: white part cards with
                                  // 8px gaps; phones keep hairline rows.
                                  separatorBuilder: (_, _) => wide
                                      ? const SizedBox(height: 8)
                                      : Divider(
                                          height: 1,
                                          color: scheme.outline,
                                        ),
                                  itemBuilder: (context, i) => StaggerIn(
                                    index: i,
                                    child: _PartRow(
                                      part: state.items[i],
                                      lang: lang,
                                      card: wide,
                                      selected:
                                          detailPane &&
                                          (state.selectedPart ??
                                                  state.items.firstOrNull) ==
                                              state.items[i],
                                    ),
                                  ),
                                ),
                                ),
                              ),
                            if (!state.loadingMore &&
                                state.items.isNotEmpty &&
                                state.searchFailure != null)
                              SliverToBoxAdapter(
                                child: LoadMoreRetryRow(
                                  label: t.stateLoadMoreFailed,
                                  onRetry: cubit.retryLoadMore,
                                ),
                              ),
                            if (state.loadingMore)
                              const SliverToBoxAdapter(
                                child: Padding(
                                  padding: EdgeInsets.all(18),
                                  child: Center(
                                    child: SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.4,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            // Fold_Parts: how the two panes work, under the
                            // list.
                            if (fold &&
                                !state.searching &&
                                state.items.isNotEmpty &&
                                !state.loadingMore)
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    context.rs(20),
                                    context.rs(14),
                                    context.rs(20),
                                    0,
                                  ),
                                  child: Text(
                                    t.partsPaneHint,
                                    style: TextStyle(
                                      fontSize: context.rf(TypeScale.small),
                                      height: 1.5,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ),
                            SliverToBoxAdapter(
                              child: SizedBox(
                                height: ShellNav.barClearance(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        );
      },
    );
    final listPane = inlineOpen
        ? _InlinePartDetail(
            part: state.selectedPart!,
            lang: lang,
            fitsCar: state.myCarOnly ? state.myCarName : null,
          )
        : page;
    if (!wide || state.filters.mainCategories.isEmpty) return listPane;
    final mains = state.filters.mainCategories;
    final chipRow = !railChips
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 4),
            child: FilterChipsRow(
              // «الكل · 392 · الإكسسوارات · 64 …» (counts:
              // FeatureFlags.partsCategoryCounts; plain names while off).
              labels: [
                partsChipLabel(
                  t.homeAll,
                  state.catId == null && state.totalCount > 0
                      ? state.totalCount
                      : null,
                ),
                for (final c in mains)
                  partsChipLabel(c.name(lang), state.categoryCounts[c.id]),
              ],
              selectedIndex: state.catId == null
                  ? 0
                  : (() {
                      final i = mains.indexWhere((c) => c.id == state.catId);
                      // A sub-category filter has no chip of its own: don't
                      // light «الكل» while a filter is active.
                      return i < 0 ? -1 : i + 1;
                    })(),
              onSelected: (i) =>
                  cubit.selectCategory(i == 0 ? null : mains[i - 1].id),
            ),
          );
    final panes = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      // Start side (right in RTL): the category pane, like the mockup.
      children: [
        if (!railChips)
        SafeArea(
          bottom: false,
          child: SizedBox(
            width: fold ? (MediaQuery.sizeOf(context).width - 1) / 2 : 252,
            // Mockup iPad_Parts: car pill, then a plain list of category
            // rows (34px stage icon, 13px bold name), the picked one on a
            // grey wash — no card around the list.
            child: Column(
              children: [
                if (fold)
                  BackHeader(
                    title: t.ghSpareParts,
                    trailing: const _CartButton(),
                  ),
                if (state.myCarName != null)
                  _MyCarCard(
                    carName: state.myCarName!,
                    plate: state.myCarPlate,
                    on: state.myCarOnly,
                    onChanged: cubit.toggleMyCar,
                    onChangeCar: state.pickLines.isEmpty
                        ? null
                        : cubit.reopenPicker,
                    compact: true,
                  ),
                // Owner: the catalogue never waits for a car — the car
                // picker is an optional filter.
                if (state.myCarName == null && state.pickLines.isNotEmpty)
                  _PickCarFilter(onTap: cubit.reopenPicker),
                // Fold_Parts: the search and «الأقسام» head the category
                // pane (the list pane carries the category name).
                if (fold) ...[
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      16,
                      16,
                      16,
                      0,
                    ),
                    child: _PhoneSearchField(
                      controller: cubit.searchCtrl,
                      focusNode: cubit.searchFocus,
                      hint: t.partsSearchHint,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      20,
                      22,
                      20,
                      0,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Semantics(
                        header: true,
                        container: true,
                        child: Text(
                          t.partsCategories,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.title),
                            height: 1.45,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                Expanded(
                  child: Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      context.rs(16),
                      state.myCarName != null || fold ? 8 : context.rs(64),
                      0,
                      16,
                    ),
                    child: ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        for (final c in [null, ...state.filters.mainCategories])
                          Builder(
                            builder: (context) {
                              final selected = state.catId == c?.id;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 2),
                                child: Material(
                                  color: selected
                                      ? scheme.onSurfaceVariant.withValues(
                                          alpha: 0.12,
                                        )
                                      : Colors.transparent,
                                  borderRadius: Corners.control,
                                  clipBehavior: Clip.antiAlias,
                                  child: Semantics(
                                    selected: selected,
                                    button: true,
                                    child: InkWell(
                                      onTap: () => cubit.selectCategory(c?.id),
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          minHeight: 44,
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 34,
                                                height: 34,
                                                decoration: BoxDecoration(
                                                  borderRadius:
                                                      Corners.thumb,
                                                  gradient: LinearGradient(
                                                    begin: Alignment.topCenter,
                                                    end: Alignment.bottomCenter,
                                                    colors: stageColors(
                                                      context,
                                                    ),
                                                  ),
                                                ),
                                                child: iconGlyph(
                                                  c == null
                                                      ? HjGlyph.grid
                                                      : _CategoryGrid._icon(
                                                          c.name(lang),
                                                        ),
                                                  size: 16,
                                                  color: scheme.onSurface,
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Text(
                                                  c == null
                                                      ? t.homeAll
                                                      : c.name(lang),
                                                  maxLines: context.lines(1),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: context.rf(TypeScale.label),
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                              // Per-category counts are not
                                              // in the API: none shown.
                                              if (c == null &&
                                                  state.totalCount > 0)
                                                Text(
                                                  formatPrice(
                                                    state.totalCount.toDouble(),
                                                  ),
                                                  style: TextStyle(
                                                    fontSize: context.rf(TypeScale.small),
                                                    color:
                                                        scheme.onSurfaceVariant,
                                                  ),
                                                ),
                                              // iPad_Parts «الإكسسوارات 64»
                                              // (FeatureFlags.partsCategoryCounts).
                                              if (c != null &&
                                                  partsCategoryCount(
                                                        state.categoryCounts,
                                                        c.id,
                                                      ) !=
                                                      null)
                                                Text(
                                                  partsCategoryCount(
                                                    state.categoryCounts,
                                                    c.id,
                                                  )!,
                                                  style: TextStyle(
                                                    fontSize: context.rf(TypeScale.small),
                                                    color:
                                                        scheme.onSurfaceVariant,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(child: listPane),
        // ≥ 1180 (mockup iPad_Parts): the selected part's detail as a
        // third pane instead of a sheet.
        if (detailPane)
          SizedBox(
            width: railChips ? 290 : 316,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(0, 16, 16, 16),
                // Mockup: the pane is never blank — it shows the first
                // part until another one is picked.
                child: Builder(
                  builder: (context) {
                    final part = state.selectedPart ?? state.items.firstOrNull;
                    return part == null
                        ? const SizedBox.shrink()
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: _PartDetailSheet(
                              key: ValueKey(part.guid ?? part.productNo),
                              part: part,
                              lang: lang,
                              inPane: true,
                              fitsCar: state.myCarOnly ? state.myCarName : null,
                            ),
                          );
                  },
                ),
              ),
            ),
          ),
      ],
    );
    if (fold) return panes;
    return Column(
      children: [
        // Mockup iPad_Parts: back + a 24px title at the start, the
        // search (320) at the end of the 56px header row.
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 16, 0),
            // A minimum, not a fixed, height: the car pill grows at large
            // text (iPad_Rail_Parts overflowed at 2×).
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Row(
                children: [
                  IconButton(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).backButtonTooltip,
                    style: IconButton.styleFrom(
                      backgroundColor: scheme.surface,
                      minimumSize: const Size(44, 44),
                    ),
                    onPressed: () => appBack(context),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      header: true,
                      container: true,
                      child: Text(
                        t.ghSpareParts,
                        maxLines: context.lines(1),
                        overflow: context.clip,
                        style: TextStyle(
                          fontSize: context.rf(24),
                          height: 1.15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  // iPad_Rail_Parts: the car pill closes the header row;
                  // the search heads the list pane.
                  if (railChips) ...[
                    if (state.myCarName == null &&
                        state.pickLines.isNotEmpty)
                      _PickCarFilter(onTap: cubit.reopenPicker),
                    if (state.myCarName != null)
                      SizedBox(
                        // Wide enough for the caption's and the car name's
                        // longest word beside the mark and «تغيير» (230 /
                        // 320 at large text at least), so neither shrinks
                        // («Camry» in English at 1×).
                        width: _MyCarCard.pillWidth(
                          context,
                          state.myCarName!,
                          min: context.largeText ? 320 : 230,
                        ),
                        child: _MyCarCard(
                          carName: state.myCarName!,
                          on: state.myCarOnly,
                          onChanged: cubit.toggleMyCar,
                          onChangeCar: state.pickLines.isEmpty
                              ? null
                              : cubit.reopenPicker,
                          compact: true,
                        ),
                      ),
                  ] else ...[
                    SizedBox(
                      width: 320.0,
                      child: _PhoneSearchField(
                        controller: cubit.searchCtrl,
                        focusNode: cubit.searchFocus,
                        hint: t.partsSearchHint,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _SortButton(sort: state.sort),
                  ],
                  const _CartButton(),
                ],
              ),
            ),
          ),
        ),
        ?chipRow,
        Expanded(child: panes),
      ],
    );
  }
}

/// Parts-cart entry with a live badge — mirrors the website header's cart.
/// Mockup: "parts matched to my car" card at the top of the catalogue —
/// car thumb, caption + car name and an on/off switch (labelled, so the
/// state is never colour-only).
/// No car scope yet: «اختر سيارتك» narrows the full catalogue to a car
/// (optional — the parts are listed without it).
final class _PickCarFilter extends StatelessWidget {
  const _PickCarFilter({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: OutlinedButton.icon(
          onPressed: onTap,
          icon: const HjCarIcon(size: 18),
          label: Text(t.pkgPickCar),
        ),
      ),
    );
  }
}

final class _MyCarCard extends StatelessWidget {
  const _MyCarCard({
    required this.carName,
    required this.on,
    required this.onChanged,
    this.onChangeCar,
    this.compact = false,
    this.plate,
  });

  /// Board Parts: «كامري 2024 · ABC 12••» — the garage car's plate.
  final String? plate;

  /// Guests who picked a car can go back to the picker.
  final VoidCallback? onChangeCar;

  /// In the iPad category pane: aligned with the pane, below the header.
  final bool compact;

  final String carName;

  /// The compact pill's width: its chrome (margin, padding, the 56 mark,
  /// «تغيير ‹») plus the longest caption / car-name word, never under
  /// [min] nor over 380.
  static double pillWidth(BuildContext context, String carName,
      {required double min}) {
    final t = AppLocalizations.of(context);
    final change = widestWordWidth(context, t.partsGuestChange, TextStyle(
            fontSize: context.rf(TypeScale.label),
            fontWeight: FontWeight.w700)) +
        18 + 16;
    final words = math.max(
      widestWordWidth(context, t.partsMatchedForMyCar,
          TextStyle(fontSize: context.rf(TypeScale.small))),
      widestWordWidth(context, carName, TextStyle(
          fontSize: context.rf(TypeScale.label),
          fontWeight: FontWeight.w700)),
    );
    return (16 + 6 + 14 + 56 + 8 + change + words + 4).clamp(min, 380);
  }
  final bool on;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    // Phone (mockup Parts): a 56px pill — car thumb on the stage, «قطع
    // مطابقة لـ» over the car name, and «تغيير ‹» when a picker exists.
    // The my-car-only toggle lives on the category view (PartsMatchChip).
    // iPad / fold category pane (compact): the same pill, aligned with
    // the pane under the header (mockup iPad_Parts).
    return Padding(
      padding: compact
          ? EdgeInsetsDirectional.fromSTEB(context.rs(16), 8, 0, 0)
          : EdgeInsets.fromLTRB(
              context.rs(16),
              context.rs(6),
              context.rs(16),
              0,
            ),
      child: Material(
        color: scheme.surface,
        shape: StadiumBorder(side: BorderSide(color: scheme.outline)),
        clipBehavior: Clip.antiAlias,
        // Caption + car are one read-only label; «تغيير ‹» is its own
        // 44px button (a separate control, so it announces separately).
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(6, 6, 14, 6),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 56,
                    height: 36,
                    decoration: BoxDecoration(
                      borderRadius: Corners.pill,
                      gradient: photoStageGradient(context),
                    ),
                    child: BrandMark(size: 20, color: scheme.onSurfaceVariant),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Words never split (a narrow rail at 2× broke each
                      // letter onto its own line and overflowed the pane).
                      WordSafeText(
                        // iPad / Fold pane: «قطع مطابقة لسيارتك»; the phone
                        // pill keeps «قطع مطابقة لـ».
                        compact ? t.partsMatchedForMyCar : t.partsMatchedFor,
                        maxLines: context.lines(1),
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          height: 1.2,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      WordSafeText(
                        [
                          carName,
                          // LTR-isolated so «ABC 12••» stays whole.
                          if ((plate ?? '').isNotEmpty) '\u2066$plate\u2069',
                        ].join(' · '),
                        maxLines: context.lines(1),
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.label),
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onChangeCar != null)
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(44, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      // Links are ink.
                      foregroundColor: AppPalette.of(context).link,
                      textStyle: TextStyle(
                        fontFamily: kAppFontFamily,
                        fontSize: context.rf(TypeScale.label),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: onChangeCar,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(t.partsGuestChange),
                        Icon(Icons.chevron_right_rounded, size: 18),
                      ],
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

final class _CartButton extends StatelessWidget {
  const _CartButton();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final count = context.watch<PartsCartCubit>().count;
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: () => context.push(Routes.partsCart),
      child: Semantics(
        button: true,
        label: AppLocalizations.of(context).pcViewCart,
        // Parts add-to-cart flights land here (and it bounces).
        child: CartFlyTarget(
          accepts: const {CartFlyKind.parts},
          child: Container(
          width: 40,
          height: 40,
          margin: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: scheme.surface,
            shape: BoxShape.circle,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(
                Icons.shopping_cart_outlined,
                size: 19,
                color: scheme.onSurface.withValues(alpha: 0.7),
              ),
              if (count > 0)
                PositionedDirectional(
                  top: 5,
                  end: 5,
                  // MOTION_V49 #17: the count crossfades (1 → 2), no pulse.
                  child: ValueCrossfade(
                    valueKey: count,
                    alignment: Alignment.center,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        borderRadius: Corners.pill,
                      ),
                      child: Text(
                        '$count',
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                          color: scheme.onPrimary,
                        ),
                      ),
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

final class _SortButton extends StatelessWidget {
  const _SortButton({required this.sort, this.labelled = false});

  final PartsSort sort;

  /// Mockup PartsCategory: «⇅ الأكثر طلبًا» — icon plus the current sort.
  final bool labelled;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<PartsCubit>();
    final scheme = Theme.of(context).colorScheme;
    final current = switch (sort) {
      PartsSort.relevance => t.partsSortRelevance,
      PartsSort.priceDesc => t.partsSortPriceDesc,
      PartsSort.priceAsc => t.partsSortPriceAsc,
      PartsSort.partNo => t.partsSortNo,
      PartsSort.popular => t.partsSortPopular,
    };
    return Container(
      decoration: labelled
          ? null
          : BoxDecoration(color: scheme.surface, shape: BoxShape.circle),
      child: PopupMenuButton<PartsSort>(
        initialValue: sort,
        onSelected: cubit.setSort,
        tooltip: current,
        icon: labelled
            ? null
            : Icon(
                Icons.tune_rounded,
                size: 19,
                color: scheme.onSurface.withValues(alpha: 0.7),
              ),
        child: labelled
            ? ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.swap_vert_rounded,
                        size: IconSizes.s,
                        color: scheme.onSurface,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        current,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.label),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : null,
        // «الأكثر طلبًا» leads only with FeatureFlags.partsPopularitySort.
        itemBuilder: (_) => [
          for (final s in partsSortOptions())
            PopupMenuItem(
              value: s,
              child: Text(switch (s) {
                PartsSort.relevance => t.partsSortRelevance,
                PartsSort.priceDesc => t.partsSortPriceDesc,
                PartsSort.priceAsc => t.partsSortPriceAsc,
                PartsSort.partNo => t.partsSortNo,
                PartsSort.popular => t.partsSortPopular,
              }),
            ),
        ],
      ),
    );
  }
}

/// Main categories as the mockup's icon grid (4 per row).
final class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({
    required this.categories,
    required this.lang,
    required this.onTap,
    this.total = 0,
    this.forMyCar = false,
    this.onAll,
    this.counts = const {},
  });

  /// Planned per-category counts (FeatureFlags.partsCategoryCounts).
  final Map<String, int> counts;

  final List<PartsFilterItem> categories;
  final String lang;
  final ValueChanged<String?> onTap;

  /// Parts in the current scope (mockup: «280 قطعة لسيارتك» + the «الكل»
  /// tile). Per-category counts are not in the API, so tiles show none.
  final int total;
  final bool forMyCar;
  final VoidCallback? onAll;

  /// The category's Tabler glyph (board Parts: puzzle, bulb, droplet,
  /// engine, gearbox, temperature, body, tool, steering wheel, wheel).
  static HjGlyph _icon(String n) {
    final s = n.toLowerCase();
    bool has(List<String> k) => k.any(s.contains);
    if (has(['زيت', 'زيوت', 'oil', 'fluid', 'سوائل'])) return HjGlyph.fluids;
    if (has(['فرامل', 'brake'])) return HjGlyph.brakes;
    if (has(['بطار', 'batter'])) return HjGlyph.battery;
    if (has(['إطار', 'اطار', 'tire', 'tyre', 'wheel'])) return HjGlyph.brakes;
    if (has(['فلتر', 'filter'])) return HjGlyph.filter;
    if (has(['إضاءة', 'اضاءة', 'أضاءة', 'لمب', 'light', 'lamp'])) {
      return HjGlyph.lighting;
    }
    if (has(['تبريد', 'تسخين', 'cool', 'heat'])) return HjGlyph.temperature;
    if (has(['جسم', 'عادم', 'body', 'exhaust'])) return HjGlyph.body;
    if (has(['ناقل', 'حركة', 'transmission', 'drive'])) return HjGlyph.gearbox;
    if (has(['تعليق', 'توجيه', 'suspension', 'steer'])) return HjGlyph.steering;
    if (has(['كهرب', 'electr'])) return HjGlyph.bolt;
    if (has(['مساح', 'wiper'])) return HjGlyph.fluids;
    if (has(['محرك', 'engine'])) return HjGlyph.engine;
    if (has(['تكييف', 'ac', 'air'])) return HjGlyph.temperature;
    if (has(['إكسسوار', 'اكسسوار', 'access'])) return HjGlyph.accessories;
    return HjGlyph.tool;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.rs(16),
        context.rs(15),
        context.rs(16),
        context.rs(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Mockup: «الأقسام» + the scope's part count on one row.
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  container: true,
                  child: Text(
                    t.partsCategories,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.title),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              if (total > 0)
                Text(
                  forMyCar
                      ? t.partsCountForCar(formatPrice(total.toDouble()))
                      : t.partsResults(total),
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          SizedBox(height: context.rs(16)),
          LayoutBuilder(builder: (context, box) {
          final large = MediaQuery.textScalerOf(context).scale(1) > 1.15;
          final spacing = context.rs(6);
          final grid = partsCategoryGrid(
            width: box.maxWidth,
            spacing: spacing,
            largeText: large,
            // The widest category word at the reader's size: fewer, wider
            // tiles before any name would shrink or break.
            minTileWidth: !large
                ? 0
                : categories
                    .map((c) => widestWordWidth(context, c.name(lang),
                        TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            fontWeight: FontWeight.w700)))
                    .fold<double>(0, math.max) +
                4,
          );
          // Never shorter than a tile's own content at this text size: the
          // 60 stage, the name on its lines and «الكل»'s count (200 % text
          // on a 320 phone overflowed the width-derived height).
          final scaler = MediaQuery.textScalerOf(context);
          final small = scaler.scale(context.rf(TypeScale.small));
          final content =
              60 + 6 + small * 1.3 * (context.lines(2) ?? 3) + small * 1.45 + 2;
          return GridView(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: grid.columns,
              mainAxisSpacing: context.rs(11),
              crossAxisSpacing: spacing,
              mainAxisExtent: math.max(grid.tileHeight, content),
            ),
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            // Staggered entrance, tile by tile (80 ms apart).
            children: [
              for (final (i, c) in categories.indexed)
                StaggerIn(
                  index: i,
                  child: PartsCategoryTile(
                    icon: _icon(c.name(lang)),
                    label: c.name(lang),
                    // Board Parts «الفرامل 18» (null while the flag is off).
                    count: partsCategoryCount(counts, c.id),
                    onTap: () => onTap(c.id),
                  ),
                ),
              if (onAll != null)
                StaggerIn(
                  index: categories.length,
                  child: PartsCategoryTile(
                    icon: HjGlyph.grid,
                    label: t.homeAll,
                    count: total > 0 ? formatPrice(total.toDouble()) : null,
                    outlined: true,
                    onTap: onAll!,
                  ),
                ),
            ],
          );
          }),
        ],
      ),
    );
  }
}

/// Columns and tile height of the parts category grid for a [width]:
/// phones keep the board's 4 columns at 0.72 (3 at 0.8 with large text);
/// wider panes add columns so a tile stays about phone-sized (~92 wide,
/// ~116 with large text) and its height never grows past a phone tile's —
/// no giant tiles at 600–820.
@visibleForTesting
({int columns, double tileHeight}) partsCategoryGrid({
  required double width,
  required double spacing,
  bool largeText = false,
  double minTileWidth = 0,
}) {
  // Large text on a 320 pt phone: 2 columns, so a long category word
  // («الاكسسوارات») never breaks mid-word in a third of the width.
  final minCols = largeText ? (width < 340 ? 2 : 3) : 4;
  final aspect = largeText ? 0.8 : 0.72;
  final target = largeText ? 116.0 : 92.0;
  final fit = ((width + spacing) / (target + spacing)).floor();
  var columns = largeText && width < 340
      ? 2
      : math.max(minCols, math.min(fit, 10));
  while (columns > 2 &&
      (width - spacing * (columns - 1)) / columns < minTileWidth) {
    columns--;
  }
  final tileWidth = (width - spacing * (columns - 1)) / columns;
  // Height of a tile the target width (or narrower, on phones) wide.
  final tileHeight = math.min(tileWidth, target + 8) / aspect;
  return (columns: columns, tileHeight: tileHeight);
}

/// One category tile (mockup Parts): 60px stage square, radius 20, the
/// 12px bold name under it; «الكل» is the outlined variant with a count.
@visibleForTesting
final class PartsCategoryTile extends StatelessWidget {
  const PartsCategoryTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.count,
    this.outlined = false,
  });

  /// An [IconData] or a glyph widget such as [HjCarIcon].
  final Object icon;
  final String label;
  final String? count;
  final bool outlined;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                borderRadius: Corners.card,
                gradient: outlined
                    ? null
                    : photoStageGradient(context),
                border: outlined
                    ? Border.all(color: scheme.onSurfaceVariant)
                    : null,
              ),
              child: iconGlyph(icon, size: 27, color: scheme.onSurface),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: context.lines(2),
              overflow: context.clip,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: context.rf(TypeScale.small),
                height: 1.3,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (count != null)
              Text(
                count!,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.small),
                  color: scheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Anchor for the «الكل» tile: scrolls to the full results list.
final _resultsKey = GlobalKey(debugLabel: 'parts-results');

/// Mockup Parts search: full-width 46px pill with a 1px strong outline.
final class _PhoneSearchField extends StatelessWidget {
  const _PhoneSearchField({
    required this.controller,
    required this.focusNode,
    required this.hint,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final border = OutlineInputBorder(
      borderRadius: Corners.pill,
      borderSide: BorderSide(color: scheme.onSurfaceVariant),
    );
    return TextField(
      controller: controller,
      focusNode: focusNode,
      style: TextStyle(fontSize: context.rf(TypeScale.label)),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          fontSize: context.rf(TypeScale.label),
          color: scheme.onSurfaceVariant,
        ),
        prefixIcon: Icon(
          Icons.search_rounded,
          size: 18,
          color: scheme.onSurfaceVariant,
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 44),
        isDense: true,
        filled: true,
        fillColor: scheme.surface,
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: BorderSide(color: scheme.onSurface, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
      ),
    );
  }
}

/// Mockup PartsCategory: «✓ مطابقة لـ كامري 2024» — an ink pill while on,
/// outlined while off; the check icon carries the state, not only colour.
@visibleForTesting
final class PartsMatchChip extends StatelessWidget {
  const PartsMatchChip({
    super.key,
    required this.label,
    required this.on,
    required this.onTap,
  });

  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = on ? scheme.surface : scheme.onSurface;
    return Semantics(
      button: true,
      toggled: on,
      child: Material(
        color: on ? scheme.onSurface : scheme.surface,
        shape: StadiumBorder(
          side: on ? BorderSide.none : BorderSide(color: scheme.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (on) ...[
                    Icon(Icons.check_rounded, size: IconSizes.s, color: fg),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.label),
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Mockup Parts: «في سلتك: … × 2 · الإجمالي … · إتمام الطلب» — built
/// from the real parts cart; nothing renders while the cart is empty.
final class _CartSummaryCard extends StatelessWidget {
  const _CartSummaryCard();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final cart = context.watch<PartsCartCubit>();
    final items = cart.state;
    if (items.isEmpty) return const SizedBox.shrink();
    final first = items.first;
    final title = items.length == 1
        ? t.partsInCartOne(first.name(lang), '${first.qty}')
        : t.partsInCartMany('${cart.count}');
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.rs(16),
        context.rs(16),
        context.rs(16),
        0,
      ),
      child: Material(
        color: scheme.surface,
        borderRadius: Corners.card,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(Routes.partsCheckout),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(
                  Icons.shopping_cart_outlined,
                  size: IconSizes.l,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.label),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      RiyalText(
                        '${t.pcTotal} ${priceLabel(cart.subtotal)}',
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ExcludeSemantics(
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: scheme.onSurface,
                      borderRadius: Corners.pill,
                    ),
                    child: Text(
                      t.pcCheckout,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.body),
                        fontWeight: FontWeight.w700,
                        color: scheme.surface,
                      ),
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

/// Part as a list row (mockup): stage tile, name / part no. / stock on the
/// start side, price + the round "+" on the end side.
final class _PartRow extends StatelessWidget {
  const _PartRow({
    required this.part,
    required this.lang,
    this.card = false,
    this.selected = false,
  });

  final PartItem part;
  final String lang;

  /// Wide panes: a white rounded card (2px ink ring when it is the part
  /// shown in the detail pane — the ring, not colour alone, marks it).
  final bool card;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    // Wide pane shows the detail beside the list; phones get the sheet.
    void open() {
      final cubit = context.read<PartsCubit>();
      if (_detailPaneShown(context, cubit.state) ||
          _inlineDetail(context, cubit.state)) {
        cubit.selectPart(part);
      } else {
        final st = cubit.state;
        showPartDetailSheet(
          context,
          part: part,
          lang: lang,
          // Fitment row only for parts from the my-car-matched list.
          fitsCar: st.myCarOnly ? st.myCarName : null,
          category: st.filters.mainCategories
              .where((c) => c.id == st.catId)
              .firstOrNull
              ?.name(lang),
        );
      }
    }

    // Board PartsCategory: every row shows its category's part glyph on
    // the grey tile — the part's photo when it loads, never the sedan.
    final cubitState = context.read<PartsCubit>().state;
    final glyph = ExcludeSemantics(
      child: HjGlyphIcon(
        _partGlyph(
          cubitState.filters.mainCategories
              .where((c) => c.id == cubitState.catId)
              .firstOrNull
              ?.name(lang),
          part.name(lang),
        ),
        size: IconSizes.l,
        color: scheme.onSurface,
      ),
    );
    final thumb = Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                borderRadius: Corners.tile,
                gradient: photoStageGradient(context),
              ),
              padding: EdgeInsets.all(context.rs(8)),
              // Boards Parts / iPad_Parts / Fold_Parts: a part without a
              // photo shows its category glyph, never the sedan stand-in.
              child: AppMedia(
                kind: MediaKind.partTile,
                url: part.image,
                decodeWidth: 80,
                fallback: glyph,
              ),
            );
    final details = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    part.name(lang),
                    maxLines: context.lines(2),
                    overflow: context.clip,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.label),
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                  if ((part.productNo ?? '').isNotEmpty)
                    Text(
                      part.productNo!,
                      textDirection: TextDirection.ltr,
                      style: TextStyle(fontSize: context.rf(TypeScale.small), color: muted),
                    ),
                  Text(
                    // «متوفر · استلام اليوم» (FeatureFlags.partsCategoryCounts;
                    // off → the plain word as before).
                    partStockLine(t, part),
                    style: TextStyle(fontSize: context.rf(TypeScale.small), color: muted),
                  ),
                ],
              );
    final detailsLarge = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WordSafeText(
                    part.name(lang),
                    maxLines: context.lines(2),
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.label),
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                  if ((part.productNo ?? '').isNotEmpty)
                    // Its own line, never broken (one unbroken code).
                    Text(
                      part.productNo!,
                      textDirection: TextDirection.ltr,
                      softWrap: false,
                      overflow: TextOverflow.fade,
                      style: TextStyle(fontSize: context.rf(TypeScale.small), color: muted),
                    ),
                  Text(
                    // «متوفر · استلام اليوم» (FeatureFlags.partsCategoryCounts;
                    // off → the plain word as before).
                    partStockLine(t, part),
                    style: TextStyle(fontSize: context.rf(TypeScale.small), color: muted),
                  ),
                ],
              );
    final priceCol = Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (part.hasDiscount) ...[
                  PartDiscountBadge(part: part),
                  SizedBox(height: context.rs(4)),
                ],
                PriceText(
                  price: part.effectivePrice,
                  currency: t.currency,
                  contactForPrice: t.homeContactForPrice,
                  fontSize: context.rf(TypeScale.label),
                ),
                if (part.hasDiscount)
                  Text(
                    formatPrice(part.salesPrice!),
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.caption),
                      color: muted,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
              ],
            );
    final addButton = Semantics(
                button: true,
                label: t.pcAddToCart,
                excludeSemantics: true,
                onTap: open,
                child: Material(
                  color: scheme.onSurface,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: open,
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(
                        Icons.add_rounded,
                        size: 22,
                        color: scheme.surface,
                      ),
                    ),
                  ),
                ),
              );
    final row = InkWell(
      onTap: open,
      child: Padding(
        padding: card
            ? const EdgeInsets.symmetric(horizontal: 12, vertical: 10)
            : EdgeInsets.symmetric(vertical: context.rs(10)),
        // Large text: the photo, price and «+» on top, then the name, the
        // part number and the stock line across the full width (beside the
        // photo the name broke into letters at 2×).
        child: context.largeText
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      thumb,
                      const Spacer(),
                      priceCol,
                      if (!card) ...[
                        SizedBox(width: context.rs(12)),
                        addButton,
                      ],
                    ],
                  ),
                  SizedBox(height: context.rs(8)),
                  detailsLarge,
                ],
              )
            : Row(
          children: [
            thumb,
            SizedBox(width: context.rs(12)),
            Expanded(child: details),
            SizedBox(width: context.rs(8)),
            priceCol,
            SizedBox(width: context.rs(12)),
            // Mockup: the round "+" sits at the row's end, beside the price
            // (44px target). The wide card opens the detail pane instead.
            if (!card) addButton,
          ],
        ),
      ),
    );
    if (!card) return row;
    return Semantics(
      selected: selected,
      child: Material(
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: Corners.tile,
          side: selected
              ? BorderSide(color: scheme.onSurface, width: 2)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: row,
      ),
    );
  }
}

/// Mockup "خصم 20%": red text on a white pill, derived from the real
/// sale vs. list price. Text carries the meaning, not only the color.
final class PartDiscountBadge extends StatelessWidget {
  const PartDiscountBadge({super.key, required this.part});

  final PartItem part;

  @override
  Widget build(BuildContext context) {
    final list = part.salesPrice ?? 0;
    final sale = part.salesPriceDiscount ?? 0;
    if (!part.hasDiscount || list <= 0) return const SizedBox.shrink();
    final pct = ((list - sale) / list * 100).round();
    if (pct <= 0) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.rs(8),
        vertical: context.rs(3),
      ),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: Corners.badge,
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.06),
            blurRadius: 6,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Text(
        AppLocalizations.of(context).partsDiscountPct(pct),
        style: TextStyle(
          fontSize: context.rf(TypeScale.caption),
          fontWeight: FontWeight.w800,
          color: scheme.primary,
        ),
      ),
    );
  }
}

/// Whether the parts page shows the part detail as a third pane (mockup
/// iPad_Parts: the sidebar layout from 1180 wide, beside the categories)
/// instead of a sheet. The picked part lives in [PartsState.selectedPart].
bool _detailPaneShown(BuildContext context, PartsState state) =>
    // Large text: no third pane — the list keeps the width its names need
    // and a picked part opens inline in the list's pane.
    !context.largeText &&
    ((appLayoutOf(context) == AppLayout.sidebar &&
            MediaQuery.sizeOf(context).width >= 1180) ||
        _railChips(context, state)) &&
    state.filters.mainCategories.isNotEmpty;

/// Whether a picked part opens inline in the list's pane (see
/// [_InlinePartDetail]): every window that is not phone-class (decided on
/// the real window when the shell narrowed it beside the rail, e.g. Fold
/// 690) and has no third detail pane. Book windows (Duo inner) and a
/// half-open fold's pane keep the phone page.
bool _inlineDetail(BuildContext context, PartsState state) {
  if (_detailPaneShown(context, state)) return false;
  final window = NarrowedWindow.of(context) ?? MediaQuery.sizeOf(context);
  return !appLayoutFor(window).isPhone && !isBookWindow(window);
}

/// The picked part in the list's own pane on wide windows: a back row
/// (back → the list), then the same detail as the iPad pane. The system
/// back closes it first.
final class _InlinePartDetail extends StatelessWidget {
  const _InlinePartDetail({
    required this.part,
    required this.lang,
    this.fitsCar,
  });

  final PartItem part;
  final String lang;
  final String? fitsCar;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PartsCubit>();
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) cubit.selectPart(null);
      },
      child: Column(
        children: [
          SafeArea(
            bottom: false,
            child: BackHeader(
              title: part.name(lang),
              onBack: () => cubit.selectPart(null),
            ),
          ),
          Expanded(
            child: _PartDetailSheet(
              key: ValueKey('inline-${part.guid ?? part.productNo}'),
              part: part,
              lang: lang,
              inPane: true,
              fitsCar: fitsCar,
            ),
          ),
        ],
      ),
    );
  }
}

/// iPad_Rail_Parts (the 840–1099 landscape rail): the main categories as a
/// chip row above the list and detail panes instead of a category column.
bool _railChips(BuildContext context, PartsState state) {
  final size = MediaQuery.sizeOf(context);
  // Large text beside the sidebar or rail: the categories as the chip row
  // too, so the list is not squeezed between two side columns.
  if (context.largeText &&
      appLayoutOf(context).hasSideNav &&
      !isFoldOpen(context) &&
      state.filters.mainCategories.isNotEmpty) {
    return true;
  }
  return appLayoutOf(context) == AppLayout.rail &&
      !isFoldOpen(context) &&
      size.width >= 840 &&
      size.width > size.height &&
      state.filters.mainCategories.isNotEmpty;
}

/// Opens the part detail / add-to-cart bottom sheet (quantity + add to cart).
/// Shared entry point — used by the parts grid and the store hub rail.
void showPartDetailSheet(
  BuildContext context, {
  required PartItem part,
  required String lang,
  String? fitsCar,
  String? category,
}) {
  // Phones (PartDetail board): a full page. Wider windows keep the sheet.
  if (MediaQuery.sizeOf(context).width < 600) {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        // Book posture: the start pane only, never across the crease.
        builder: (_) => BookStartPane(
          child: _PartDetailPage(
            part: part,
            lang: lang,
            fitsCar: fitsCar,
            category: category,
          ),
        ),
      ),
    );
    return;
  }
  showHeroBottomSheet<void>(
    context,
    heightFactor: 0.62,
    builder: (_) => _PartDetailSheet(part: part, lang: lang),
  );
}

final class _PartDetailSheet extends StatefulWidget {
  const _PartDetailSheet({
    super.key,
    required this.part,
    required this.lang,
    this.inPane = false,
    this.fitsCar,
  });

  final PartItem part;
  final String lang;

  /// The matched car's name (parts filtered to my car) — the board's
  /// «✓ تركب على …» row.
  final String? fitsCar;

  /// Shown in the iPad detail pane, not a sheet: no handle, and «أضف»
  /// never pops anything (there is no sheet to close).
  final bool inPane;

  @override
  State<_PartDetailSheet> createState() => _PartDetailSheetState();
}

final class _PartDetailSheetState extends State<_PartDetailSheet> {
  int _qty = 1;

  /// Set once «أضف» is tapped: the button shows «✓ في السلة» for a beat
  /// before the sheet closes, and a second tap cannot add twice.
  bool _added = false;

  /// The least time the confirmed button stays visible before the sheet
  /// closes (the 250 ms crossfade plus a short hold to read it); with the
  /// cart flight it closes only once the flight has landed.
  static const _closeAfter = Duration(milliseconds: 650);

  PartItem get part => widget.part;
  String get lang => widget.lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final action = Builder(
      builder: (context) {
        final cart = context.watch<PartsCartCubit>();
        final inCart = cart.contains(part.guid ?? '');
        // Mockup: quantity pill and the add button share one row.
        final stepper = Container(
          constraints: const BoxConstraints(minHeight: 52),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: Corners.pill,
            border: Border.all(color: scheme.outline),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: AppLocalizations.of(context).a11yIncrease,
                onPressed: _atStockCap(part, _qty)
                    ? null
                    : () => setState(() => _qty++),
                icon: const Icon(Icons.add_rounded, size: 18),
              ),
              Text(
                '$_qty',
                style: const TextStyle(
                  fontSize: TypeScale.bodyLarge,
                  fontWeight: FontWeight.w800,
                ),
              ),
              IconButton(
                tooltip: AppLocalizations.of(context).a11yDecrease,
                onPressed: _qty <= 1 ? null : () => setState(() => _qty--),
                icon: const Icon(Icons.remove_rounded, size: 18),
              ),
            ],
          ),
        );
        final m = MotionTheme.of(context);
        final confirmed = inCart || _added;
        final button = FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            textStyle: TextStyle(
              fontFamily: kAppFontFamily,
              fontSize: context.rf(14.5),
              fontWeight: FontWeight.w800,
            ),
          ),
          // Stays enabled (no grey flash) while it confirms; a
          // second tap in that beat is ignored.
          onPressed: () {
            if (_added) return;
            // The button confirms in place and the part's photo flies
            // into the parts cart (FlyToCart). One light haptic.
            HapticTheme.fire(MotionEvent.addToCart);
            final flight = FlyToCart.launch(context, kind: CartFlyKind.parts);
            setState(() => _added = true);
            cart.add(
              PartsCartItem(
                guid: part.guid ?? part.productNo ?? '',
                productId: part.productId,
                productNo: part.productNo,
                nameAr: part.descriptionAr,
                nameEn: part.descriptionEn,
                image: part.image,
                price: part.effectivePrice,
                inStock: part.inStock,
                qty: _qty,
                stockQty: part.totalQty?.floor(),
                leadDays: part.leadDays,
              ),
            );
            final nav = Navigator.of(context, rootNavigator: true);
            // Screen readers hear «تمت الإضافة إلى السلة» once,
            // whatever the platform's live-region support. (No toast:
            // the flight into the cart is the visual confirmation.)
            SemanticsService.sendAnnouncement(
              View.of(context),
              t.pcAdded,
              Directionality.of(context),
            );
            // Close once the photo has landed in the cart and the cart
            // has bounced (never before the button's confirm beat). In
            // the iPad pane there is no sheet to close: the button just
            // goes back to «أضف».
            Future.wait([
              flight,
              Future<void>.delayed(_closeAfter),
            ]).then((_) {
              if (!mounted) return;
              if (widget.inPane) {
                setState(() => _added = false);
              } else {
                nav.pop();
              }
            });
          },
          // «أضف» → «✓ في السلة» crossfade in place (250 ms); the
          // button keeps its size.
          child: AnimatedSwitcher(
            duration: m.ms(250),
            switchInCurve: m.standard,
            switchOutCurve: m.standard,
            child: Row(
              key: ValueKey(confirmed),
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  confirmed
                      ? Icons.check_rounded
                      : Icons.add_shopping_cart_rounded,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: ButtonText(confirmed ? t.pcInCart : t.pcAddToCart),
                ),
                // iPad_Parts: «أضف للسلة · ⃀ 256» (price × qty).
                if (widget.inPane &&
                    !confirmed &&
                    (part.effectivePrice ?? 0) > 0) ...[
                  const Text(' · '),
                  PriceText(
                    price: part.effectivePrice! * _qty,
                    currency: '',
                    contactForPrice: '',
                    fontSize: context.rf(14.5),
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
                ],
              ],
            ),
          ),
        );
        // iPad pane: one full-width CTA, no stepper (board).
        if (widget.inPane) return Pressable(child: button);
        // Large text: the stepper above a full-width CTA, so the label
        // keeps one line at the reader's size.
        if (context.largeText) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(alignment: AlignmentDirectional.centerEnd, child: stepper),
              SizedBox(height: context.rs(10)),
              Pressable(child: button),
            ],
          );
        }
        return Row(
          children: [
            // Press .97 (MOTION_V49 #17); fixed width so the
            // label crossfade never resizes the button.
            Expanded(child: Pressable(child: button)),
            SizedBox(width: context.rs(10)),
            stepper,
          ],
        );
      },
    );
    final list = ListView(
      padding: EdgeInsets.fromLTRB(
        context.rs(20),
        context.rs(10),
        context.rs(20),
        context.rs(24),
      ),
      children: [
        if (!widget.inPane) const Center(child: SheetHandle()),
        SizedBox(height: context.rs(12)),
        // Mockup: the part on the grey stage.
        Container(
          height: context.rs(widget.inPane ? 140 : 200),
          padding: EdgeInsets.all(context.rs(18)),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: photoStageGradient(context),
          ),
          // iPad_Parts pane: a part without a photo shows its glyph.
          child: (part.image ?? '').trim().isEmpty
              ? ExcludeSemantics(
                  child: HjGlyphIcon(
                    _partGlyph(null, part.name(widget.lang)),
                    size: context.rs(64),
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                )
              // The photo that flies into the cart on «أضف إلى السلة».
              : FlyToCartSource(
                  child: AppMedia(kind: MediaKind.partTile, url: part.image, decodeWidth: 360),
                ),
        ),
        SizedBox(height: context.rs(12)),
        if ((part.productNo ?? '').isNotEmpty)
          Text(
            part.productNo!,
            textDirection: TextDirection.ltr,
            style: TextStyle(
              fontSize: context.rf(TypeScale.caption),
              letterSpacing: 0,
              color: scheme.onSurfaceVariant,
            ),
          ),
        SizedBox(height: context.rs(4)),
        Text(
          part.name(lang),
          style: TextStyle(
            fontSize: context.rf(widget.inPane ? 17 : 24),
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: context.rs(8)),
        Row(
          children: [
            PriceText(
              price: part.effectivePrice,
              currency: t.currency,
              contactForPrice: t.homeContactForPrice,
              fontSize: context.rf(widget.inPane ? 17 : 24),
            ),
            if (part.hasDiscount) ...[
              SizedBox(width: context.rs(8)),
              Text(
                formatPrice(part.salesPrice!),
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.label),
                  decoration: TextDecoration.lineThrough,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              SizedBox(width: context.rs(8)),
              PartDiscountBadge(part: part),
            ],
            const Spacer(),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: context.rs(10),
                vertical: context.rs(5),
              ),
              decoration: BoxDecoration(
                color: part.inStock
                    ? Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.12)
                    : scheme.onSurface.withValues(alpha: 0.08),
                borderRadius: Corners.pill,
              ),
              child: Text(
                part.inStock ? t.partsInStock : t.partsOutOfStock,
                style: TextStyle(
                  fontSize: context.rf(10.5),
                  fontWeight: FontWeight.w700,
                  color: part.inStock
                      ? Theme.of(context).colorScheme.onSurface
                      : scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: context.rs(14)),
        if (widget.fitsCar != null) ...[
          Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: scheme.onSurface.withValues(alpha: 0.06),
              borderRadius: Corners.media,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: IconSizes.m,
                  color: scheme.onSurface,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    t.partsFitsOn(widget.fitsCar!),
                    style: TextStyle(fontSize: context.rf(TypeScale.label)),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: context.rs(10)),
        ],
        // Stock per branch (GET /api/app/parts/{guid}) as a status.
        if ((part.guid ?? '').isNotEmpty)
          PartAvailabilitySection(
            guid: part.guid!,
            lang: lang,
            leadDays: part.leadDays,
          ),
        // Board PartDetail «الاستلام»: branch pickup is how parts are
        // collected (free, the checkout's only method today).
        Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: Corners.media,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  t.pdPickup,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.label),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${t.pcFromBranch} · ${t.pcPickupFree}',
                style: TextStyle(
                  fontSize: context.rf(TypeScale.small),
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: context.rs(16)),
        // Board PartDetail «التفاصيل» group.
        Semantics(
          header: true,
          container: true,
          child: Text(
            t.hmDetails,
            style: TextStyle(
              fontSize: context.rf(TypeScale.title),
              height: 1.45,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        SizedBox(height: context.rs(8)),
        // Board PartDetail / iPad_Parts spec row «الضمان». Genuine parts
        // carry the dealer warranty (same claim as the hint below).
        Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: Corners.media,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  t.partsWarranty,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              Text(
                t.partsWarrantyDealer,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.label),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: context.rs(12)),
        Text(
          t.partsDetailHint,
          style: TextStyle(
            fontSize: context.rf(11.5),
            height: 1.6,
            color: scheme.onSurfaceVariant,
          ),
        ),
        SizedBox(height: context.rs(16)),

        if (!widget.inPane) action,
      ],
    );
    // iPad_Parts: the add-to-cart CTA is pinned at the pane's foot.
    // The scope pairs the stage photo with the CTA for the cart flight.
    return FlyToCartScope(
      child: Material(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
          top: false,
          child: widget.inPane
              ? Column(
                  children: [
                    Expanded(child: list),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: action,
                    ),
                  ],
                )
              : list,
        ),
      ),
    );
  }
}

/// Mockup PartsGuest: a guest (or a car without a model code) picks the
/// model and year first, so the catalogue shows only the parts that fit.
/// The model + year come from the maintenance catalogue; the parts search
/// then filters on the picked trim's model code — the same field a
/// registered car uses.
final class _GuestCarPicker extends StatelessWidget {
  const _GuestCarPicker();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final cubit = context.watch<PartsCubit>();
    final signedIn = context.select(
      (AuthBloc b) => b.state.status == AuthStatus.authenticated,
    );
    // The website's /parts picker: lines with parts, then an optional trim.
    final lines = cubit.state.pickLines;
    final line = cubit.pickedLine;
    final trims = line?.trims ?? const <PartsTrim>[];
    final label = cubit.pickerLabel();
    final sel = cubit.state;
    final ready = label != null;

    Widget heading(String text) => Semantics(
      header: true,
      container: true,
      child: Text(
        text,
        style: TextStyle(
          fontSize: context.rf(TypeScale.title),
          height: 1.45,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    final gutter = context.rs(16);
    // PartsGuest board: a pushed page with its own sticky CTA — no tab
    // bar and no cart icon in the header.
    return HideTabBarWhile(
      route: Routes.parts,
      child: Column(
      children: [
        SafeArea(
          bottom: false,
          child: BackHeader(title: t.ghSpareParts),
        ),
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              // Unfolded fold: full width (no centred column).
              constraints: BoxConstraints(
                maxWidth: isFoldOpen(context) ? double.infinity : 640,
              ),
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  gutter,
                  context.rs(12),
                  gutter,
                  context.rs(24),
                ),
                children: [
                  Semantics(
                    header: true,
                    container: true,
                    child: Text(
                      t.partsGuestTitle,
                      style: TextStyle(
                        fontSize: context.rf(24),
                        fontWeight: FontWeight.w800,
                        height: 1.5,
                      ),
                    ),
                  ),
                  SizedBox(height: context.rs(4)),
                  Text(
                    t.partsGuestSubtitle,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.small),
                      height: 1.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  SizedBox(height: context.rs(18)),
                  heading(t.partsGuestModel),
                  SizedBox(height: context.rs(10)),
                  LayoutBuilder(
                    builder: (context, c) {
                      final large =
                          MediaQuery.textScalerOf(context).scale(1) > 1.3;
                      final cols = c.maxWidth >= 520
                          ? 4
                          : large
                          ? 2
                          : 3;
                      const gap = 8.0;
                      final w = (c.maxWidth - gap * (cols - 1)) / cols;
                      return Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: [
                          for (final l in lines)
                            SizedBox(
                              width: w,
                              child: _ModelTile(
                                name: l.name(lang),
                                photoKey: (l.nameEn ?? l.nameAr ?? l.id)
                                    .trim()
                                    .toUpperCase(),
                                selected: sel.pickLineId == l.id,
                                onTap: () => cubit.pickLine(l),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  // Several trims with parts: the website's optional
                  // «الفئة» box — «every trim» unless one is picked.
                  if (line != null && trims.length > 1) ...[
                    SizedBox(height: context.rs(18)),
                    heading(t.partsGuestTrimOptional),
                    SizedBox(height: context.rs(10)),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _PickChip(
                          label: t.partsGuestAllTrims,
                          selected: sel.pickCode == null,
                          onTap: () => cubit.pickTrim(null),
                        ),
                        for (final m in trims)
                          _PickChip(
                            label: m.label(lang, line.name(lang)),
                            selected: sel.pickCode == m.modelCode,
                            onTap: () => cubit.pickTrim(m.modelCode),
                          ),
                      ],
                    ),
                  ],
                  SizedBox(height: context.rs(18)),
                  // Mockup: "know the part number? search with it" — skips
                  // the picker straight into the catalogue's search field.
                  Semantics(
                    button: true,
                    child: Material(
                      color: scheme.surface,
                      shape: StadiumBorder(
                        side: BorderSide(color: authLineStrong(context)),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => cubit.skipPicker(focusSearch: true),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 46),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.search_rounded,
                                  size: 18,
                                  color: scheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    t.partsGuestSearchByNo,
                                    style: TextStyle(
                                      fontSize: context.rf(TypeScale.label),
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (!signedIn) ...[
                    SizedBox(height: context.rs(12)),
                    Material(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(18),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => context.push(Routes.signIn),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Icon(
                                Icons.person_outline_rounded,
                                size: IconSizes.l,
                                color: scheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      t.partsGuestSignIn,
                                      style: TextStyle(
                                        fontSize: context.rf(13.5),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      // Board PartsGuest names the due kit;
                                      // only promised once the kit ships
                                      // (FeatureFlags.partsMaintenanceKit).
                                      FeatureSwitches.partsMaintenanceKit
                                          ? t.partsGuestSignInHintKit
                                          : t.partsGuestSignInHint,
                                      style: TextStyle(
                                        fontSize: context.rf(TypeScale.small),
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: scheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        // Sticky CTA (mockup): names the car it will show parts for.
        SafeArea(
          top: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              // Unfolded fold: full width (no centred column).
              constraints: BoxConstraints(
                maxWidth: isFoldOpen(context) ? double.infinity : 640,
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        textStyle: TextStyle(
                          fontFamily: kAppFontFamily,
                          fontSize: context.rf(TypeScale.bodyLarge),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      onPressed: ready ? cubit.confirmPick : null,
                      child: Text(
                        label != null
                            ? t.partsGuestShow(label)
                            : t.partsGuestPickFirst,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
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

/// A model button in the picker grid (mockup: stage tile + name; the
/// selected one gets a 2px ink ring and a check, never colour alone).
final class _ModelTile extends StatelessWidget {
  const _ModelTile({
    required this.name,
    required this.selected,
    required this.onTap,
    this.photoKey = '',
  });

  final String name;

  /// Upper-cased model group name, matched to the home lineup's photos.
  final String photoKey;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: selected ? scheme.onSurface : scheme.outline,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            // PartsGuest board: 96 px tiles.
            padding: const EdgeInsets.fromLTRB(6, 12, 6, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      height: 46,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: Corners.control,
                        gradient: photoStageGradient(context),
                      ),
                      // The model's real photo (home lineup, same source as
                      // the store); the brand car shadow only when the
                      // model truly has none.
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: ValueListenableBuilder<Map<String, String>>(
                          valueListenable: PartsModelPhotos.of(appBrand),
                          builder: (context, photos, _) {
                            final url = photos[photoKey];
                            return url == null
                                ? const CarImageFallback(stage: false)
                                : AppMedia(kind: MediaKind.carCard, url: url, decodeWidth: 120);
                          },
                        ),
                      ),
                    ),
                    if (selected)
                      PositionedDirectional(
                        top: 4,
                        end: 4,
                        child: Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: scheme.onSurface,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.check_rounded,
                            size: 13,
                            color: scheme.surface,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  name,
                  maxLines: context.lines(2),
                  overflow: context.clip,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.label),
                    fontWeight: FontWeight.w800,
                    height: 1.5,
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

/// Year / trim pill (mockup: 44 tall): the shared choice chip
/// ([SegmentOption] — raised pill, check, bold label, `selected`).
final class _PickChip extends StatelessWidget {
  const _PickChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minWidth: 64),
    child: SegmentOption(
      label: label,
      selected: selected,
      onTrack: false,
      radius: Corners.pill,
      hPadding: 18,
      onTap: onTap,
    ),
  );
}

/// Mockup --brand-ink: brand red darkened for small text on light
/// surfaces (≥ 4.5:1); dark surfaces keep the brand colour.
Color _brandInk(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return Theme.of(context).brightness == Brightness.light
      ? Color.alphaBlend(MediaInk.scrim.withValues(alpha: 0.17), scheme.primary)
      : scheme.primary;
}

/* ───────────────────────── PartDetail (phone page) ───────────────────────── */

/// The PartDetail flags as the page reads them: [FeatureFlags] in the app;
/// tests switch them on with the overrides.
abstract final class PartDetailFlags {
  @visibleForTesting
  static bool? installOverride;
  @visibleForTesting
  static bool? offersOverride;

  static bool get install => installOverride ?? FeatureFlags.partInstallAddon;
  static bool get offers => offersOverride ?? FeatureFlags.partOffers;
}

/// The hero glyph for a part with no photo: its category's icon (never a
/// car — this is a part).
HjGlyph _partGlyph(String? category, String name) =>
    _CategoryGrid._icon('${category ?? ''} $name');

/// Mockup PartDetail: a full page — the part on a light stage (round back
/// and cart), «قطعة أصلية · رقم القطعة», name, price (+ strike and «خصم»
/// only with an old price), the fitment row for my-car parts, pickup, the
/// details group, and a sticky quantity + «أضف إلى السلة · total» bar.
/// The offer card and the «التركيب في موعد صيانتك» toggle have no data in
/// the API yet: their slots stay empty.
final class _PartDetailPage extends StatefulWidget {
  const _PartDetailPage({
    required this.part,
    required this.lang,
    this.fitsCar,
    this.category,
  });

  final PartItem part;
  final String lang;
  final String? fitsCar;
  final String? category;

  @override
  State<_PartDetailPage> createState() => _PartDetailPageState();
}

final class _PartDetailPageState extends State<_PartDetailPage> {
  int _qty = 1;
  bool _added = false;

  /// «التركيب في موعد صيانتك» chosen (FeatureFlags.partInstallAddon).
  bool _install = false;

  bool get _installOffered => PartDetailFlags.install && widget.part.canInstall;
  bool get _installing => _installOffered && _install;
  static const _closeAfter = Duration(milliseconds: 650);

  PartItem get part => widget.part;

  void _add(BuildContext context, PartsCartCubit cart) {
    final t = AppLocalizations.of(context);
    if (_added) return;
    HapticTheme.fire(MotionEvent.addToCart);
    // The part's photo flies into the header's parts cart.
    final flight = FlyToCart.launch(context, kind: CartFlyKind.parts);
    setState(() => _added = true);
    cart.add(
      PartsCartItem(
        guid: part.guid ?? part.productNo ?? '',
        productId: part.productId,
        productNo: part.productNo,
        nameAr: part.descriptionAr,
        nameEn: part.descriptionEn,
        image: part.image,
        price: part.effectivePrice,
        inStock: part.inStock,
        qty: _qty,
        stockQty: part.totalQty?.floor(),
        leadDays: part.leadDays,
        // Only set when chosen; otherwise the cart line is as before.
        installWithService: _installing,
        installPrice: _installing ? part.installPrice : null,
      ),
    );
    final nav = Navigator.of(context);
    // Spoken confirmation only — no toast: the flight into the cart is the
    // visual one.
    SemanticsService.sendAnnouncement(
      View.of(context),
      t.pcAdded,
      Directionality.of(context),
    );
    // Close once the photo has landed and the cart has bounced (never
    // before the button's confirm beat).
    Future.wait([flight, Future<void>.delayed(_closeAfter)]).then((_) {
      if (mounted) nav.maybePop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = widget.lang;
    final top = MediaQuery.paddingOf(context).top;
    final hasImage = (part.image ?? '').trim().isNotEmpty;
    final price = part.effectivePrice;

    Widget round(Widget child) => Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(color: scheme.surface, shape: BoxShape.circle),
      child: child,
    );

    final glyph = ExcludeSemantics(
      child: HjGlyphIcon(
        _partGlyph(widget.category, part.name(lang)),
        size: context.rs(96),
        color: scheme.onSurface,
      ),
    );

    final hero = SizedBox(
      // Board: a 260 pt stage under the status bar.
      height: top + context.rs(206),
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: photoStageGradient(context),
              ),
            ),
          ),
          Positioned.fill(
            top: top + context.rs(28),
            bottom: context.rs(28),
            child: Center(
              // The part's photo when the API has one; while it loads or
              // if it fails, the category glyph (never a car silhouette).
              child: hasImage
                  // The photo that flies into the cart on «أضف إلى السلة».
                  ? FlyToCartSource(
                      child: AppMedia(
                        kind: MediaKind.partTile,
                        url: part.image,
                        decodeWidth: 360,
                        fallback: glyph,
                      ),
                    )
                  : glyph,
            ),
          ),
          PositionedDirectional(
            top: top + context.rs(8),
            start: context.rs(12),
            child: Semantics(
              button: true,
              label: MaterialLocalizations.of(context).backButtonTooltip,
              excludeSemantics: true,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.of(context).maybePop(),
                child: round(
                  Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 18,
                    color: scheme.onSurface,
                    textDirection: Directionality.of(context),
                  ),
                ),
              ),
            ),
          ),
          PositionedDirectional(
            top: top + context.rs(4),
            end: context.rs(8),
            child: const _CartButton(),
          ),
        ],
      ),
    );

    final cap = TextStyle(
      fontSize: context.rf(TypeScale.small),
      height: 1.5,
      color: scheme.onSurfaceVariant,
    );
    final card = BoxDecoration(
      color: scheme.surface,
      borderRadius: Corners.card,
    );

    final details = <Widget>[
      // «قطعة أصلية · رقم القطعة 04465-33480»
      Text.rich(
        TextSpan(
          children: [
            TextSpan(text: t.pdGenuine),
            if ((part.productNo ?? '').isNotEmpty) ...[
              TextSpan(text: ' · ${t.partsSortNo} '),
              TextSpan(
                text:
                    '${String.fromCharCode(0x2066)}${part.productNo}'
                    '${String.fromCharCode(0x2069)}',
              ),
            ],
          ],
        ),
        style: cap,
      ),
      SizedBox(height: context.rs(4)),
      Semantics(
        header: true,
        container: true,
        child: Text(
          part.name(lang),
          style: TextStyle(
            fontSize: context.rf(TypeScale.display),
            height: 1.35,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      SizedBox(height: context.rs(6)),
      // r31 #40: price, old price, badge and stock wrap as one line that
      // breaks at large text (the price is never cut).
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: context.rs(8),
        runSpacing: context.rs(6),
        children: [
          PriceText(
            price: price,
            currency: t.currency,
            contactForPrice: t.homeContactForPrice,
            fontSize: context.rf(TypeScale.display),
          ),
          if (part.hasDiscount) ...[
            Text(
              formatPrice(part.salesPrice!),
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontSize: context.rf(TypeScale.label),
                decoration: TextDecoration.lineThrough,
                color: scheme.onSurfaceVariant,
              ),
            ),
            PartDiscountBadge(part: part),
          ],
          // Board shows no stock chip; only «out of stock» is worth saying.
          if (!part.inStock)
            Text(
              t.partsOutOfStock,
              style: TextStyle(
                fontSize: context.rf(TypeScale.small),
                fontWeight: FontWeight.w700,
                color: scheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
      SizedBox(height: context.rs(18)),
      if (widget.fitsCar != null) ...[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: card,
          child: Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: scheme.onSurface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_rounded,
                  size: IconSizes.s,
                  color: scheme.surface,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.partsFitsOn(widget.fitsCar!),
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.label),
                        height: 1.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(t.pdVinVerified, style: cap),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: context.rs(16)),
      ],
      // PartDetail offer card (FeatureFlags.partOffers).
      if (PartDetailFlags.offers && part.hasOffer) ...[
        _PartOfferCard(part: part, lang: lang),
        SizedBox(height: context.rs(16)),
      ],
      // «التركيب في موعد صيانتك» (FeatureFlags.partInstallAddon) shares a
      // card with «الاستلام», split by a hairline.
      Container(
        decoration: card,
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            if (_installOffered) ...[
              MergeSemantics(
                child: Padding(
                  // Board: a 52 pt row.
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 2, 12, 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.pdInstallTitle,
                              style: TextStyle(
                                fontSize: context.rf(TypeScale.bodyLarge),
                                height: 1.5,
                              ),
                            ),
                            Semantics(
                              hint: t.pdInstallSub,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('+ ', style: cap),
                                  PriceText(
                                    price: part.installPrice,
                                    currency: t.currency,
                                    contactForPrice: '',
                                    fontSize: context.rf(TypeScale.small),
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Directionality(
  // Board `.toggle`: ON = knob on the physical right, in Arabic too.
  textDirection: TextDirection.ltr,
  child: Switch(
                        value: _install,
                        onChanged: (v) => setState(() => _install = v),
                      ),
),
                    ],
                  ),
                ),
              ),
              Divider(height: 1, color: scheme.outlineVariant),
            ],
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        t.pdPickup,
                        style: TextStyle(fontSize: context.rf(TypeScale.label), height: 1.5),
                      ),
                    ),
                    Flexible(
                      child: Text(
                        '${t.pcFromBranch} · ${t.pcPickupFree}',
                        textAlign: TextAlign.end,
                        style: cap,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      // Stock per branch (GET /api/app/parts/{guid}) as a status.
      if ((part.guid ?? '').isNotEmpty) ...[
        SizedBox(height: context.rs(12)),
        PartAvailabilitySection(
          guid: part.guid!,
          lang: widget.lang,
          leadDays: part.leadDays,
        ),
      ],
      SizedBox(height: context.rs(18)),
      Semantics(
        header: true,
        container: true,
        child: Text(
          t.hmDetails,
          style: TextStyle(
            fontSize: context.rf(TypeScale.title),
            height: 1.45,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      SizedBox(height: context.rs(10)),
      Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: card,
        child: Row(
          children: [
            Expanded(child: Text(t.partsWarranty, style: cap)),
            Text(
              t.partsWarrantyDealer,
              style: TextStyle(
                fontSize: context.rf(TypeScale.label),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      SizedBox(height: context.rs(12)),
      Text(
        t.partsDetailHint,
        style: TextStyle(
          fontSize: context.rf(11.5),
          height: 1.6,
          color: scheme.onSurfaceVariant,
        ),
      ),
    ];

    final bar = Builder(
      builder: (context) {
        final cart = context.watch<PartsCartCubit>();
        final confirmed = cart.contains(part.guid ?? '') || _added;
        final m = MotionTheme.of(context);
        final unit = (price ?? 0) + (_installing ? part.installPrice ?? 0 : 0);
        final total = unit * _qty;
        final stepper = Container(
          constraints: const BoxConstraints(minHeight: 52),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: Corners.pill,
            border: Border.all(color: scheme.outline),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                tooltip: t.a11yIncrease,
                onPressed: _atStockCap(part, _qty)
                    ? null
                    : () => setState(() => _qty++),
                icon: const Icon(Icons.add_rounded, size: 18),
              ),
              ValueCrossfade(
                valueKey: _qty,
                child: Text(
                  '$_qty',
                  style: const TextStyle(
                    fontSize: TypeScale.bodyLarge,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                tooltip: t.a11yDecrease,
                onPressed: _qty <= 1 ? null : () => setState(() => _qty--),
                icon: const Icon(Icons.remove_rounded, size: 18),
              ),
            ],
          ),
        );
        final button = FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: Corners.control,
            ),
            textStyle: TextStyle(
              fontFamily: kAppFontFamily,
              fontSize: context.rf(TypeScale.subtitle),
              fontWeight: FontWeight.w700,
            ),
          ),
          onPressed: () => _add(context, cart),
          child: AnimatedSwitcher(
            duration: m.ms(250),
            switchInCurve: m.standard,
            switchOutCurve: m.standard,
            child: Row(
              key: ValueKey(confirmed),
              mainAxisSize: MainAxisSize.min,
              children: [
                if (confirmed) ...[
                  const Icon(Icons.check_rounded, size: 18),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: ButtonText(confirmed ? t.pcInCart : t.pcAddToCart),
                ),
                // Large text: the total sits above the button (below), so
                // the label keeps one line.
                if (!confirmed && total > 0 && !context.largeText) ...[
                  const SizedBox(width: 8),
                  PriceText(
                    price: total,
                    currency: '',
                    contactForPrice: '',
                    fontSize: context.rf(TypeScale.subtitle),
                    color: scheme.onPrimary,
                  ),
                ],
              ],
            ),
          ),
        );
        return Container(
          padding: EdgeInsets.fromLTRB(
            context.rs(16),
            context.rs(12),
            context.rs(16),
            math.max(MediaQuery.paddingOf(context).bottom, context.rs(34)),
          ),
          decoration: BoxDecoration(
            color: scheme.surface.withValues(alpha: 0.96),
            border: Border(top: BorderSide(color: scheme.outlineVariant)),
          ),
          // Board: the 124 pt quantity pill at the start, the CTA filling
          // the rest.
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // «السعر يشمل التركيب ⃀ 80» while fitting is chosen.
              if (_installing) ...[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text('${t.pdInstallIncluded} ', style: cap),
                    ),
                    PriceText(
                      price: part.installPrice,
                      currency: t.currency,
                      contactForPrice: '',
                      fontSize: context.rf(TypeScale.small),
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ),
                SizedBox(height: context.rs(8)),
              ],
              // Large text: the quantity above a full-width CTA, so
              // «أضف إلى السلة» keeps one line at the reader's size.
              if (context.largeText) ...[
                Row(
                  children: [
                    stepper,
                    const Spacer(),
                    if (total > 0)
                      Flexible(
                        child: PriceText(
                          price: total,
                          currency: '',
                          contactForPrice: '',
                          fontSize: context.rf(TypeScale.subtitle),
                        ),
                      ),
                  ],
                ),
                SizedBox(height: context.rs(10)),
                Pressable(child: button),
              ] else
              Row(
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(minWidth: context.rs(124)),
                    child: stepper,
                  ),
                  SizedBox(width: context.rs(12)),
                  Expanded(child: Pressable(child: button)),
                ],
              ),
            ],
          ),
        );
      },
    );

    // The scope pairs the hero photo with the CTA for the cart flight.
    return FlyToCartScope(
      child: Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: StickyBarOverlay(
        bar: bar,
        builder: (context, clearance) => MediaQuery.removePadding(
          context: context,
          removeTop: true,
          child: ListView(
            padding: EdgeInsets.only(bottom: clearance),
            children: [
              hero,
              Padding(
                padding: EdgeInsets.fromLTRB(
                  context.rs(16),
                  context.rs(18),
                  context.rs(16),
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: details,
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

/// PartDetail «عرض على هذه القطعة» (FeatureFlags.partOffers): caption,
/// the offer's title, «التركيب مجاني مع العرض · متبقٍ N يومًا»; opens the
/// offer.
final class _PartOfferCard extends StatelessWidget {
  const _PartOfferCard({required this.part, required this.lang});

  final PartItem part;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final ends = part.offerEndsAt;
    final now = DateTime.now();
    final days = ends == null
        ? null
        : riyadhDaysUntil(ends, now).clamp(0, 9999);
    final line = [
      if (part.offerFreeInstall) t.pdOfferFreeInstall,
      if (days != null) t.pdOfferDaysLeft(days),
    ].join(' · ');
    final cap = TextStyle(
      fontSize: context.rf(TypeScale.small),
      height: 1.5,
      color: scheme.onSurfaceVariant,
    );
    return Material(
      color: scheme.surface,
      borderRadius: Corners.card,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () =>
            showOfferDetailSheet(context, part.offerSlug ?? part.offerId),
        child: Padding(
          // Board: a 98 pt card.
          padding: const EdgeInsetsDirectional.fromSTEB(16, 18, 12, 18),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.pdOfferCaption,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        height: 1.5,
                        fontWeight: FontWeight.w700,
                        color: _brandInk(context),
                      ),
                    ),
                    SizedBox(height: context.rs(4)),
                    Text(
                      part.offerTitle(lang),
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.bodyLarge),
                        height: 1.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (line.isNotEmpty) Text(line, style: cap),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: scheme.onSurfaceVariant,
                textDirection: Directionality.of(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Model-group name (upper-cased, both languages) → the lineup photo the
/// home feed sends for the active brand. Loaded once per brand.
abstract final class PartsModelPhotos {
  static final Map<String, ValueNotifier<Map<String, String>>> _byBrand = {};

  static ValueNotifier<Map<String, String>> of(String brandKey) {
    final existing = _byBrand[brandKey];
    if (existing != null) return existing;
    final n = _byBrand[brandKey] = ValueNotifier(const {});
    if (sl.isRegistered<HomeRepository>()) {
      sl<HomeRepository>()
          .fetch(brandKey)
          .then((feed) {
            if (feed != null) n.value = modelPhotoIndex(feed.vehicles);
          })
          .catchError((_) {});
    }
    return n;
  }

  @visibleForTesting
  static void reset() => _byBrand.clear();
}

/// First photo per model group name (EN and AR keys, upper-cased).
@visibleForTesting
Map<String, String> modelPhotoIndex(List<SliderVehicle> vehicles) {
  final out = <String, String>{};
  for (final v in vehicles) {
    final img = (v.image('en') ?? '').trim();
    if (img.isEmpty) continue;
    for (final k in [v.groupEn, v.groupAr]) {
      final key = k.trim().toUpperCase();
      if (key.isNotEmpty) out.putIfAbsent(key, () => img);
    }
  }
  return out;
}

/// The quantity stepper stops at the stock when the stock is known and the
/// rest has no lead time (the cart applies the same cap).
bool _atStockCap(PartItem part, int qty) {
  final stock = part.totalQty?.floor();
  return stock != null && stock > 0 && part.leadDays == null && qty >= stock;
}

/// Zero results: «لا توجد قطع» with its next steps — clear the filters
/// that narrowed it, or ask a parts advisor on WhatsApp with the query and
/// the car already written, so a dead-end search becomes a conversation.
final class PartsNoResults extends StatelessWidget {
  const PartsNoResults({
    super.key,
    required this.query,
    this.carName,
    this.onClearFilters,
  });

  final String query;
  final String? carName;
  final VoidCallback? onClearFilters;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final topic = waTopic([query, carName]);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppEmptyState(
          icon: Icons.search_off_rounded,
          title: t.partsEmpty,
          compact: true,
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: context.rs(24)),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: context.rs(8),
            runSpacing: context.rs(8),
            children: [
              if (onClearFilters != null)
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(TapTarget.min, TapTarget.min),
                  ),
                  onPressed: onClearFilters,
                  child: Text(t.partsClearFilters),
                ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(TapTarget.min, TapTarget.min),
                ),
                onPressed: () => openWhatsApp(
                  context,
                  careWhatsApp(),
                  text: topic == null
                      ? t.partsAskAdvisorText
                      : t.partsAskAdvisorAbout(topic),
                ),
                icon: const Icon(Icons.chat_outlined, size: IconSizes.m),
                label: Text(t.partsAskAdvisor),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
