import '../../../shared/layout/text_lines.dart';
import '../../../core/theme/app_palette.dart';
import 'dart:async';
import '../../../shared/layout/fold_posture.dart' show BookStartPane;
import '../../../core/utils/motion.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../shared/car_picker/car_catalog.dart';
import '../../../shared/car_picker/car_picker_sheet.dart';

import '../../../core/config/feature_flags.dart';
import '../../../core/di/injector.dart';
import '../../parts/bloc/parts_cart_cubit.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/load_failure.dart';
import '../../../shared/widgets/segment_style.dart';
import '../../../shared/widgets/app_states.dart' show AppErrorState;
import '../../../shared/widgets/offline_state.dart' show OfflineAwareError;
import '../../../core/utils/in_flight.dart';
import '../../../core/utils/digits.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/ltr_input.dart' show ThousandsFormatter, ungroupDigits;
import '../../../core/utils/bidi.dart' show bidiJoin, groupThousands;
import '../../../shared/widgets/time_pills.dart';
import '../../../shared/widgets/app_dropdown.dart';
import '../../../shared/widgets/auth_text_field.dart' show authLineStrong;
import '../../../shared/widgets/availability_calendar.dart';
import '../../../shared/widgets/back_header.dart';
import '../../../shared/layout/fold_layout.dart';
import '../../../shared/navigation/sheet_routes.dart'
    show SheetHandle, showHeroBottomSheet;
import '../../../shared/navigation/shell_nav.dart';
import '../../../shared/navigation/bottom_nav.dart'
    show AppBottomNav, AppSideNav;
import '../../../shared/widgets/side_safe_area.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/domain/app_user.dart';
import '../../home/presentation/widgets/home_bits.dart';
import '../../protection/data/protection_repository.dart';
import '../../protection/domain/protection_models.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../../settings/bloc/theme_cubit.dart';
import '../data/account_repository.dart';
import '../domain/account_models.dart';
import '../domain/booking_rules.dart';
import '../domain/guest_due_service.dart';
import '../../../core/config/feature_switches.dart';
import '../../../shared/motion/check_draw.dart';
import '../../../shared/motion/motion_tokens.dart';
import 'booking_handover.dart';
import 'widgets/guest_due_hint.dart';
import 'success_actions.dart';
import 'booking_done_details.dart';
import '../../../shared/contact/contact_links.dart' show callNumber;
import 'package:go_router/go_router.dart';
import '../../../shared/navigation/sheet_exit.dart';
import '../../../app/router/routes.dart';
import '../../../shared/widgets/car_image_fallback.dart';
import '../../../shared/widgets/copyable_value.dart';
import '../../../shared/widgets/app_media.dart';
import '../../../core/format/app_dates.dart';
import '../../../core/format/app_numbers.dart';
import '../../../core/design/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/utils/arabic_search.dart';
import '../../../core/analytics/analytics.dart';

/// "حجز صيانة" — the website BookingCard's exact 3 steps, mobile-native:
///   1 الخدمة (main services → PM packages priced by ModelCode / sub-services)
///   2 بيانات السيارة (حجز لإحدى سياراتي ← الجراج | حجز لسيارة أخرى ← cascade)
///   3 الموعد وبيانات التواصل (available-days calendar + live hour grid)
/// Submit follows the website payload verbatim (leaf serviceId, note
/// composition, userId = CustID) → App_ServiceRequestAdd.
///
/// [note] prefills the existing free-text notes field (sent in the
/// request's `note`, payload shape unchanged) — e.g. a recall's campaign
/// code. [onBooked] gets the booked visit date once the request succeeds.
void showMaintenanceBookingSheet(
  BuildContext context, {
  GarageCar? car,
  String? note,
  ValueChanged<DateTime>? onBooked,
}) {
  final lang = sl<LocaleCubit>().state.languageCode;
  final brandKey = sl<ThemeCubit>().state.brandKey;
  // MOTION_V49 #16: set once the booking is confirmed; when the sheet
  // closes, Home refetches and its reminder card fades in (250 ms).
  var confirmed = false;
  // Mockup Booking1/Booking2/iPad_Booking: a full page (back + centred
  // title), not a sheet — the flow is long and the footer stays pinned.
  // Beside the compact rail on a phone-width page (Duo_Inner_Booking)
  // the page stays beside the rail too.
  final besideRail =
      ShellNav.besideCompactNav(context) &&
      appLayoutOf(context) == AppLayout.phone;
  // Duo_Cover_Booking: a phone window whose navigation lives in a side
  // system column opens the flow as a sheet (grabber, compact header).
  final coverSheet =
      !besideRail &&
      appLayoutOf(context) == AppLayout.phone &&
      SideSafeArea.navColumnOf(context) != null;
  Widget page(BuildContext _) => BlocProvider(
            create: (_) => _BookingCubit(
              repo: ProtectionRepository(sl<ApiClient>()),
              account: AccountRepository(sl<ApiClient>()),
              preselected: car,
              initialNote: note,
              user: sl<AuthBloc>().state.user,
              lang: lang,
              lockedBrand: brandKey == 'lexus' ? '2' : '1',
            ),
            child: BlocListener<_BookingCubit, _BookingState>(
              listenWhen: (a, b) => a.phase != b.phase,
              listener: (_, s) {
                if (s.phase == _Phase.done) {
                  confirmed = true;
                  if (s.date case final d?) onBooked?.call(d);
                }
              },
              child: coverSheet
                  // Duo_Cover_Booking: the grabber 12 pt under the window
                  // top — the status block sits in the side column, so
                  // the sheet does not pad for the top inset.
                  ? Builder(
                      builder: (context) => MediaQuery.removePadding(
                        context: context,
                        removeTop: true,
                        child: const _SheetScope(child: _BookingView()),
                      ),
                    )
                  : const _BookingView(),
            ),
          );
  // Side navigation lights الرئيسية while the booking is open.
  AppBottomNav.bookingOpen.value++;
  final Future<void> opened = coverSheet
      // Duo_Cover_Booking: the sheet reaches the window top (the status
      // block lives in the side column), no scrim strip above it.
      ? showHeroBottomSheet<void>(context, heightFactor: 1, builder: page)
      : Navigator.of(
          context,
          rootNavigator: !appLayoutOf(context).hasSideNav && !besideRail,
        ).push<void>(
          // Book posture: the start pane only, never across the crease.
          MaterialPageRoute(builder: (c) => BookStartPane(child: page(c))),
        );
  opened.whenComplete(() => AppBottomNav.bookingOpen.value--).ignore();
  opened.then((_) {
        if (confirmed) {
          BookingHandover.notifyConfirmed();
          // MOTION_V49 #16: «تم» lands a registered user on Home, where the new
          // booking's reminder card fades in — unless they already left for
          // Orders («تعديل أو إلغاء») or are on Home.
          final router = sl<GoRouter>();
          final top =
              router
                  .routerDelegate
                  .currentConfiguration
                  .lastOrNull
                  ?.matchedLocation ??
              '';
          if (sl<AuthBloc>().state.status == AuthStatus.authenticated &&
              top != Routes.home &&
              !top.startsWith(Routes.tracking)) {
            router.go(Routes.home);
          }
        }
      }, onError: (Object _) {});
}

enum _Phase { editing, busy, done, failed }

/// Marks the booking opened as a sheet (Duo_Cover_Booking): grabber +
/// one-row header, compact branch row, the slot in the CTA.
final class _SheetScope extends InheritedWidget {
  const _SheetScope({required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SheetScope>() != null;

  @override
  bool updateShouldNotify(_SheetScope oldWidget) => false;
}

final class _BookingState extends Equatable {
  const _BookingState({
    this.step = 1,
    this.phase = _Phase.editing,
    // step 1 — main service picked by INDEX (legacy data shares one GUID
    // across several services), then sub1 drill, then PM km packages.
    this.services = const [],
    this.serviceIndex,
    this.sub1 = const [],
    this.sub1Loading = false,
    this.sub1Id,
    this.packages = const [],
    this.packagesLoading = false,
    this.packageId,
    // step 2
    this.garage = const [],
    this.mine = true,
    this.myCarIndex = 0,
    this.groups = const [],
    this.models = const [],
    this.year,
    this.groupId,
    this.modelId,
    // step 3
    this.branches = const [],
    this.branchId,
    this.date,
    this.hours = const [],
    this.hoursLoading = false,
    this.hoursFailed = false,
    this.loadFailed = false,
    this.hour,
    this.error = false,
    this.bookingId,
    this.nextPm,
    this.slotTaken = false,
    this.hourNotAllowed = false,
  });

  /// The server refused the slot as already booked («slot-taken»): the
  /// failure names it and the time list reloads.
  final bool slotTaken;

  /// The server refused the time as outside the work hours or after the
  /// service's last booking hour (dashboard mig 1134,
  /// «booking_hour_not_allowed»): the failure names it, the time is
  /// cleared and the list reloads for the chosen service.
  final bool hourNotAllowed;

  /// The preset car's next maintenance (App_Vehicle_NextPM) — names the
  /// periodic row («صيانة 45,000 كم · مستحقة الآن») when known.
  final NextPm? nextPm;

  final int step;
  final _Phase phase;
  final List<Map<String, dynamic>> services;
  final int? serviceIndex;
  final List<Map<String, dynamic>> sub1;
  final bool sub1Loading;
  final String? sub1Id;
  final List<Map<String, dynamic>> packages;
  final bool packagesLoading;
  final String? packageId;

  Map<String, dynamic>? get mainService =>
      serviceIndex == null ? null : services.elementAtOrNull(serviceIndex!);

  final List<GarageCar> garage;
  final bool mine;
  final int myCarIndex;
  final List<MaintGroup> groups;
  final List<MaintModel> models;
  final String? year;
  final String? groupId;
  final String? modelId;

  final List<MaintBranch> branches;
  final String? branchId;
  final DateTime? date;
  final List<String> hours;
  final bool hoursLoading;

  /// The hours request failed (not "the day is full") → retry row.
  final bool hoursFailed;

  /// A catalogue the open step needs (services, cars, branches, sub
  /// services, packages) could not load (r31 #28): the step shows error +
  /// retry instead of empty pickers.
  final bool loadFailed;
  final String? hour;
  final bool error;
  final String? bookingId;

  GarageCar? get myCar => garage.elementAtOrNull(myCarIndex);

  _BookingState copyWith({
    int? step,
    _Phase? phase,
    List<Map<String, dynamic>>? services,
    int? Function()? serviceIndex,
    List<Map<String, dynamic>>? sub1,
    bool? sub1Loading,
    String? Function()? sub1Id,
    List<Map<String, dynamic>>? packages,
    bool? packagesLoading,
    String? Function()? packageId,
    List<GarageCar>? garage,
    bool? mine,
    int? myCarIndex,
    List<MaintGroup>? groups,
    List<MaintModel>? models,
    String? Function()? year,
    String? Function()? groupId,
    String? Function()? modelId,
    List<MaintBranch>? branches,
    String? Function()? branchId,
    DateTime? Function()? date,
    List<String>? hours,
    bool? hoursLoading,
    bool? hoursFailed,
    bool? loadFailed,
    String? Function()? hour,
    bool? error,
    String? Function()? bookingId,
    NextPm? Function()? nextPm,
    bool? slotTaken,
    bool? hourNotAllowed,
  }) => _BookingState(
    slotTaken: slotTaken ?? this.slotTaken,
    hourNotAllowed: hourNotAllowed ?? this.hourNotAllowed,
    step: step ?? this.step,
    phase: phase ?? this.phase,
    services: services ?? this.services,
    serviceIndex: serviceIndex == null ? this.serviceIndex : serviceIndex(),
    sub1: sub1 ?? this.sub1,
    sub1Loading: sub1Loading ?? this.sub1Loading,
    sub1Id: sub1Id == null ? this.sub1Id : sub1Id(),
    packages: packages ?? this.packages,
    packagesLoading: packagesLoading ?? this.packagesLoading,
    packageId: packageId == null ? this.packageId : packageId(),
    garage: garage ?? this.garage,
    mine: mine ?? this.mine,
    myCarIndex: myCarIndex ?? this.myCarIndex,
    groups: groups ?? this.groups,
    models: models ?? this.models,
    year: year == null ? this.year : year(),
    groupId: groupId == null ? this.groupId : groupId(),
    modelId: modelId == null ? this.modelId : modelId(),
    branches: branches ?? this.branches,
    branchId: branchId == null ? this.branchId : branchId(),
    date: date == null ? this.date : date(),
    hours: hours ?? this.hours,
    hoursLoading: hoursLoading ?? this.hoursLoading,
    hoursFailed: hoursFailed ?? this.hoursFailed,
    loadFailed: loadFailed ?? this.loadFailed,
    hour: hour == null ? this.hour : hour(),
    error: error ?? this.error,
    bookingId: bookingId == null ? this.bookingId : bookingId(),
    nextPm: nextPm == null ? this.nextPm : nextPm(),
  );

  @override
  List<Object?> get props => [
    nextPm,
    step,
    phase,
    services,
    serviceIndex,
    sub1,
    sub1Loading,
    sub1Id,
    packages,
    packagesLoading,
    packageId,
    garage,
    mine,
    myCarIndex,
    groups,
    models,
    year,
    groupId,
    modelId,
    branches,
    branchId,
    date,
    hours,
    hoursLoading,
    hoursFailed,
    loadFailed,
    hour,
    error,
    bookingId,
    slotTaken,
    hourNotAllowed,
  ];
}

final class _BookingCubit extends Cubit<_BookingState> {
  _BookingCubit({
    required ProtectionRepository repo,
    required AccountRepository account,
    required this.user,
    required String lang,
    required this.lockedBrand,
    GarageCar? preselected,
    String? initialNote,
  }) : _repo = repo,
       _account = account,
       // Board BookingCar → Booking1 → Booking2: a guest enters the car
       // first (no step card), then the service and the time («الخطوة 1
       // / 2 من 2»).
       carFirst = user == null && preselected == null,
       super(
         _BookingState(step: user == null && preselected == null ? 2 : 1),
       ) {
    phone.text = user?.phone ?? '';
    if ((initialNote ?? '').trim().isNotEmpty) note.text = initialNote!.trim();
    firstName.text =
        (lang == 'ar'
            ? user?.firstNameAr ?? user?.firstNameEn
            : user?.firstNameEn ?? user?.firstNameAr) ??
        '';
    lastName.text =
        (lang == 'ar'
            ? user?.lastNameAr ?? user?.lastNameEn
            : user?.lastNameEn ?? user?.lastNameAr) ??
        '';
    _preselected = preselected;
    _load(preselected);
    Analytics.track('booking_start', {
      'signedIn': user != null,
      'carPreset': preselected != null,
    });
    // BookingCar (FeatureFlags.guestDueService): the typed odometer names
    // the due service for another car / a guest. Off → no listener.
    if (FeatureSwitches.guestDueService) meter.addListener(_estimateGuestDue);
  }

  /// The garage car's NextPM and the typed-odometer estimate
  /// (FeatureFlags.guestDueService), so «my car» / «another car» each name
  /// their own due service.
  NextPm? _garagePm;
  NextPm? _guestPm;
  late final GuestDueEstimator _guestDue = GuestDueEstimator(
    (code, km) => _account.nextPmEstimate(modelCode: code, km: km),
  );

  void _estimateGuestDue() {
    if (state.mine) return;
    _guestDue.update(_anotherModel()?.modelCode, meter.text, (pm) {
      if (isClosed) return;
      _guestPm = pm;
      if (state.mine) return;
      emit(state.copyWith(nextPm: () => pm));
      _pickDuePackage();
    });
  }

  final ProtectionRepository _repo;
  final AccountRepository _account;
  final AppUser? user;
  final String lockedBrand;

  /// Guest flow: car (2) → service (1) → time (3).
  final bool carFirst;

  /// Completes once the car catalogue (years / cars / models) is in state.
  final Completer<void> _catalog = Completer<void>();
  Future<void> get catalogReady => _catalog.future;

  final firstName = TextEditingController();
  final lastName = TextEditingController();
  final phone = TextEditingController();
  final meter = TextEditingController();
  final note = TextEditingController();

  GarageCar? _preselected;

  /// «إعادة المحاولة» on a step whose catalogue failed (r31 #28).
  Future<void> retryLoad() async {
    emit(state.copyWith(loadFailed: false));
    if (state.services.isEmpty || state.branches.isEmpty) {
      return _load(_preselected);
    }
    final i = state.serviceIndex;
    if (i != null) return selectService(i);
  }

  Future<void> _load(GarageCar? preselected) async {
    try {
      await _loadOrThrow(preselected);
    } on LoadFailure {
      if (!isClosed) emit(state.copyWith(loadFailed: true));
      if (!_catalog.isCompleted) _catalog.complete();
    }
  }

  Future<void> _loadOrThrow(GarageCar? preselected) async {
    // All four catalogs in PARALLEL — the old sequential chain left step 1
    // blank for 4 round-trips.
    final servicesF = _repo.mainServices(strict: true);
    final rulesF = _repo.bookingRules();
    final branchesF = _repo.branches(strict: true);
    final settingsF = _repo.settings(strict: true);
    // Each is awaited below; a failure there must not also surface as an
    // unhandled error from the ones not awaited yet.
    for (final f in <Future<Object?>>[servicesF, branchesF, settingsF]) {
      f.ignore();
    }
    // The car step's pickers must not wait for branches + garage too: the
    // catalogue lands in state the moment it arrives (it was the 1–2 s of
    // «dead» taps on the year/car fields).
    unawaited(
      settingsF.then(
        (r) {
          if (!isClosed) {
            emit(
              state.copyWith(
                groups: _catalogGroups(r.$1, r.$2),
                models: r.$2,
              ),
            );
          }
          if (!_catalog.isCompleted) _catalog.complete();
        },
        onError: (Object _) {
          if (!_catalog.isCompleted) _catalog.complete();
        },
      ),
    );
    final garageF = user == null
        ? Future.value(const <GarageCar>[])
        : _account.garage(user!.userId);

    // Paint the service tiles the moment they arrive — in the fixed
    // display order (صيانة عامة → دورية → سمكرة ودهان → فحص), stable so
    // equal ranks keep the API order.
    final services = [...await servicesF];
    rules = await rulesF;
    if (isClosed) return;
    final indexed = services.asMap().entries.toList()
      ..sort((a, b) {
        final r = _serviceRank(a.value) - _serviceRank(b.value);
        return r != 0 ? r : a.key - b.key;
      });
    emit(state.copyWith(services: [for (final e in indexed) e.value]));

    final branches = await branchesF;
    final (groups, models) = await settingsF;
    // Like the website: "my vehicle" mode needs a car of this site brand.
    final garage = (await garageF)
        .where((c) => c.brandDbId == lockedBrand)
        .toList();
    if (isClosed) return;
    var myIndex = 0;
    if (preselected != null) {
      final i = garage.indexWhere((c) => c.vin == preselected.vin);
      if (i >= 0) myIndex = i;
    }
    emit(
      state.copyWith(
        branches: branches,
        groups: _catalogGroups(groups, models),
        models: models,
        garage: garage,
        mine: garage.isNotEmpty,
        myCarIndex: myIndex,
        branchId: () => branches.length == 1 ? branches.first.id : null,
      ),
    );
    final car = garage.elementAtOrNull(myIndex);
    // The default branch: where this car was last serviced, else the
    // branch of the user's last booking — never an arbitrary first one.
    unawaited(_preselectBranch(branches, car));
    if (car?.meterReading != null) meter.text = groupThousands('${car!.meterReading}');
    // Board Booking1: with my car preset, the periodic package is picked
    // and named after the car's next service.
    // Owner decision (best practice): a known car — launched from a car /
    // offer / next-maintenance context, or the user's only car — with its
    // due service opens straight on the appointment step; car + service
    // stay an editable summary there (boards AS_Book1 / AS_Book_Days).
    if ((preselected != null || (user != null && garage.length == 1)) &&
        garage.isNotEmpty) {
      final pi = state.services.indexWhere(
        (m) => _isPeriodic(_name(m)) || _isPeriodic(_name(m, 'nameEn')),
      );
      if (pi >= 0 && state.serviceIndex == null) {
        unawaited(
          selectService(pi).then((_) {
            if (!isClosed && state.step == 1 && _step1Ok() && _step2Ok()) {
              emit(state.copyWith(step: 3, error: false));
            }
          }),
        );
      }
      if (car != null &&
          (car.vin ?? '').isNotEmpty &&
          (car.modelCode ?? '').trim().isNotEmpty) {
        final pm = await _account.nextPm(
          vin: car.vin!,
          modelCode: car.modelCode!.trim(),
          userId: user?.userId,
        );
        if (isClosed) return;
        if (pm?.nextPmkm != null) {
          _garagePm = pm;
          emit(state.copyWith(nextPm: () => pm));
          _pickDuePackage();
        }
      }
    }
  }

  /// Main-service order (board Booking1): دورية → عامة/فحص → سمكرة ودهان.
  static int _serviceRank(Map<String, dynamic> s) {
    final n = '${s['nameAr'] ?? ''} ${s['nameEn'] ?? ''}'.toLowerCase();
    // Board Booking1: the due periodic package leads, then repair, then
    // body & paint.
    if (n.contains('دورية') || n.contains('periodic')) return -1;
    if (n.contains('عامة') || n.contains('general')) return 0;
    if (n.contains('سمكرة') ||
        n.contains('دهان') ||
        n.contains('paint') ||
        n.contains('body')) {
      return 2;
    }
    // «فحص وإصلاح» is the repair row (board Booking1: «صِف المشكلة،
    // ويقدّر الفني التكلفة قبل البدء»), not the inspection one.
    if (n.contains('إصلاح') || n.contains('repair')) return 0;
    if (n.contains('فحص') || n.contains('inspect') || n.contains('diagnos')) {
      return 1;
    }
    return 4;
  }

  /* step 1 — website drill: main → sub1 → (periodic → km packages). */
  static bool _isPeriodic(String? name) {
    final n = (name ?? '').toLowerCase();
    return n.contains('دورية') || n.contains('periodic');
  }

  static String? _name(Map<String, dynamic>? m, [String key = 'nameAr']) =>
      m?[key]?.toString() ?? m?['nameEn']?.toString();

  Future<void> selectService(int index) async {
    final main = state.services.elementAtOrNull(index);
    if (main == null) return;
    // A day the new service can't be booked for (today, for anything but
    // the rule's same-day services) is dropped with its hours.
    final first = rules.firstDay([
      main['nameAr']?.toString(),
      main['nameEn']?.toString(),
    ]);
    if (state.date != null && state.date!.isBefore(first)) {
      emit(state.copyWith(date: () => null, hour: () => null, hours: const []));
    }
    _pickedSub1 = null;
    emit(
      state.copyWith(
        serviceIndex: () => index,
        sub1: const [],
        sub1Id: () => null,
        packages: const [],
        packageId: () => null,
        error: false,
      ),
    );
    unawaited(_refreshHours());

    // Main service already IS periodic → straight to the km packages.
    if (_isPeriodic(_name(main))) {
      await _loadPackages(main['id']?.toString());
      return;
    }

    emit(state.copyWith(sub1Loading: true));
    final List<Map<String, dynamic>> sub1;
    try {
      sub1 = await _repo.subServices1(
        main['id']?.toString() ?? '',
        strict: true,
      );
    } on LoadFailure {
      if (!isClosed) {
        emit(state.copyWith(sub1Loading: false, loadFailed: true));
      }
      return;
    }
    if (isClosed) return;
    emit(state.copyWith(sub1: sub1, sub1Loading: false));

    // Auto-resolve: when a sub matches the main service by name (فحص/عامة —
    // the legacy data shares one GUID across mains) or there's only one,
    // select it AND hide the list entirely: those services have no real
    // sub-choice for the customer. سمكرة ودهان (no name match) keeps the
    // visible sub picker.
    Map<String, dynamic>? preselect;
    if (sub1.length == 1) {
      preselect = sub1.first;
    } else {
      preselect = sub1
          .where((s) => _name(s) != null && _name(main) == _name(s))
          .firstOrNull;
    }
    if (preselect != null) {
      emit(state.copyWith(sub1: const []));
      await selectSub1(preselect['id']?.toString(), sub: preselect);
    }
  }

  Map<String, dynamic>? _sub1ById(String id) =>
      state.sub1.where((s) => s['id']?.toString() == id).firstOrNull;

  Future<void> selectSub1(String? id, {Map<String, dynamic>? sub}) async {
    sub ??= id == null ? null : _sub1ById(id);
    // Kept apart: an auto-resolved sub hides the list (sub1 emptied), but
    // its name still tells periodic from other services (mig 1134).
    _pickedSub1 = id == null ? null : sub;
    emit(
      state.copyWith(
        sub1Id: () => id,
        packages: const [],
        packageId: () => null,
      ),
    );
    unawaited(_refreshHours());
    if (id == null) return;
    if (_isPeriodic(_name(sub))) {
      // km catalog is keyed on the MAIN service id (website behavior).
      await _loadPackages(state.mainService?['id']?.toString());
    }
  }

  Future<void> _loadPackages(String? mainId) async {
    if (mainId == null) return;
    emit(state.copyWith(packagesLoading: true));
    // THIS car's schedule first, the full catalog only as a fallback. The
    // website loads the km list without a model code, which is why the sheet
    // used to show all 22 generic packages (1000…70000 km) instead of the 7
    // that actually apply — e.g. model FG212 returns 7. An unmapped model
    // still returns nothing, so the generic catalog remains the safety net.
    final modelCode = state.mine
        ? state.myCar?.modelCode
        : _anotherModel()?.modelCode;
    var packages = const <Map<String, dynamic>>[];
    try {
      if ((modelCode ?? '').isNotEmpty) {
        packages = await _repo.periodicServices(
          mainId,
          modelCode,
          strict: true,
        );
      }
      if (packages.isEmpty) {
        packages = await _repo.periodicServices(mainId, null, strict: true);
      }
    } on LoadFailure {
      if (!isClosed) {
        emit(state.copyWith(packagesLoading: false, loadFailed: true));
      }
      return;
    }
    // The ERP returns them unordered (1000, 5000, 10000, 12000, 36000…);
    // a service schedule only reads as a schedule when it climbs.
    packages = [...packages]
      ..sort((a, b) {
        final ka = (a['km'] as num?)?.toInt() ?? 1 << 30;
        final kb = (b['km'] as num?)?.toInt() ?? 1 << 30;
        return ka.compareTo(kb);
      });
    // One package per mileage (the ERP can repeat a km across codes).
    final seenKm = <int>{};
    packages = [
      for (final p in packages)
        if ((p['km'] as num?) == null || seenKm.add((p['km'] as num).toInt()))
          p,
    ];
    if (isClosed) return;
    emit(state.copyWith(packages: packages, packagesLoading: false));
    _pickDuePackage();
  }

  /// Board Booking1: the car's due package (NextPM km) comes picked.
  void _pickDuePackage() {
    final km = state.nextPm?.nextPmkm;
    if (km == null || state.packageId != null) return;
    final due = state.packages
        .where((p) => (p['km'] as num?)?.toInt() == km)
        .firstOrNull;
    if (due != null) selectPackage(packageKey(due), auto: true);
  }

  /// The id the km table selects by (website: serviceId).
  static String? packageKey(Map<String, dynamic> p) =>
      (p['serviceId'] ?? p['id'])?.toString();

  /// True while the package was picked from NextPM (the km strip hides).
  bool autoPicked = false;

  void selectPackage(String? id, {bool auto = false}) {
    autoPicked = auto;
    emit(state.copyWith(packageId: () => id));
    unawaited(_refreshHours());
  }

  /* step 2 */
  void setMine(bool mine) {
    // FeatureFlags.guestDueService: each side keeps its own due service.
    // Off → exactly as before (nextPm untouched).
    if (!FeatureSwitches.guestDueService) {
      emit(state.copyWith(mine: mine));
      return;
    }
    emit(state.copyWith(mine: mine, nextPm: () => mine ? _garagePm : _guestPm));
    if (!mine) _estimateGuestDue();
  }

  void selectMyCar(int? i) {
    if (i == null) return;
    emit(state.copyWith(myCarIndex: i));
    final car = state.garage.elementAtOrNull(i);
    if (car?.meterReading != null) meter.text = groupThousands('${car!.meterReading}');
  }

  /// The shared picker catalogue (current lines by category, previous
  /// lines after, Lexus ids merged, years newest first).
  CarCatalog carCatalog = CarCatalog.empty;

  List<MaintGroup> _catalogGroups(
    List<MaintGroup> groups,
    List<MaintModel> models,
  ) {
    carCatalog = CarCatalog.build(
      groups: groups,
      models: models,
      brandDbId: lockedBrand,
    );
    return carCatalog.asGroups(lockedBrand);
  }

  List<String> years() =>
      (state.groups
          .where((g) => g.brandId == lockedBrand)
          .map((g) => g.year ?? '')
          .where((y) => y.isNotEmpty)
          .toSet()
          .toList()
        ..sort((a, b) => b.compareTo(a)));

  List<MaintGroup> groupOptions() {
    final seen = <String>{};
    return state.groups
        .where(
          (g) =>
              g.brandId == lockedBrand &&
              (state.year == null || g.year == state.year) &&
              seen.add('${g.nameEn}'.toUpperCase()),
        )
        .toList();
  }

  List<MaintModel> modelOptions() {
    if (state.groupId == null) return const [];
    final seen = <String>{};
    return state.models
        .where(
          (m) =>
              m.groupId == state.groupId &&
              (state.year == null || m.year == state.year) &&
              (m.id ?? '').isNotEmpty &&
              seen.add(m.id!),
        )
        .toList();
  }

  MaintModel? _anotherModel() =>
      modelOptions().where((m) => m.id == state.modelId).firstOrNull;

  void selectYear(String? y) => emit(
    state.copyWith(year: () => y, groupId: () => null, modelId: () => null),
  );
  void selectGroup(String? id) =>
      emit(state.copyWith(groupId: () => id, modelId: () => null));
  void selectModel(String? id) {
    emit(state.copyWith(modelId: () => id));
    if (FeatureSwitches.guestDueService) _estimateGuestDue();
  }

  /* BookingCar board (another car): model chips first, then year chips.
     A model is a group NAME across years; the group id is resolved once
     both are known. */
  static String _gKey(MaintGroup g) => '${g.nameEn ?? g.nameAr}'.toUpperCase();

  /// Every model of the brand, once each, whatever the year.
  List<MaintGroup> modelNames() {
    final seen = <String>{};
    return state.groups
        .where((g) => g.brandId == lockedBrand && seen.add(_gKey(g)))
        .toList();
  }

  /// The picked model's key (from the chosen group), if any.
  String? get pickedModelKey {
    final g = state.groups.where((g) => g.id == state.groupId).firstOrNull;
    return g == null ? null : _gKey(g);
  }

  /// Years offered for the picked model (all years before a pick).
  List<String> yearsFor(String? key) => key == null
      ? years()
      : (state.groups
            .where((g) => g.brandId == lockedBrand && _gKey(g) == key)
            .map((g) => g.year ?? '')
            .where((y) => y.isNotEmpty)
            .toSet()
            .toList()
          ..sort((a, b) => b.compareTo(a)));

  void _resolve(String? key, String? year) {
    final g = key == null
        ? null
        : state.groups
              .where(
                (g) =>
                    g.brandId == lockedBrand &&
                    _gKey(g) == key &&
                    (year == null || g.year == year),
              )
              .firstOrNull;
    emit(
      state.copyWith(
        year: () => year,
        groupId: () => g?.id,
        modelId: () => null,
      ),
    );
    // One trim for that model/year → it is the model.
    final m = modelOptions();
    if (m.length == 1) selectModel(m.first.id);
  }

  void pickModelName(MaintGroup g) {
    final key = _gKey(g);
    final y = state.year;
    final keepYear = y != null && yearsFor(key).contains(y);
    _resolve(key, keepYear ? y : null);
  }

  void pickModelYear(String y) => _resolve(pickedModelKey, y);

  /* step 3 — the availability calendar itself lives in the SHARED
     showAvailabilityCalendarSheet (same website /available-days cycle);
     the cubit only reacts to a picked date by loading its hour slots. */
  /// The dashboard's same-day rule (Body & Paint until 17:00 by default).
  BookingRules rules = BookingRules.unavailable;

  /// The calendar's first bookable day for the picked service: today only
  /// when the rule allows that service today, else tomorrow.
  DateTime minBookingDate() {
    final svc = state.services.elementAtOrNull(state.serviceIndex ?? -1);
    return rules.firstDay([svc?['nameAr']?.toString(), svc?['nameEn']?.toString()]);
  }

  Future<void> selectDate(DateTime d) async {
    // Never a day before the rule's first bookable day.
    if (d.isBefore(minBookingDate())) return;
    final svc = hoursService;
    _hoursLoadedFor = svc;
    emit(
      state.copyWith(
        date: () => d,
        hour: () => null,
        hoursLoading: true,
        hoursFailed: false,
      ),
    );
    try {
      final hours = await _repo.hours(d, service: svc);
      // Day A's late answer must not paint over day B's slots, nor the
      // answer for the service picked before over the current one.
      if (isClosed || state.date != d || hoursService != svc) return;
      emit(state.copyWith(hours: hours, hoursLoading: false));
    } on LoadFailure {
      if (isClosed || state.date != d || hoursService != svc) return;
      emit(state.copyWith(hours: const [], hoursLoading: false, hoursFailed: true));
    }
  }

  /// The sub service picked last (also when it was auto-resolved and its
  /// list hidden).
  Map<String, dynamic>? _pickedSub1;

  /// Dashboard mig 1134: the chosen service as a name trail, sent with the
  /// days / hours requests as the website does («Periodic Maintenance /
  /// SERVICE 5000 KM»). Periodic maintenance and every other service each
  /// stop at their own last booking hour (dashboard «ساعات العمل والحجز»).
  /// Both names of each level go along, so either language can tell
  /// periodic apart. Empty before a service is picked (the later hour).
  String get hoursService {
    final pkg = state.packageId == null
        ? null
        : state.packages
              .where((p) => packageKey(p) == state.packageId)
              .firstOrNull;
    final parts = <String>[];
    for (final m in [state.mainService, _pickedSub1, pkg]) {
      for (final k in const ['nameEn', 'nameAr']) {
        final v = m?[k]?.toString().trim() ?? '';
        if (v.isNotEmpty && !parts.contains(v)) parts.add(v);
      }
    }
    final trail = parts.join(' / ');
    return trail.length > 400 ? trail.substring(0, 400) : trail;
  }

  /// The service the shown hours were loaded for.
  String? _hoursLoadedFor;

  /// The service changed under a picked day (or the server refused the
  /// time): the hours reload for the current service; the picked time
  /// stays only while it is still offered.
  Future<void> _refreshHours() async {
    final d = state.date;
    final svc = hoursService;
    if (d == null || svc == _hoursLoadedFor) return;
    _hoursLoadedFor = svc;
    emit(state.copyWith(hoursLoading: true, hoursFailed: false));
    try {
      final hours = await _repo.hours(d, service: svc);
      if (isClosed || state.date != d || hoursService != svc) return;
      final keep = state.hour != null && hours.contains(state.hour);
      emit(
        state.copyWith(
          hours: hours,
          hoursLoading: false,
          hour: keep ? null : () => null,
        ),
      );
    } on LoadFailure {
      if (isClosed || state.date != d || hoursService != svc) return;
      emit(state.copyWith(hours: const [], hoursLoading: false, hoursFailed: true));
    }
  }

  void selectBranch(String? id) {
    _branchPicked = true;
    emit(state.copyWith(branchId: () => id));
  }

  /// The user chose a branch: the preselection never overrides it.
  bool _branchPicked = false;

  String get _lastBranchKey => 'hj_last_booking_branch_$lockedBrand';

  Future<void> _preselectBranch(
    List<MaintBranch> branches,
    GarageCar? car,
  ) async {
    if (branches.length < 2) return;
    List<ServiceVisit>? history;
    final vin = car?.vin ?? '';
    if (user != null && vin.isNotEmpty) {
      try {
        history = await _account.serviceHistory(
          vin: vin,
          userId: user!.userId,
        );
      } catch (_) {}
    }
    String? lastUsed;
    try {
      lastUsed = (await SharedPreferences.getInstance()).getString(
        _lastBranchKey,
      );
    } catch (_) {}
    if (isClosed || _branchPicked || state.branchId != null) return;
    final id = preferredBookingBranch(
      branches,
      history: history,
      lastUsedId: lastUsed,
    );
    if (id != null) emit(state.copyWith(branchId: () => id));
  }
  void selectHour(String? h) => emit(state.copyWith(hour: () => h));

  /* navigation — website gates: sub1 required when listed, periodic
     requires a km package. */
  bool get _needsPackage =>
      _isPeriodic(_name(state.mainService)) ||
      _isPeriodic(
        _name(
          state.sub1
              .where((s) => s['id']?.toString() == state.sub1Id)
              .firstOrNull,
        ),
      );

  bool _step1Ok() {
    if (state.mainService == null) return false;
    if (!_isPeriodic(_name(state.mainService)) &&
        state.sub1.isNotEmpty &&
        state.sub1Id == null) {
      return false;
    }
    if (_needsPackage && state.packages.isNotEmpty && state.packageId == null) {
      return false;
    }
    return true;
  }

  bool _step2Ok() => state.mine
      ? state.myCar != null
      : (state.groupId != null && state.year != null);

  /// The current step has everything it needs (drives the CTA's look;
  /// a tap on an unready CTA still flags the missing fields).
  bool get stepReady => switch (state.step) {
    1 => _step1Ok(),
    2 => _step2Ok(),
    _ => _contactOk(),
  };

  bool _contactOk() =>
      state.date != null &&
      (state.hour ?? '').isNotEmpty &&
      firstName.text.trim().isNotEmpty &&
      RegExp(r'^\+?\d{10,15}$').hasMatch(_fullPhone(phone.text));

  void next() {
    if (state.step == 1 && !_step1Ok()) {
      emit(state.copyWith(error: true));
      return;
    }
    if (state.step == 2 && !_step2Ok()) {
      emit(state.copyWith(error: true));
      return;
    }
    // Mockup: with one of my cars already picked, the car is a card on
    // step 1 — skip the separate car step (2 steps instead of 3).
    if (carFirst && state.step == 2) {
      emit(state.copyWith(step: 1, error: false));
      return;
    }
    final skipCar =
        state.step == 1 && (carPreset || carFirst) && _step2Ok();
    emit(state.copyWith(step: state.step + (skipCar ? 2 : 1), error: false));
  }

  /// True when booking for one of my garage cars (shown as a card on step 1).
  bool get carPreset => state.mine && state.garage.isNotEmpty;

  /// "Change" on the step-1 car card → the car step.
  void changeCar() => emit(state.copyWith(step: 2, error: false));

  void back() => emit(
    state.copyWith(
      step: carFirst
          // Guest: time → service → car.
          ? (state.step == 3 ? 1 : 2)
          : (state.step == 3 && carPreset && _step2Ok() ? 1 : state.step - 1)
                .clamp(1, 3),
      error: false,
    ),
  );

  /// The step the flow opens on (back from it leaves the flow).
  int get firstStep => carFirst ? 2 : 1;

  String _fullPhone(String raw) {
    var p = raw.trim().replaceAll(RegExp(r'\s'), '');
    if (p.startsWith('+')) return p;
    if (p.startsWith('00')) return '+${p.substring(2)}';
    if (p.startsWith('0')) p = p.substring(1);
    return '+966$p';
  }

  /// iPad_Booking: service and slot on one page — check the service, then
  /// submit as the last step would.
  Future<void> submitWide() async {
    if (!_step1Ok()) {
      emit(state.copyWith(error: true));
      return;
    }
    await submit();
  }

  /// One tap = one booking ([InFlightLock]); the wide page's submit goes
  /// through here too.
  final InFlightLock _submitLock = InFlightLock();

  Future<void> submit() => _submitLock.run(_submitOnce);

  Future<void> _submitOnce() async {
    if (!_contactOk()) {
      emit(state.copyWith(error: true));
      return;
    }
    emit(
      state.copyWith(
        phase: _Phase.busy,
        error: false,
        slotTaken: false,
        hourNotAllowed: false,
      ),
    );

    final svc = state.mainService;
    final sub = state.sub1
        .where((s) => s['id']?.toString() == state.sub1Id)
        .firstOrNull;
    final car = state.mine ? state.myCar : null;
    final another = state.mine ? null : _anotherModel();
    final d = state.date!;

    // Leaf service like the website: km package → sub1 GUID → main GUID
    // (the backend resolver walks GUIDs down to the real ServiceID).
    final leafServiceId =
        state.packageId ?? state.sub1Id ?? svc?['id']?.toString();
    final noteLines = <String>[
      if (svc != null)
        'الخدمة: ${_name(svc) ?? ''}${sub != null ? ' (${_name(sub)})' : ''}',
      if (state.packageId != null) 'Periodic: ${state.packageId}',
      if (note.text.trim().isNotEmpty) note.text.trim(),
    ];

    final result = await _repo.submitBooking({
      'serviceId': leafServiceId,
      'serviceNameEn': svc?['nameEn'] ?? svc?['nameAr'],
      'brandId': lockedBrand,
      'groupId': car?.productGroupId ?? state.groupId,
      'productTypeId': car?.type ?? another?.id,
      'year': car?.year ?? state.year,
      'vin': car?.vin,
      'siteId': state.branchId ?? state.branches.firstOrNull?.id,
      'orderdate':
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
      'orderTime': (state.hour!.length == 5) ? '${state.hour}:00' : state.hour,
      'firstName': firstName.text.trim(),
      'lastName': lastName.text.trim(),
      'phone': _fullPhone(phone.text),
      'email': user?.email,
      'meterReading': int.tryParse(ungroupDigits(meter.text)),
      'note': noteLines.join(' | '),
      // CustID (not Web_UserID) — the website comment: sending userId saved
      // the wrong CustID → empty name/phone in the ops email.
      'userId': user?.custId,
      // Planned (FeatureFlags.partInstallAddon): parts in the parts cart
      // the customer chose to have fitted at this visit. Off (or none
      // chosen) → the key is absent and the payload is unchanged.
      if (FeatureFlags.partInstallAddon && sl.isRegistered<PartsCartCubit>())
        if (sl<PartsCartCubit>().pendingInstalls case final p when p.isNotEmpty)
          'partsToInstall': [
            for (final i in p)
              {
                'productId': i.productId ?? i.guid,
                'productNo': i.productNo,
                'qty': i.qty,
                'installPrice': i.installPrice,
              },
          ],
    });
    final booked = result.ok;
    Analytics.track('booking_submit', {
      'result': booked ? 'ok' : 'failed',
      'myCar': state.mine,
      'periodic': state.packageId != null,
    });
    if (isClosed) return;
    if (booked) {
      final site = state.branchId ?? state.branches.firstOrNull?.id;
      if (site != null) {
        try {
          await (await SharedPreferences.getInstance()).setString(
            _lastBranchKey,
            site,
          );
        } catch (_) {}
      }
      if (isClosed) return;
    }
    emit(
      state.copyWith(
        phase: booked ? _Phase.done : _Phase.failed,
        step: booked ? 4 : state.step,
        bookingId: booked ? () => result.bookingId : null,
        slotTaken: !booked && result.slotTaken,
        hourNotAllowed: !booked && result.hourNotAllowed,
        // A taken / refused slot is no longer offered: clear it.
        hour: !booked && (result.slotTaken || result.hourNotAllowed)
            ? () => null
            : null,
      ),
    );
    // Mig 1134: the refused time drops out once the hours reload.
    if (!booked && result.hourNotAllowed) {
      _hoursLoadedFor = null;
      unawaited(_refreshHours());
    }
  }

  @override
  Future<void> close() {
    _guestDue.dispose();
    for (final c in [firstName, lastName, phone, meter, note]) {
      c.dispose();
    }
    return super.close();
  }
}

/// The booking's default branch, from real data only: the branch of the
/// car's most recent service visit (matched by name, Arabic or English),
/// else the branch of the user's last booking, else none (the user picks).
@visibleForTesting
String? preferredBookingBranch(
  List<MaintBranch> branches, {
  List<ServiceVisit>? history,
  String? lastUsedId,
}) {
  String norm(String? v) => normalizeForSearch((v ?? '').trim());
  final visits = [...?history]
    ..sort((a, b) {
      final da = a.date, db = b.date;
      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;
      return db.compareTo(da);
    });
  for (final v in visits) {
    final names = {norm(v.branchAr), norm(v.branchEn)}..remove('');
    if (names.isEmpty) continue;
    final hit = branches.where(
      (b) => names.contains(norm(b.nameAr)) || names.contains(norm(b.nameEn)),
    );
    if (hit.isNotEmpty) return hit.first.id;
  }
  if (lastUsedId != null && branches.any((b) => b.id == lastUsedId)) {
    return lastUsedId;
  }
  return null;
}

/* ═══════════════════════════ View ═══════════════════════════ */

final class _BookingView extends StatelessWidget {
  const _BookingView();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.watch<_BookingCubit>();
    final state = cubit.state;
    final scheme = Theme.of(context).colorScheme;

    // Two visible steps when my car is preset (car card on step 1) — and
    // for a guest, whose car comes first, unnumbered (board BookingCar).
    final preset = (cubit.carPreset || cubit.carFirst) && state.step != 2;
    final total = preset ? 2 : 3;
    final shown = preset && state.step == 3 ? 2 : state.step;
    final stepCard = !(cubit.carFirst && state.step == 2);
    // Header copy follows the current step (the steps no longer repeat it).
    // Mockup Booking1/Booking2 (car preset): «السيارة والخدمة» → «الموعد».
    final (headTitle, headSub) = switch (state.step) {
      1 => (preset ? t.mbStepCarService : t.mbStep1Title, t.mbStep1Sub),
      2 => (t.mbStep2Title, t.mbStep2Sub),
      3 => (preset ? t.mbStepWhen : t.mbStep3Title, t.mbStep3Sub),
      _ => ('', ''),
    };

    // Back walks the steps first (the board's back on step 2 → step 1);
    // the system back gesture does the same.
    void back() {
      if (state.step != cubit.firstStep && state.step <= 3) {
        cubit.back();
      } else {
        Navigator.of(context).maybePop();
      }
    }

    // iPad_Booking: my car preset and room for two panes → one page.
    final wideLayout =
        MediaQuery.sizeOf(context).width >= 840 &&
        cubit.carPreset &&
        state.myCar != null &&
        state.step != 2 &&
        state.step <= 3;
    if (wideLayout) return const _WideBooking();
    // Duo_Inner_Booking: the same one page in a single column beside the
    // compact rail (a phone-width page ≥ 520 wide).
    final duoInner =
        ShellNav.besideCompactNav(context) &&
        appLayoutOf(context) == AppLayout.phone &&
        MediaQuery.sizeOf(context).width >= 520 &&
        cubit.carPreset &&
        state.myCar != null &&
        state.step != 2 &&
        state.step <= 3;
    if (duoInner) return const _WideBooking(stacked: true);

    return PopScope(
      canPop: state.step == cubit.firstStep || state.step > 3,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && state.phase != _Phase.busy) cubit.back();
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Duo_Cover_Booking (a sheet): the grabber, then the title and
              // «الخطوة n من m · <step>» on one row — no back, no bars (the
              // system back walks the steps).
              if (state.step <= 3 && _SheetScope.of(context) && stepCard) ...[
                const Center(child: SheetHandle()),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                  child: Row(
                    children: [
                      Semantics(
                        header: true,
                        container: true,
                        child: Text(
                          t.ghBookMaintenance,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.title),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '${t.mbStepOfTotal(shown, total)} · $headTitle',
                          textAlign: TextAlign.end,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            height: 1.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (state.step <= 3 && !stepCard) ...[
                BackHeader(title: t.ghBookMaintenance, onBack: back),
              ] else if (state.step <= 3) ...[
                BackHeader(title: t.ghBookMaintenance, onBack: back),
                // Mockup: the step bar + «الخطوة n من m · <step>» in a card.
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    context.rs(16),
                    context.rs(4),
                    context.rs(16),
                    0,
                  ),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                    decoration: softCardDecoration(context, radius: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            for (var i = 1; i <= total; i++) ...[
                              if (i > 1) const SizedBox(width: 4),
                              Expanded(
                                child: AnimatedContainer(
                                  duration: context.motion(
                                    const Duration(milliseconds: 260),
                                  ),
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: i <= shown
                                        ? scheme.onSurface
                                        : scheme.outlineVariant,
                                    borderRadius: Corners.pill,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${t.mbStepOfTotal(shown, total)} · $headTitle',
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            height: 1.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              Expanded(
                // Light fade+lift between steps — transform/opacity only, so
                // the transition stays cheap. MOTION_V49 #16: the last step
                // crossfades in place to the confirmation over 300 ms
                // (`ease.standard`); no flip, no flight.
                child: AnimatedSwitcher(
                  duration: MotionTheme.of(context).ms(300),
                  switchInCurve: MotionTheme.of(context).standard,
                  switchOutCurve: MotionTheme.of(context).standard,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.02),
                        end: Offset.zero,
                      ).animate(anim),
                      child: child,
                    ),
                  ),
                  child: KeyedSubtree(
                    key: ValueKey(state.step),
                    child: switch (state.step) {
                      1 => const _Step1(),
                      2 => const _Step2(),
                      3 => const _Step3(),
                      _ => const _Success(),
                    },
                  ),
                ),
              ),
              if (state.step <= 3) const _NavBar(),
            ],
          ),
        ),
      ),
    );
  }
}

final class _Step1 extends StatelessWidget {
  const _Step1({this.wide = false, this.stacked = false, this.withTimes = false});

  /// Duo_Land_Booking: «الوقت» and the slots close this pane, under the
  /// branch.
  final bool withTimes;

  /// Inside the single-column one-page booking: sized to its content,
  /// the page scrolls.
  final bool stacked;

  /// iPad_Booking start pane: «نوع الخدمة» + service rows + the branch;
  /// the car moves to the header caption.
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.watch<_BookingCubit>();
    final state = cubit.state;
    if (state.loadFailed) return const _LoadFailed();
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;

    String svcName(Map<String, dynamic> m) =>
        (lang == 'ar' ? m['nameAr'] : m['nameEn'])?.toString() ??
        m['nameEn']?.toString() ??
        m['nameAr']?.toString() ??
        '';

    // Board Booking1 copy per service: the periodic row is named after the
    // car's due service (NextPM) with «مستحقة الآن» and the package price
    // when known; repair and body rows carry their static hint.
    final pm = state.nextPm;
    final pkg = state.packages
        .where((p) => _BookingCubit.packageKey(p) == state.packageId)
        .firstOrNull;
    final pkgPrice = [
      pkg?['price'],
      pkg?['netPrice'],
      pkg?['amount'],
    ].whereType<num>().firstOrNull;
    bool periodic(int i) => _BookingCubit._serviceRank(state.services[i]) < 0;
    String svcTitle(int i) => periodic(i) && pm?.nextPmkm != null
        ? t.mhDueService(formatPrice(pm!.nextPmkm!.toDouble()))
        : svcName(state.services[i]);
    String svcSub(int i) {
      final rank = _BookingCubit._serviceRank(state.services[i]);
      if (rank < 0) {
        return [
          if (pm?.remainingKM != null && pm!.remainingKM! <= 1000) t.mbDueNow,
        ].join(' · ');
      }
      // «فحص» and «ميكانيكا صيانة عامة» each get their own hint (they
      // shared the repair line before).
      if (rank == 0) return t.mbSubRepair;
      if (rank == 1) return t.mbSubInspect;
      if (rank == 2) return t.mbSubBody;
      return '';
    }

    final pkgDesc = [
      pkg?['descriptionAr'],
      pkg?['description'],
      pkg?['notes'],
    ].whereType<String>().where((x) => x.trim().isNotEmpty).firstOrNull;
    final includes = pkgDesc == null || pkg == null
        ? null
        : t.mbIncludes(svcName(pkg), pkgDesc.trim());

    return ListView(
      shrinkWrap: stacked,
      physics: stacked ? const NeverScrollableScrollPhysics() : null,
      padding: wide
          ? EdgeInsets.zero
          : EdgeInsets.fromLTRB(
              context.rs(16),
              context.rs(12),
              context.rs(16),
              context.rs(24),
            ),
      children: [
        // Mockup Booking1: «السيارة» — the garage as radio rows (name,
        // plate) plus «سيارة أخرى», then «الخدمة».
        if (wide)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
            child: Semantics(
              header: true,
              container: true,
              // Duo_Inner_Booking: a 17 pt section title (iPad: 12 pt).
              child: Text(
                t.mbServiceType,
                style: TextStyle(
                  fontSize: context.rf(stacked ? 17 : 12),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        if (!wide && cubit.carPreset && state.myCar != null) ...[
          _SecTitle(t.mbSecCar),
          Container(
            decoration: softCardDecoration(context, radius: 20),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final (i, car)
                    in (state.garage.isEmpty ? [state.myCar!] : state.garage)
                        .indexed) ...[
                  if (i > 0) _RowDivider(color: scheme.outlineVariant),
                  _RadioRow(
                    selected: state.garage.isEmpty || state.myCarIndex == i,
                    leading: _CarThumb(url: car.image),
                    title: car.carTitle(lang),
                    // Mockup: «ABC 12•• · 44,700 كم» — km only when known;
                    // «model year» first when the title is the nickname.
                    sub: bidiJoin([
                      ?car.carSubtitle(lang),
                      car.maskedPlate(lang),
                      if ((car.meterReading ?? 0) > 0)
                        '${formatNumber(car.meterReading!)} ${t.acKm}'
                      else if (car.maintenanceLastDate case final d?)
                        t.mbLastServiceAgo(_monthsSince(d)),
                    ]),
                    onTap: state.garage.isEmpty
                        ? null
                        : () => cubit.selectMyCar(i),
                  ),
                ],
                _RowDivider(color: scheme.outlineVariant),
                Semantics(
                  button: true,
                  child: InkWell(
                    onTap: cubit.changeCar,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 52),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            Icon(
                              Icons.add_rounded,
                              size: IconSizes.l,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                t.mbOtherCar,
                                style: TextStyle(fontSize: context.rf(TypeScale.bodyLarge)),
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 22,
                              color: scheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: context.rs(12)),
          _SecTitle(t.mbSecService),
        ],
        // Mockup Booking1: the services as one white group of radio rows
        // (name, radio at the end).
        if (state.services.isEmpty)
          const Padding(
            padding: EdgeInsets.all(48),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (wide && stacked)
          // Duo_Inner_Booking: the service types as compact chips (the
          // shared selected chip), the picked one's line under them.
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < state.services.length; i++)
                      // The shared choice chip (raised pill + check + bold).
                      SegmentOption(
                        label: svcTitle(i),
                        selected: state.serviceIndex == i,
                        onTrack: false,
                        radius: Corners.pill,
                        hPadding: 16,
                        onTap: () => cubit.selectService(i),
                      ),
                  ],
                ),
                // Duo_Inner_Booking: «<due> · <price>» under the chips —
                // the price only when the API sends one.
                if (state.serviceIndex != null &&
                    state.serviceIndex! < state.services.length &&
                    (svcSub(state.serviceIndex!).isNotEmpty ||
                        (periodic(state.serviceIndex!) &&
                            (pkgPrice ?? 0) > 0)))
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          [
                            if (svcSub(state.serviceIndex!).isNotEmpty)
                              svcSub(state.serviceIndex!),
                            if (periodic(state.serviceIndex!) &&
                                (pkgPrice ?? 0) > 0)
                              '',
                          ].join(' · '),
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        if (periodic(state.serviceIndex!) &&
                            (pkgPrice ?? 0) > 0)
                          PriceText(
                            price: pkgPrice!.toDouble(),
                            currency: '',
                            contactForPrice: '',
                            fontSize: context.rf(TypeScale.small),
                            color: scheme.onSurfaceVariant,
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          )
        else if (wide)
          // iPad_Booking: one card per service, 10px apart, the picked one
          // ringed in ink.
          for (var i = 0; i < state.services.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                decoration: softCardDecoration(context, radius: 20).copyWith(
                  border: state.serviceIndex == i
                      ? Border.all(color: scheme.primary, width: 2)
                      : null,
                ),
                clipBehavior: Clip.antiAlias,
                child: _RadioRow(
                  selected: state.serviceIndex == i,
                  title: svcTitle(i),
                  sub: svcSub(i),
                  // iPad / Duo_Land_Booking: the picked package's price
                  // when the API sends one.
                  subPrice:
                      periodic(i) &&
                          state.serviceIndex == i &&
                          pkgPrice != null &&
                          pkgPrice > 0
                      ? pkgPrice.toDouble()
                      : null,
                  // iPad_Booking: repair / body are priced after inspection.
                  trailingCaption: periodic(i) ? null : t.mbAfterInspection,
                  radioFirst: true,
                  minHeight: 70,
                  onTap: () => cubit.selectService(i),
                ),
              ),
            )
        else
          Container(
            decoration: softCardDecoration(context, radius: 20),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < state.services.length; i++) ...[
                  if (i > 0) _RowDivider(color: scheme.outlineVariant),
                  _RadioRow(
                    selected: state.serviceIndex == i,
                    title: svcTitle(i),
                    sub: svcSub(i),
                    subPrice:
                        periodic(i) &&
                            state.serviceIndex == i &&
                            pkgPrice != null &&
                            pkgPrice > 0
                        ? pkgPrice.toDouble()
                        : null,
                    onTap: () => cubit.selectService(i),
                  ),
                ],
              ],
            ),
          ),
        // Board Booking1: what the picked package includes, when the API
        // describes it.
        if (!wide && includes != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
            child: Text(
              includes,
              style: TextStyle(
                fontSize: context.rf(TypeScale.small),
                height: 1.5,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),

        // Sub-service drill (the website's second dropdown, as tappable rows).
        if (state.sub1Loading)
          const Padding(
            padding: EdgeInsets.all(14),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              ),
            ),
          )
        else if (state.sub1.isNotEmpty) ...[
          SizedBox(height: context.rs(16)),
          Text(
            t.mbSubService,
            style: TextStyle(
              fontSize: context.rf(TypeScale.label),
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: context.rs(8)),
          for (final s in state.sub1)
            Builder(
              builder: (context) {
                final id = s['id']?.toString();
                final selected = state.sub1Id == id;
                return Padding(
                  padding: EdgeInsets.only(bottom: context.rs(7)),
                  child: Material(
                    color: selected
                        ? scheme.surfaceContainerHighest
                        : scheme.surface,
                    borderRadius: BorderRadius.circular(13),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(13),
                      onTap: () => cubit.selectSub1(id),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: context.rs(13),
                          vertical: context.rs(11),
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: selected
                                ? scheme.primary
                                : scheme.outline.withValues(alpha: 0.55),
                            width: selected ? 1.4 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              selected
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_off_rounded,
                              size: 17,
                              color: selected
                                  ? scheme.primary
                                  : scheme.onSurface.withValues(alpha: 0.35),
                            ),
                            SizedBox(width: context.rs(9)),
                            Expanded(
                              child: Text(
                                svcName(s),
                                style: TextStyle(
                                  fontSize: context.rf(12.5),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
        ],

        // Periodic km packages — selectable chips, not a dropdown.
        if (state.packagesLoading)
          const Padding(
            padding: EdgeInsets.all(14),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              ),
            ),
          )
        else if (state.packages.isNotEmpty &&
            !(cubit.autoPicked && state.packageId != null)) ...[
          SizedBox(height: context.rs(16)),
          Text(
            t.mbPackage,
            style: TextStyle(
              fontSize: context.rf(TypeScale.label),
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: context.rs(8)),
          _KmScheduleTable(
            packages: state.packages,
            selectedId: state.packageId,
            onSelect: cubit.selectPackage,
            labelFor: svcName,
          ),
        ],
        // iPad_Booking: «الفرع» field closes the start pane.
        if (wide && state.branches.isNotEmpty) ...[
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 4, bottom: 6),
            child: Text(
              t.protBranch,
              style: TextStyle(
                fontSize: context.rf(TypeScale.label),
                fontWeight: FontWeight.w700,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          // Boards iPad_ / Duo_*_Booking: the `.input` frame (1 px
          // --line-strong), not a hairline.
          Container(
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: Corners.control,
              border: Border.all(
                color:
                    Theme.of(context).inputDecorationTheme.enabledBorder
                        ?.borderSide
                        .color ??
                    scheme.outline,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: AppDropdownRow<String>(
              inline: true,
              captionVisible: false,
              label: t.protBranch,
              value: state.branchId ?? state.branches.first.id,
              items: [
                for (final b in state.branches)
                  AppDropdownItem(value: b.id ?? '', label: b.name(lang)),
              ],
              enabled: state.branches.length > 1,
              onChanged: cubit.selectBranch,
            ),
          ),
        ],
        if (withTimes) ...[
          const SizedBox(height: 20),
          const _TimeSection(scroll: false),
        ],
      ],
    );
  }
}

/// The km service schedule as an actual TABLE — a bordered card split by
/// hairlines into three columns, rows climbing 1,000 → 70,000 km. It replaces
/// a loose Wrap of chips that ran together into an unreadable block: with no
/// grid, no order and no separators there was nothing to tell one service
/// interval from the next.
final class _KmScheduleTable extends StatelessWidget {
  const _KmScheduleTable({
    required this.packages,
    required this.selectedId,
    required this.onSelect,
    required this.labelFor,
  });

  final List<Map<String, dynamic>> packages;
  final String? selectedId;
  final ValueChanged<String?> onSelect;
  final String Function(Map<String, dynamic>) labelFor;

  static const _perRow = 3;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final line = scheme.outline.withValues(alpha: 0.35);

    // Chunk into rows of three, padding the tail so the grid stays square.
    final rows = <List<Map<String, dynamic>?>>[];
    for (var i = 0; i < packages.length; i += _perRow) {
      final row = <Map<String, dynamic>?>[
        for (var j = i; j < i + _perRow && j < packages.length; j++)
          packages[j],
      ];
      rows.add(row);
    }

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        border: Border.all(color: line),
        borderRadius: Corners.media,
      ),
      child: Column(
        children: [
          for (final (r, row) in rows.indexed) ...[
            if (r > 0) Container(height: 1, color: line),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (c, p) in row.indexed) ...[
                    if (c > 0) Container(width: 1, color: line),
                    Expanded(
                      child: p == null
                          ? const SizedBox.shrink()
                          : _KmCell(
                              package: p,
                              selected:
                                  selectedId == p['serviceId']?.toString(),
                              onTap: () => onSelect(p['serviceId']?.toString()),
                              labelFor: labelFor,
                            ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

final class _KmCell extends StatelessWidget {
  const _KmCell({
    required this.package,
    required this.selected,
    required this.onTap,
    required this.labelFor,
  });

  final Map<String, dynamic> package;
  final bool selected;
  final VoidCallback onTap;
  final String Function(Map<String, dynamic>) labelFor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final km = (package['km'] as num?)?.toInt();

    return Material(
      color: selected ? scheme.surfaceContainerHighest : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: context.rs(11)),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (km != null) ...[
                Text(
                  // Grouped digits read as a distance, not an id.
                  _grouped(km),
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.body),
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                    color: selected ? scheme.primary : scheme.onSurface,
                  ),
                ),
                SizedBox(height: context.rs(2)),
                Text(
                  'KM',
                  style: TextStyle(
                    fontSize: context.rf(9),
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                    color: (selected ? scheme.primary : scheme.onSurface)
                        .withValues(alpha: 0.55),
                  ),
                ),
              ] else
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: context.rs(6)),
                  child: Text(
                    labelFor(package),
                    maxLines: context.lines(2),
                    textAlign: TextAlign.center,
                    overflow: context.clip,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.caption),
                      fontWeight: FontWeight.w700,
                      color: selected ? scheme.primary : scheme.onSurface,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static String _grouped(int v) {
    final s = v.toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return b.toString();
  }
}

final class _Step2 extends StatelessWidget {
  const _Step2();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.watch<_BookingCubit>();
    final state = cubit.state;
    if (state.loadFailed) return const _LoadFailed();
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        context.rs(16),
        context.rs(12),
        context.rs(16),
        context.rs(24),
      ),
      children: [
        if (state.garage.isNotEmpty) ...[
          // The shared segmented control (CustGroupField / offer car
          // switch): systemFill track, raised thumb + check + bold label,
          // `selected` semantics; stacked when a label would wrap.
          LayoutBuilder(
            builder: (context, c) {
              final labels = [t.mbForMyCar, t.mbForAnotherCar];
              final stacked = segmentsStack(context, labels, c.maxWidth);
              return Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppPalette.of(context).systemFill,
                  borderRadius: stacked ? Corners.media : Corners.pill,
                ),
                child: Flex(
                  direction: stacked ? Axis.vertical : Axis.horizontal,
                  crossAxisAlignment: stacked
                      ? CrossAxisAlignment.stretch
                      : CrossAxisAlignment.center,
                  children: [
                    for (final (i, label) in labels.indexed)
                      expandedUnless(
                        stacked,
                        SegmentOption(
                          label: label,
                          selected: state.mine == (i == 0),
                          radius: stacked ? Corners.thumb : Corners.pill,
                          onTap: () => cubit.setMine(i == 0),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          SizedBox(height: context.rs(14)),
        ],
        if (state.mine && state.garage.isNotEmpty) ...[
          AppDropdown<int>(
            label: t.homeSelectCar,
            value: state.myCarIndex,
            items: [
              for (var i = 0; i < state.garage.length; i++)
                AppDropdownItem(
                  value: i,
                  label: state.garage[i].carLine(lang),
                ),
            ],
            onChanged: cubit.selectMyCar,
          ),
          if ((state.myCar?.vin ?? '').isNotEmpty) ...[
            SizedBox(height: context.rs(12)),
            // The mock's pink VIN panel: QR icon + small label over the
            // bold LTR chassis number.
            Container(
              padding: EdgeInsets.all(context.rs(13)),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: Corners.media,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.qr_code_2_rounded,
                    size: 22,
                    color: scheme.primary,
                  ),
                  SizedBox(width: context.rs(11)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${t.acVin} (${t.mbVinAuto})',
                          style: TextStyle(
                            fontSize: context.rf(9.5),
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        CopyableValue(
                          label: t.cpyVin,
                          value: state.myCar!.vin!,
                          showLabel: false,
                          style: TextStyle(
                            fontSize: context.rf(12.5),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ] else
          _AnotherCarFields(cubit: cubit, lang: lang),
      ],
    );
  }
}

/// BookingCar board: «لديك حساب؟» sign-in card (guests), then «أدخل
/// بيانات سيارتك» — model pills (six + «كل الموديلات»), year pills, an
/// odometer field. The trim dropdown appears only when a model/year has
/// several trims.
final class _AnotherCarFields extends StatelessWidget {
  const _AnotherCarFields({required this.cubit, required this.lang});

  final _BookingCubit cubit;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final state = cubit.state;
    final guest = context.select(
      (AuthBloc b) => b.state.status != AuthStatus.authenticated,
    );
    final picked = cubit.pickedModelKey;
    final names = cubit.modelNames();
    var shown = names.take(6).toList();
    final pickedGroup = names
        .where((g) => _BookingCubit._gKey(g) == picked)
        .firstOrNull;
    if (pickedGroup != null && !shown.contains(pickedGroup)) {
      shown = [pickedGroup, ...shown.take(5)];
    }
    final years = cubit.yearsFor(picked);
    final trims = cubit.modelOptions();
    final label = TextStyle(
      fontSize: context.rf(TypeScale.label),
      fontWeight: FontWeight.w700,
      color: scheme.onSurfaceVariant,
    );

    Future<void> allModels() async {
      // Shared picker: current models by category, previous collapsed.
      final line = await showCarPickerSheet(
        context,
        catalog: cubit.carCatalog,
        title: t.partsGuestModel,
        selectedKey: picked == null ? null : catalogKey(picked),
      );
      if (line == null) return;
      final g = names
          .where((g) => catalogKey(_BookingCubit._gKey(g)) == line.key)
          .firstOrNull;
      if (g != null) cubit.pickModelName(g);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (guest) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: softCardDecoration(context, radius: 20),
            // The sign-in button drops under the text when the text column
            // would get narrower than a word (2× text on 320).
            child: Builder(
              builder: (context) {
                final titleStyle = TextStyle(
                  fontSize: context.rf(TypeScale.bodyLarge),
                  fontWeight: FontWeight.w700,
                );
                final bodyStyle = TextStyle(
                  fontSize: context.rf(TypeScale.small),
                  height: 1.5,
                  color: scheme.onSurfaceVariant,
                );
                final buttonText = TextStyle(
                  fontFamily: kAppFontFamily,
                  fontSize: context.rf(TypeScale.bodyLarge),
                  fontWeight: FontWeight.w700,
                );
                return TextBesideAction(
                  key: const ValueKey('booking-have-account'),
                  texts: [
                    (t.mbHaveAccount, titleStyle),
                    (t.mbHaveAccountBody, bodyStyle),
                  ],
                  actionLabel: t.authSignIn,
                  actionStyle: buttonText,
                  text: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.mbHaveAccount, style: titleStyle),
                      const SizedBox(height: 4),
                      Text(t.mbHaveAccountBody, style: bodyStyle),
                    ],
                  ),
                  action: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: Corners.control,
                      ),
                      textStyle: buttonText,
                    ),
                    onPressed: () => context.push(Routes.signIn),
                    child: Text(t.authSignIn),
                  ),
                );
              },
            ),
          ),
          SizedBox(height: context.rs(18)),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Semantics(
            header: true,
            container: true,
            child: Text(
              t.mbEnterCar,
              style: TextStyle(
                fontSize: context.rf(TypeScale.title),
                height: 1.45,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        SizedBox(height: context.rs(14)),
        Text(t.partsGuestModel, style: label),
        const SizedBox(height: 6),
        // The shared choice chips (check + bold on the raised pill,
        // `selected` semantics); fewer columns before a name would wrap.
        SegmentChipGrid(
          key: const ValueKey('booking-model-chips'),
          labels: [for (final g in shown) g.name(lang)],
          selected: shown.indexWhere((g) => _BookingCubit._gKey(g) == picked),
          onSelected: (i) => cubit.pickModelName(shown[i]),
        ),
        // Board: «كل الموديلات» always opens the full, searchable list.
        if (names.isNotEmpty)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                padding: EdgeInsets.zero,
                // Mockup --brand-ink (≥ 4.5:1 on the page).
                foregroundColor: AppPalette.of(context).link,
                textStyle: TextStyle(
                  fontFamily: kAppFontFamily,
                  fontSize: context.rf(TypeScale.body),
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: allModels,
              child: Text(t.modelsAll),
            ),
          ),
        SizedBox(height: context.rs(14)),
        Text(t.partsGuestYear, style: label),
        const SizedBox(height: 6),
        // Board BookingCar: a four-column grid (no pill cut at the edge);
        // fewer columns when a year would not keep one line in its chip.
        SegmentChipGrid(
          key: const ValueKey('booking-year-chips'),
          labels: years,
          selected: years.indexOf(state.year ?? ''),
          maxColumns: 4,
          onSelected: (i) => cubit.pickModelYear(years[i]),
        ),
        if (trims.length > 1) ...[
          SizedBox(height: context.rs(14)),
          AppDropdown<String>(
            label: t.homeSelectModel,
            hint: t.mbuySelect,
            value: state.modelId,
            items: [
              for (final m in trims)
                AppDropdownItem(
                  value: m.id ?? '',
                  label: '${m.name(lang)} ${m.year ?? ''}'.trim(),
                ),
            ],
            onChanged: cubit.selectModel,
          ),
        ],
        SizedBox(height: context.rs(14)),
        Text(t.offersMeter, style: label),
        const SizedBox(height: 6),
        TextField(
          controller: cubit.meter,
          keyboardType: TextInputType.number,
          inputFormatters: [
            const LatinDigitsFormatter(),
            // «44,700» as the garage meter sheet writes it.
            const ThousandsFormatter(),
          ],
          style: TextStyle(fontSize: context.rf(TypeScale.title)),
          decoration: InputDecoration(
            filled: true,
            fillColor: scheme.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            // Always visible (suffixText only shows once focused).
            suffixIcon: Padding(
              padding: const EdgeInsetsDirectional.only(end: 14),
              child: Text(
                t.acKm,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.label),
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            suffixIconConstraints: const BoxConstraints(minWidth: 0),
            enabledBorder: OutlineInputBorder(
              borderRadius: Corners.control,
              borderSide: BorderSide(color: scheme.outline),
            ),
            border: OutlineInputBorder(borderRadius: Corners.control),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          t.mbMeterHint,
          style: TextStyle(
            fontSize: context.rf(TypeScale.small),
            height: 1.5,
            color: scheme.onSurfaceVariant,
          ),
        ),
        // FeatureFlags.guestDueService: the estimate for the typed reading.
        if (FeatureSwitches.guestDueService &&
            !state.mine &&
            state.nextPm?.nextPmkm != null) ...[
          SizedBox(height: context.rs(10)),
          GuestDueServiceHint(pm: state.nextPm!),
        ],
      ],
    );
  }
}

final class _Step3 extends StatelessWidget {
  const _Step3({this.wide = false, this.stacked = false, this.hideTimes = false});

  /// Duo_Land_Booking: the slots sit in the start pane under the branch.
  final bool hideTimes;

  /// Inside the single-column one-page booking (see [_Step1.stacked]).
  final bool stacked;

  /// iPad_Booking end pane: the branch lives in the start pane.
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.watch<_BookingCubit>();
    final state = cubit.state;
    if (state.loadFailed && !wide) return const _LoadFailed();
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      shrinkWrap: stacked,
      physics: stacked ? const NeverScrollableScrollPhysics() : null,
      padding: wide && stacked
          ? const EdgeInsets.only(top: 12)
          : wide
          ? const EdgeInsets.fromLTRB(24, 20, 24, 20)
          : EdgeInsets.fromLTRB(
              context.rs(16),
              context.rs(12),
              context.rs(16),
              context.rs(24),
            ),
      children: [
        // Mockup Booking2: the branch as one outlined row («الفرع» +
        // name + chevron) — shown even with a single branch.
        if (!wide && state.branches.isNotEmpty) ...[
          // Board Booking2: the branch as a board `.input` — a 1px
          // --line-strong outline. (No distance: the branch API has no
          // location.) Duo_Cover_Booking (sheet): a plain white row.
          Container(
            decoration: _SheetScope.of(context)
                ? softCardDecoration(context, radius: 16)
                : BoxDecoration(
                    color: scheme.surface,
                    borderRadius: Corners.control,
                    border: Border.all(color: authLineStrong(context)),
                  ),
            clipBehavior: Clip.antiAlias,
            child: AppDropdownRow<String>(
              inline: true,
              label: t.protBranch,
              value: state.branchId ?? state.branches.first.id,
              items: [
                for (final b in state.branches)
                  AppDropdownItem(value: b.id ?? '', label: b.name(lang)),
              ],
              enabled: state.branches.length > 1,
              onChanged: cubit.selectBranch,
            ),
          ),
          SizedBox(height: context.rs(12)),
        ],
        // Board AS_Book_Days: the next two weeks as a day strip (same
        // /available-days cycle); the first open day comes picked, so its
        // time chips show at once. The board has no month grid.
        AvailabilityDayStrip(
          selected: state.date,
          // Dashboard rule: today only for the listed services (Body &
          // Paint) before the cut-off; everything else from tomorrow.
          minDate: cubit.minBookingDate(),
          // Mig 1134: each day counts the hours of the chosen service.
          service: cubit.hoursService,
          onPicked: cubit.selectDate,
        ),
        SizedBox(height: context.rs(12)),
        // Duo_Cover_Booking (sheet): the slot row without its title.
        if (!hideTimes) _TimeSection(title: !_SheetScope.of(context)),
        SizedBox(height: context.rs(14)),
        // Contact details come from the account; ask only when missing.
        if (cubit.firstName.text.trim().isEmpty ||
            cubit.phone.text.trim().isEmpty) ...[
          Row(
            children: [
              Expanded(
                child: TextField(
                  autofillHints: const [AutofillHints.givenName],
                  controller: cubit.firstName,
                  decoration: InputDecoration(
                    labelText: t.formFirstName,
                    border: OutlineInputBorder(
                      borderRadius: Corners.media,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  autofillHints: const [AutofillHints.familyName],
                  controller: cubit.lastName,
                  decoration: InputDecoration(
                    labelText: t.formLastName,
                    border: OutlineInputBorder(
                      borderRadius: Corners.media,
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: context.rs(12)),
          Row(
            children: [
              Expanded(
                child: TextField(
                  autofillHints: const [AutofillHints.telephoneNumber],
                  controller: cubit.phone,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: t.formPhone,
                    border: OutlineInputBorder(
                      borderRadius: Corners.media,
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: context.rs(12)),
        ],
        // Boards Booking2 / iPad_Booking show no odometer or notes: both
        // are optional, so they fold into one row that expands.
        _BookingExtras(
          builder: (context) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: cubit.meter,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        const LatinDigitsFormatter(),
                        // «44,700» as the garage meter sheet writes it.
                        const ThousandsFormatter(),
                      ],
                      decoration: InputDecoration(
                        labelText: t.offersMeter,
                        border: OutlineInputBorder(
                          borderRadius: Corners.media,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: context.rs(12)),
              // The mock's large soft-gray notes area.
              TextField(
                controller: cubit.note,
                maxLines: 5,
                decoration: InputDecoration(
                  hintText: t.formNoteOptional,
                  hintStyle: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    color: scheme.onSurfaceVariant,
                  ),
                  filled: true,
                  fillColor: scheme.surfaceContainerHighest,
                  border: OutlineInputBorder(
                    borderRadius: Corners.tile,
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// «الوقت»: the picked day's slots as 12-hour pills (selected = ink), the
/// prompt before a day is picked, or «no hours» for a full day.
/// «الثلاثاء» — the weekday alone, as the sheet CTA writes the slot.
@visibleForTesting
String bookingWeekday(DateTime d, String lang) =>
    formatDate(d, DatePatterns.weekday, lang);

/// The window carries side navigation (a rail, sidebar or the Duo's side
/// column), whether or not this page sits inside the shell: a booking page
/// pushed on the root navigator still shares the window with it.
bool _besideSideNav(BuildContext context) {
  if (ShellNav.sideOf(context)) return true;
  final view = View.maybeOf(context);
  if (view == null) return false;
  final window = view.physicalSize / view.devicePixelRatio;
  return AppSideNav.showsFor(window) || AppSideNav.shortWidePhone(window);
}

final class _TimeSection extends StatelessWidget {
  const _TimeSection({this.title = true, this.scroll = true});

  final bool title;

  /// One sideways-scrolling row (Booking2); false wraps the pills onto
  /// rows (Duo_Land_Booking's narrow start pane).
  final bool scroll;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.watch<_BookingCubit>();
    final state = cubit.state;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title)
          Padding(
            padding: EdgeInsets.only(bottom: context.rs(10)),
            child: Semantics(
              header: true,
              container: true,
              child: Text(
                t.mbTime,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.title),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        if (state.date == null)
          Text(
            t.mbPickDayFirst,
            style: TextStyle(
              fontSize: context.rf(TypeScale.small),
              color: scheme.onSurfaceVariant,
            ),
          ),
        if (state.hoursLoading)
          const Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4),
            ),
          )
        else if (state.hoursFailed && state.date != null)
          HoursLoadFailed(
            message: t.hoursLoadFailed,
            retryLabel: t.stateRetry,
            onRetry: () => cubit.selectDate(state.date!),
          )
        else if (state.date != null && state.hours.isEmpty)
          Text(
            t.protNoHours,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: context.rf(TypeScale.small),
              color: scheme.onSurfaceVariant,
            ),
          )
        else if (state.hours.isNotEmpty)
          // Mockup: roomy pills in 12-hour time, selected = ink.
          // iPad / Fold panes: the pills wrap onto rows instead of a
          // sideways row clipped at the pane edge (iPad_Booking). Beside
          // side navigation (Duo cover / inner: rail or column) they wrap
          // too — the boards fit every slot, none cut at the edge.
          TimePills(
            scroll:
                scroll &&
                MediaQuery.sizeOf(context).width < 600 &&
                !_besideSideNav(context),
            hours: state.hours,
            selected: state.hour,
            onSelect: cubit.selectHour,
          ),
      ],
    );
  }
}

final class _NavBar extends StatelessWidget {
  const _NavBar();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.watch<_BookingCubit>();
    final state = cubit.state;
    final scheme = Theme.of(context).colorScheme;

    final lang = context.watch<LocaleCubit>().state.languageCode;
    final d = state.date;
    // Mockup Booking2: the picked slot sits above «أكّد الحجز».
    // The picked package's price when the API sends one (never invented).
    final pkg = state.packages
        .where((p) => _BookingCubit.packageKey(p) == state.packageId)
        .firstOrNull;
    final price = [
      pkg?['price'],
      pkg?['netPrice'],
      pkg?['amount'],
    ].whereType<num>().firstOrNull;
    final picked = state.step == 3 && d != null && (state.hour ?? '').isNotEmpty;
    // Duo_Cover_Booking (sheet): no summary line — the CTA names the slot,
    // «أكّد الحجز · الثلاثاء 11:00 ص».
    final sheet = _SheetScope.of(context);
    final when = picked && !sheet
        ? '${dayMonthLabel(d, lang)}، '
              '${twelveHour(state.hour!, lang)}'
        : null;
    final confirmLabel = picked && sheet
        ? '${t.mbConfirm} · ${bookingWeekday(d, lang)} '
              '${twelveHour(state.hour!, lang)}'
        : t.mbConfirm;

    // Mockup sticky footer: hairline on top, one full-width 52px CTA (back
    // lives in the header).
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.94),
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.error || state.phase == _Phase.failed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    state.error
                        ? t.formCheckFields
                        : state.slotTaken
                        ? t.mbSlotTaken
                        : state.hourNotAllowed
                        ? t.bookingHourNotAllowed
                        : t.offersSubmitFailed,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: scheme.error,
                      fontSize: context.rf(TypeScale.small),
                    ),
                  ),
                ),
              if (when != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          when,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.label),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (price != null && price > 0)
                        PriceText(
                          price: price.toDouble(),
                          currency: t.currency,
                          contactForPrice: '',
                          fontSize: context.rf(TypeScale.label),
                        ),
                    ],
                  ),
                ),
              // Looks disabled until the step is complete; a tap still
              // flags what is missing (the fields turn red).
              ListenableBuilder(
                listenable: Listenable.merge([cubit.firstName, cubit.phone]),
                builder: (context, _) {
                  final ready = cubit.stepReady;
                  final scheme = Theme.of(context).colorScheme;
                  return FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: Corners.control,
                      ),
                      backgroundColor: ready
                          ? null
                          : scheme.onSurface.withValues(alpha: 0.12),
                      foregroundColor: ready
                          ? null
                          : scheme.onSurface.withValues(alpha: 0.45),
                      textStyle: TextStyle(
                        fontFamily: kAppFontFamily,
                        fontSize: context.rf(TypeScale.title),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: state.phase == _Phase.busy
                        ? null
                        : state.step < 3
                        ? cubit.next
                        : cubit.submit,
                    child: state.phase == _Phase.busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.4),
                          )
                        : Text(switch (state.step) {
                            1 => cubit.carPreset || cubit.carFirst
                                ? t.mbNextWhen
                                : t.mbNextCar,
                            // Board BookingCar: «التالي: اختر الخدمة».
                            2 => cubit.carFirst
                                ? t.mbNextService
                                : t.mbNextWhen,
                            _ => confirmLabel,
                          }),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _Success extends StatelessWidget {
  const _Success();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final state = context.read<_BookingCubit>().state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    // Mockup BookingDone: check, title, when, then «branch · service · car»,
    // the action group, a reminder caption and «تم».
    final svc = state.mainService;
    final service =
        svc?[lang == 'ar' ? 'nameAr' : 'nameEn']?.toString() ??
        _BookingCubit._name(svc);
    final car = state.mine ? state.myCar : null;
    final carName = car?.carLine(lang);
    final d = state.date;
    final when = [
      if (d != null) dayMonthLabel(d, lang),
      if ((state.hour ?? '').isNotEmpty) twelveHour(state.hour!, lang),
      // Board BookingDone: «الثلاثاء 20 أكتوبر، 11:00 ص».
    ].join(lang == 'ar' ? '، ' : ', ');
    // The branch the booking was sent to (the default one when the
    // customer kept it) — same fallback as the submit.
    final branch = state.branches
        .where(
          (b) => b.id == (state.branchId ?? state.branches.firstOrNull?.id),
        )
        .firstOrNull;
    final branchName = branch?.name(lang);
    final what = [
      branchName,
      service,
      carName,
    ].nonNulls.where((x) => x.isNotEmpty).join(' · ');
    DateTime? start;
    final hm = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(state.hour ?? '');
    if (d != null && hm != null) {
      start = DateTime(
        d.year,
        d.month,
        d.day,
        int.parse(hm.group(1)!),
        int.parse(hm.group(2)!),
      );
    }
    final messenger = ScaffoldMessenger.of(context);
    void failed(bool ok) {
      if (!ok) messenger.showSnackBar(SnackBar(content: Text(t.mbOpenFailed)));
    }

    final actions = <SuccessAction>[
      if (start != null)
        SuccessAction(
          icon: Icons.calendar_month_outlined,
          label: t.mbAddToCalendar,
          // Board: an action, not a page — no chevron.
          chevron: false,
          onTap: () async => failed(
            await addToCalendar(
              title: [
                service,
                carName,
              ].nonNulls.where((x) => x.isNotEmpty).join(' · '),
              start: start!,
              location: [
                branchName,
                branch?.addressText,
              ].nonNulls.where((x) => x.isNotEmpty).join('، '),
              origin: _originOf(context),
            ),
          ),
        ),
      if ((branchName ?? '').isNotEmpty)
        SuccessAction(
          icon: Icons.place_outlined,
          label: t.mbDirections,
          onTap: () async => failed(
            await openDirections(
              // The city in the user's language (the English UI used to
              // send cityAr).
              [
                t.mbBrandDealer,
                branchName,
                // The branch's own address when the dashboard has one.
                branch?.addressText,
                lang == 'ar'
                    ? branch?.cityAr ?? branch?.cityEn
                    : branch?.cityEn ?? branch?.cityAr,
              ].nonNulls.where((x) => x.trim().isNotEmpty).join(' '),
            ),
          ),
        ),
      // MaintenanceBranchDto.telephone: call the booked branch.
      if ((branch?.phoneText ?? '').isNotEmpty)
        SuccessAction(
          icon: Icons.call_outlined,
          label: t.mbCallBranch,
          chevron: false,
          onTap: () => callNumber(context, branch!.phoneText),
        ),
      // Reschedule / cancel live on the booking's order card.
      SuccessAction(
        icon: Icons.format_list_bulleted_rounded,
        label: t.mbChangeOrCancel,
        onTap: () {
          goFromSheet(context, Routes.tracking);
        },
      ),
    ];

    // Board BookingDone: a white page, so the action group reads as flat
    // rows.
    return ColoredBox(
      color: scheme.surface,
      child: LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        // BookingDone board: the mark sits 96 pt under the safe area.
        padding: const EdgeInsets.fromLTRB(24, 96, 24, 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (box.maxHeight - 120).clamp(0.0, double.infinity),
          ),
          child: IntrinsicHeight(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The check draws once and fires the `confirm` haptic on
                // this, the confirmation frame.
                // Boards BookingDone / ServicePaid: an ink disc, page-colour
                // check.
                Center(
                  child: CheckDraw(
                    size: 56,
                    fill: Theme.of(context).colorScheme.onSurface,
                    color: Theme.of(context).scaffoldBackgroundColor,
                  ),
                ),
                const SizedBox(height: 24),
                Semantics(
                  liveRegion: true,
                  header: true,
                  container: true,
                  child: Text(
                    t.mbDoneTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.display),
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                BookingRefLine(bookingId: state.bookingId),
                if (when.isNotEmpty || what.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    [when, what].where((x) => x.isNotEmpty).join('\n'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.bodyLarge),
                      height: 1.65,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                BranchFactsLines(branch: branch),
                const SizedBox(height: 28),
                SuccessActionGroup(actions: actions),
                const SizedBox(height: 14),
                Text(
                  t.mbDoneNote,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    height: 1.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                const SizedBox(height: 24),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: Corners.control,
                    ),
                    textStyle: TextStyle(
                      fontFamily: kAppFontFamily,
                      fontSize: context.rf(TypeScale.title),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(t.commonDone),
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}

/// Mockup section title (t-head: 17px bold) above a group.
final class _SecTitle extends StatelessWidget {
  const _SecTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
    child: Semantics(
      header: true,
      container: true,
      child: Text(
        text,
        style: TextStyle(fontSize: context.rf(TypeScale.title), fontWeight: FontWeight.w700),
      ),
    ),
  );
}

/// Mockup radio row (Booking1 `.li[role=radio]`): optional leading art, a
/// bold title over a muted line, and the radio at the end (22px brand disc
/// with a check when picked, an ink ring otherwise).
final class _RadioRow extends StatelessWidget {
  const _RadioRow({
    required this.selected,
    required this.title,
    this.sub = '',
    this.leading,
    this.onTap,
    this.minHeight = 64,
    this.subPrice,
    this.trailingCaption,
    this.radioFirst = false,
  });

  /// iPad_Booking cards put the radio at the start.
  final bool radioFirst;

  /// Muted caption before the radio (iPad_Booking «بعد الفحص»).
  final String? trailingCaption;

  /// Shown after the caption with the riyal glyph («مستحقة الآن · ⃀ 780»).
  final double? subPrice;

  final bool selected;
  final String title;
  final String sub;
  final double minHeight;
  final Widget? leading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dot = AnimatedContainer(
      duration: context.motion(const Duration(milliseconds: 160)),
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? scheme.primary : null,
        border: selected ? null : Border.all(color: scheme.outline, width: 1.5),
      ),
      child: selected
          ? Icon(Icons.check_rounded, size: 15, color: scheme.onPrimary)
          : null,
    );
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                if (radioFirst) ...[dot, const SizedBox(width: 12)],
                if (leading != null) ...[leading!, const SizedBox(width: 12)],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.bodyLarge),
                          height: 1.4,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (sub.isNotEmpty || subPrice != null)
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              [
                                if (sub.isNotEmpty) sub,
                                if (subPrice != null) '',
                              ].join(' · '),
                              style: TextStyle(
                                fontSize: context.rf(TypeScale.small),
                                height: 1.5,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            if (subPrice != null)
                              PriceText(
                                price: subPrice,
                                currency: '',
                                contactForPrice: '',
                                fontSize: context.rf(TypeScale.small),
                                color: scheme.onSurfaceVariant,
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
                if (trailingCaption != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    trailingCaption!,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.small),
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (!radioFirst) ...[const SizedBox(width: 12), dot],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

int _monthsSince(DateTime d) {
  final now = riyadhNow();
  final m = (now.year - d.year) * 12 + now.month - d.month;
  return m < 0 ? 0 : m;
}

/// Hairline between group rows, inset from the start like `.li+.li`.
final class _RowDivider extends StatelessWidget {
  const _RowDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) =>
      Divider(height: 1, thickness: 1, indent: 16, color: color);
}

/// Mockup 56×36 car thumbnail on the grey wash.
final class _CarThumb extends StatelessWidget {
  const _CarThumb({this.url});

  final String? url;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    // The app's car-thumb minimum (72×48, as finance and buy): at 56×36
    // the server photo's car read like a toy icon.
    child: Container(
      width: 72,
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: Corners.badge,
      ),
      clipBehavior: Clip.antiAlias,
      // Board Booking1: the sedan art when the car has no photo.
      child: (url ?? '').isEmpty
          ? const CarImageFallback(stage: false)
          : AppMedia(kind: MediaKind.carThumb, url: url, decodeWidth: 144),
    ),
  );
}

/// Mockup iPad_Booking: back + 24px title with the car under it; the
/// service type and branch in a 300px start pane; the calendar and times in
/// a card with the slot summary and «تأكيد الحجز» pinned at its foot.
final class _WideBooking extends StatelessWidget {
  const _WideBooking({this.stacked = false});

  /// Duo_Inner_Booking: service + branch above the calendar in one
  /// scrolling page — plain sections, no card — over a full-width footer
  /// (the slot and price, then «أكّد الحجز»).
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.watch<_BookingCubit>();
    final state = cubit.state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;
    final car = state.myCar!;
    final carLine = [
      car.carLine(lang),
      if ((car.meterReading ?? 0) > 0)
        '${formatNumber(car.meterReading!)} ${t.acKm}',
    ].join(' · ');
    final d = state.date;
    final branch = state.branches
        .where(
          (b) => b.id == (state.branchId ?? state.branches.firstOrNull?.id),
        )
        .firstOrNull;
    // Duo_Land_Booking (a short landscape window): the slot list sits in
    // the start pane, and the footer reads «date · time» over «branch ·
    // price». iPad keeps «date · time · branch» over «service · price».
    final short = MediaQuery.sizeOf(context).height < 720;
    final when = [
      if (d != null) dayMonthLabel(d, lang),
      if ((state.hour ?? '').isNotEmpty) twelveHour(state.hour!, lang),
      if (d != null && !short) ?branch?.name(lang),
    ].join(' · ');
    final svc = state.mainService;
    final service = svc == null
        ? ''
        : (svc[lang == 'ar' ? 'nameAr' : 'nameEn']?.toString() ??
              _BookingCubit._name(svc) ??
              '');
    final sub = d != null && short ? (branch?.name(lang) ?? '') : service;
    // The picked package's price, only when the API sends one.
    final pkg = state.packages
        .where((p) => _BookingCubit.packageKey(p) == state.packageId)
        .firstOrNull;
    final price = [
      pkg?['price'],
      pkg?['netPrice'],
      pkg?['amount'],
    ].whereType<num>().where((p) => p > 0).firstOrNull;
    final busy = state.phase == _Phase.busy;
    final spinner = const SizedBox(
      width: 20,
      height: 20,
      child: CircularProgressIndicator(strokeWidth: 2.4),
    );
    final buttonText = TextStyle(
      fontFamily: kAppFontFamily,
      fontSize: context.rf(TypeScale.title),
      fontWeight: FontWeight.w700,
    );
    final error = state.error || state.phase == _Phase.failed
        ? Text(
            state.error
                        ? t.formCheckFields
                        : state.slotTaken
                        ? t.mbSlotTaken
                        : state.hourNotAllowed
                        ? t.bookingHourNotAllowed
                        : t.offersSubmitFailed,
            style: TextStyle(color: scheme.error, fontSize: context.rf(TypeScale.small)),
          )
        : null;
    // At least 56 tall; large text grows it (the title and car line
    // overflowed a fixed 56 by 40 at 2× on Duo_Inner_Booking).
    final head =
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Row(
                  children: [
                    Tooltip(
                      message: MaterialLocalizations.of(
                        context,
                      ).backButtonTooltip,
                      child: Material(
                        color: scheme.surface,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => Navigator.of(context).maybePop(),
                          child: const SizedBox(
                            width: 44,
                            height: 44,
                            child: Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            container: true,
                            child: Text(
                              t.ghBookMaintenance,
                              style: TextStyle(
                                fontSize: context.rf(24),
                                height: 1.15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            carLine,
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.small),
                              height: 1.5,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );

    if (stacked) {
      // Duo_Inner_Booking: beside the app's own column (it carries the
      // status block) the page starts at the window top, the head 22 down.
      final appColumn = ShellNav.appColumnOf(context);
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          top: !appColumn,
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(16, appColumn ? 20 : 16, 16, 8),
                child: head,
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  children: const [
                    _Step1(wide: true, stacked: true),
                    _Step3(wide: true, stacked: true),
                  ],
                ),
              ),
              // Board: a full-width sticky bar — the slot and price on one
              // row, then the full-width CTA.
              DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.surface,
                  border: Border(top: BorderSide(color: scheme.outlineVariant)),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ?error,
                        if (d != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    [
                                      dayMonthLabel(d, lang),
                                      if ((state.hour ?? '').isNotEmpty)
                                        twelveHour(state.hour!, lang),
                                    ].join('، '),
                                    style: TextStyle(
                                      fontSize: context.rf(TypeScale.label),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (price != null)
                                  PriceText(
                                    price: price.toDouble(),
                                    currency: t.currency,
                                    contactForPrice: '',
                                    fontSize: context.rf(TypeScale.label),
                                  ),
                              ],
                            ),
                          ),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                            shape: RoundedRectangleBorder(
                              borderRadius: Corners.control,
                            ),
                            textStyle: buttonText,
                          ),
                          onPressed: busy ? null : cubit.submitWide,
                          child: busy ? spinner : Text(t.mbConfirm),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              head,
              const SizedBox(height: 16),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: 300, child: _Step1(wide: true, withTimes: short)),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Container(
                        decoration: softCardDecoration(context, radius: 20),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _Step3(wide: true, hideTimes: short),
                            ),
                            Container(
                              padding: const EdgeInsets.fromLTRB(
                                24,
                                14,
                                24,
                                18,
                              ),
                              decoration: BoxDecoration(
                                border: Border(
                                  top: BorderSide(color: scheme.outlineVariant),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        ?error,
                                        if (when.isNotEmpty)
                                          Text(
                                            when,
                                            style: TextStyle(
                                              fontSize: context.rf(TypeScale.bodyLarge),
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        if (sub.isNotEmpty || price != null)
                                          Wrap(
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              Text(
                                                [
                                                  if (sub.isNotEmpty) sub,
                                                  if (price != null) '',
                                                ].join(' · '),
                                                style: TextStyle(
                                                  fontSize: context.rf(TypeScale.small),
                                                  color:
                                                      scheme.onSurfaceVariant,
                                                ),
                                              ),
                                              if (price != null)
                                                PriceText(
                                                  price: price.toDouble(),
                                                  currency: '',
                                                  contactForPrice: '',
                                                  fontSize: context.rf(TypeScale.small),
                                                  color:
                                                      scheme.onSurfaceVariant,
                                                ),
                                            ],
                                          ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      minWidth: 220,
                                    ),
                                    child: FilledButton(
                                      style: FilledButton.styleFrom(
                                        minimumSize: const Size(220, 52),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        textStyle: buttonText,
                                      ),
                                      onPressed: busy
                                          ? null
                                          : cubit.submitWide,
                                      child: busy
                                          ? spinner
                                          : Text(t.mbConfirmWide),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One 48px row «إضافة قراءة العداد أو ملاحظة» that expands into the
/// optional odometer + notes fields.
final class _BookingExtras extends StatefulWidget {
  const _BookingExtras({required this.builder});

  final WidgetBuilder builder;

  @override
  State<_BookingExtras> createState() => _BookingExtrasState();
}

final class _BookingExtrasState extends State<_BookingExtras> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    if (_open) return widget.builder(context);
    return Semantics(
      button: true,
      expanded: false,
      child: InkWell(
        borderRadius: Corners.control,
        onTap: () => setState(() => _open = true),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Icon(Icons.add_rounded, size: IconSizes.m, color: scheme.onSurfaceVariant),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  t.mbAddExtras,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.label),
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The page's rect: anchors the iPad share popover of «أضف إلى التقويم».
Rect? _originOf(BuildContext context) {
  final box = context.findRenderObject();
  return box is RenderBox && box.hasSize
      ? box.localToGlobal(Offset.zero) & box.size
      : null;
}

/// A step's catalogue could not load (r31 #28): «تعذّر التحميل» + retry,
/// never an empty service / car / branch list.
final class _LoadFailed extends StatelessWidget {
  const _LoadFailed();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<_BookingCubit>();
    return Padding(
      key: const ValueKey('booking-load-failed'),
      padding: EdgeInsets.symmetric(vertical: context.rs(Space.xxl)),
      child: OfflineAwareError(
        offlineTitle: t.stateErrorTitle,
        onRetry: cubit.retryLoad,
        fallback: AppErrorState(
          title: t.stateErrorTitle,
          message: t.stateErrorBody,
          retryLabel: t.stateRetry,
          onRetry: cubit.retryLoad,
          compact: true,
        ),
      ),
    );
  }
}
