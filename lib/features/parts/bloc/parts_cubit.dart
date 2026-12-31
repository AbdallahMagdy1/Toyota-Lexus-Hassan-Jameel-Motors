import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/config/feature_switches.dart';
import '../../../core/network/load_failure.dart';
import '../../account/bloc/active_car_cubit.dart';
import '../../account/data/account_repository.dart';
import '../../account/domain/account_models.dart';
import '../data/parts_repository.dart';
import '../domain/parts_models.dart';
import '../../../core/analytics/funnel_events.dart';

enum PartsStatus { loading, ready, error }

/// Sort options: relevance (backend ranking, default), price, part no.
/// [popular] («الأكثر طلبًا», board PartsCategory) exists only while
/// FeatureFlags.partsPopularitySort is on (then it is also the default).
enum PartsSort { relevance, priceDesc, priceAsc, partNo, popular }

/// The sorts the menu offers, in board order.
List<PartsSort> partsSortOptions() => [
  if (FeatureSwitches.partsPopularitySort) PartsSort.popular,
  PartsSort.relevance,
  PartsSort.priceDesc,
  PartsSort.priceAsc,
  PartsSort.partNo,
];

/// The first search's sort: «الأكثر طلبًا» when the flag is on.
PartsSort partsInitialSort() => FeatureSwitches.partsPopularitySort
    ? PartsSort.popular
    : PartsSort.relevance;

/// `sortBy` / `sortDir` of the parts search (website EpartSearchPayload);
/// `Popularity` is the planned server sort (parts_popularity_sort.md).
(String?, String) partsSortParams(PartsSort sort) => switch (sort) {
  PartsSort.relevance => (null, 'DESC'),
  PartsSort.priceDesc => ('SalesPrice', 'DESC'),
  PartsSort.priceAsc => ('SalesPrice', 'ASC'),
  PartsSort.partNo => ('ProductNo', 'ASC'),
  PartsSort.popular => ('Popularity', 'DESC'),
};

final class PartsState extends Equatable {
  const PartsState({
    this.status = PartsStatus.loading,
    this.filters = const PartsFilters(),
    this.banners = const [],
    this.hero,
    this.items = const [],
    this.totalCount = 0,
    this.page = 1,
    this.searching = false,
    this.loadingMore = false,
    this.catId,
    this.subCatId,
    this.inStockOnly = false,
    this.sort = PartsSort.relevance,
    this.myCarModelCode,
    this.myCarCodes,
    this.myCarName,
    this.myCarPlate,
    this.myCarOnly = false,
    this.picking = false,
    this.pickLines = const [],
    this.pickLineId,
    this.pickCode,
    this.selectedPart,
    this.categoryCounts = const {},
    this.searchFailure,
  });

  /// Why the last search (first page or "load more") could not load; null
  /// when it loaded. With no [items] the list says "couldn't load · retry"
  /// instead of «لا توجد قطع»; with items, a retry row ends the list.
  final LoadFailureKind? searchFailure;

  /// Planned (FeatureFlags.partsCategoryCounts): parts per category id in
  /// the current scope; empty while the flag is off.
  final Map<String, int> categoryCounts;

  final PartsStatus status;
  final PartsFilters filters;
  final List<PartsBanner> banners;
  final PartsHero? hero;
  final List<PartItem> items;
  final int totalCount;
  final int page;
  final bool searching;
  final bool loadingMore;
  final String? catId;
  final String? subCatId;
  final bool inStockOnly;
  final PartsSort sort;

  /// The car's single model code (the garage car's, or the picked trim's)
  /// — what the maintenance kit / offer extras key on; null for a whole
  /// line picked with no trim.
  final String? myCarModelCode;

  /// The model codes the search is scoped to, comma-joined like the
  /// website («FG212,FG241,FG242»): a trim, or every trim of the car's
  /// line. Null = no car scope. [myCarOnly] applies it.
  final String? myCarCodes;
  final String? myCarName;

  /// The active garage car's masked plate («ABC 12••», board Parts car
  /// card); null for a picked catalogue car.
  final String? myCarPlate;
  final bool myCarOnly;

  /// Guest / no-car car picker (mockup PartsGuest): shown before the
  /// catalogue while [picking]. Fed by the parts catalogue itself (the
  /// website's /parts picker): only lines whose trims have parts.
  final bool picking;
  final List<PartsCarLine> pickLines;

  /// The picked line and, optionally, one of its trims (null = every trim,
  /// the website's default).
  final String? pickLineId;
  final String? pickCode;

  /// The part picked for the iPad detail pane (≥ 1180); null shows the
  /// first part. Cleared by every new search (car, category, text, sort).
  final PartItem? selectedPart;

  bool get hasMore => items.length < totalCount;

  PartsState copyWith({
    PartsStatus? status,
    PartsFilters? filters,
    List<PartsBanner>? banners,
    PartsHero? hero,
    List<PartItem>? items,
    int? totalCount,
    int? page,
    bool? searching,
    bool? loadingMore,
    String? Function()? catId,
    String? Function()? subCatId,
    bool? inStockOnly,
    PartsSort? sort,
    String? Function()? myCarModelCode,
    String? Function()? myCarCodes,
    String? Function()? myCarName,
    String? Function()? myCarPlate,
    bool? myCarOnly,
    bool? picking,
    List<PartsCarLine>? pickLines,
    String? Function()? pickLineId,
    String? Function()? pickCode,
    PartItem? Function()? selectedPart,
    Map<String, int>? categoryCounts,
    LoadFailureKind? Function()? searchFailure,
  }) =>
      PartsState(
        categoryCounts: categoryCounts ?? this.categoryCounts,
        searchFailure:
            searchFailure == null ? this.searchFailure : searchFailure(),
        status: status ?? this.status,
        filters: filters ?? this.filters,
        banners: banners ?? this.banners,
        hero: hero ?? this.hero,
        items: items ?? this.items,
        totalCount: totalCount ?? this.totalCount,
        page: page ?? this.page,
        searching: searching ?? this.searching,
        loadingMore: loadingMore ?? this.loadingMore,
        catId: catId == null ? this.catId : catId(),
        subCatId: subCatId == null ? this.subCatId : subCatId(),
        inStockOnly: inStockOnly ?? this.inStockOnly,
        sort: sort ?? this.sort,
        myCarModelCode:
            myCarModelCode == null ? this.myCarModelCode : myCarModelCode(),
        myCarCodes: myCarCodes == null ? this.myCarCodes : myCarCodes(),
        myCarName: myCarName == null ? this.myCarName : myCarName(),
        myCarPlate: myCarPlate == null ? this.myCarPlate : myCarPlate(),
        myCarOnly: myCarOnly ?? this.myCarOnly,
        picking: picking ?? this.picking,
        pickLines: pickLines ?? this.pickLines,
        pickLineId: pickLineId == null ? this.pickLineId : pickLineId(),
        pickCode: pickCode == null ? this.pickCode : pickCode(),
        selectedPart:
            selectedPart == null ? this.selectedPart : selectedPart(),
      );

  @override
  List<Object?> get props => [
        status, filters, banners, hero, items, totalCount, page, searching,
        loadingMore, catId, subCatId, inStockOnly, sort,
        myCarModelCode, myCarCodes, myCarName, myCarPlate, myCarOnly, picking,
        pickLines, pickLineId, pickCode, selectedPart, categoryCounts,
        searchFailure,
      ];
}

/// Parts browser driver — filters + hero + banners once, then debounced
/// paged search (350ms) on the ranked App_Parts_Search backend.
final class PartsCubit extends Cubit<PartsState> {
  PartsCubit(
    this._repo, {
    required int brandDbId,
    required String brandKey,
    AccountRepository? account,
    int? userId,
    String? activeVin,
    String lang = 'ar',
  })  : _brandDbId = brandDbId,
        _lang = lang,
        // Flag off: PartsSort.relevance, i.e. exactly `const PartsState()`.
        super(PartsState(sort: partsInitialSort())) {
    searchCtrl.addListener(_onQueryChanged);
    _init(brandKey, account, userId, activeVin, lang);
  }

  final PartsRepository _repo;
  final int _brandDbId;
  final String _lang;
  final searchCtrl = TextEditingController();
  final searchFocus = FocusNode();
  Timer? _debounce;

  /// Bumped by every search; a response whose number is no longer the
  /// latest is dropped, so a slow unfiltered search (start-up, a text
  /// query) can never overwrite the category the user picked since.
  int _searchSeq = 0;

  (String?, String) get _sortParams => partsSortParams(state.sort);

  Future<void> _init(
      String brandKey,
      AccountRepository? account,
      int? userId,
      String? activeVin,
      String lang) async {
    final hasUser = account != null && (userId ?? 0) > 0;
    final results = await Future.wait([
      _repo.filters(),
      _repo.banners(_brandDbId),
      _repo.hero(brandKey),
      if (hasUser) account.garage(userId!),
    ]);
    if (isClosed) return;
    final filters = results[0] as PartsFilters;
    // The website's /parts car picker: the brand's lines whose trims have
    // parts (no extra request — it rides on the filters).
    final lines = partsCarLines(filters, _brandDbId);
    // Registered user with a car: open on "parts for my car" by default,
    // scoped like the website (the car's trim, or its whole line).
    final car = results.length > 3
        ? resolveActiveCar(results[3] as List<GarageCar>, brandKey, activeVin)
        : null;
    final code = (car?.modelCode ?? '').trim();
    final line = car == null
        ? null
        : partsLineForCar(
            lines,
            modelCode: code,
            productGroupId: car.productGroupId,
            groupEn: car.groupEn,
            groupAr: car.groupAr,
          );
    final codes = car == null ? null : partsCodesForCar(line, code);
    emit(state.copyWith(
      status: PartsStatus.ready,
      filters: filters,
      banners: results[1] as List<PartsBanner>,
      hero: results[2] as PartsHero?,
      pickLines: lines,
      // «تغيير» opens the picker on the car's own line.
      pickLineId: () => line?.id,
      pickCode: () => null,
      // Owner: the catalogue is never gated on a car. No car to scope by
      // (guest, or a garage car with no code / line) → the full brand
      // catalogue; «اختر سيارتك» opens the picker as an optional filter.
      picking: false,
      myCarModelCode: () => code.isEmpty ? null : code,
      myCarCodes: () => codes,
      // Short model name + year ("Crown 2023") — the full trim name
      // overflowed the chip.
      myCarName: () => codes == null ? null : car!.carTitle(lang),
      myCarPlate: () {
        final plate = codes == null ? '' : car!.maskedPlate(lang).trim();
        return plate.isEmpty ? null : plate;
      },
      myCarOnly: codes != null,
    ));
    await _search(reset: true);
  }

  /// The picked catalogue line, or null.
  PartsCarLine? get pickedLine =>
      state.pickLines.where((l) => l.id == state.pickLineId).firstOrNull;

  /// Picks a line; the trim goes back to «every trim».
  void pickLine(PartsCarLine line) => emit(state.copyWith(
        pickLineId: () => line.id,
        pickCode: () => null,
      ));

  /// One trim of the picked line; null = every trim (the website default).
  void pickTrim(String? code) => emit(state.copyWith(pickCode: () => code));

  /// «URBAN CRUISER» or «URBAN CRUISER · GLX» — the car the CTA names.
  String? pickerLabel() {
    final line = pickedLine;
    if (line == null) return null;
    final name = line.name(_lang);
    final trim =
        line.trims.where((t) => t.modelCode == state.pickCode).firstOrNull;
    return trim == null || line.trims.length < 2
        ? name
        : '$name · ${trim.label(_lang, name)}';
  }

  /// Confirms the picked car: the catalogue opens scoped to the trim's
  /// code, or to every trim of the line — the website's search with no
  /// trim picked («FG241,FG242»).
  void confirmPick() {
    final line = pickedLine;
    final label = pickerLabel();
    if (line == null || label == null) return;
    final trim = state.pickCode;
    emit(state.copyWith(
      picking: false,
      // One code for the kit / offer extras; none for a whole line.
      myCarModelCode: () =>
          trim ?? (line.trims.length == 1 ? line.trims.first.modelCode : null),
      myCarCodes: () => trim ?? line.allCodes,
      myCarName: () => label,
      myCarPlate: () => null,
      myCarOnly: true,
    ));
    _search(reset: true);
  }

  /// Skips the picker (part number search, or "browse everything").
  void skipPicker({bool focusSearch = false}) {
    emit(state.copyWith(picking: false));
    if (focusSearch) searchFocus.requestFocus();
  }

  /// «تغيير»: back to the picker, on the current line.
  void reopenPicker() {
    if (state.pickLines.isEmpty) return;
    emit(state.copyWith(picking: true));
  }

  /// Whether «تغيير» can open the picker (the catalogue has lines).
  bool get canPickCar => state.pickLines.isNotEmpty;

  void _onQueryChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!isClosed) _search(reset: true);
    });
  }

  Future<void> _search({required bool reset}) async {
    final page = reset ? 1 : state.page + 1;
    final seq = ++_searchSeq;
    emit(state.copyWith(
      searching: reset,
      loadingMore: !reset,
      // A new result set: the detail pane goes back to its first part.
      selectedPart: reset ? () => null : null,
      searchFailure: () => null,
    ));
    final (sortBy, sortDir) = _sortParams;
    final PartsSearchResult res;
    try {
      res = await _repo.searchOrThrow(
        freeText: searchCtrl.text,
        cat: state.catId,
        subCat: state.subCatId,
        inStockOnly: state.inStockOnly,
        modelCode: state.myCarOnly ? state.myCarCodes : null,
        pageNumber: page,
        sortBy: sortBy,
        sortDir: sortDir,
      );
    } on LoadFailure catch (f) {
      if (isClosed || seq != _searchSeq) return;
      emit(state.copyWith(
        // A failed first page is "couldn't load", never "no parts".
        items: reset ? const [] : null,
        totalCount: reset ? 0 : null,
        searching: false,
        loadingMore: false,
        searchFailure: () => f.kind,
      ));
      return;
    }
    if (isClosed || seq != _searchSeq) return;
    if (reset && searchCtrl.text.trim().isNotEmpty) {
      FunnelEvents.search(
        area: 'parts',
        term: searchCtrl.text,
        results: res.totalCount,
      );
    }
    emit(state.copyWith(
      items: reset ? res.items : [...state.items, ...res.items],
      totalCount: res.totalCount,
      page: page,
      searching: false,
      loadingMore: false,
      // FeatureFlags.partsCategoryCounts: off → never set.
      categoryCounts:
          FeatureSwitches.partsCategoryCounts && res.categoryCounts.isNotEmpty
          ? res.categoryCounts
          : null,
    ));
  }

  Future<void> refresh() => _search(reset: true);

  /// Shows [part] in the iPad detail pane (null = back to the first part).
  void selectPart(PartItem? part) =>
      emit(state.copyWith(selectedPart: () => part));

  void loadMore() {
    if (state.loadingMore || state.searching || !state.hasMore) return;
    // A failed page waits for the retry row; scrolling must not hammer it.
    if (state.searchFailure != null) return;
    _search(reset: false);
  }

  /// The retry row after a failed "load more": the same page again.
  void retryLoadMore() {
    if (state.loadingMore || state.searching) return;
    _search(reset: false);
  }

  /// A text, category or in-stock filter narrows the current list (the
  /// car scope is the user's car, not a filter to clear).
  bool get hasNarrowingFilters =>
      state.catId != null ||
      state.subCatId != null ||
      state.inStockOnly ||
      searchCtrl.text.trim().isNotEmpty;

  /// «مسح الفلاتر» on a zero-result search: text, category and in-stock
  /// off, one new search.
  void clearFilters() {
    searchCtrl.removeListener(_onQueryChanged);
    searchCtrl.clear();
    searchCtrl.addListener(_onQueryChanged);
    _debounce?.cancel();
    emit(state.copyWith(
      catId: () => null,
      subCatId: () => null,
      inStockOnly: false,
    ));
    _search(reset: true);
  }

  void selectCategory(String? id) {
    emit(state.copyWith(catId: () => id, subCatId: () => null));
    _search(reset: true);
  }

  void selectSubCategory(String? id) {
    emit(state.copyWith(subCatId: () => id));
    _search(reset: true);
  }

  void toggleInStock(bool v) {
    emit(state.copyWith(inStockOnly: v));
    _search(reset: true);
  }

  void toggleMyCar(bool v) {
    if (state.myCarCodes == null || v == state.myCarOnly) return;
    emit(state.copyWith(myCarOnly: v));
    _search(reset: true);
  }

  void setSort(PartsSort sort) {
    if (sort == state.sort) return;
    emit(state.copyWith(sort: sort));
    _search(reset: true);
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    searchCtrl.dispose();
    searchFocus.dispose();
    return super.close();
  }
}
