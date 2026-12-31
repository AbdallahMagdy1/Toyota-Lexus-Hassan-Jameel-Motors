part of 'online_store_cubit.dart';

enum StoreStatus { loading, ready, error }

final class OnlineStoreState extends Equatable {
  const OnlineStoreState({
    this.status = StoreStatus.loading,
    this.vehicles = const [],
    this.categoryOf = const {},
    this.priceCeiling = 0,
    this.query = '',
    this.maxPrice = 0,
    this.categories = const {},
    this.colorName,
    this.lowest,
    this.monthlyCap,
    bool sortByMonthly = false,
    CarSort sort = CarSort.best,
    this.offerSlugs = const {},
  }) : sort = sortByMonthly ? CarSort.monthlyAsc : sort;

  final StoreStatus status;
  final List<OnlineVehicle> vehicles;
  final Map<String, String> categoryOf; // carGroupId → SEDAN/SUV/…
  final double priceCeiling;
  final String query;
  final double maxPrice;
  final Set<String> categories;
  final String? colorName;

  /// LowestMonthly (null until loaded) — the filter / sort below and every
  /// card's «أو من X/شهرياً» use this one rule.
  final LowestMonthly? lowest;

  /// «قسط أقل من 2,000»: keep cars whose lowest monthly is below this.
  final double? monthlyCap;

  /// The list order (SortSheet): «الأنسب» = the catalogue order.
  final CarSort sort;

  /// «الأقل قسطاً»: lowest monthly first (cars without one last).
  bool get sortByMonthly => sort == CarSort.monthlyAsc;

  /// Slugs of the cars a live offer covers (offersForCar — the «لسيارتك»
  /// rule); feeds the «عليها عرض» chip. Empty until loaded.
  final Set<String> offerSlugs;

  /// «عليها عرض» chip key beside the body types (never sent anywhere).
  static const offerKey = '\u0000offer';

  bool hasOffer(OnlineVehicle v) => offerSlugs.contains(v.slug);

  static const double monthlyCapDefault = 2000;

  /// [v]'s LowestMonthly (null: hidden price, or no bank lists it).
  /// Same price as the card and the car page ([onlineUnitPrice]).
  LowestMonthlyResult? lowestOf(OnlineVehicle v) {
    final p = onlineUnitPrice(v);
    return p == null
        ? null
        : lowest?.of(FinanceCarKey.online(v).withPrice(p));
  }

  String? categoryFor(OnlineVehicle v) => categoryOf[v.carGroupId?.trim()];

  /// StoreOnline board chip «هايبرد»: a filter key beside the API's body
  /// types (never sent anywhere; the drawer lists body types only).
  static const hybridKey = '\u0000hybrid';

  /// Hybrid by the API flag or by name («… Hybrid», «هايبرد», «هجين»).
  static bool isHybrid(OnlineVehicle v) {
    if (v.hybrid) return true;
    final s = '${v.groupEn ?? ''} ${v.groupAr ?? ''} ${v.descriptionAr ?? ''}'
        .toLowerCase();
    return s.contains('hybrid') || s.contains('هايبرد') || s.contains('هجين');
  }

  bool get hasHybrid => vehicles.any(isHybrid);

  bool get hasOffers => vehicles.any(hasOffer);

  /// Cars matching every filter except the budget cap — the counts on the
  /// «ميزانيتك الشهرية» chips.
  List<OnlineVehicle> get _withoutBudget =>
      copyWith(clearMonthlyCap: true, sort: CarSort.best).filtered;

  /// How many cars fit under [cap] with the other filters applied.
  int budgetCount(double cap) => _withoutBudget
      .where((v) => fitsBudget(lowestOf(v)?.monthly, cap))
      .length;

  /// Cars per type chip (all filters but the type itself).
  int typeCount(String key) {
    final base = copyWith(categories: const {}, sort: CarSort.best).filtered;
    if (key == hybridKey) return base.where(isHybrid).length;
    if (key == offerKey) return base.where(hasOffer).length;
    return base.where((v) => categoryFor(v) == key).length;
  }

  List<String> get availableCategories {
    final out = <String>[];
    for (final v in vehicles) {
      final c = categoryFor(v);
      if (c != null && !out.contains(c)) out.add(c);
    }
    return out;
  }

  List<String> get availableColors {
    final out = <String>[];
    for (final v in vehicles) {
      for (final c in v.uniqueColors) {
        final n = (c.nameEn ?? '').trim();
        if (n.isNotEmpty && !out.contains(n)) out.add(n);
      }
    }
    out.sort();
    return out;
  }

  /// The filters the «التصفية» panel sets (categories, colour, a narrowed
  /// price) — the count on the filter button.
  int get activeFilterCount =>
      categories.length +
      (colorName != null ? 1 : 0) +
      (priceCeiling > 0 && maxPrice < priceCeiling ? 1 : 0);

  bool get hasActiveFilters =>
      query.isNotEmpty ||
      categories.isNotEmpty ||
      colorName != null ||
      monthlyCap != null ||
      (priceCeiling > 0 && maxPrice < priceCeiling);

  List<OnlineVehicle> get filtered {
    // Folded: «كامرى», «تويوتا ٢٠٢٥», «إسكاليد» find «كامري», «2025», …
    final q = normalizeForSearch(query);
    final cap = monthlyCap;
    final priceFiltered = priceCeiling > 0 && maxPrice < priceCeiling;
    final out = vehicles.where((v) {
      if (cap != null) {
        final m = lowestOf(v)?.monthly;
        if (m == null || m >= cap) return false;
      }
      if (q.isNotEmpty &&
          !normalizeForSearch('${v.groupEn} ${v.groupAr} ${v.year}')
              .contains(q)) {
        return false;
      }
      // «حتى ⃀ X» keeps only cars priced at most X — a car without a price
      // can't be shown as within the budget.
      if (priceFiltered && ((v.minPrice ?? 0) <= 0 || v.minPrice! > maxPrice)) {
        return false;
      }
      if (categories.isNotEmpty) {
        final body = categories.difference(const {hybridKey, offerKey});
        if (body.isNotEmpty && !body.contains(categoryFor(v))) return false;
        if (categories.contains(hybridKey) && !isHybrid(v)) return false;
        if (categories.contains(offerKey) && !hasOffer(v)) return false;
      }
      if (colorName != null &&
          !v.uniqueColors.any((c) => (c.nameEn ?? '').trim() == colorName)) {
        return false;
      }
      return true;
    }).toList();
    if (sort == CarSort.monthlyAsc) {
      // Stable: equal / missing keep the catalogue order; no monthly → last.
      final rows = [for (final (i, v) in out.indexed) (i, v, lowestOf(v))];
      rows.sort((a, b) {
        final ra = a.$3, rb = b.$3;
        if (ra == null || rb == null) {
          if (ra == null && rb == null) return a.$1.compareTo(b.$1);
          return ra == null ? 1 : -1;
        }
        final c = compareQuotes(ra.best, rb.best);
        return c != 0 ? c : a.$1.compareTo(b.$1);
      });
      return [for (final r in rows) r.$2];
    }
    return sortCars(
      out,
      sort,
      price: onlineUnitPrice,
      monthly: (v) => lowestOf(v)?.monthly,
      year: (v) => v.year,
    );
  }

  OnlineStoreState copyWith({
    StoreStatus? status,
    List<OnlineVehicle>? vehicles,
    Map<String, String>? categoryOf,
    double? priceCeiling,
    String? query,
    double? maxPrice,
    Set<String>? categories,
    String? colorName,
    bool clearColor = false,
    LowestMonthly? lowest,
    double? monthlyCap,
    bool clearMonthlyCap = false,
    bool? sortByMonthly,
    CarSort? sort,
    Set<String>? offerSlugs,
  }) =>
      OnlineStoreState(
        status: status ?? this.status,
        vehicles: vehicles ?? this.vehicles,
        categoryOf: categoryOf ?? this.categoryOf,
        priceCeiling: priceCeiling ?? this.priceCeiling,
        query: query ?? this.query,
        maxPrice: maxPrice ?? this.maxPrice,
        categories: categories ?? this.categories,
        colorName: clearColor ? null : (colorName ?? this.colorName),
        lowest: lowest ?? this.lowest,
        monthlyCap:
            clearMonthlyCap ? null : (monthlyCap ?? this.monthlyCap),
        sort: sort ??
            (sortByMonthly == null
                ? this.sort
                : (sortByMonthly ? CarSort.monthlyAsc : CarSort.best)),
        offerSlugs: offerSlugs ?? this.offerSlugs,
      );

  @override
  List<Object?> get props =>
      [status, vehicles, categoryOf, priceCeiling, query, maxPrice, categories, colorName, lowest, monthlyCap, sort, offerSlugs];
}
