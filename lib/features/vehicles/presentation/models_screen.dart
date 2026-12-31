import '../../../shared/layout/text_lines.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/car_category.dart';
import '../../../core/di/injector.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/navigation/deep_link_once.dart' show showLinkItemGone;
import '../../../shared/share/site_links.dart' show siteSlugPart;
import '../../../shared/motion/stagger_in.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/cars_header.dart';
import '../../../shared/widgets/tab_slide_switcher.dart';
import '../../../shared/widgets/tab_swipe.dart';
import '../../../core/network/api_client.dart';
import '../../home/data/home_repository.dart';
import '../../home/domain/home_models.dart';
import '../../home/presentation/widgets/home_bits.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../../settings/bloc/theme_cubit.dart';
import '../data/vehicles_repository.dart';
import '../domain/car_sort.dart';
import '../../../shared/data/car_signals.dart';
import '../../../shared/data/lowest_monthly.dart';
import '../../offers/domain/offer_models.dart';
import 'model_sheet.dart';
import 'widgets/car_card.dart';
import 'widgets/car_list_controls.dart';
import '../../../core/design/tokens.dart';

/// "Meet the models" catalog — the reference's swiper of big editorial
/// cards with the category chips on top.
final class ModelsState extends Equatable {
  const ModelsState({
    this.loading = true,
    this.vehicles = const [],
    this.category,
    this.page = 0,
    this.lowest,
    this.monthlyCap,
    this.sort = CarSort.best,
    this.offerSlugs = const {},
  });

  final bool loading;
  final List<SliderVehicle> vehicles;
  final String? category;
  final int page;

  /// LowestMonthly (null until loaded): the budget chips, the monthly sort
  /// and every card's «أو من X/شهرياً» read this one rule.
  final LowestMonthly? lowest;

  /// «ميزانيتك الشهرية» cap (null = every budget).
  final double? monthlyCap;
  final CarSort sort;

  /// Slugs of the models a live offer covers («عليها عرض»).
  final Set<String> offerSlugs;

  /// The model's LowestMonthly (null: no price, or no bank lists it).
  /// Same price as the card and the model page ([modelCardPrice]).
  LowestMonthlyResult? lowestOf(SliderVehicle v) {
    final c = modelCardPrice(v);
    if (c.price == null) return null;
    return lowest?.of(
      c.unit != null
          ? FinanceCarKey.online(c.unit!).withPrice(c.price)
          : FinanceCarKey.model(v),
    );
  }

  List<String> get categories {
    final out = <String>[];
    for (final v in vehicles) {
      final c = v.category;
      if (c != null && c.isNotEmpty && !out.contains(c)) out.add(c);
    }
    // StoreModels board: «هايبرد» after the body types (labelled by
    // carCategoryLabel), unless a body type already is hybrid.
    if (vehicles.any((v) => v.hybrid) &&
        !out.any((c) => c.toLowerCase().contains('hybrid'))) {
      out.add(hybridKey);
    }
    return out;
  }

  /// Chip key for the hybrid filter (never sent to the API).
  static const hybridKey = '\u0000hybrid';

  /// «عليها عرض» / «أونلاين» chip keys (never sent to the API).
  static const offerKey = '\u0000offer';
  static const onlineKey = '\u0000online';

  bool _isType(SliderVehicle v, String? key) => switch (key) {
    null => true,
    hybridKey => v.hybrid,
    offerKey => offerSlugs.contains(v.slug),
    onlineKey => v.buyOnline,
    _ => v.category == key,
  };

  /// Models of one type chip (budget applied, sort not).
  int typeCount(String? key) => vehicles
      .where((v) => _isType(v, key) && fitsBudget(lowestOf(v)?.monthly, monthlyCap))
      .length;

  /// Models under [cap] with the type chip applied.
  int budgetCount(double cap) => vehicles
      .where((v) => _isType(v, category) && fitsBudget(lowestOf(v)?.monthly, cap))
      .length;

  List<SliderVehicle> get filtered => sortCars(
    [
      for (final v in vehicles)
        if (_isType(v, category) &&
            fitsBudget(lowestOf(v)?.monthly, monthlyCap))
          v,
    ],
    sort,
    price: (v) => modelCardPrice(v).price,
    monthly: (v) => lowestOf(v)?.monthly,
    year: (v) => v.year,
  );

  ModelsState copyWith({
    bool? loading,
    List<SliderVehicle>? vehicles,
    String? category,
    bool clearCategory = false,
    int? page,
    LowestMonthly? lowest,
    double? monthlyCap,
    bool clearMonthlyCap = false,
    CarSort? sort,
    Set<String>? offerSlugs,
  }) => ModelsState(
    loading: loading ?? this.loading,
    vehicles: vehicles ?? this.vehicles,
    category: clearCategory ? null : (category ?? this.category),
    page: page ?? this.page,
    lowest: lowest ?? this.lowest,
    monthlyCap: clearMonthlyCap ? null : (monthlyCap ?? this.monthlyCap),
    sort: sort ?? this.sort,
    offerSlugs: offerSlugs ?? this.offerSlugs,
  );

  @override
  List<Object?> get props =>
      [loading, vehicles, category, page, lowest, monthlyCap, sort, offerSlugs];
}

final class ModelsCubit extends Cubit<ModelsState> {
  ModelsCubit(
    this._repo, {
    required String brandKey,
    String? initialCategory,
    Future<LowestMonthly> Function()? lowest,
    Future<(List<Map<String, dynamic>>, List<SiteOffer>)> Function()? offers,
  }) : _brandKey = brandKey,
       _lowest = lowest,
       _offers = offers,
       super(
        ModelsState(
          category: (initialCategory?.isEmpty ?? true) ? null : initialCategory,
        ),
      ) {
    _load(brandKey);
  }

  final HomeRepository _repo;
  final String _brandKey;
  final Future<LowestMonthly> Function()? _lowest;
  final Future<(List<Map<String, dynamic>>, List<SiteOffer>)> Function()?
  _offers;
  final PageController pageController = PageController(viewportFraction: 0.82);

  Future<void> _load(String brandKey) async {
    final feed = await _repo.fetch(brandKey);
    if (isClosed) return;
    // Website arrangement (ModelsCarousel): order by the ERP storeNumber,
    // ties broken by productId — so sedan reads Yaris → Corolla → Camry →
    // Crown, exactly like the site.
    final vehicles = [...?feed?.vehicles]
      ..sort((a, b) {
        final s = (a.storeNumber ?? 1 << 30) - (b.storeNumber ?? 1 << 30);
        return s != 0 ? s : (a.productId ?? '').compareTo(b.productId ?? '');
      });
    emit(state.copyWith(loading: false, vehicles: vehicles));
    await Future.wait([_loadLowest(), _loadOffers()]);
  }

  /// Best-effort: without LowestMonthly the budget chips stay hidden.
  Future<void> _loadLowest() async {
    try {
      final s = await (_lowest ?? () => LowestMonthly.load(_brandKey))();
      if (isClosed || s.banks.isEmpty) return;
      emit(state.copyWith(lowest: s));
    } catch (_) {
      // No injector / offline.
    }
  }

  /// «عليها عرض»: models a live offer covers (offersForCar).
  Future<void> _loadOffers() async {
    try {
      final (rows, offers) = await (_offers ?? carOffersData)();
      if (isClosed) return;
      final now = DateTime.now();
      emit(state.copyWith(offerSlugs: {
        for (final v in state.vehicles)
          if ((v.slug ?? '').isNotEmpty &&
              offersForCar(
                rows: rows,
                offers: offers,
                brandDbId: brandDbIdOf(_brandKey),
                now: now,
                type: v.type,
                groupId: v.carGroupId,
                carBrandId: v.brandId,
                year: v.year,
              ).isNotEmpty)
            v.slug!,
      }));
    } catch (_) {
      // No injector / offline: no «عليها عرض» chip.
    }
  }

  /// One budget cap at a time; the same cap again clears it.
  void setMonthlyCap(double? cap) => emit(state.copyWith(
    monthlyCap: cap,
    clearMonthlyCap: cap == null || cap == state.monthlyCap,
  ));

  void setSort(CarSort sort) => emit(state.copyWith(sort: sort));

  void setCategory(String? c) =>
      emit(state.copyWith(category: c, clearCategory: c == null, page: 0));

  void onPage(int i) => emit(state.copyWith(page: i));

  @override
  Future<void> close() {
    pageController.dispose();
    return super.close();
  }
}

final class ModelsScreen extends StatelessWidget {
  const ModelsScreen({
    super.key,
    this.initialCategory,
    this.initialSlug,
    this.initialYear,
  });

  /// A shared /vehicles/{category}/{model}/{year} link: the model year
  /// that goes with the model name in [initialSlug] (r31 #32).
  final String? initialYear;

  final String? initialCategory;

  /// Deep-link to a SPECIFIC vehicle (its slug) — opens that model's sheet.
  final String? initialSlug;

  @override
  Widget build(BuildContext context) {
    final brandKey = context.select((ThemeCubit c) => c.state.brandKey);
    return BlocProvider(
      key: ValueKey('models-$brandKey-$initialCategory'),
      create: (_) => ModelsCubit(
        sl(),
        brandKey: brandKey,
        initialCategory: initialCategory,
      ),
      child: _ModelsView(initialSlug: initialSlug, initialYear: initialYear),
    );
  }
}

/// Canonical section order (website order): sedan → suv → coupes →
/// commercial → the rest as they arrive.
int _categoryRank(String c) {
  final n = c.toLowerCase();
  const order = [
    'sedan',
    'سيدان',
    'suv',
    'coupe',
    'كوبيه',
    'commercial',
    'تجاري',
    'hybrid',
    'هجين',
    'van',
    'truck',
  ];
  for (var i = 0; i < order.length; i++) {
    if (n.contains(order[i])) return i;
  }
  return order.length;
}

final class _ModelsView extends StatefulWidget {
  const _ModelsView({this.initialSlug, this.initialYear});

  final String? initialSlug;

  /// With a website model name in [initialSlug]: the model year.
  final String? initialYear;

  @override
  State<_ModelsView> createState() => _ModelsViewState();
}

final class _ModelsViewState extends State<_ModelsView> {
  /// One-shot: pre-select the first section (sedan) once the catalog loads
  /// — user taps afterwards (including "All") are never overridden.

  /// One-shot: a push-notification deep-link opened this model's sheet.
  bool _deepLinkOpened = false;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<ModelsCubit>();
    final state = context.watch<ModelsCubit>().state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    // Presentation-only ordering of the category chips.
    final categories = [
      ...[...state.categories]
        ..sort((a, b) => _categoryRank(a).compareTo(_categoryRank(b))),
      // StoreModels board: «عليها عرض» and «أونلاين» after the types.
      if (state.offerSlugs.isNotEmpty) ModelsState.offerKey,
      if (state.vehicles.any((v) => v.buyOnline)) ModelsState.onlineKey,
    ];
    String chipLabel(String c) => switch (c) {
      ModelsState.offerKey => t.clHasOffer,
      ModelsState.onlineKey => t.clOnline,
      _ => carCategoryLabel(t, c),
    };

    // Deep-link: open the specific vehicle's sheet once the catalog is loaded
    // (find the full record by slug — openModelSheet needs the whole object).
    final deepSlug = widget.initialSlug;
    if (!_deepLinkOpened &&
        !state.loading &&
        deepSlug != null &&
        deepSlug.isNotEmpty) {
      _deepLinkOpened = true;
      final wanted = deepSlug.toLowerCase();
      SliderVehicle? match;
      for (final v in state.vehicles) {
        if ((v.slug ?? '').toLowerCase() == wanted) {
          match = v;
          break;
        }
      }
      // The website's /vehicles/{category}/{model}/{year} address (shared
      // model links): the model's URL name + its year.
      final year = widget.initialYear;
      match ??= state.vehicles
          .where(
            (v) =>
                siteSlugPart(v.groupEn) == wanted &&
                (year == null || (v.year ?? '') == year),
          )
          .firstOrNull;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        // In this brand's loaded catalog → open it directly. Otherwise fetch
        // the model by slug (same Site_Vehicle_* cycle as the website) so the
        // deep-link still works for cars not in the slider list.
        SliderVehicle? vehicle = match;
        if (vehicle == null) {
          try {
            vehicle = await VehiclesRepository(sl<ApiClient>()).detail(deepSlug);
          } catch (_) {
            vehicle = null;
          }
        }
        if (!context.mounted) return;
        if (vehicle != null) {
          openModelSheet(context, vehicle);
        } else {
          // r31 #32: a shared link to a model that is no longer listed.
          showLinkItemGone(context);
        }
      });
    }

    // Mockup: "All · N" leads and is the default; fling moves across tabs.
    final currentTab = state.category == null
        ? 0
        : categories.indexOf(state.category!) + 1;
    void goTab(int i) {
      if (i < 0 || i > categories.length || i == currentTab) return;
      cubit.setCategory(i == 0 ? null : categories[i - 1]);
    }

    return SafeArea(
      bottom: false,
      child: TabSwipe(
        onNext: () => goTab(currentTab + 1),
        onPrev: () => goTab(currentTab - 1),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CarsHeader(
              online: false,
              subtitle: state.loading
                  ? null
                  : t.modelsCount(state.vehicles.length),
              count: state.loading ? null : state.vehicles.length,
              otherCount: state.loading
                  ? null
                  : state.vehicles.where((v) => v.buyOnline).length,
            ),
            if (state.loading)
              Expanded(
                child: Shimmer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: context.rs(20),
                        ),
                        child: Row(
                          children: [
                            for (final w in [64.0, 84.0, 72.0])
                              Padding(
                                padding: EdgeInsetsDirectional.only(
                                  end: context.rs(8),
                                ),
                                child: SkeletonBox(
                                  width: context.rs(w),
                                  height: context.rs(34),
                                  radius: 999,
                                ),
                              ),
                          ],
                        ),
                      ),
                      SizedBox(height: context.rs(20)),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            context.rs(36),
                            0,
                            context.rs(36),
                            context.rs(32),
                          ),
                          child: const SkeletonBox(
                            width: double.infinity,
                            radius: 26,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              // StoreModels board: «ميزانيتك الشهرية» (LowestMonthly caps),
              // the type chips, then «4 سيارات · كل الميزانيات» + sort.
              if (state.lowest != null &&
                  CarBudgetChips.visible(
                    state.budgetCount,
                    state.monthlyCap,
                  )) ...[
                CarBudgetChips(
                  countOf: state.budgetCount,
                  selected: state.monthlyCap,
                  onSelect: cubit.setMonthlyCap,
                ),
                SizedBox(height: context.rs(10)),
              ],
              FilterChipsRow(
                labels: [
                  '${t.homeAll} · ${state.typeCount(null)}',
                  for (final c in categories)
                    '${chipLabel(c)} · ${state.typeCount(c)}',
                ],
                selectedIndex: currentTab,
                onSelected: goTab,
              ),
              CarResultLine(
                count: state.filtered.length,
                cap: state.monthlyCap,
                sort: state.sort,
                onSort: cubit.setSort,
              ),
              Expanded(
                // Directional push between category tabs, matching the swipe.
                child: TabSlideSwitcher(
                  index: currentTab,
                  child: state.filtered.isEmpty
                      ? AppEmptyState(
                          icon: Icons.search_off_rounded,
                          title: t.storeNoResults,
                          // The budget cap or a body type emptied it.
                          actionLabel: state.monthlyCap != null ||
                                  currentTab != 0
                              ? t.stateShowAll
                              : null,
                          onAction: () {
                            cubit.setMonthlyCap(null);
                            if (currentTab != 0) goTab(0);
                          },
                        )
                      // 2-column grid (3 on tablets) instead of the old pager.
                      // One stagger scope per category: first appearance
                      // only, no replay on scroll.
                      : StaggerScope(
                          key: ValueKey('models-${state.category}'),
                          // StoreModels: the same 2-up card grid as «أونلاين».
                          child: Builder(builder: (context) {
                            final rest = state.filtered;
                            return CustomScrollView(
                              cacheExtent: 800,
                              slivers: [
                                SliverPadding(
                                  padding: EdgeInsets.fromLTRB(
                                      context.rs(16),
                                      context.rs(4),
                                      context.rs(16),
                                      MediaQuery.paddingOf(context).bottom +
                                          context.rs(16)),
                                  // CAR_CARD_SPEC: equal cards, columns
                                  // follow the real width.
                                  sliver: SliverCarCardGrid(
                                    // Rows sized to the cards' wide stage.
                                    stageAspect: _modelStageAspect,
                                    mainAxisSpacing: context.rs(12),
                                    crossAxisSpacing: context.rs(12),
                                    itemCount: rest.length,
                                    itemBuilder: (context, i) =>
                                        RepaintBoundary(
                                      child: StaggerIn(
                                        index: i,
                                        child: _ModelGridCard(
                                          vehicle: rest[i],
                                          lang: lang,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }),
                        ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The models grid's photo box (board StoreModels: a wide, short stage).
const double _modelStageAspect = 358 / 150;

/// The models grid card — the one CarCard (same as the online cars), with
/// the model's availability line: ✓ «متاحة أونلاين» or «في المعرض».
final class _ModelGridCard extends StatelessWidget {
  const _ModelGridCard({required this.vehicle, required this.lang});

  final SliderVehicle vehicle;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return CarCard(
      data: CarCardData.model(vehicle, lang, t),
      heroTag: 'model-${vehicle.slug}',
      stageAspect: _modelStageAspect,
      fillHeight: true,
      onTap: () => openModelSheet(context, vehicle),
      footer: vehicle.buyOnline
          ? Row(children: [
              Icon(Icons.check_rounded, size: 15, color: scheme.primary),
              SizedBox(width: context.rs(4)),
              Flexible(
                child: Text(t.storeAvailableOnline,
                    maxLines: context.lines(1),
                    overflow: context.clip,
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        fontWeight: FontWeight.w700)),
              ),
            ])
          : Text(t.modelsInShowroom,
              maxLines: context.lines(1),
              overflow: context.clip,
              style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: context.rf(TypeScale.small),
                  fontWeight: FontWeight.w700)),
    );
  }
}
