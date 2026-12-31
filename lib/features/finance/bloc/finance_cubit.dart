import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart' show RangeValues;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/data/car_signals.dart'
    show brandDbIdOf, onlineUnitPrice;
import '../../../shared/data/lowest_monthly.dart';
import '../../home/domain/home_models.dart' show OnlineVehicle;
import '../data/finance_repository.dart';
import '../domain/finance_math.dart';
import '../domain/finance_models.dart';

enum FinanceStatus { loading, ready, error }

/// The website's three search modes: sliders / model dropdowns / max budget.
enum FinanceMode { monthly, model, budget }

/// The hub's quick chips (board FinanceHub): all / installment under
/// 2,000 / hybrid.
enum FinanceQuick { all, under2000, hybrid }

/// The «قسط أقل من 2,000» chip's cap — also the «ميزانيتي الشهرية» start.
const double kFinanceQuickMonthlyCap = 2000;

/// THE monthly filter (the «قسط أقل من» chip and «ميزانيتي الشهرية»):
/// the cars whose monthly — LowestMonthly in «الأقل قسطاً», else the
/// active bank's computeFinance — is at most [cap]. A car with no monthly
/// (no bank finances it) never fits.
List<T> withinMonthly<T>(
  Iterable<T> cars,
  double? Function(T car) monthlyOf,
  double cap,
) => [
  for (final c in cars)
    if ((monthlyOf(c) ?? double.infinity) <= cap) c,
];

/// The budget slider's bounds: the lowest and highest monthly in [monthly],
/// each rounded up to [step] (so the slider's lowest stop already lists the
/// cheapest car); null when there is nothing to slide between.
(double, double)? monthlyBudgetBounds(
  Iterable<double?> monthly, {
  double step = 100,
}) {
  final v = [
    for (final m in monthly)
      if (m != null && m > 0) m,
  ]..sort();
  if (v.isEmpty) return null;
  final lo = (v.first / step).ceilToDouble() * step;
  final hi = (v.last / step).ceilToDouble() * step;
  return hi > lo ? (lo, hi) : null;
}

final class FinanceState extends Equatable {
  const FinanceState({
    this.status = FinanceStatus.loading,
    this.banks = const [],
    this.filters = const FinanceFilters(),
    this.activeBankIndex = 0,
    this.vehicles = const [],
    this.vehiclesLoading = false,
    this.mode = FinanceMode.monthly,
    this.monthly = 3000,
    this.period = 60,
    this.lastBatch = 40000,
    this.monthlyTouched = false,
    this.budget,
    this.modelGroupId,
    this.refineCategory,
    this.refineGroupIds = const {},
    this.priceRange,
    this.quick = FinanceQuick.all,
    this.lowest,
    this.lowestMode = false,
    this.budgetView = false,
    this.monthlyBudget,
  });

  final FinanceStatus status;
  final List<FinanceBank> banks;
  final FinanceFilters filters;
  final int activeBankIndex;
  final List<FinanceVehicle> vehicles;
  final bool vehiclesLoading;

  final FinanceMode mode;
  // Monthly sliders — website ranges: 500–10000/50, 24–max/12, 0–250000/5000.
  final double monthly;
  final int period;
  final double lastBatch;
  final bool monthlyTouched;
  // Budget mode.
  final double? budget;
  // Model mode.
  final String? modelGroupId;
  // Refine facets.
  final String? refineCategory;
  final Set<String> refineGroupIds;
  final RangeValues? priceRange;
  final FinanceQuick quick;

  /// LowestMonthly over every bank's price list (null until loaded / when
  /// the lists can't be fetched).
  final LowestMonthly? lowest;

  /// The «الأقل قسطاً» card (default): every bank's lineup, each car at its
  /// lowest monthly. False → [activeBank]'s lineup at its own rates.
  final bool lowestMode;

  /// Board FinanceBudget: «ميزانيتي الشهرية» instead of «احسب القسط».
  final bool budgetView;

  /// The monthly the user slid to (null → [kFinanceQuickMonthlyCap]).
  final double? monthlyBudget;

  FinanceBank? get activeBank => banks.elementAtOrNull(activeBankIndex);

  static const bodyCats = ['SEDAN', 'SUV', 'MVP', 'COUPES', 'COMMERCIAL'];

  /// Cars of the app's active brand for the current bank.
  List<FinanceVehicle> brandVehicles(String wantedDbId) =>
      vehicles.where((v) => v.brandId == wantedDbId).toList();

  /// Full pipeline: brand → mode filter → refine facets → website sort
  /// (body-type rank, then price).
  List<FinanceVehicle> visible(String wantedDbId) {
    var list = brandVehicles(wantedDbId);

    switch (mode) {
      case FinanceMode.monthly:
        if (monthlyTouched) {
          final cap = affordablePrice(monthly, period, lastBatch);
          list = list.where((v) => (v.minPrice ?? 0) <= cap).toList();
        }
      case FinanceMode.model:
        if (modelGroupId != null) {
          list = list.where((v) => v.carGroupId == modelGroupId).toList();
        }
      case FinanceMode.budget:
        if (budget != null && budget! > 0) {
          list = list.where((v) => (v.minPrice ?? 0) <= budget!).toList();
        }
    }

    if (refineCategory != null) {
      list = list
          .where(
            (v) =>
                (v.category ?? '').toUpperCase() ==
                refineCategory!.toUpperCase(),
          )
          .toList();
    }
    if (refineGroupIds.isNotEmpty) {
      list = list.where((v) => refineGroupIds.contains(v.carGroupId)).toList();
    }
    if (priceRange != null) {
      list = list
          .where(
            (v) =>
                (v.minPrice ?? 0) >= priceRange!.start &&
                (v.minPrice ?? 0) <= priceRange!.end,
          )
          .toList();
    }

    int rank(FinanceVehicle v) {
      final i = bodyCats.indexOf((v.category ?? '').toUpperCase());
      return i < 0 ? bodyCats.length : i;
    }

    list.sort((a, b) {
      final r = rank(a).compareTo(rank(b));
      return r != 0 ? r : (a.minPrice ?? 0).compareTo(b.minPrice ?? 0);
    });
    return list;
  }

  /// Price bounds of the current brand lineup (for the range slider).
  (double, double) priceBounds(String wantedDbId) {
    final prices = brandVehicles(
      wantedDbId,
    ).map((v) => v.minPrice ?? 0).where((p) => p > 0).toList();
    if (prices.isEmpty) return (0, 0);
    prices.sort();
    return (prices.first, prices.last);
  }

  FinanceState copyWith({
    FinanceStatus? status,
    List<FinanceBank>? banks,
    FinanceFilters? filters,
    int? activeBankIndex,
    List<FinanceVehicle>? vehicles,
    bool? vehiclesLoading,
    FinanceMode? mode,
    double? monthly,
    int? period,
    double? lastBatch,
    bool? monthlyTouched,
    double? Function()? budget,
    String? Function()? modelGroupId,
    String? Function()? refineCategory,
    Set<String>? refineGroupIds,
    RangeValues? Function()? priceRange,
    FinanceQuick? quick,
    LowestMonthly? lowest,
    bool? lowestMode,
    bool? budgetView,
    double? monthlyBudget,
  }) => FinanceState(
    status: status ?? this.status,
    banks: banks ?? this.banks,
    filters: filters ?? this.filters,
    activeBankIndex: activeBankIndex ?? this.activeBankIndex,
    vehicles: vehicles ?? this.vehicles,
    vehiclesLoading: vehiclesLoading ?? this.vehiclesLoading,
    mode: mode ?? this.mode,
    monthly: monthly ?? this.monthly,
    period: period ?? this.period,
    lastBatch: lastBatch ?? this.lastBatch,
    monthlyTouched: monthlyTouched ?? this.monthlyTouched,
    budget: budget == null ? this.budget : budget(),
    modelGroupId: modelGroupId == null ? this.modelGroupId : modelGroupId(),
    refineCategory: refineCategory == null
        ? this.refineCategory
        : refineCategory(),
    refineGroupIds: refineGroupIds ?? this.refineGroupIds,
    priceRange: priceRange == null ? this.priceRange : priceRange(),
    quick: quick ?? this.quick,
    lowest: lowest ?? this.lowest,
    lowestMode: lowestMode ?? this.lowestMode,
    budgetView: budgetView ?? this.budgetView,
    monthlyBudget: monthlyBudget ?? this.monthlyBudget,
  );

  @override
  List<Object?> get props => [
    status,
    banks,
    filters,
    activeBankIndex,
    vehicles,
    vehiclesLoading,
    mode,
    monthly,
    period,
    lastBatch,
    monthlyTouched,
    budget,
    modelGroupId,
    refineCategory,
    refineGroupIds,
    priceRange,
    quick,
    lowest,
    lowestMode,
    budgetView,
    monthlyBudget,
  ];
}

/// Finance page driver — loads banks + filters once, refetches the priced
/// lineup whenever the financier changes (website behavior), and holds every
/// filter/slider so the whole page stays stateless.
final class FinanceCubit extends Cubit<FinanceState> {
  FinanceCubit(this._repo, {this.brandKey, this.brandStock})
    : super(const FinanceState()) {
    load();
  }

  final FinanceRepository _repo;

  /// The brand's online-store cars (the store's own GET). Used only when
  /// no bank price list carries the brand: its priced cars then join the
  /// «الأقل قسطاً» lineup, each quoted on its own price (owner 11-03).
  final Future<List<OnlineVehicle>> Function()? brandStock;

  /// Those cars as hub rows (empty while the bank lists carry the brand).
  List<FinanceVehicle> _stockRows = const [];

  /// [stock]'s priced cars of [dbId] as hub rows at their own price, one
  /// per productId / slug + year.
  static List<FinanceVehicle> stockRows(
    List<OnlineVehicle> stock,
    String dbId,
  ) {
    final seen = <String>{};
    final out = <FinanceVehicle>[];
    for (final v in stock) {
      if ((v.brandId ?? '').trim() != dbId) continue;
      final price = onlineUnitPrice(v);
      if (price == null) continue;
      final pid = (v.productId ?? '').trim();
      final k = pid.isNotEmpty ? 'p:$pid' : 's:${v.slug}|${v.year}';
      if (!seen.add(k)) continue;
      out.add(
        FinanceCarKey.online(v).withPrice(price).fallbackRow(price, null),
      );
    }
    return out;
  }

  /// Active brand — scopes the LowestMonthly service; null → per-bank only.
  final String? brandKey;
  final budgetCtrl = TextEditingController();

  Future<void> load() async {
    emit(state.copyWith(status: FinanceStatus.loading));
    final banks = await _repo.banks();
    final filters = await _repo.filters();
    if (isClosed) return;
    if (banks.isEmpty) {
      emit(state.copyWith(status: FinanceStatus.error));
      return;
    }
    LowestMonthly? lowest;
    if (brandKey != null) {
      try {
        lowest = await LowestMonthly.load(
          brandKey!,
          repository: _repo,
          banks: banks,
        );
      } catch (_) {
        lowest = null;
      }
      if (isClosed) return;
    }
    var union = lowest?.unionLineup() ?? const <FinanceVehicle>[];
    final db = brandKey == null ? null : brandDbIdOf(brandKey!);
    if (lowest != null &&
        db != null &&
        brandStock != null &&
        !union.any((v) => (v.brandId ?? '').trim() == db)) {
      try {
        _stockRows = stockRows(await brandStock!(), db);
      } catch (_) {
        _stockRows = const [];
      }
      if (isClosed) return;
      union = [...union, ..._stockRows];
    }
    final first = banks.first;
    emit(
      state.copyWith(
        status: FinanceStatus.ready,
        banks: banks,
        filters: filters,
        activeBankIndex: 0,
        period: financeRuleTerm(first) ?? first.defaultFinancePeriod,
        lowest: lowest,
        lowestMode: union.isNotEmpty,
        vehicles: union,
      ),
    );
    if (union.isEmpty) await _loadVehicles(first);
  }

  /// «الأقل قسطاً»: every bank's lineup at each car's lowest monthly.
  void selectLowest() {
    final l = state.lowest;
    if (l == null || state.lowestMode) return;
    emit(
      state.copyWith(
        lowestMode: true,
        vehicles: [...l.unionLineup(), ..._stockRows],
        vehiclesLoading: false,
        priceRange: () => null,
      ),
    );
  }

  Future<void> _loadVehicles(FinanceBank bank) async {
    if ((bank.priceListTypeId ?? '').isEmpty) return;
    emit(state.copyWith(vehiclesLoading: true));
    final cars = await _repo.vehiclesByBank(bank.priceListTypeId!);
    if (isClosed) return;
    // Back on «الأقل قسطاً» (or another bank) meanwhile: keep that lineup.
    if (state.lowestMode || state.activeBank != bank) {
      emit(state.copyWith(vehiclesLoading: false));
      return;
    }
    emit(state.copyWith(vehicles: cars, vehiclesLoading: false));
  }

  void selectBank(int index) {
    final bank = state.banks.elementAtOrNull(index);
    if (bank == null ||
        (index == state.activeBankIndex && !state.lowestMode)) {
      return;
    }
    emit(
      state.copyWith(
        activeBankIndex: index,
        lowestMode: false,
        period: financeRuleTerm(bank) ?? bank.defaultFinancePeriod,
        priceRange: () => null,
      ),
    );
    final cached = state.lowest?.lineups[(bank.priceListTypeId ?? '').trim()];
    if (cached != null) {
      emit(state.copyWith(vehicles: cached, vehiclesLoading: false));
    } else {
      _loadVehicles(bank);
    }
  }

  void setMode(FinanceMode mode) => emit(state.copyWith(mode: mode));

  /// «احسب القسط» ↔ «ميزانيتي الشهرية».
  void setBudgetView(bool on) => emit(state.copyWith(budgetView: on));

  void setMonthlyBudget(double v) => emit(state.copyWith(monthlyBudget: v));
  void setMonthly(double v) =>
      emit(state.copyWith(monthly: v, monthlyTouched: true));
  void setPeriod(int v) =>
      emit(state.copyWith(period: v, monthlyTouched: true));
  void setLastBatch(double v) =>
      emit(state.copyWith(lastBatch: v, monthlyTouched: true));
  void setBudget(String raw) =>
      emit(state.copyWith(budget: () => double.tryParse(raw.trim())));
  void selectModelGroup(String? id) =>
      emit(state.copyWith(modelGroupId: () => id));
  void refineByCategory(String? cat) => emit(
    state.copyWith(
      refineCategory: () => state.refineCategory == cat ? null : cat,
    ),
  );
  void toggleRefineGroup(String id) {
    final next = Set<String>.from(state.refineGroupIds);
    next.contains(id) ? next.remove(id) : next.add(id);
    emit(state.copyWith(refineGroupIds: next));
  }

  void setQuick(FinanceQuick q) => emit(state.copyWith(quick: q));

  void setPriceRange(RangeValues r) =>
      emit(state.copyWith(priceRange: () => r));

  @override
  Future<void> close() {
    budgetCtrl.dispose();
    return super.close();
  }
}
