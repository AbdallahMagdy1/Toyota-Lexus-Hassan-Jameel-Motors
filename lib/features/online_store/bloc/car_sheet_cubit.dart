import 'dart:async' show unawaited;

import '../../../core/utils/localized_media.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../home/domain/home_models.dart';
import '../../vehicles/domain/vehicle_models.dart'
    show EquipmentRow, VehicleColor, VehicleColorImage, VehicleGalleryItem;
import '../../../core/network/load_failure.dart';
import '../data/online_store_repository.dart';
import '../domain/online_store_models.dart';
import '../domain/online_specs.dart';
import '../domain/stock_photos.dart';

/// One car's purchase sheet: loads detail (stock sn) + bank offers +
/// form/reservation settings in parallel; holds the color, bank, method and
/// T&C selections — the website's OnlineDetail + OnlineCheckout in one place.
enum PurchaseMethod { reserve, finance, contact }

enum SheetPage { overview, methods, form, success }

final class CarSheetState extends Equatable {
  const CarSheetState({
    this.loading = true,
    this.loadFailed = false,
    this.detail,
    this.banks = const [],
    this.formSettings = const FormSettings(),
    this.reservationSettings = const ReservationSettings(),
    this.color,
    this.selectedBankId,
    this.method = PurchaseMethod.reserve, // website default
    this.accepted = false,
    this.page = SheetPage.overview,
    this.reference,
    this.orderGuid,
    this.specs = const [],
    this.allSpecs = const [],
    this.specsLoading = true,
    this.palette = const [],
    this.colorImages = const [],
    this.gallery = const [],
    this.carImages,
    this.detailLoaded = false,
    this.photosLoaded = false,
    this.rev = 0,
  });

  /// The stock detail request has answered (with a car, none, or an
  /// error). Only the detail — never the bank offers (~20 s server-side) —
  /// gates what depends on the car's chassis (its real photos).
  final bool detailLoaded;

  /// The colour photos and the model gallery have answered (or failed).
  final bool photosLoaded;

  /// Bumped on every in-place trim switch ([CarSheetCubit.switchTrim]), so
  /// the page always rebuilds onto the new car even when nothing else in
  /// the state differs yet.
  final int rev;

  /// The session car-images feed (real showroom photos per product and
  /// chassis); null while loading. Unavailable → the detail fallback.
  final CarImagesFeed? carImages;

  /// Per-colour car photos (/vehicles/{slug}/color-images).
  final List<VehicleColorImage> colorImages;

  /// The model's photo gallery (/vehicles/{slug}/gallery).
  final List<VehicleGalleryItem> gallery;

  final bool loading;

  /// The purchase settings (deposit, cities, buyer types) could not load
  /// (r31 #28): the buy step must not run on defaults — the CTA retries.
  final bool loadFailed;
  final SliderVehicle? detail; // carries sn for quick reservation
  final List<BankOffer> banks;
  final FormSettings formSettings;
  final ReservationSettings reservationSettings;
  final CarColor? color;
  final String? selectedBankId;
  final PurchaseMethod method;
  final bool accepted;
  final SheetPage page;
  final String? reference; // HJ-… on success
  final String? orderGuid; // deposit OrderGUID → "complete purchase" resume
  /// This trim's equipment rows (website "مواصفات السيارة" source).
  final List<EquipmentRow> specs;

  /// The whole equipments payload (every trim) — Specs trim segment.
  final List<EquipmentRow> allSpecs;
  final bool specsLoading;

  /// Model palette (/vehicles/{slug}/colors) — interior swatch per colorId.
  final List<VehicleColor> palette;

  /// The real stage photo for colour [c]: that colour's car photo, else
  /// the stock car's own photo (detail, by SN), else the card photo.
  /// Null only when the API sent no photo at all.
  String? photoFor(OnlineVehicle vehicle, CarColor? c, String lang) {
    final code = c?.exteriorCode ?? '';
    if (code.isNotEmpty) {
      for (final ci in colorImages) {
        if (ci.colorCode == code && _has(ci.imageUrl)) return ci.imageUrl;
      }
    }
    final d = detail;
    final stock = d == null
        ? null
        : pickLocalizedMedia(d.imageAr, d.imageEn, lang);
    if (_has(stock)) return stock;
    return _has(vehicle.image) ? vehicle.image : null;
  }

  /// Every distinct real photo for the hero gallery, the selected colour's
  /// first: stage photo, the other colours' photos, then the gallery.
  List<String> photos(OnlineVehicle vehicle, String lang) {
    final seen = <String>{};
    final out = <String>[];
    void add(String? u) {
      if (_has(u) && seen.add(u!.trim())) out.add(u.trim());
    }

    add(photoFor(vehicle, color, lang));
    add(vehicle.image);
    final codes = {for (final c in vehicle.uniqueColors) c.exteriorCode};
    for (final ci in colorImages) {
      if (codes.isEmpty || codes.contains(ci.colorCode)) add(ci.imageUrl);
    }
    for (final g in gallery) {
      add(g.image);
    }
    return out;
  }

  /// Real photos of THIS stock car — the car-images set of its product
  /// whose sn is this car's (else the product's shared set); while that
  /// endpoint is missing, the stock detail photos that are not model
  /// photos (stock_photos.dart). Empty → the «صور السيارة الفعلية» empty
  /// state.
  List<String> realPhotos(OnlineVehicle vehicle) {
    final feed = carImages;
    if (feed != null && feed.available) {
      return feed.groupFor(vehicle.productId, detail?.sn)?.images ?? const [];
    }
    return stockRealPhotos(
      detail,
      modelPhotos: [
        vehicle.image,
        for (final ci in colorImages) ci.imageUrl,
        for (final g in gallery) g.image,
      ],
    );
  }

  /// Every real-photo set of this car's product (its own first), for the
  /// viewer's chassis / colour switcher. The fallback has one set.
  List<CarSnGroup> realPhotoSets(OnlineVehicle vehicle) {
    final feed = carImages;
    if (feed != null && feed.available) {
      return feed.orderedFor(vehicle.productId, detail?.sn);
    }
    final own = realPhotos(vehicle);
    return own.isEmpty
        ? const []
        : [CarSnGroup(sn: detail?.sn, images: own)];
  }

  /// The model photos (the hero gallery minus this car's real photos).
  List<String> modelPhotos(OnlineVehicle vehicle, String lang) {
    final real = realPhotos(vehicle).toSet();
    return [
      for (final u in photos(vehicle, lang))
        if (!real.contains(u)) u,
    ];
  }

  static bool _has(String? u) => u != null && u.trim().isNotEmpty;

  /// Interior swatch image of [c] (website: palette match by colorId).
  String? interiorImageFor(CarColor? c) {
    final id = (c?.colorId ?? '').toLowerCase();
    if (id.isEmpty) return null;
    for (final p in palette) {
      if (p.colorId.toLowerCase() == id && (p.interiorImage ?? '').isNotEmpty) {
        return p.interiorImage;
      }
    }
    return null;
  }

  CarSheetState copyWith({
    bool? loading,
    bool? loadFailed,
    SliderVehicle? detail,
    List<BankOffer>? banks,
    FormSettings? formSettings,
    ReservationSettings? reservationSettings,
    CarColor? color,
    String? selectedBankId,
    PurchaseMethod? method,
    bool? accepted,
    SheetPage? page,
    String? reference,
    String? orderGuid,
    List<EquipmentRow>? specs,
    List<EquipmentRow>? allSpecs,
    bool? specsLoading,
    List<VehicleColor>? palette,
    List<VehicleColorImage>? colorImages,
    List<VehicleGalleryItem>? gallery,
    CarImagesFeed? carImages,
    bool? detailLoaded,
    bool? photosLoaded,
  }) => CarSheetState(
    detailLoaded: detailLoaded ?? this.detailLoaded,
    photosLoaded: photosLoaded ?? this.photosLoaded,
    loading: loading ?? this.loading,
    loadFailed: loadFailed ?? this.loadFailed,
    detail: detail ?? this.detail,
    banks: banks ?? this.banks,
    formSettings: formSettings ?? this.formSettings,
    reservationSettings: reservationSettings ?? this.reservationSettings,
    color: color ?? this.color,
    selectedBankId: selectedBankId ?? this.selectedBankId,
    method: method ?? this.method,
    accepted: accepted ?? this.accepted,
    page: page ?? this.page,
    reference: reference ?? this.reference,
    orderGuid: orderGuid ?? this.orderGuid,
    specs: specs ?? this.specs,
    allSpecs: allSpecs ?? this.allSpecs,
    specsLoading: specsLoading ?? this.specsLoading,
    palette: palette ?? this.palette,
    colorImages: colorImages ?? this.colorImages,
    gallery: gallery ?? this.gallery,
    carImages: carImages ?? this.carImages,
    rev: rev,
  );

  @override
  List<Object?> get props => [
    rev,
    loading,
    loadFailed,
    detail,
    banks,
    formSettings,
    reservationSettings,
    color,
    selectedBankId,
    method,
    accepted,
    page,
    reference,
    orderGuid,
    specs,
    allSpecs,
    specsLoading,
    palette,
    colorImages,
    gallery,
    carImages,
    detailLoaded,
    photosLoaded,
  ];
}

final class CarSheetCubit extends Cubit<CarSheetState> {
  CarSheetCubit(this._repo, OnlineVehicle vehicle, {required this.brandKey})
    : _vehicle = vehicle,
      super(
        CarSheetState(
          color: vehicle.uniqueColors.isEmpty
              ? null
              : vehicle.uniqueColors.first,
        ),
      ) {
    _load();
    _loadSpecs();
    _loadPhotos();
    _loadCarImages();
  }

  /// The real showroom photos feed (session-cached in the repository);
  /// unavailable / failed → the detail fallback, never an error.
  Future<void> _loadCarImages() async {
    CarImagesFeed feed;
    try {
      feed = await _repo.carImages();
    } on Object {
      feed = CarImagesFeed.unavailable;
    }
    if (isClosed) return;
    // The feed covers every car, so it stays valid across a trim switch.
    emit(state.copyWith(carImages: feed));
    _recordRealPhotos();
  }

  /// Real photos load on their own; a failure keeps the card photo.
  Future<void> _loadPhotos() async {
    final slug = vehicle.slug;
    final gen = _gen;
    if (slug == null) {
      emit(state.copyWith(photosLoaded: true));
      return;
    }
    try {
      final results = await Future.wait<Object>([
        _repo.colorImages(slug),
        _repo.gallery(slug),
      ]);
      if (isClosed || gen != _gen) return;
      emit(
        state.copyWith(
          colorImages: results[0] as List<VehicleColorImage>,
          gallery: results[1] as List<VehicleGalleryItem>,
          photosLoaded: true,
        ),
      );
      _photosDone = true;
      _recordRealPhotos();
    } on Object {
      // Optional photos: the stage keeps the stock / card photo.
      if (!isClosed && gen == _gen) emit(state.copyWith(photosLoaded: true));
    }
  }

  bool _photosDone = false;

  /// The list card's «صور حقيقية · N» chip reads what this page found
  /// (once the stock detail and the photo sources are in: the car-images
  /// feed, or for its fallback the model photos).
  void _recordRealPhotos() {
    final feed = state.carImages;
    if (state.detail == null || feed == null) return;
    if (!feed.available && !_photosDone) return;
    StockPhotoCounts.record(vehicle.slug, state.realPhotos(vehicle).length);
  }

  final OnlineStoreRepository _repo;
  OnlineVehicle _vehicle;
  final String brandKey;

  /// The car this page shows now — changes in place on [switchTrim].
  OnlineVehicle get vehicle => _vehicle;

  /// Load generation: a response that started for the previous trim is
  /// dropped once the customer switched (no stale price / specs flash).
  int _gen = 0;

  /// Shows sibling trim [other] IN PLACE: same page, same scroll, same
  /// route — only the car's data changes (owner 2026-11-07: «بس الداتا
  /// تتغير»). It used to push a whole new page over this one. What the
  /// list row already carries (name, price, colours, photo) shows at once;
  /// the stock detail, banks, specs and photos reload behind it. The
  /// purchase settings (deposit, cities, buyer types) and the car-images
  /// feed are the same for every trim and are kept.
  void switchTrim(OnlineVehicle other) {
    if (isClosed || other.slug == _vehicle.slug) return;
    _vehicle = other;
    _gen++;
    _photosDone = false;
    final s = state;
    emit(
      CarSheetState(
        rev: s.rev + 1,
        // The list row draws the page; the detail (stock sn) reloads.
        loading: true,
        formSettings: s.formSettings,
        reservationSettings: s.reservationSettings,
        color: other.uniqueColors.isEmpty ? null : other.uniqueColors.first,
        // The customer's bank pick survives when the new car has it too.
        selectedBankId: s.selectedBankId,
        method: s.method,
        page: SheetPage.overview,
        // Same model: keep the photos / palette until this trim's arrive,
        // so the stage never flashes empty.
        palette: s.palette,
        colorImages: s.colorImages,
        gallery: s.gallery,
        photosLoaded: s.photosLoaded,
        carImages: s.carImages,
      ),
    );
    _load();
    _loadSpecs();
    _loadPhotos();
  }

  double get downPayment => state.reservationSettings.forBrand(brandKey);

  /// «إعادة المحاولة» after the purchase settings failed (r31 #28).
  Future<void> retryLoad() {
    emit(state.copyWith(loading: true, loadFailed: false));
    return _load();
  }

  Future<void> _load() async {
    final gen = _gen;
    final vehicle = _vehicle;
    // All four start together. The purchase settings (cities, buyer types,
    // the deposit) are published the moment THEY land — they used to wait
    // for the stock detail and the bank offers too, and a buy form opened
    // in that gap showed empty city / buyer-type pickers (2026-11-14).
    // Background enrichment: the page already draws from the list row.
    final Future<SliderVehicle?> detailF = vehicle.slug != null
        ? _repo.detail(vehicle.slug!)
        : Future<SliderVehicle?>.value(null);
    final enrichment = Future.wait<Object?>([
      detailF,
      // Background enrichment: no banks → no monthly line. With the car,
      // each bank's figures use this car's rate (bank offer, else base).
      _repo.banks(vehicle.minPrice, car: vehicle),
    ]);
    // The stock detail carries the VIN the deposit payment needs: publish it
    // the moment it lands (~0.1 s). It used to wait for the bank offers
    // (~20 s server-side), and «متابعة إلى الدفع» sat waiting for the VIN
    // until the customer went back and tried again (2026-11-14).
    // The real photos (by chassis) need only this answer, not the banks.
    unawaited(detailF.then((d) {
      if (isClosed || gen != _gen) return;
      emit(state.copyWith(
        detail: state.detail == null ? d : null,
        detailLoaded: true,
      ));
      _recordRealPhotos();
    }, onError: (_) {
      if (!isClosed && gen == _gen) {
        emit(state.copyWith(detailLoaded: true));
      }
    }));
    final List<Object?> settings;
    try {
      settings = await Future.wait<Object?>([
        // Primary for the buy step (cities, buyer types, the deposit).
        _repo.formSettings(strict: true),
        _repo.reservationSettings(strict: true),
      ]);
    } on LoadFailure {
      unawaited(enrichment.then((_) {}, onError: (_) {}));
      if (!isClosed && gen == _gen) {
        emit(state.copyWith(loading: false, loadFailed: true));
      }
      return;
    }
    if (isClosed || gen != _gen) {
      unawaited(enrichment.then((_) {}, onError: (_) {}));
      return;
    }
    emit(state.copyWith(
      formSettings: settings[0] as FormSettings,
      reservationSettings: settings[1] as ReservationSettings,
    ));
    final List<Object?> results;
    try {
      results = await enrichment;
    } on LoadFailure {
      if (!isClosed && gen == _gen) {
        emit(state.copyWith(loading: false, loadFailed: true));
      }
      return;
    }
    if (isClosed || gen != _gen) return;
    final banks = results[1] as List<BankOffer>;
    final kept = state.selectedBankId;
    emit(
      state.copyWith(
        loading: false,
        detail: results[0] as SliderVehicle?,
        detailLoaded: true,
        banks: banks,
        // First load: the first bank. After a trim switch: the bank the
        // customer had picked, when this car's list has it.
        selectedBankId: banks.isEmpty
            ? null
            : (kept != null && banks.any((b) => b.bankId == kept)
                ? kept
                : banks.first.bankId),
      ),
    );
    _recordRealPhotos();
  }

  /// Specs load on their own so a slow equipments call never delays the
  /// price/colours/banks the purchase needs.
  Future<void> _loadSpecs() async {
    final gen = _gen;
    final vehicle = _vehicle;
    final slug = vehicle.slug;
    if (slug == null) {
      emit(state.copyWith(specsLoading: false));
      return;
    }
    final results = await Future.wait<Object>([
      _repo.equipments(slug),
      _repo.palette(slug),
    ]);
    if (isClosed || gen != _gen) return;
    final rows = results[0] as List<EquipmentRow>;
    final palette = results[1] as List<VehicleColor>;
    emit(
      state.copyWith(
        specsLoading: false,
        specs: equipmentsForTrim(rows, slug, vehicle.productId),
        allSpecs: rows,
        palette: palette,
      ),
    );
  }

  void selectColor(CarColor c) => emit(state.copyWith(color: c));
  void selectBank(String? bankId) =>
      emit(state.copyWith(selectedBankId: bankId));
  void selectMethod(PurchaseMethod m) => emit(state.copyWith(method: m));
  void toggleAccepted(bool v) => emit(state.copyWith(accepted: v));

  /// Overview NEXT → the "how would you like to buy" page.
  void goToMethods() => emit(state.copyWith(page: SheetPage.methods));

  void continueToForm() {
    if (state.accepted) emit(state.copyWith(page: SheetPage.form));
  }

  /// BuyCar_Method (cash): step 1 has no terms — they are accepted on
  /// step 2 («بياناتك») before the payment.
  void continueToCashDetails() =>
      emit(state.copyWith(page: SheetPage.form));

  void backToOverview() => emit(state.copyWith(page: SheetPage.overview));
  void backToMethods() => emit(state.copyWith(page: SheetPage.methods));
  void showSuccess(String? reference, {String? orderGuid}) => emit(
    state.copyWith(
      page: SheetPage.success,
      reference: reference,
      orderGuid: orderGuid,
    ),
  );
}
