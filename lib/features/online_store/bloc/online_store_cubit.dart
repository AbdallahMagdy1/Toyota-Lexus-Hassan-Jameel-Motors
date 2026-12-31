import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/arabic_search.dart';
import '../../../shared/data/car_signals.dart';
import '../../../shared/data/lowest_monthly.dart';
import '../../offers/domain/offer_models.dart';
import '../../vehicles/domain/car_sort.dart';
import '../../home/data/home_repository.dart';
import '../../home/domain/home_models.dart';

part 'online_store_state.dart';

/// Online store catalog + the website's /online filters (search, price up
/// to, categories, color). Data comes from the warm home aggregate — one
/// call carries the catalog AND the carGroupId→category map.
final class OnlineStoreCubit extends Cubit<OnlineStoreState> {
  OnlineStoreCubit(this._homeRepo,
      {required String brandKey,
      Future<LowestMonthly> Function()? lowest,
      Future<(List<Map<String, dynamic>>, List<SiteOffer>)> Function()?
          offers})
      : _brandKey = brandKey,
        _lowest = lowest,
        _offers = offers,
        super(const OnlineStoreState()) {
    load();
  }

  final HomeRepository _homeRepo;
  final String _brandKey;

  /// LowestMonthly source (tests); default: the brand's session service.
  final Future<LowestMonthly> Function()? _lowest;

  /// Offers + supported-map source (tests); default: the session cache.
  final Future<(List<Map<String, dynamic>>, List<SiteOffer>)> Function()?
      _offers;

  Future<void> load() async {
    emit(state.copyWith(status: StoreStatus.loading));
    final feed = await _homeRepo.fetch(_brandKey);
    if (isClosed) return;
    if (feed == null) {
      emit(state.copyWith(status: StoreStatus.error));
      return;
    }
    // Brand-filter the catalog (the site does it by domain; the app by the
    // active theme brand) using the ERP brand id carried on each row.
    final brandIds = feed.vehicles
        .map((v) => v.brandId?.trim())
        .whereType<String>()
        .toSet();
    final all = feed.onlineVehicles
        .where((v) =>
            brandIds.isEmpty ||
            v.brandId == null ||
            brandIds.contains(v.brandId!.trim()))
        .toList();

    // carGroupId → body-type bucket (SEDAN/SUV/…) from the models slider.
    final categoryOf = <String, String>{};
    for (final v in feed.vehicles) {
      final g = v.carGroupId?.trim();
      final c = v.category;
      if (g != null && g.isNotEmpty && c != null && c.isNotEmpty) {
        categoryOf.putIfAbsent(g, () => c);
      }
    }

    final maxPrice = all.fold<double>(
        0, (m, v) => (v.minPrice ?? 0) > m ? v.minPrice! : m);

    emit(OnlineStoreState(
      status: StoreStatus.ready,
      vehicles: all,
      categoryOf: categoryOf,
      priceCeiling: maxPrice,
      maxPrice: maxPrice,
      // A query set before the catalogue landed (deep link) survives.
      query: state.query,
      lowest: state.lowest,
      monthlyCap: state.monthlyCap,
      sort: state.sort,
      offerSlugs: state.offerSlugs,
    ));
    await Future.wait([
      if (state.lowest == null) _loadLowest(),
      _loadOffers(),
    ]);
  }

  /// «عليها عرض»: the cars a live offer covers (offersForCar — the rule
  /// of «لسيارتك» and the car pages). Best-effort: no data → no chip.
  Future<void> _loadOffers() async {
    try {
      final (rows, offers) = await (_offers ?? carOffersData)();
      if (isClosed) return;
      final now = DateTime.now();
      final slugs = <String>{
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
      };
      emit(state.copyWith(offerSlugs: slugs));
    } catch (_) {
      // No injector / offline: no «عليها عرض» chip.
    }
  }

  /// The «قسط أقل من 2,000» filter / «الأقل قسطاً» sort read LowestMonthly
  /// — the rule every card and car page shows. Best-effort: without it the
  /// two chips stay hidden.
  Future<void> _loadLowest() async {
    try {
      final s = await (_lowest ?? () => LowestMonthly.load(_brandKey))();
      if (isClosed || s.banks.isEmpty) return;
      emit(state.copyWith(lowest: s));
    } catch (_) {
      // No injector / offline: no monthly filter.
    }
  }

  /// «قسط أقل من 2,000» on/off.
  void toggleMonthlyCap([double cap = OnlineStoreState.monthlyCapDefault]) =>
      emit(state.copyWith(
          monthlyCap: state.monthlyCap == null ? cap : null,
          clearMonthlyCap: state.monthlyCap != null));

  /// «ميزانيتك الشهرية»: one cap at a time; the same cap again clears it.
  void setMonthlyCap(double? cap) => emit(state.copyWith(
      monthlyCap: cap,
      clearMonthlyCap: cap == null || cap == state.monthlyCap));

  /// SortSheet.
  void setSort(CarSort sort) => emit(state.copyWith(sort: sort));

  /// «الأقل قسطاً» sort on/off.
  void toggleSortByMonthly() =>
      emit(state.copyWith(sortByMonthly: !state.sortByMonthly));

  void setQuery(String q) => emit(state.copyWith(query: q));

  void setMaxPrice(double v) => emit(state.copyWith(maxPrice: v));

  void toggleCategory(String category) {
    final next = Set<String>.from(state.categories);
    next.contains(category) ? next.remove(category) : next.add(category);
    emit(state.copyWith(categories: next));
  }

  /// StoreOnline chip row: one category at a time; null = "All".
  void selectOnlyCategory(String? category) => emit(state.copyWith(
      categories: category == null ? <String>{} : {category}));

  void setColor(String? colorName) =>
      emit(state.copyWith(colorName: colorName, clearColor: colorName == null));

  void clearFilters() => emit(state.copyWith(
        query: '',
        maxPrice: state.priceCeiling,
        categories: const {},
        clearColor: true,
        clearMonthlyCap: true,
      ));
}
