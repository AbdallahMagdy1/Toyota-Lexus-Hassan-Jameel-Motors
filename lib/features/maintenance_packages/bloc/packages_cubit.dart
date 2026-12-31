import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../account/bloc/active_car_cubit.dart';
import '../../account/domain/account_models.dart';
import '../../maintenance_hub/domain/maintenance_hub_models.dart';
import '../data/packages_repository.dart';
import '../domain/package_models.dart';

enum PackagesLoad { loading, ready, error }

final class PackagesState extends Equatable {
  const PackagesState({
    this.load = PackagesLoad.loading,
    this.details = const [],
    this.tabIndex = 0,
    this.garage = const [],
    this.car,
    this.nextPm,
    this.quote,
    this.tierIndex = 0,
  });

  final PackagesLoad load;

  /// km tabs of the periodic schedule (existing data).
  final List<PeriodicRow> details;
  final int tabIndex;
  final List<GarageCar> garage;
  final GarageCar? car;
  final NextPm? nextPm;

  /// Tiers for the selected tab (flagged endpoint), null when absent.
  final PackageQuote? quote;
  final int tierIndex;

  PeriodicRow? get tab =>
      tabIndex >= 0 && tabIndex < details.length ? details[tabIndex] : null;

  /// The car's next due interval: the server's next-PM mileage only
  /// (never derived from the odometer in the app).
  int? get dueIndex =>
      dueIntervalIndex(details, nextPmKm: nextPm?.nextPmkm ?? car?.nextPmKm);

  /// Odometer / service mileage known for the car (else ask for a reading).
  bool get mileageKnown =>
      (nextPm?.currentOdometer ?? car?.meterReading ?? 0) > 0 ||
      (nextPm?.lastPmkm ?? 0) > 0 ||
      dueIndex != null;

  IntervalStatus statusOf(int i) => intervalStatus(details, i, dueIndex);

  PackageTier? get tier {
    final tiers = quote?.tiers ?? const <PackageTier>[];
    return tierIndex >= 0 && tierIndex < tiers.length ? tiers[tierIndex] : null;
  }

  PackagesState copyWith({
    PackagesLoad? load,
    List<PeriodicRow>? details,
    int? tabIndex,
    List<GarageCar>? garage,
    GarageCar? car,
    NextPm? nextPm,
    bool clearNextPm = false,
    PackageQuote? quote,
    bool clearQuote = false,
    int? tierIndex,
  }) => PackagesState(
    load: load ?? this.load,
    details: details ?? this.details,
    tabIndex: tabIndex ?? this.tabIndex,
    garage: garage ?? this.garage,
    car: car ?? this.car,
    nextPm: clearNextPm ? null : (nextPm ?? this.nextPm),
    quote: clearQuote ? null : (quote ?? this.quote),
    tierIndex: tierIndex ?? this.tierIndex,
  );

  @override
  List<Object?> get props => [
    load,
    details,
    tabIndex,
    garage,
    car,
    nextPm,
    quote,
    tierIndex,
  ];
}

/// Loads the schedule + the active car; opens on the tab the car is due
/// for. Tiers load per tab only when [tiersEnabled].
final class PackagesCubit extends Cubit<PackagesState> {
  PackagesCubit({
    required PackagesSource source,
    required this.userId,
    required this.brandKey,
    this.activeVin,
    this.tiersEnabled = false,
    PackagesState? initial,
  }) : _source = source,
       super(initial ?? const PackagesState()) {
    if (initial == null) load();
  }

  final PackagesSource _source;
  final int userId;
  final String brandKey;
  final String? activeVin;
  final bool tiersEnabled;

  List<PeriodicRow> _all = const [];

  static String? _modelOf(GarageCar? c) => c?.modelEn ?? c?.modelAr;

  /// A package with no items in either language is not offered (a bare
  /// «باقة 5,000 كم» card with nothing in it and no price).
  static List<PeriodicRow> _withContent(List<PeriodicRow> rows) => [
    for (final r in rows)
      if (r.content('ar').trim().isNotEmpty || r.content('en').trim().isNotEmpty)
        r,
  ];

  Future<void> load() async {
    emit(state.copyWith(load: PackagesLoad.loading));
    final periodic = await _source.periodic();
    if (isClosed) return;
    if (periodic == null) {
      emit(state.copyWith(load: PackagesLoad.error));
      return;
    }
    final garage = userId > 0 ? await _source.garage(userId) : <GarageCar>[];
    final car = resolveActiveCar(garage, brandKey, activeVin);
    final next = car == null ? null : await _source.nextPm(car, userId);
    if (isClosed) return;
    _all = periodic.details;
    var s = PackagesState(
      load: PackagesLoad.ready,
      details: _withContent(
        periodicForBrand(_all, brandKey, model: _modelOf(car)),
      ),
      garage: garage,
      car: car,
      nextPm: next,
    );
    s = s.copyWith(tabIndex: s.dueIndex ?? 0);
    emit(s);
    await _loadQuote();
  }

  Future<void> selectTab(int i) async {
    if (i == state.tabIndex) return;
    emit(state.copyWith(tabIndex: i, clearQuote: true, tierIndex: 0));
    await _loadQuote();
  }

  void selectTier(int i) => emit(state.copyWith(tierIndex: i));

  Future<void> selectCar(GarageCar car) async {
    emit(
      state.copyWith(
        car: car,
        clearNextPm: true,
        clearQuote: true,
        details: _all.isEmpty
            ? null
            : _withContent(periodicForBrand(_all, brandKey, model: _modelOf(car))),
      ),
    );
    final next = await _source.nextPm(car, userId);
    if (isClosed) return;
    final s = state.copyWith(nextPm: next);
    final i = s.dueIndex ?? s.tabIndex;
    emit(s.copyWith(tabIndex: i < s.details.length ? i : 0));
    await _loadQuote();
  }

  Future<void> _loadQuote() async {
    if (!tiersEnabled) return;
    final code = state.car?.modelCode ?? '';
    final tab = state.tab;
    final km = tab == null
        ? null
        : kmOfLabel(tab.maintenanceEn ?? tab.maintenanceAr ?? '');
    if (code.isEmpty || km == null) return;
    final q = await _source.quote(modelCode: code, km: km);
    if (isClosed || q == null || state.tab != tab) return;
    emit(state.copyWith(quote: q, tierIndex: 0));
  }
}
