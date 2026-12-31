import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../account/bloc/active_car_cubit.dart' show resolveActiveCar;
import '../../account/domain/account_models.dart';
import '../../../core/network/load_failure.dart';
import '../data/offers_repository.dart';
import '../domain/offer_models.dart';
import '../../../core/analytics/funnel_events.dart';

enum OffersStatus { loading, ready, error }

final class OffersState extends Equatable {
  const OffersState({
    this.status = OffersStatus.loading,
    this.offers = const [],
    this.types = const [],
    this.selectedTypeId,
    this.mineOnly = false,
    this.supportedMap = const [],
  });

  final OffersStatus status;

  /// (offerId → brand/group/type) rows for the «لسيارتك» match, loaded
  /// once with the catalog when the cubit asks for it (home only).
  final List<Map<String, dynamic>> supportedMap;
  final List<SiteOffer> offers;
  final List<OfferType> types;

  /// null = all types (the website's "All" chip).
  final int? selectedTypeId;

  /// The «لسيارتك» chip: only offers covering one of the user's cars.
  /// Ignored when none is matched (guests / no car see everything).
  final bool mineOnly;

  /// Offers live at [now] (started, not ended — Riyadh dates). Every list
  /// reads this, never [offers] directly: an expired or not-yet-started
  /// offer is never shown nor requestable. No clock lives in the state —
  /// screens pass the time (see OfferDayBuilder) and countdowns tick
  /// themselves, so the lists never rebuild every second.
  List<SiteOffer> liveOffers([DateTime? now]) {
    final at = now ?? DateTime.now();
    // An offer the API lists twice shows once (same id) on every surface.
    final ids = <int>{};
    return offers.where((o) => o.isLiveAt(at) && ids.add(o.id)).toList();
  }

  /// Types that actually have visible live offers, in catalog order — each
  /// becomes a section exactly like the website's /offers page. Offers
  /// covering the user's cars ([mine]) sort first inside each section.
  List<(OfferType, List<SiteOffer>)> sections(
    String? wantedDbId, {
    DateTime? now,
    Set<int> mine = const {},
  }) {
    var visible =
        liveOffers(now).where((o) => o.visibleForBrand(wantedDbId)).toList();
    if (mineOnly && mine.isNotEmpty) {
      visible = visible.where((o) => mine.contains(o.id)).toList();
    }
    visible = sortMineFirst(visible, mine);
    final out = <(OfferType, List<SiteOffer>)>[];
    for (final t in types) {
      if (selectedTypeId != null && t.id != selectedTypeId) continue;
      final group = visible.where((o) => o.typeId == t.id).toList();
      if (group.isNotEmpty) out.add((t, group));
    }
    return out;
  }

  OffersState copyWith({
    OffersStatus? status,
    List<SiteOffer>? offers,
    List<OfferType>? types,
    int? Function()? selectedTypeId,
    bool? mineOnly,
    List<Map<String, dynamic>>? supportedMap,
  }) =>
      OffersState(
        status: status ?? this.status,
        offers: offers ?? this.offers,
        types: types ?? this.types,
        selectedTypeId:
            selectedTypeId == null ? this.selectedTypeId : selectedTypeId(),
        mineOnly: mineOnly ?? this.mineOnly,
        supportedMap: supportedMap ?? this.supportedMap,
      );

  @override
  List<Object?> get props =>
      [status, offers, types, selectedTypeId, mineOnly, supportedMap];
}

/// Stable sort: offers covering one of the user's cars first, catalog
/// order otherwise.
List<SiteOffer> sortMineFirst(List<SiteOffer> offers, Set<int> mine) {
  if (mine.isEmpty) return offers;
  return [
    ...offers.where((o) => mine.contains(o.id)),
    ...offers.where((o) => !mine.contains(o.id)),
  ];
}

/// Loads the offers catalog once. No ticking clock: each countdown owns its
/// own timer (OfferCountdown), so state only changes on real data changes.
final class OffersCubit extends Cubit<OffersState> {
  OffersCubit(this._repo, {int? initialTypeId, bool withSupportedMap = false})
      : super(OffersState(selectedTypeId: initialTypeId)) {
    load();
    if (withSupportedMap) {
      _repo.supportedMap().then((rows) {
        if (!isClosed) emit(state.copyWith(supportedMap: rows));
      });
    }
  }

  final OffersRepository _repo;

  Future<void> load() async {
    emit(state.copyWith(status: OffersStatus.loading));
    final List<SiteOffer> offers;
    final List<OfferType> types;
    try {
      (offers, types) = await _repo.all();
    } on LoadFailure {
      if (!isClosed) emit(state.copyWith(status: OffersStatus.error));
      return;
    }
    if (isClosed) return;
    emit(state.copyWith(
        status: OffersStatus.ready, offers: offers, types: types));
  }

  void selectType(int? typeId) =>
      emit(state.copyWith(selectedTypeId: () => typeId));

  void setMineOnly(bool v) => emit(state.copyWith(mineOnly: v));
}

/* ───────────────────────── Offer detail ───────────────────────── */

enum OfferDetailStatus { loading, ready, error }

final class OfferDetailState extends Equatable {
  const OfferDetailState({
    this.status = OfferDetailStatus.loading,
    this.detail,
    this.activePackageId,
    this.selectedVehicle,
    this.myCar,
    this.useMyCar = false,
    this.brandKey = 'toyota',
    this.garageGroupIds = const [],
    this.garageCars = const [],
    this.activeCar,
  });

  /// The user's garage cars (model group, year, trim): the «سياراتي» tag
  /// goes only on the eligible row that is one of them.
  final List<OfferGarageCar> garageCars;

  /// The signed-in user's active garage car for ANY offer type (null for
  /// guests / no car): drives «يشمل سيارتك» / «لا يشمل سيارتك …».
  final GarageCar? activeCar;

  /// The app brand ('toyota' / 'lexus') the eligible cars are scoped to.
  final String brandKey;

  /// Model groups of the user's garage cars (signed in): their models are
  /// listed first among the eligible cars.
  final List<String> garageGroupIds;

  final OfferDetailStatus status;
  final OfferDetail? detail;
  final int? activePackageId;

  /// The supported vehicle picked on the rail — the single source of truth
  /// for the request: the CTA stays disabled until one is chosen (when the
  /// offer lists supported vehicles) and the form payload is built from it.
  final OfferVehicle? selectedVehicle;

  /// Maintenance offers (mockup OfferMaintenance): the signed-in user's
  /// active garage car, and whether the request is for it ("my car") or for
  /// another supported car picked on the rail.
  final GarageCar? myCar;
  final bool useMyCar;

  /// The supported vehicle that covers [myCar] — same model group and a
  /// model year inside the vehicle's range. Null = the offer doesn't cover
  /// the user's car, so the "my car" option isn't offered.
  OfferVehicle? myCarVehicle(String? wantedDbId) =>
      vehicleFor(myCar, wantedDbId);

  /// The supported vehicle covering [car] (same model group, year in the
  /// vehicle's range), null when the offer doesn't cover it.
  OfferVehicle? vehicleFor(GarageCar? car, String? wantedDbId) {
    final group = (car?.productGroupId ?? '').trim();
    if (car == null || group.isEmpty) return null;
    final year = int.tryParse((car.year ?? '').trim());
    for (final v in vehicles(wantedDbId)) {
      if ((v.groupId ?? '').trim() != group) continue;
      final from = v.fromYear ?? 0, to = v.toYear ?? 0;
      if (year != null && from > 1990 && to >= from) {
        if (year >= from && year <= to) return v;
      } else if (year == null ||
          (v.year ?? '').trim().isEmpty ||
          v.year!.trim() == '$year') {
        return v;
      }
    }
    return null;
  }

  /// Eligibility of the user's [activeCar] for this offer: null when there
  /// is no car (guest / empty garage) or the offer lists no vehicles (then
  /// nothing is claimed). [range] = the model years the offer covers for
  /// the car's own model («2018-2024»), null when it covers none of them.
  ({bool covered, String? range})? eligibility(String? wantedDbId) {
    final car = activeCar;
    final list = vehicles(wantedDbId);
    if (car == null || list.isEmpty) return null;
    if ((car.productGroupId ?? '').trim().isEmpty) return null;
    if (vehicleFor(car, wantedDbId) != null) {
      return (covered: true, range: null);
    }
    final group = car.productGroupId!.trim();
    final years = <int>[];
    for (final v in list.where((v) => (v.groupId ?? '').trim() == group)) {
      final from = v.fromYear ?? 0, to = v.toYear ?? 0;
      if (from > 1990 && to >= from) {
        years..add(from)..add(to);
      } else if (int.tryParse((v.year ?? '').trim()) case final y?) {
        years.add(y);
      }
    }
    if (years.isEmpty) return (covered: false, range: null);
    years.sort();
    final range = years.first == years.last
        ? '${years.first}'
        : '${years.first}-${years.last}';
    return (covered: false, range: range);
  }

  /// Vehicles filtered by active package + brand, like the website detail page.
  List<OfferVehicle> vehicles(String? wantedDbId) {
    var list = detail?.supportedVehicles ?? const <OfferVehicle>[];
    if (activePackageId != null) {
      // A row tied to no package (packageId absent / 0) is eligible under
      // every package: only a row of ANOTHER package is filtered out.
      list = list
          .where((v) => (v.packageId ?? 0) == 0 || v.packageId == activePackageId)
          .toList();
    }
    if (wantedDbId != null) {
      // Strict (owner: no Toyota in Lexus): an unbranded vehicle counts as
      // Toyota unless its own names say Lexus («Lexus ES» with no brandId
      // is a Lexus car); none left → the sheet's empty state.
      list = list.where((v) {
        final b = (v.brandId ?? '').trim();
        if (b.isNotEmpty) return b == wantedDbId;
        final named = offerVehicleBrand(v);
        return named == null ? wantedDbId == '1' : named == (wantedDbId == '2' ? 'lexus' : 'toyota');
      }).toList();
    }
    // Owner W11: brand-scoped, deduped, grouped by model (garage models
    // first, newest years first).
    return arrangeOfferVehicles(list,
        brandKey: brandKey, garageGroupIds: garageGroupIds);
  }

  OfferDetailState copyWith({
    OfferDetailStatus? status,
    OfferDetail? detail,
    int? Function()? activePackageId,
    OfferVehicle? Function()? selectedVehicle,
    GarageCar? Function()? myCar,
    bool? useMyCar,
    List<String>? garageGroupIds,
    List<OfferGarageCar>? garageCars,
    GarageCar? activeCar,
  }) =>
      OfferDetailState(
        status: status ?? this.status,
        detail: detail ?? this.detail,
        activePackageId:
            activePackageId == null ? this.activePackageId : activePackageId(),
        selectedVehicle:
            selectedVehicle == null ? this.selectedVehicle : selectedVehicle(),
        myCar: myCar == null ? this.myCar : myCar(),
        useMyCar: useMyCar ?? this.useMyCar,
        brandKey: brandKey,
        garageGroupIds: garageGroupIds ?? this.garageGroupIds,
        garageCars: garageCars ?? this.garageCars,
        activeCar: activeCar ?? this.activeCar,
      );

  @override
  List<Object?> get props =>
      [status, detail, activePackageId, selectedVehicle, myCar, useMyCar,
        brandKey, garageGroupIds, garageCars, activeCar];
}

final class OfferDetailCubit extends Cubit<OfferDetailState> {
  OfferDetailCubit(
    this._repo,
    String slug, {
    Future<List<GarageCar>> Function()? garage,
    List<GarageCar>? cachedGarage,
    String brandKey = 'toyota',
    String? activeVin,
    Future<List<({String? id, String? brandId, String? nameAr, String? nameEn})>>
            Function()?
        modelCatalog,
  })  : _garage = garage,
        _cachedGarage = cachedGarage,
        _modelCatalog = modelCatalog,
        _brandKey = brandKey,
        _activeVin = activeVin,
        super(OfferDetailState(brandKey: brandKey)) {
    _load(slug);
  }

  final OffersRepository _repo;
  final Future<List<GarageCar>> Function()? _garage;

  /// The garage the home screen already holds — the user's car is known on
  /// the very first frame, so the sheet never flashes the trim picker.
  final List<GarageCar>? _cachedGarage;
  final String _brandKey;
  final String? _activeVin;
  final Future<List<({String? id, String? brandId, String? nameAr, String? nameEn})>>
          Function()?
      _modelCatalog;

  /// Latin-only vehicle names («Aurion») get the catalogue's Arabic name.
  /// Shown first, then refined: the sheet never waits on the catalogue.
  Future<void> _arabicNames() async {
    final d = state.detail;
    final load = _modelCatalog;
    if (d == null || load == null) return;
    if (!d.supportedVehicles.any((v) => v.lacksArabicName)) return;
    final List<({String? id, String? brandId, String? nameAr, String? nameEn})>
        groups;
    try {
      groups = await load();
    } catch (_) {
      return;
    }
    if (isClosed || groups.isEmpty) return;
    final named = withCatalogArabicNames(d.supportedVehicles, groups);
    final sel = state.selectedVehicle;
    emit(state.copyWith(
      detail: d.withVehicles(named),
      selectedVehicle: sel == null
          ? null
          : () => withCatalogArabicNames([sel], groups).first,
    ));
  }

  Future<void> _load(String slug) async {
    // The garage loads alongside the offer (not after it) unless the home
    // screen already holds it.
    final cached = _cachedGarage;
    final hasCache = cached != null && cached.isNotEmpty;
    final garageF = hasCache || _garage == null ? null : _garage();
    final d = await _repo.detail(slug);
    if (isClosed) return;
    if (d == null) {
      emit(state.copyWith(status: OfferDetailStatus.error));
      return;
    }
    FunnelEvents.offerView(id: d.offer.id, type: d.offer.typeNameEn);
    // Maintenance offers open on the user's own car («لسيارتي» + its card)
    // in the FIRST ready frame: no trim picker flashing before it.
    GarageCar? car;
    var late = false;
    if (d.isMaintenanceOffer) {
      if (hasCache) {
        car = resolveActiveCar(cached, _brandKey, _activeVin);
      } else if (garageF != null) {
        try {
          car = resolveActiveCar(
            await garageF.timeout(const Duration(seconds: 2)),
            _brandKey,
            _activeVin,
          );
        } on TimeoutException {
          late = true; // slow network: show the offer, add the car after
        } catch (_) {}
        if (isClosed) return;
      }
    }
    emit(OfferDetailState(
      status: OfferDetailStatus.ready,
      detail: d,
      activePackageId:
          d.packages.isNotEmpty ? d.orderedPackages.first.id : null,
      myCar: car,
      useMyCar: car != null,
      brandKey: _brandKey,
      garageGroupIds: _groupIds(cached ?? const []),
      garageCars: _garageCars(cached ?? const []),
      activeCar: car ??
          (hasCache ? resolveActiveCar(cached, _brandKey, _activeVin) : null),
    ));
    unawaited(_arabicNames());
    if (garageF != null && (late || d.supportedVehicles.isNotEmpty)) {
      List<GarageCar> cars;
      try {
        cars = await garageF;
      } catch (_) {
        return; // no garage → the eligible cars keep their own order
      }
      if (isClosed) return;
      // Late maintenance car (slow network): add it unless one is set.
      final c = late && state.myCar == null
          ? resolveActiveCar(cars, _brandKey, _activeVin)
          : null;
      emit(state.copyWith(
        activeCar: state.activeCar ??
            resolveActiveCar(cars, _brandKey, _activeVin),
        garageGroupIds: _groupIds(cars),
        garageCars: _garageCars(cars),
        myCar: c == null ? null : () => c,
        useMyCar: c == null ? null : true,
      ));
    }
  }

  /// Model groups of the garage cars — their models list first among the
  /// eligible cars.
  static List<String> _groupIds(List<GarageCar> cars) => [
        for (final c in cars)
          if ((c.productGroupId ?? '').trim().isNotEmpty)
            c.productGroupId!.trim(),
      ];

  static List<OfferGarageCar> _garageCars(List<GarageCar> cars) => [
        for (final c in cars)
          if ((c.productGroupId ?? '').trim().isNotEmpty)
            (groupId: c.productGroupId!.trim(), year: c.year, typeId: c.type),
      ];

  /// The "my car / another car" switch.
  void setUseMyCar(bool v) => emit(state.copyWith(useMyCar: v));

  void selectPackage(int? id) {
    // Switching packages re-filters the rail; drop a selection that is no
    // longer visible so the CTA can't submit a hidden vehicle.
    final v = state.selectedVehicle;
    final drop = v != null &&
        id != null &&
        (v.packageId ?? 0) != 0 &&
        v.packageId != id;
    emit(state.copyWith(
      activePackageId: () => id,
      selectedVehicle: drop ? () => null : null,
    ));
  }

  /// Rail tap — exactly one supported vehicle selected at a time.
  void selectVehicle(OfferVehicle v) =>
      emit(state.copyWith(selectedVehicle: () => v));
}
