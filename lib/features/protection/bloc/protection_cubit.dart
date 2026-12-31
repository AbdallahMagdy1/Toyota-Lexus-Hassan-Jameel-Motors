import '../../../core/network/load_failure.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/car_picker/car_catalog.dart';
import '../../../shared/car_picker/car_picker_sheet.dart' show loadLineupHints;
import '../data/protection_repository.dart';
import '../domain/protection_models.dart';

enum ProtectionStatus { loading, ready, error }

final class ProtectionState extends Equatable {
  const ProtectionState({
    this.status = ProtectionStatus.loading,
    this.groups = const [],
    this.models = const [],
    this.groupId,
    this.modelId,
    this.servicesLoading = false,
    this.servicesFailed = false,
    this.result,
    this.carKey,
    this.catalog,
    this.generic = false,
  });

  /// True when [result] is the brand's general catalogue (no car, guest, or
  /// the user's car has no packages of its own): prices read «من» and the
  /// car is asked for at booking («اختر سيارتك»).
  final bool generic;

  /// The shared picker catalogue (current / previous lines, years, trims).
  /// [groupId] holds the picked line's [CarLine.key].
  final CarCatalog? catalog;

  final ProtectionStatus status;

  /// The garage car picked in ProtCarSheet ([protCarKey]); two cars of the
  /// same product type must not both read as selected.
  final String? carKey;
  final List<MaintGroup> groups;
  final List<MaintModel> models;
  final String? groupId;
  final String? modelId;
  final bool servicesLoading;

  /// The picked car's packages could not load (r31 #28): error + retry,
  /// not «اختر سيارتك» / an empty list.
  final bool servicesFailed;
  final ProtectionResult? result;

  /// Trims of the picked line (all its group ids, every year): one row per
  /// productTypeID, preferring rows with carCategory, newest year first.
  List<MaintModel> modelOptions() {
    if (groupId == null) return const [];
    final c = catalog;
    if (c == null) return const [];
    return c.trims(c.byKey(groupId));
  }

  MaintModel? get selectedModel =>
      modelOptions().where((m) => m.id == modelId).firstOrNull;

  ProtectionState copyWith({
    ProtectionStatus? status,
    List<MaintGroup>? groups,
    List<MaintModel>? models,
    String? Function()? groupId,
    String? Function()? modelId,
    bool? servicesLoading,
    bool? servicesFailed,
    ProtectionResult? Function()? result,
    String? Function()? carKey,
    CarCatalog? catalog,
    bool? generic,
  }) => ProtectionState(
    status: status ?? this.status,
    groups: groups ?? this.groups,
    models: models ?? this.models,
    groupId: groupId == null ? this.groupId : groupId(),
    modelId: modelId == null ? this.modelId : modelId(),
    servicesLoading: servicesLoading ?? this.servicesLoading,
    servicesFailed: servicesFailed ?? (servicesLoading == true ? false : this.servicesFailed),
    result: result == null ? this.result : result(),
    carKey: carKey == null ? this.carKey : carKey(),
    catalog: catalog ?? this.catalog,
    generic: generic ?? this.generic,
  );

  @override
  List<Object?> get props => [
    status,
    groups,
    models,
    groupId,
    modelId,
    servicesLoading,
    servicesFailed,
    result,
    carKey,
    catalog,
    generic,
  ];
}

/// Protection & shading driver: the shared [CarCatalog] (current lines by
/// category, then previous lines) → trims of the line; picking a trim
/// resolves the package catalog (same protection-by-model call).
final class ProtectionCubit extends Cubit<ProtectionState> {
  ProtectionCubit(this._repo, {required String brandDbId})
    : _brandDbId = brandDbId,
      super(const ProtectionState()) {
    _loaded = load();
  }

  late Future<void> _loaded;

  final ProtectionRepository _repo;
  final String _brandDbId;

  Future<void> load() async {
    emit(state.copyWith(status: ProtectionStatus.loading));
    final extraF = _repo.partsGroups();
    final lineupF = _lineup();
    final List<MaintGroup> groups;
    final List<MaintModel> models;
    try {
      (groups, models) = await _repo.settings(strict: true);
    } on LoadFailure {
      if (!isClosed) emit(state.copyWith(status: ProtectionStatus.error));
      return;
    }
    final extra = await extraF;
    final lineup = await lineupF;
    if (isClosed) return;
    final catalog = CarCatalog.build(
      groups: groups,
      models: models,
      brandDbId: _brandDbId,
      extraGroups: extra,
      lineup: lineup,
    );
    if (catalog.lines.isEmpty) {
      emit(state.copyWith(status: ProtectionStatus.error));
      return;
    }
    emit(
      state.copyWith(
        status: ProtectionStatus.ready,
        // One row per line (id = line key), picker order: current models
        // by category, then previous models newest first.
        groups: [
          for (final l in catalog.lines)
            MaintGroup(
              id: l.key,
              brandId: _brandDbId,
              year: l.years.firstOrNull,
              nameAr: l.nameAr,
              nameEn: l.nameEn,
            ),
        ],
        models: models,
        catalog: catalog,
      ),
    );
  }

  Future<List<LineupHint>> _lineup() async {
    try {
      return await loadLineupHints(brandKeyOfDbId(_brandDbId));
    } catch (_) {
      return const [];
    }
  }

  void selectGroup(String? id) => emit(
    state.copyWith(
      groupId: () => id,
      modelId: () => null,
      result: () => null,
      generic: false,
    ),
  );

  Future<void> selectModel(String? id) async {
    emit(state.copyWith(modelId: () => id, result: () => null, generic: false));
    if (id == null) return;
    emit(state.copyWith(servicesLoading: true));
    await _fetchServices(id);
  }

  /// The packages for [id]; a failed load → [ProtectionState.servicesFailed].
  Future<void> _fetchServices(String id) async {
    try {
      final result = await _repo.protectionByModelOrThrow(id, _brandDbId);
      if (isClosed) return;
      emit(state.copyWith(servicesLoading: false, result: () => result));
    } on LoadFailure {
      if (isClosed) return;
      emit(state.copyWith(servicesLoading: false, servicesFailed: true));
    }
  }

  /// «إعادة المحاولة» on the packages (r31 #28).
  Future<void> retryServices() async {
    final id = state.modelId;
    if (state.status == ProtectionStatus.error || id == null) return load();
    emit(state.copyWith(servicesLoading: true));
    await _fetchServices(id);
  }

  /// "لسيارتي" — resolve the catalog straight from a garage car's
  /// productTypeID, skipping the group/model pickers.
  Future<void> selectByProductType(String type, {String? car}) async {
    emit(
      state.copyWith(
        groupId: () => null,
        modelId: () => type,
        carKey: () => car,
        result: () => null,
        servicesLoading: true,
        generic: false,
      ),
    );
    await _fetchServices(type);
  }

  /// A garage car's catalogue, never an empty screen (owner: services are
  /// never hidden for lack of a matching car). In order:
  /// 1. the car's own productTypeID ([type]);
  /// 2. the other trims of the car's line (by group id, else by its name in
  ///    either language — case/spacing/Arabic variants ignored), the car's
  ///    year first, then newest → oldest;
  /// 3. the brand's general catalogue ([showCatalogue], `generic`).
  /// [accept] decides what counts as "has packages"; at most [maxProbes]
  /// existing protection-by-model calls.
  Future<void> selectForCar({
    String? type,
    String? car,
    String? groupId,
    List<String?> names = const [],
    String? year,
    bool Function(ProtectionResult)? accept,
    int maxProbes = 6,
  }) async {
    final ok = accept ?? (ProtectionResult r) => r.services.isNotEmpty;
    emit(
      state.copyWith(
        groupId: () => null,
        modelId: () => (type ?? '').trim().isEmpty ? null : type!.trim(),
        carKey: () => car,
        result: () => null,
        servicesLoading: true,
        generic: false,
      ),
    );
    await _loaded;
    if (isClosed) return;
    bool stale() => state.carKey != car || state.groupId != null;
    final tried = <String>{};
    Future<bool> probe(String id) async {
      if (!tried.add(id) || tried.length > maxProbes) return false;
      final ProtectionResult? r;
      try {
        r = await _repo.protectionByModelOrThrow(id, _brandDbId);
      } on LoadFailure {
        // Couldn't load: say so (retry) instead of falling through to the
        // general catalogue as if this car had no packages.
        if (!isClosed && !stale()) {
          emit(state.copyWith(servicesLoading: false, servicesFailed: true));
        }
        return true;
      }
      if (isClosed || stale()) return true;
      if (r != null && ok(r)) {
        emit(
          state.copyWith(
            modelId: () => id,
            servicesLoading: false,
            result: () => r,
          ),
        );
        return true;
      }
      return false;
    }

    final t = (type ?? '').trim();
    if (t.isNotEmpty && await probe(t)) return;
    final line = state.catalog?.lineFor(groupId: groupId, names: names);
    if (line != null) {
      final y = (year ?? '').trim();
      final c = state.catalog!;
      final ids = [
        if (y.isNotEmpty) ...c.trims(line, year: y).map((m) => m.id),
        ...c.trims(line).map((m) => m.id),
      ].whereType<String>().map((x) => x.trim()).where((x) => x.isNotEmpty);
      for (final id in ids) {
        if (await probe(id)) return;
      }
    }
    if (isClosed || stale()) return;
    await showCatalogue(accept: ok, keepCar: true);
  }

  /// The brand's general catalogue (guest, no car, or a car without
  /// packages): the first line in picker order that has packages, marked
  /// `generic` so the UI shows «من» prices and asks for the car later.
  Future<void> showCatalogue({
    required bool Function(ProtectionResult) accept,
    bool keepCar = false,
  }) async {
    // Marked first: views that auto-select on an empty selection leave a
    // pending general catalogue alone.
    emit(state.copyWith(generic: true));
    await _loaded;
    if (isClosed) return;
    final car = keepCar ? state.carKey : null;
    emit(
      state.copyWith(
        groupId: () => null,
        modelId: () => null,
        carKey: () => car,
        result: () => null,
        servicesLoading: false,
      ),
    );
    await autoSelect(accept: accept);
    if (isClosed) return;
    emit(state.copyWith(generic: true, carKey: () => car));
  }

  /// Store default: the first group/model (in picker order) whose catalogue
  /// passes [accept]. Lexus ES — the first Lexus model — returns floor mats
  /// only, so taking the very first model left Lexus with no packages.
  /// Bounded to [maxProbes] existing protection-by-model calls; falls back
  /// to the first model when none passes.
  Future<void> autoSelect({
    required bool Function(ProtectionResult) accept,
    int maxProbes = 6,
  }) async {
    if (state.groupId != null || state.modelId != null) return;
    // A garage car is resolving (selectForCar): it falls back here itself.
    if (state.servicesLoading) return;
    final candidates = <(String, String)>[];
    // First trim of every line, then (if probes remain) the other trims:
    // a line whose newest trim has no packages still shows its older ones.
    final rest = <(String, String)>[];
    for (final g in state.groups) {
      final opts = state.copyWith(groupId: () => g.id).modelOptions();
      if (g.id == null) continue;
      for (final (i, m) in opts.indexed) {
        if (m.id == null) continue;
        (i == 0 ? candidates : rest).add((g.id!, m.id!));
      }
    }
    candidates.addAll(rest);
    if (candidates.length > maxProbes) {
      candidates.removeRange(maxProbes, candidates.length);
    }
    if (candidates.isEmpty) {
      if (state.groups.isNotEmpty) selectGroup(state.groups.first.id);
      return;
    }
    emit(
      state.copyWith(
        groupId: () => candidates.first.$1,
        modelId: () => candidates.first.$2,
        servicesLoading: true,
      ),
    );
    ProtectionResult? first;
    for (final (gid, mid) in candidates) {
      // Probing a default line (no car picked): lenient by design — a
      // miss just tries the next one (r31 #28).
      final r = await _repo.protectionByModel(mid, _brandDbId);
      if (isClosed) return;
      // The user picked something meanwhile: keep their choice.
      if (state.groupId != candidates.first.$1 ||
          state.modelId != candidates.first.$2) {
        return;
      }
      first ??= r;
      if (r != null && accept(r)) {
        emit(
          state.copyWith(
            groupId: () => gid,
            modelId: () => mid,
            servicesLoading: false,
            result: () => r,
          ),
        );
        return;
      }
    }
    emit(
      state.copyWith(
        groupId: () => candidates.first.$1,
        modelId: () => candidates.first.$2,
        servicesLoading: false,
        result: () => first,
      ),
    );
  }
}
