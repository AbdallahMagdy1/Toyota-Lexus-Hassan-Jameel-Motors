import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/maintenance_hub_repository.dart';
import '../domain/maintenance_hub_models.dart';

enum PeriodicStatus { loading, ready, error }

final class MaintenanceHubState extends Equatable {
  const MaintenanceHubState({
    this.status = PeriodicStatus.loading,
    this.details = const [],
    this.notes = const [],
    this.testimonials = const [],
    this.tabIndex = 0,
    this.openSection = 0,
    this.dueIndex,
    this.carKnown = false,
    this.mileageKnown = false,
  });

  final PeriodicStatus status;
  final List<PeriodicRow> details;
  final List<PeriodicRow> notes;
  final List<Testimonial> testimonials;

  /// Selected km tab (index into [details]).
  final int tabIndex;

  /// The one expanded panel of the active tab (-1 = all collapsed).
  final int openSection;

  /// The car's next due interval (index into [details]); null when unknown.
  final int? dueIndex;

  /// A registered active car is known / its odometer or service km is.
  final bool carKnown;
  final bool mileageKnown;

  IntervalStatus statusOf(int i) => intervalStatus(details, i, dueIndex);

  PeriodicRow? get activeTab =>
      tabIndex >= 0 && tabIndex < details.length ? details[tabIndex] : null;

  MaintenanceHubState copyWith({
    PeriodicStatus? status,
    List<PeriodicRow>? details,
    List<PeriodicRow>? notes,
    List<Testimonial>? testimonials,
    int? tabIndex,
    int? openSection,
    int? dueIndex,
    bool clearDue = false,
    bool? carKnown,
    bool? mileageKnown,
  }) =>
      MaintenanceHubState(
        status: status ?? this.status,
        details: details ?? this.details,
        notes: notes ?? this.notes,
        testimonials: testimonials ?? this.testimonials,
        tabIndex: tabIndex ?? this.tabIndex,
        openSection: openSection ?? this.openSection,
        dueIndex: clearDue ? null : (dueIndex ?? this.dueIndex),
        carKnown: carKnown ?? this.carKnown,
        mileageKnown: mileageKnown ?? this.mileageKnown,
      );

  @override
  List<Object?> get props =>
      [
        status,
        details,
        notes,
        testimonials,
        tabIndex,
        openSection,
        dueIndex,
        carKnown,
        mileageKnown,
      ];
}

/// Loads the periodic schedule + guest testimonials in parallel. Testimonial
/// failures never fail the screen — the feedback pager just hides.
final class MaintenanceHubCubit extends Cubit<MaintenanceHubState> {
  MaintenanceHubCubit(this._repo, {this.brandKey = 'toyota'})
      : super(const MaintenanceHubState()) {
    load();
  }

  final MaintenanceHubRepository _repo;

  /// App brand — the periodic tabs are filtered to it.
  final String brandKey;

  List<PeriodicRow> _all = const [];
  String? _model;
  int? _nextPmKm, _odometer, _lastKm;
  bool _carKnown = false;

  Future<void> load() async {
    emit(state.copyWith(status: PeriodicStatus.loading));
    final results =
        await Future.wait([_repo.periodic(), _repo.testimonials()]);
    if (isClosed) return;
    final periodic = results[0] as PeriodicData?;
    final reviews = results[1] as List<Testimonial>;
    if (periodic == null) {
      emit(state.copyWith(
          status: PeriodicStatus.error, testimonials: reviews));
      return;
    }
    _all = periodic.details;
    emit(state.copyWith(
      status: PeriodicStatus.ready,
      notes: periodic.notes,
      testimonials: reviews,
    ));
    _recompute();
  }

  /// The active car's model + mileage (home snapshot): model-named tabs
  /// narrow to that model and the schedule opens on its next due interval.
  void applyCar({
    String? model,
    int? nextPmKm,
    int? odometer,
    int? lastServiceKm,
    bool carKnown = true,
  }) {
    _model = model;
    _nextPmKm = nextPmKm;
    _odometer = odometer;
    _lastKm = lastServiceKm;
    _carKnown = carKnown;
    if (state.status == PeriodicStatus.ready) _recompute();
  }

  void _recompute() {
    final details = periodicForBrand(_all, brandKey, model: _model);
    // The server's NextPM only (AS_Hub_NoPM: the app never guesses).
    final due = dueIntervalIndex(details, nextPmKm: _nextPmKm);
    emit(state.copyWith(
      details: details,
      dueIndex: due,
      clearDue: due == null,
      carKnown: _carKnown,
      mileageKnown: (_odometer ?? 0) > 0 || (_lastKm ?? 0) > 0 || due != null,
      tabIndex: due ?? 0,
      openSection: 0,
    ));
  }

  /// Switching tabs resets the accordion to its first panel (website parity).
  void selectTab(int i) => emit(state.copyWith(tabIndex: i, openSection: 0));

  void toggleSection(int i) =>
      emit(state.copyWith(openSection: state.openSection == i ? -1 : i));
}
