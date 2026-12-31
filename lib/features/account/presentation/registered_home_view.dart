import '../../vehicles/presentation/widgets/car_page.dart'
    show CarStageBox, heroCarBand;
import '../../usage/presentation/usage_screens.dart' show SeasonSlot;
import '../../../shared/layout/text_lines.dart';
import '../../../core/theme/app_palette.dart'
    show
        AppPalette,
        HeroOnImage,
        MediaInk,
        heroInk,
        heroIsLight,
        heroTextShadows;
import 'dart:async' show unawaited;
import '../../../core/theme/brand_states.dart';
import '../../../core/utils/bidi.dart' show bidiJoin;
import '../../../core/utils/car_name_join.dart';
import 'widgets/home_no_car.dart';
import '../../online_store/presentation/widgets/online_store_states.dart';
import 'widgets/home_loading_skeleton.dart';
import 'widgets/home_tile_details.dart';
import '../../parts/domain/parts_kit.dart' show PartsMaintenanceKit;
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart' show ValueListenable;
import '../../../core/utils/motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show OrdinalSortKey;
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/theme/theme_factory.dart'
    show hairlineOf, kAppFontFamily, kDarkHeroFoot;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/di/injector.dart';
import '../../../shared/widgets/sedan_illustration.dart';
import '../../../shared/widgets/copyable_value.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/utils/digits.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/layout/fold_layout.dart';
import '../../../shared/layout/fold_posture.dart';
import '../../../shared/widgets/app_header.dart';
import '../../../shared/remote/remote_slots.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/card_text_scale.dart';
import '../../../shared/widgets/offline_state.dart';
import '../../../core/network/connectivity_status.dart';
import '../../../core/network/data_freshness.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/keep_alive_section.dart';
import '../../../shared/widgets/quick_links_panel.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/domain/app_user.dart';
import '../../home/presentation/widgets/home_bits.dart';
import '../../../shared/widgets/page_dots.dart';
import '../../../shared/navigation/shell_nav.dart';
import '../../content/contact_screen.dart' show showBranchesSheet;
import '../../coupons/presentation/coupon_banner_carousel.dart';
import '../../coupons/presentation/dash_active_coupon_card.dart';
import '../../notifications/notifications.dart';
import '../../offers/bloc/offers_cubit.dart';
import '../../offers/data/offers_repository.dart';
import '../../offers/domain/offer_models.dart';
import '../../offers/domain/offer_time.dart';
import '../../offers/presentation/offers_screen.dart' show OfferPriceTag;
import '../../offers/presentation/offer_thumb.dart';
import '../../offers/presentation/offer_detail_sheet.dart'
    show showOfferDetailSheet;
import '../../settings/bloc/locale_cubit.dart';
import '../../settings/bloc/theme_cubit.dart' as settings;
import '../../jobcard/presentation/jobcard_pay_sheet.dart';
import '../../workshop/presentation/work_order_pay_panel.dart';
import '../../store/presentation/store_screen.dart'
    show StoreProtectionPackages;
import '../bloc/active_car_cubit.dart';
import 'hero_backdrop.dart';
import '../bloc/registered_home_cubit.dart';
import '../data/account_repository.dart';
import '../domain/account_models.dart';
import '../domain/order_presentation.dart';
import 'garage_sheets.dart';
import 'widgets/garage_expiry_card.dart';
import 'widgets/recall_widgets.dart';
import '../bloc/recalls_controller.dart';
import 'maintenance_booking_sheet.dart';
import 'pm_schedule_sheet.dart';
import 'service_history_sheet.dart';
import 'reschedule_booking_sheet.dart';
import '../../../shared/motion/live_dot.dart';
import '../../../shared/motion/workshop_progress.dart';
import '../../../shared/widgets/value_crossfade.dart';
import '../../../shared/motion/motion_tokens.dart';
import 'booking_handover.dart';
import '../../../core/config/feature_flags.dart';
import '../../../shared/widgets/time_pills.dart' show twelveHour;
import '../../../shared/widgets/app_dropdown.dart'
    show AppDropdownItem, showAppPicker;
import '../../workshop/data/live_tracking_repository.dart';
import '../../workshop/data/workshop_decisions_repository.dart';
import '../../workshop/domain/live_tracking_models.dart';
import '../../workshop/domain/workshop_decision_models.dart';
import '../../workshop/presentation/live_tracking_screen.dart';
import '../../workshop/presentation/home_live_extras.dart';
import '../../../core/config/feature_switches.dart';
import '../../../shared/widgets/chat_bubble_icon.dart';
import '../../../shared/widgets/app_media.dart';
import '../../../core/format/app_dates.dart';
import '../../../core/format/app_numbers.dart';
import '../../../core/design/tokens.dart';
import '../../../shared/contact/contact_links.dart';
import '../../../shared/icons/hj_icons.dart';
import '../../../shared/remote/pack_decor.dart';
import '../../../shared/widgets/action_pair.dart';

part 'registered_home_wide.dart';
part 'registered_home_duo.dart';

/// The registered-user home — "Your Car, Your Journey": greeting →
/// dynamic action card → my garage → quick actions (4 + all services) →
/// active journeys → offers tabs. The backend resolves the card + the
/// journeys priority; this view only renders.
final class RegisteredHomeView extends StatefulWidget {
  const RegisteredHomeView({super.key});

  @override
  State<RegisteredHomeView> createState() => _RegisteredHomeViewState();
}

/// «الجمعة، 30 يوليو 2026 • 9:00 ص»: the long date and the booked time in
/// the app's 12-hour format (the API sends «09:00:00»).
@visibleForTesting
String bookingWhenLine(String longDate, String? time, String lang) {
  final raw = (time ?? '').trim();
  return [
    longDate,
    if (raw.isNotEmpty) twelveHour(raw, lang),
  ].where((s) => s.isNotEmpty).join(' • ');
}

final class _RegisteredHomeViewState extends State<RegisteredHomeView> {
  /// Created here only when no shell [RegisteredHomeScope] is above.
  RegisteredHomeCubit? _own;
  String? _ownUser;
  RegisteredHomeCubit? _refreshed;

  @override
  void dispose() {
    _own?.close();
    super.dispose();
  }

  RegisteredHomeCubit _cubit(BuildContext context) {
    final user = context.select((AuthBloc b) => b.state.user);
    final hub = RegisteredHomeScope.maybeHubOf(context);
    if (hub != null) {
      final reused = hub.created;
      final cubit = hub.cubit;
      // Opening Home refreshes it exactly as a fresh cubit used to (cache
      // first, then one network refresh) — the same single request.
      if (reused && _refreshed != cubit) unawaited(cubit.load());
      _refreshed = cubit;
      return cubit;
    }
    if (_own == null || _ownUser != '${user?.id}') {
      _own?.close();
      _ownUser = '${user?.id}';
      _own = RegisteredHomeCubit(
        AccountRepository(sl<ApiClient>()),
        user: user,
      );
    }
    return _own!;
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<RegisteredHomeCubit>.value(value: _cubit(context)),
        BlocProvider(
          create: (_) => OffersCubit(
            OffersRepository(sl<ApiClient>()),
            withSupportedMap: true,
          ),
        ),
        // Global selected-garage-car (persisted); offers + protection follow.
        BlocProvider.value(value: sl<ActiveCarCubit>()),
      ],
      child: const _Body(),
    );
  }
}

/// The signed-in user's registered-home payload, shared app-wide: Home,
/// the iPad «اليوم» column ([TodayPanel]) and the tabletop glance
/// ([TabletopGlance]) all read ONE [RegisteredHomeCubit], created lazily
/// on first use and replaced when the user changes — a posture flip or a
/// visit to Orders never fires another registered-home request.
final class RegisteredHomeScope extends StatefulWidget {
  const RegisteredHomeScope({super.key, required this.child});

  final Widget child;

  /// The shared hub, or null outside the app shell (tests, previews).
  static RegisteredHomeHub? maybeHubOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_RegisteredHomeHubScope>()
      ?.hub;

  @override
  State<RegisteredHomeScope> createState() => _RegisteredHomeScopeState();
}

final class _RegisteredHomeScopeState extends State<RegisteredHomeScope> {
  RegisteredHomeHub? _hub;

  @override
  void dispose() {
    _hub?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.select(
      (AuthBloc b) =>
          b.state.status == AuthStatus.authenticated ? b.state.user : null,
    );
    final hub = _hub;
    if (hub == null || hub.user?.id != user?.id) {
      hub?.dispose();
      _hub = RegisteredHomeHub(user);
    }
    return _RegisteredHomeHubScope(hub: _hub!, child: widget.child);
  }
}

/// Holds the lazily created shared [RegisteredHomeCubit] for one user.
final class RegisteredHomeHub {
  RegisteredHomeHub(this.user);

  final AppUser? user;
  RegisteredHomeCubit? _cubit;

  /// Whether the cubit exists yet (it loads once, when first read).
  bool get created => _cubit != null;

  RegisteredHomeCubit get cubit => _cubit ??= RegisteredHomeCubit(
    AccountRepository(sl<ApiClient>()),
    user: user,
  );

  void dispose() => _cubit?.close();
}

final class _RegisteredHomeHubScope extends InheritedWidget {
  const _RegisteredHomeHubScope({required this.hub, required super.child});

  final RegisteredHomeHub hub;

  @override
  bool updateShouldNotify(_RegisteredHomeHubScope old) => old.hub != hub;
}

/// [TodayPanel] / [TabletopGlance]: the shared cubit when the shell scope
/// is there, else (tests) one owned by the widget.
final class _SharedHomeProvider extends StatefulWidget {
  const _SharedHomeProvider({required this.child});

  final Widget child;

  @override
  State<_SharedHomeProvider> createState() => _SharedHomeProviderState();
}

final class _SharedHomeProviderState extends State<_SharedHomeProvider> {
  RegisteredHomeCubit? _own;

  @override
  void dispose() {
    _own?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthBloc b) => b.state.user);
    final cubit =
        RegisteredHomeScope.maybeHubOf(context)?.cubit ??
        (_own ??= RegisteredHomeCubit(
          AccountRepository(sl<ApiClient>()),
          user: user,
        ));
    return MultiBlocProvider(
      providers: [
        BlocProvider<RegisteredHomeCubit>.value(value: cubit),
        BlocProvider.value(value: sl<ActiveCarCubit>()),
      ],
      child: widget.child,
    );
  }
}

final class _Body extends StatefulWidget {
  const _Body();

  @override
  State<_Body> createState() => _BodyState();
}

final class _BodyState extends State<_Body> {
  final _scroll = ScrollController();

  /// MOTION_V49 #4: header progress, linear to the scroll offset over the
  /// first [_HeroHeader.range] pt (0 = transparent over the hero, 1 = the
  /// compact glass bar). No timer: it follows the scroll.
  final _headerT = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final p = _scroll.hasClients
          ? (_scroll.offset / _HeroHeader.range).clamp(0.0, 1.0)
          : 0.0;
      if (p != _headerT.value) _headerT.value = p;
    });
    BookingHandover.confirmed.addListener(_onBooked);
  }

  /// MOTION_V49 #16: a booking was confirmed in the sheet — refetch so the
  /// reminder card appears (it fades in on mount, see [ReminderFadeIn]).
  void _onBooked() {
    if (mounted) context.read<RegisteredHomeCubit>().refresh();
  }

  @override
  void dispose() {
    BookingHandover.confirmed.removeListener(_onBooked);
    _scroll.dispose();
    _headerT.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final state = context.watch<RegisteredHomeCubit>().state;
    final cubit = context.read<RegisteredHomeCubit>();
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final noCar = garageForBrand(
      state.home.garage,
      context.watch<settings.ThemeCubit>().state.brandKey,
    ).isEmpty;

    final duo = duoHomeLayoutOf(context);
    final page = Column(
      children: [
        // FeatureFlags.recalls: a recall push / inbox row opens its sheet
        // here once the garage is loaded (draws nothing).
        RecallLinkHandler(
          cars: state.home.garage,
          ready: state.status == RegisteredHomeStatus.ready,
        ),
        // The ready state draws its own transparent header INSIDE the hero
        // (reference design); loading/error keep the standard header.
        if (state.status == RegisteredHomeStatus.error)
          const AppHeader(showMenu: false),
        Expanded(
          // MOTION_V49 #5: content fades in over 250 ms with a 4 px rise.
          child: SkeletonSwap(
            stateKey: state.status,
            child: switch (state.status) {
              // State_Loading: skeleton shaped like the home it replaces.
              RegisteredHomeStatus.loading => Stack(
                children: [
                  const HomeLoadingSkeleton(),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: _HeroHeader(progress: _headerT),
                  ),
                ],
              ),
              RegisteredHomeStatus.error => OfflineAwareError(
                offlineTitle: t.offlineHomeTitle,
                onRetry: cubit.load,
                onContact: () => context.push(Routes.contact),
                fallback: AppErrorState(
                  title: t.stateErrorTitle,
                  message: t.stateErrorBody,
                  retryLabel: t.stateRetry,
                  onRetry: cubit.load,
                ),
              ),
              // Every window wider than a phone (AppLayout: phone
              // landscape, iPad portrait, fold, rail, sidebar) gets the
              // mockup's dashboard; without a rail it sits under a top bar
              // (iPad_Portrait_Home / Fold_Open).
              // iPhone Duo / half-folded windows (Duo_* boards).
              RegisteredHomeStatus.ready when duo != null => _DuoHome(
                layout: duo,
                home: state.home,
                lang: lang,
              ),
              RegisteredHomeStatus.ready
                  when appLayoutOf(context) != AppLayout.phone =>
                _WideDashboard(home: state.home, lang: lang),
              RegisteredHomeStatus.ready => Stack(
                children: [
                  // Screen readers: the pinned header (menu, bell, cart) is
                  // painted over the list but read FIRST (sort key 0), so
                  // VoiceOver/TalkBack users never scroll the whole home to
                  // reach the menu.
                  Semantics(
                    sortKey: const OrdinalSortKey(1),
                    child: RefreshIndicator(
                      onRefresh: () {
                        // FeatureFlags.recalls: re-ask the per-VIN recalls.
                        unawaited(RecallsController.instance.refresh());
                        return cubit.refresh();
                      },
                      // Rebuilds when the remote section order changes.
                      child: RemoteConfigBuilder(
                        builder: (context, _) => ListView(
                        controller: _scroll,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.only(
                          // The header always sits over a stage: the car hero
                          // or (State_NoCar) the no-car stage.
                          top: 0,
                          bottom: context.rs(140),
                        ),
                        children: [
                          // Sections that own state (sliders, timers, section
                          // cubits, futures) are pinned with KeepAliveSection so
                          // scrolling away never disposes them — protection and
                          // offers used to refetch on every scroll-back.
                          // Reference-UI hero FIRST: full-bleed slider with the
                          // transparent header + tabs on top and the car-trio
                          // panel stacked over its bottom.
                          KeepAliveSection(
                            child: _HeroCarSlider(
                              home: state.home,
                              lang: lang,
                            ).animate().fadeIn(duration: 280.ms),
                          ),
                          // FeatureFlags.recalls: an open safety recall is the
                          // first thing under the car (dismissible per session).
                          RecallHomeBanner(
                            cars: state.home.garage,
                            margin: EdgeInsets.fromLTRB(
                              context.rs(16),
                              context.rs(12),
                              context.rs(16),
                              0,
                            ),
                          ),
                          // Remote config (REMOTE_CONFIG_SPEC §3): notice,
                          // soft update, the seasonal artwork + greeting and
                          // the popup slot; a zero-size box when none applies.
                          RemoteScreenTop(
                            screen: 'home',
                            padding: EdgeInsets.fromLTRB(
                              context.rs(16),
                              context.rs(12),
                              context.rs(16),
                              0,
                            ),
                            carModels: homeCarModels(state.home),
                          ),
                          // Mockup order: live status card (only while a car is
                          // in the workshop / booked), offers for my car, then
                          // the next-maintenance card. The garage lives in the
                          // hero swipe, so no car list here.
                          // Mockup HomeServiceDue: with nothing live, the
                          // next-maintenance card takes the live card's place
                          // right under the hero, with a book button.
                          if (!_hasLive(state.home) && state.home.car != null)
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                context.rs(16),
                                context.rs(12),
                                context.rs(16),
                                0,
                              ),
                              child: _ActiveCarCard(
                                home: state.home,
                                lang: lang,
                                withBook: true,
                              ),
                            ),
                          if (_hasLive(state.home))
                            KeepAliveSection(
                              child: _DynamicCard(
                                home: state.home,
                                lang: lang,
                                carShadow: false,
                              ),
                            ),
                          // Movable sections (remote `home.sections`,
                          // REMOTE_CONFIG_SPEC §3.5); with no config the
                          // board's order, everything shown.
                          for (final id in RemoteHomeSections.order())
                            ...switch (id) {
                              // Board: the three quick actions sit under the
                              // status card (they used to overlap the hero).
                              'quickActions' => [
                                _CarQuickTrio(home: state.home, lang: lang),
                                if (noCar) const NoCarQuickActions(),
                              ],
                              // Backlog #70: Istimara / insurance / Fahas dates
                              // (set in «سياراتي») due within 30 days.
                              'garageExpiry' => [
                                if (!noCar)
                                  GarageExpiryCard(
                                    margin: EdgeInsets.fromLTRB(
                                      context.rs(16),
                                      context.rs(12),
                                      context.rs(16),
                                      0,
                                    ),
                                    userId:
                                        context.select(
                                          (AuthBloc b) => b.state.user?.userId,
                                        ) ??
                                        0,
                                    cars: state.home.garage,
                                    lang: lang,
                                    dueOnly: true,
                                  ),
                              ],
                              // Board Home_CouponBanner: «قسائم حصرية» sits
                              // between the quick actions and the offers.
                              'coupons' => const [
                                KeepAliveSection(child: CouponBannerCarousel()),
                              ],
                              'offers' => [
                                KeepAliveSection(
                                  child: _OffersTabs(
                                    home: state.home,
                                    lang: lang,
                                  ),
                                ),
                              ],
                              // Board Main: «عروض لسيارتك» follows the quick
                              // actions; protection & tint (owner: every user
                              // state — the active car's packages, else the
                              // brand's catalogue) comes after the offers.
                              'protection' => [
                                KeepAliveSection(
                                  child: _HomeProtection(home: state.home),
                                ),
                              ],
                              'odometer' => [
                                if (!_hasLive(state.home) &&
                                    state.home.car != null)
                                  _OdometerCard(home: state.home, lang: lang),
                              ],
                              // Owner R9: past visits / invoices one tap away.
                              'serviceHistory' => [
                                if (state.home.car != null)
                                  Padding(
                                    padding: EdgeInsets.fromLTRB(
                                      context.rs(16),
                                      context.rs(12),
                                      context.rs(16),
                                      0,
                                    ),
                                    child: ServiceHistoryRow(home: state.home),
                                  ),
                              ],
                              // Not when the live slot already IS the car
                              // card (cardKind 'car' with an empty garage,
                              // e.g. a payload whose car is outside this
                              // brand's garage): it showed «حان موعد صيانة»
                              // twice.
                              'carCard' => [
                                if (homeShowsTrailingCarCard(state.home))
                                  Padding(
                                    padding: EdgeInsets.fromLTRB(
                                      context.rs(16),
                                      context.rs(20),
                                      context.rs(16),
                                      0,
                                    ),
                                    child: _ActiveCarCard(
                                      home: state.home,
                                      lang: lang,
                                    ),
                                  ),
                              ],
                              _ => const <Widget>[],
                            },
                        ],
                      ),
                      ),
                    ),
                  ),
                  // MOTION_V49 #4: one pinned header for the whole scroll —
                  // transparent over the hero at rest; over the first 120 pt
                  // the logo shrinks and fades, the compact title fades in and
                  // the glass blur rises (reduced motion: fixed glass bar).
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: Semantics(
                      sortKey: const OrdinalSortKey(0),
                      explicitChildNodes: true,
                      // Over the backdrop photo: the on-image header.
                      child: ValueListenableBuilder<bool>(
                        valueListenable: heroPhotoOn,
                        builder: (context, on, child) =>
                            HeroOnImage(on: on, child: child!),
                        child: _HeroHeader(progress: _headerT),
                      ),
                    ),
                  ),
                ],
              ),
            },
          ),
        ),
      ],
    );
    // r31 #29: offline over a cached home → «لا يوجد اتصال» + «آخر تحديث
    // 10:42», so a days-old workshop stage never reads as live.
    return OfflineStaleTop(
      scope: DataFreshness.home,
      enabled: state.status == RegisteredHomeStatus.ready,
      onRetry: () {
        ConnectivityStatus.instance.retry();
        cubit.refresh();
      },
      child: page,
    );
  }
}

/* ────────────────────── Hero car slider (reference UI) ────────────────────── */

/// The reference-kit hero: big car slider. Default tab = the user's own cars
/// (brand-scoped, with name + odometer overlay); the متجر تويوتا/لكزس tab
/// flips the slider to the online-store lineup. Swiping updates the dots;
/// tapping a MY car makes it the active one and opens its hub, tapping a
/// store car opens the store car sheet.
final class _HeroCarSlider extends StatefulWidget {
  const _HeroCarSlider({required this.home, required this.lang});

  final HomeState home;
  final String lang;

  @override
  State<_HeroCarSlider> createState() => _HeroCarSliderState();
}

final class _HeroCarSliderState extends State<_HeroCarSlider> {
  /// The name block, measured after layout (the car's band starts under it).
  final _titleKey = GlobalKey();
  double? _titleBlockHeight;

  int _page = 0;
  late final PageController _pager = PageController(initialPage: _page);

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  // Owner (build 35): the server's showroom backdrop is back behind the
  // car (garage_bg → car_bg → model Background, HeroBackdrops). Over a
  // photo the header goes on-image in both themes (HeroOnImage), with a
  // top scrim; the name block stays above the car.
  @override
  void deactivate() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) heroPhotoOn.value = false;
    });
    super.deactivate();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final brandKey = context.watch<settings.ThemeCubit>().state.brandKey;
    final cars = garageForBrand(widget.home.garage, brandKey);
    if (cars.isEmpty) {
      // State_NoCar: the stage greets and says no car is added yet; the
      // add-car card follows on the sheet.
      // The no-car stage is always dark: the header (wordmark, bell,
      // location, logo) uses the on-image ink, like over a photo.
      if (!heroPhotoOn.value) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => heroPhotoOn.value = true,
        );
      }
      return NoCarHero(lang: widget.lang);
    }

    // Full-bleed immersive hero (the reference design): the slider fills
    // edge-to-edge behind a transparent header; the car-trio panel stacks
    // over the hero bottom on a theme-colored sheet.
    // The hero extends under the status bar, so every fixed position below
    // offsets by the top inset or the rows collide.
    // Mockup: big "Camry 2024", then "44,700 km · ABC 12••"; a nicknamed
    // car shows the nickname big and «model year» leads the line under it.
    String titleOf(GarageCar car) => car.carTitle(widget.lang);
    String subtitleOf(GarageCar car) {
      final meter = car.meterReading;
      // Each part isolated: the km unit stays with its number.
      return bidiJoin([
        ?car.carSubtitle(widget.lang),
        if (meter != null && meter > 0) '${formatNumber(meter)} ${t.acKm}',
        if (car.plate(widget.lang).isNotEmpty) car.maskedPlate(widget.lang),
      ]);
    }

    final shown = cars[_page.clamp(0, cars.length - 1)];
    final backdrops = HeroBackdrops.of(brandKey);
    return ListenableBuilder(
      listenable: backdrops,
      builder: (context, _) {
        final photo = backdrops.forCar(shown, widget.lang) != null;
        if (heroPhotoOn.value != photo) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) heroPhotoOn.value = photo;
          });
        }
        return HeroOnImage(
          on: photo,
          child: Builder(
            builder: (context) =>
                _build(context, cars, shown, backdrops, titleOf, subtitleOf),
          ),
        );
      },
    );
  }

  Widget _build(
    BuildContext context,
    List<GarageCar> cars,
    GarageCar shown,
    HeroBackdrops backdrops,
    String Function(GarageCar) titleOf,
    String Function(GarageCar) subtitleOf,
  ) {
    final t = AppLocalizations.of(context);
    final topInset = MediaQuery.paddingOf(context).top;
    // Owner («حجمها صغّرته بزيادة»): the car spans the hero (the shared
    // rule, kHeroCarWidthFactor), so no neighbouring car peeks in beside
    // it — the dots under the car carry the swipe cue. Its band starts
    // under the name block of the car shown (every slide uses it).
    // The measured name block (after a frame) wins over the estimate: a
    // wrapped name at a large text size moves the car down, never under it.
    final carTop = math.max(
      _heroCarTop(context, titleOf(shown), subtitleOf(shown)),
      _titleBlockHeight == null
          ? 0.0
          : _heroTitleTop(context) + _titleBlockHeight! + context.rs(12),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final box = _titleKey.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return;
      final h = box.size.height;
      if (_titleBlockHeight == null || (h - _titleBlockHeight!).abs() > 0.5) {
        setState(() => _titleBlockHeight = h);
      }
    });
    // The hero ends where the content sheet (28 pt radius) starts; the
    // quick actions sit in the list under the status card.
    return SizedBox(
      // Tall enough that the car — not the name block — is the hero: the
      // stage under the title is ~165 pt, so the car spans the width.
      // The sheet edge hangs 24 pt below it.
      height: _heroHeight(context, carTop) + topInset,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: _slider(
              count: cars.length,
              // Swiping the hero IS choosing the car: everything below that
              // watches ActiveCarCubit (car card, trio, protection rail)
              // follows instantly — no need to open the car sheet first.
              onPage: (i) {
                final vin = cars.elementAtOrNull(i)?.vin;
                if ((vin ?? '').isNotEmpty) {
                  sl<ActiveCarCubit>().select(vin);
                }
              },
              itemBuilder: (context, i) {
                final car = cars[i];
                return _HeroSlide(
                  carTop: carTop,
                  image: car.image,
                  background: backdrops.forCar(car, widget.lang),
                  // Board Main: the hero stays neutral dark behind the sheet's
                  // rounded top — the dashboard's brand-red Overlay wash is
                  // not drawn on the phone hero (owner review).
                  primaryOverlay: false,
                  title: titleOf(car),
                  subtitle: subtitleOf(car),
                  onTap: () {
                    sl<ActiveCarCubit>().select(car.vin);
                    showVehicleHubSheet(
                      context,
                      car: car,
                      onChanged: context.read<RegisteredHomeCubit>().load,
                    );
                  },
                );
              },
            ),
          ),
          // Occasion pack: the hero frame over the slide's own stage,
          // fading out before the title and the car (no pack: nothing).
          const PackSlotFill(slot: 'homeHero', fadeDown: true),
          // ── Name + odometer (mock top-start block, white; sits under the
          // floating tabs row). MOTION_V49 #7: it stays put while the car
          // follows the finger and crossfades to the settled car's name and
          // km — no rolling. The slide itself carries the spoken label. ──
          PositionedDirectional(
            // Board Main: the name block 52 pt under the status bar.
            top: topInset + _heroTitleTop(context),
            start: context.rs(20),
            end: context.rs(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Flexible(
                  key: _titleKey,
                  child: IgnorePointer(
                    child: ExcludeSemantics(
                      child: ValueCrossfade(
                        valueKey:
                            '${shown.vin}#${_page.clamp(0, cars.length - 1)}',
                        liveRegion: false,
                        child: CardTextScale(
                          child: _HeroTitle(
                            title: titleOf(shown),
                            subtitle: subtitleOf(shown),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                // Board Main: «˅» beside the car name — the car switcher
                // (44 pt target): pick another garage car, or add one.
                IconButton(
                  tooltip: t.hmSwitchCar,
                  onPressed: () async {
                    final pick = await showAppPicker<int>(
                      context,
                      title: t.hmSwitchCar,
                      items: [
                        for (final (i, c) in cars.indexed)
                          AppDropdownItem(value: i, label: titleOf(c)),
                        AppDropdownItem(value: -1, label: t.acAddCarCta),
                      ],
                      selected: _page.clamp(0, cars.length - 1),
                    );
                    if (!mounted || pick == null) return;
                    if (pick < 0) {
                      if (context.mounted) {
                        showAddCarSheet(
                          context,
                          onAdded: context.read<RegisteredHomeCubit>().load,
                        );
                      }
                      return;
                    }
                    if (_pager.hasClients) {
                      final reduce = this.context.reduceMotion;
                      unawaited(
                        _pager.animateToPage(
                          pick,
                          duration: reduce
                              ? const Duration(milliseconds: 1)
                              : const Duration(milliseconds: 350),
                          curve: Curves.easeOutCubic,
                        ),
                      );
                    }
                  },
                  style: IconButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    foregroundColor: heroInk(context),
                  ),
                  icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 22),
                ),
                // FeatureFlags.recalls: «استدعاء» on the shown car.
                RecallTag(car: shown),
              ],
            ),
          ),
          // The header ON the hero is now the pinned scroll-reactive
          // _HeroHeader drawn by _Body above the list (MOTION_V49 #4).
          // Dark_Main: the hero's foot lightens to #16181A so the page's
          // darker sheet shows its rounded top edge (light: the sheet is
          // already lighter than the stage).
          if (Theme.of(context).brightness == Brightness.dark)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              // Under the car (its wheels end ~30 pt above the sheet).
              height: context.rs(34),
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        kDarkHeroFoot.withValues(alpha: 0),
                        kDarkHeroFoot,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          // ── Dots (above the trio panel, red like the mock); none for a
          // single car. ──
          if (_count > 1)
            Positioned(
              bottom: context.rs(12),
              left: 0,
              right: 0,
              child: Center(
                child: PageDots(
                  count: _count.clamp(0, 10),
                  index: _page.clamp(0, 9),
                  activeColor: heroInk(context),
                ),
              ),
            ),
          // ── The content sheet's rounded top edge over the hero bottom. ──
          Positioned(
            bottom: -context.rs(24),
            left: 0,
            right: 0,
            height: context.rs(28),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  int _count = 1;

  Widget _slider({
    required int count,
    required IndexedWidgetBuilder itemBuilder,
    void Function(int)? onPage,
  }) {
    if (_count != count) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _count = count);
      });
    }
    // MOTION_V49 #7: the car follows the finger (default drag) and settles
    // in ~350 ms with no overshoot; no parallax layer and no haptic (a swipe
    // is navigation, not a commit).
    return PageView.builder(
      controller: _pager,
      itemCount: count,
      physics: const _SettlePagePhysics(),
      onPageChanged: (i) {
        setState(() => _page = i);
        onPage?.call(i);
      },
      itemBuilder: itemBuilder,
    );
  }
}

/// The phone hero's minimum height under the status bar, at design scale.
const kHeroHeight = 258.0;

/// The car's band under the name block, its bottom band (the dots) and the
/// hero's height: tall enough that the car takes [kHeroCarWidthFactor] of
/// the width (the shared home-hero rule), never squeezed by the name block.
const double kHeroCarBottom = 34;

/// The hero's car name (Board Main: 24 pt bold) — measured by
/// [_heroCarTop] with the same style the name is drawn in.
const double _kHeroNameSize = 24;

double _heroHeight(BuildContext context, double carTop) => math.max(
  context.rs(kHeroHeight),
  carTop +
      heroCarBand(MediaQuery.sizeOf(context).width) +
      context.rs(kHeroCarBottom),
);

/// Where the name block starts under the status bar: 52 pt (Board Main),
/// lowered at a large text size by the name's extra line height so the
/// enlarged name never reaches the logos row above it.
double _heroTitleTop(BuildContext context) {
  final scaled = MediaQuery.textScalerOf(
    context,
  ).clamp(maxScaleFactor: kCardMaxTextScale).scale(_kHeroNameSize);
  return context.rs(52) + math.max(0, scaled - _kHeroNameSize);
}

/// Where the car's stage starts under the status bar: below the name +
/// subtitle block as it really lays out (its text capped like the cards;
/// a long name that wraps at a large system font moves the car down
/// instead of running over it — owner rule: nothing over the car).
double _heroCarTop(BuildContext context, String title, String subtitle) {
  final scaler = MediaQuery.textScalerOf(
    context,
  ).clamp(maxScaleFactor: kCardMaxTextScale);
  final dir = Directionality.of(context);
  // The block's width: the hero minus its insets (20 / 16) and the 44 pt
  // car switcher beside the name.
  final width = math.max(
    1.0,
    MediaQuery.sizeOf(context).width -
        context.rs(20) -
        context.rs(16) -
        44,
  );
  double measure(String text, TextStyle style) {
    if (text.isEmpty) return 0;
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: dir,
      textScaler: scaler,
      maxLines: context.lines(1),
    )..layout(maxWidth: width);
    final h = tp.height;
    tp.dispose();
    return h;
  }

  final block =
      measure(
        title,
        TextStyle(
          fontFamily: kAppFontFamily,
          fontSize: context.rf(_kHeroNameSize),
          height: 1.3,
          fontWeight: FontWeight.w700,
        ),
      ) +
      measure(
        subtitle,
        TextStyle(fontFamily: kAppFontFamily, fontSize: context.rf(TypeScale.label)),
      );
  // The name block starts 52 pt under the status bar (Board Main); the
  // switcher button is 44 pt tall.
  return math.max(
    context.rs(120),
    _heroTitleTop(context) + math.max(block, 44) + context.rs(12),
  );
}

/// Page physics whose settle is a critically damped spring tuned to land
/// in about 350 ms (MOTION_V49 #7) — no bounce, no overshoot.
final class _SettlePagePhysics extends PageScrollPhysics {
  const _SettlePagePhysics({super.parent});

  @override
  _SettlePagePhysics applyTo(ScrollPhysics? ancestor) =>
      _SettlePagePhysics(parent: buildParent(ancestor));

  @override
  SpringDescription get spring =>
      SpringDescription.withDampingRatio(mass: 1, stiffness: 360, ratio: 1);
}

/// Name + odometer over the hero (white, top-start).
final class _HeroTitle extends StatelessWidget {
  const _HeroTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        title,
        maxLines: context.lines(1),
        overflow: context.clip,
        style: TextStyle(
          fontSize: context.rf(_kHeroNameSize),
          height: 1.3,
          fontWeight: FontWeight.w700,
          color: heroInk(context),
          shadows: heroTextShadows(context),
        ),
      ),
      if (subtitle.isNotEmpty)
        Text(
          subtitle,
          maxLines: context.lines(1),
          overflow: context.clip,
          style: TextStyle(
            fontSize: context.rf(TypeScale.label),
            color: heroInk(context),
            shadows: heroTextShadows(context),
          ),
        ),
    ],
  );
}

/// The reference-design slide: a dark immersive card. Background = the
/// dashboard 'car_bg' media for this model (image or animated GIF, full
/// bleed) with a scrim; fallback = a brand-glow dark gradient so the design
/// holds before any backgrounds are uploaded. Name + odometer sit top-start
/// in white, exactly like the mock.
final class _HeroSlide extends StatelessWidget {
  const _HeroSlide({
    required this.carTop,
    required this.image,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.background,
    this.primaryOverlay = false,
  });

  /// The server's backdrop photo (HeroBackdrops), or null → neutral stage.
  final String? background;

  /// Where the car's band starts under the status bar (the name block
  /// above it, measured in the hero).
  final double carTop;
  final String? image;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  /// garage_bg Overlay flag: brand-primary gradient rising from the hero
  /// bottom and fading out at the center.
  final bool primaryOverlay;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final light = heroIsLight(context);
    return Semantics(
      button: true,
      // The visible name + km sit in the hero overlay (#7); the slide
      // carries them for screen readers.
      label: [title, subtitle].where((x) => x.isNotEmpty).join('. '),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: light ? MediaInk.heroLightEdge : MediaInk.panelLow,
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // ── Backdrop: the server photo (+ top scrim), else the
              // neutral stage ──
              if ((background ?? '').trim().isNotEmpty)
                HeroBackdropLayer(url: background!)
              else ...[
                // Board Main: a neutral stage centred low behind the car (no
                // brand-red wash) — light #EBECF0 → #E3E4E8, Dark_Main
                // #2A2D31 → #0B0C0D.
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, 0.9),
                      radius: 1.1,
                      colors: light
                          ? const [
                              MediaInk.heroLightCenter,
                              MediaInk.heroLightEdge,
                            ]
                          : const [MediaInk.heroTop, MediaInk.stage],
                      stops: const [0, 0.72],
                    ),
                  ),
                ),
              ],
              // Legibility scrim (top for the text, bottom for the dots):
              // only over dark artwork — the light stage keeps ink legible.
              if (!light && (background ?? '').trim().isEmpty)
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        MediaInk.scrim.withValues(alpha: 0.55),
                        Colors.transparent,
                        MediaInk.scrim.withValues(alpha: 0.35),
                      ],
                      stops: const [0, 0.45, 1],
                    ),
                  ),
                ),
              // garage_bg overlay: brand-primary glow rising from the bottom
              // edge and dissolving at the center (dashboard Overlay toggle).
              if (primaryOverlay)
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.center,
                      colors: [
                        scheme.primary.withValues(alpha: 0.85),
                        scheme.primary.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              // ── The car: the one car stage (CAR_CARD_SPEC) — an 8:3 box
              // centred between the name / km band and the dots, with the
              // contact shadow under the wheels; text never on the car. ──
              Positioned.fill(
                child: CarStageBox(
                  // Larger text pushes the car below the taller title block.
                  top: MediaQuery.paddingOf(context).top + carTop,
                  bottom: context.rs(kHeroCarBottom),
                  shadow: (image ?? '').trim().isNotEmpty,
                  photo: AppMedia(
                    kind: Theme.of(context).brightness == Brightness.light
                        ? MediaKind.carHero
                        : MediaKind.carHeroDark,
                    url: image,
                    decodeWidth: 400,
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

/* ──────────── Scroll-reactive hero header (MOTION_V49 #4) ──────────── */

/// The mock's app bar, pinned over the Home scroll. At rest it is fused
/// with the hero: brand roundel + HJ wordmark at the start, white bell and
/// branches at the end, no background. Over the first [range] pt of scroll
/// — linear to the offset, no timer — the logos ease 1 → .86 and take the
/// bar's colours (they never disappear), and a glass bar rises behind them
/// (blur 0 → 18, surface tint). Reduced motion: the fixed glass bar. A
/// stage is always under it (the car hero, or State_NoCar's).
final class _HeroHeader extends StatelessWidget {
  const _HeroHeader({required this.progress});

  /// 0 = at rest over the hero, 1 = compact glass bar.
  final ValueListenable<double> progress;

  /// Scroll distance (pt) over which the header changes.
  static const range = 120.0;

  /// Rest logo scale → compact (the logos stay, a touch smaller).
  static const _minScale = .86;

  /// Glass blur sigma at full progress.
  static const _maxBlur = 18.0;

  @override
  Widget build(BuildContext context) {
    final fixed = MotionTheme.of(context).reduced;
    if (fixed) return _bar(context, 1);
    return ValueListenableBuilder<double>(
      valueListenable: progress,
      builder: (context, p, _) => _bar(context, p),
    );
  }

  Widget _bar(BuildContext context, double p) {
    final t = AppLocalizations.of(context);
    final brandKey = context.watch<settings.ThemeCubit>().state.brandKey;
    final scheme = Theme.of(context).colorScheme;
    // White over the dark hero → the theme ink on the glass (the light
    // hero is ink already).
    final fg = Color.lerp(heroInk(context), scheme.onSurface, p)!;
    final lightHero = heroIsLight(context);
    final brandIcon = brandKey == 'lexus'
        ? 'assets/logos/lexus-ico.png'
        : 'assets/logos/toyota-ico.png';
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final side = isRtl ? 'right' : 'left';

    // The logos never leave the bar (owner): white over the dark hero, they
    // crossfade to the page header's colours as the glass rises (light
    // theme: the red emblem and the black wordmark; dark: unchanged).
    Widget toBar(Widget rest, Widget bar) => p <= 0
        ? rest
        : p >= 1
        ? bar
        : Stack(
            alignment: AlignmentDirectional.centerStart,
            children: [
              Opacity(opacity: 1 - p, child: rest),
              Opacity(opacity: p, child: bar),
            ],
          );
    Widget mark(Color? tint) => Image.asset(
      brandIcon,
      height: context.rs(26),
      fit: BoxFit.contain,
      color: tint,
    );
    Widget wordmark(String tone) => Image.asset(
      'assets/logos/logo-$side-$tone.png',
      height: context.rs(28),
      fit: BoxFit.contain,
    );
    final logos = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Board Main / State_Loading header: the emblem WHITE over the
        // dark hero (both brands), 26pt; a 22pt rule, 9pt each side; the
        // HJ lockup 28pt tall.
        toBar(
          mark(
            lightHero
                ? BrandStates.markTint(brandKey, onDark: false)
                : BrandStates.heroMarkTint,
          ),
          mark(BrandStates.markTint(brandKey, onDark: isDark)),
        ),
        SizedBox(width: context.rs(9)),
        Container(
          width: 1.1,
          height: context.rs(22),
          color: Color.lerp(
            lightHero
                ? scheme.outline.withValues(alpha: 0.8)
                : MediaInk.onMedia.withValues(alpha: 0.4),
            scheme.outline.withValues(alpha: 0.8),
            p,
          ),
        ),
        SizedBox(width: context.rs(9)),
        toBar(
          wordmark(lightHero ? 'black' : 'white'),
          wordmark(isDark ? 'white' : 'black'),
        ),
        // Remote seasonal badge beside the lockup (nothing when none).
        const SeasonalLogoBadge(),
      ],
    );

    final wing = context.rs(116);

    final content = SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          context.rs(10),
          context.rs(6),
          context.rs(10),
          context.rs(6),
        ),
        child: SizedBox(
          height: context.rs(44),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // The page's name for screen readers (the bar shows logos).
              Semantics(
                header: true,
                label: t.navHome,
                child: const SizedBox.shrink(),
              ),
              Row(
                children: [
                  // Start: brand roundel + HJ wordmark; eases 1 → .86
                  // from its start edge as the bar compacts.
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: ExcludeSemantics(
                        child: Transform.scale(
                          scale: 1 - (1 - _minScale) * p,
                          alignment: AlignmentDirectional.centerStart.resolve(
                            Directionality.of(context),
                          ),
                          child: Padding(
                            padding: EdgeInsetsDirectional.only(
                              start: context.rs(6),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: logos,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  // End: bell + branches (unchanged actions + tooltips) —
                  // dropped where side navigation already carries them
                  // (ShellNav).
                  SizedBox(
                    width: wing,
                    child: ShellNav.sideOf(context)
                        ? null
                        : FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerEnd,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                BlocBuilder<
                                  NotificationsCubit,
                                  (List<AppNotification>, int)
                                >(
                                  bloc: sl<NotificationsCubit>(),
                                  builder: (context, s) => IconButton(
                                    tooltip: t.notifTitle,
                                    onPressed: () =>
                                        showNotificationsSheet(context),
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                      minWidth: 44,
                                      minHeight: 44,
                                    ),
                                    icon: Badge(
                                      isLabelVisible: s.$2 > 0,
                                      label: Text('${s.$2}'),
                                      // Board Main: 24 pt header icons.
                                      child: Icon(
                                        Icons.notifications_none_rounded,
                                        size: IconSizes.l,
                                        color: fg,
                                      ),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: t.a11yBranches,
                                  onPressed: () => showBranchesSheet(context),
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 44,
                                    minHeight: 44,
                                  ),
                                  icon: Icon(
                                    Icons.location_on_outlined,
                                    size: IconSizes.l,
                                    color: fg,
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    // At rest there is no glass at all (nothing to blur or tint).
    if (p <= 0) return content;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: _maxBlur * p, sigmaY: _maxBlur * p),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surface.withValues(alpha: .78 * p),
            border: Border(
              bottom: BorderSide(
                color: scheme.outline.withValues(alpha: .4 * p),
              ),
            ),
          ),
          child: content,
        ),
      ),
    );
  }
}

/* ─────────────── Under-hero trio (mock's two-card row, ×3) ─────────────── */

/// The mock's row right under the hero: compact action cards tied to the
/// ACTIVE car — spare parts, protection & tinting packages, and service
/// booking. First card is brand-filled with a small CTA pill (like the
/// mock's red card); the others are light with icon + chevron.
final class _CarQuickTrio extends StatelessWidget {
  const _CarQuickTrio({required this.home, required this.lang});

  final HomeState home;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final brandKey = context.watch<settings.ThemeCubit>().state.brandKey;
    final active = resolveActiveCar(
      home.garage,
      brandKey,
      context.watch<ActiveCarCubit>().state,
    );
    if (active == null) return const SizedBox.shrink();

    // Mockup: three cards for THIS car — parts (brand-filled), protection
    // and booking. Tracking / buying / orders live in their own sections.
    final scheme = Theme.of(context).colorScheme;
    // Mockup: the short model name ("Camry 2024") under "Parts".
    final carName = active.carTitle(lang);
    // Mockup Main (v49): three equal white tiles — book a service, parts
    // for my car, contact us — red icon on top, label underneath.
    final large = MediaQuery.textScalerOf(context).scale(10) >= 12;
    // Large text on a narrow phone: one full-width tile a row, so a word
    // like «لسيارتي» never breaks mid-word in a third of the width.
    final stacked = large && MediaQuery.sizeOf(context).width < 430;
    Widget card(Object icon, String title, String hint, VoidCallback onTap) {
      final Widget Function({required Widget child}) slot = stacked
          ? ({required Widget child}) => child
          : ({required Widget child}) => Expanded(child: child);
      return slot(
        child: Semantics(
          button: true,
          label: hint.isEmpty ? title : '$title, $hint',
          excludeSemantics: true,
          child: Material(
            color: scheme.surface,
            borderRadius: Corners.control,
            child: InkWell(
              borderRadius: Corners.control,
              onTap: onTap,
              // Board .qa: 76 pt min, 24 pt icon, 6 pt gap, 12.5 pt bold.
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: context.rs(76)),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.rs(4),
                    vertical: context.rs(12),
                  ),
                  // Board LargeText_Main: at large text the icon sits beside
                  // the label so the words get the tile's full width.
                  child: Flex(
                    direction: large ? Axis.horizontal : Axis.vertical,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      HjIcon(icon, size: context.rs(24), color: scheme.primary),
                      SizedBox(
                        width: large ? context.rs(6) : 0,
                        height: large ? 0 : context.rs(6),
                      ),
                      if (large)
                        Flexible(
                          child: Text(
                            title,
                            textAlign: large
                                ? TextAlign.start
                                : TextAlign.center,
                            style: TextStyle(
                              color: scheme.onSurface,
                              fontSize: context.rf(12.5),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        )
                      else
                        Text(
                          title,
                          textAlign: large ? TextAlign.start : TextAlign.center,
                          style: TextStyle(
                            color: scheme.onSurface,
                            fontSize: context.rf(12.5),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.rs(16),
        context.rs(14),
        context.rs(16),
        0,
      ),
      child: IntrinsicHeight(
        child: Flex(
          direction: stacked ? Axis.vertical : Axis.horizontal,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            card(
              HjGlyph.calendar,
              t.wdBookService,
              '',
              () => showMaintenanceBookingSheet(context, car: active),
            ),
            SizedBox(width: context.rs(8), height: context.rs(8)),
            card(
              HjGlyph.parts,
              t.hmPartsForMyCar,
              carName,
              () => context.push(Routes.parts),
            ),
            // v49: protection lives in the store, orders in the طلباتي tab —
            // the third personal action is contact. Board Duo_Cover_Home:
            // beside side navigation (which carries branches & contact) the
            // trio is two tiles.
            if (!ShellNav.sideOf(context)) ...[
              SizedBox(width: context.rs(8), height: context.rs(8)),
              card(
                HjIcons.chat,
                t.contactTitle,
                '',
                () => context.push(Routes.contact),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/* ─────────────────────────── Greeting ─────────────────────────── */

/// Time-aware greeting on a LIVE brand panel: a primary-color gradient
/// that slowly "breathes" (its focus drifts side to side), the customer's
/// first name as the hero line, and a time-of-day icon roundel. The
/// animation only repaints this panel (AnimatedBuilder + RepaintBoundary;
/// the text/icon subtree is built once and passed as `child`), so it costs
/// a small gradient fill per frame — nothing else in the page rebuilds.
final class _Greeting extends StatefulWidget {
  const _Greeting({required this.lang});

  final String lang;

  @override
  State<_Greeting> createState() => _GreetingState();
}

final class _GreetingState extends State<_Greeting>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reduce motion: hold the loop still; resume when it is turned off.
    if (context.reduceMotion) {
      _glow.stop();
    } else if (!_glow.isAnimating) {
      _glow.repeat(reverse: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final user = context.select((AuthBloc b) => b.state.user);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // Saudi time (UTC+3, no DST) — the app serves KSA, so a device set to
    // another timezone must never flip the greeting.
    final hour = DateTime.now().toUtc().add(const Duration(hours: 3)).hour;
    final (greeting, timeIcon) = hour < 12
        ? (t.acGoodMorning, Icons.light_mode_rounded)
        : hour < 17
        ? (t.acGoodAfternoon, Icons.wb_sunny_rounded)
        : (t.acGoodEvening, Icons.dark_mode_rounded);
    final first =
        (user?.displayName(widget.lang) ?? '').split(' ').firstOrNull ?? '';

    // Static subtree — built ONCE, animated gradient paints behind it.
    final content = Padding(
      padding: EdgeInsets.all(context.rs(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Greeting + name on ONE line ("صباح الخير محمد"), baselines
                // aligned so the small greeting sits on the name's baseline.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      greeting,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.label),
                        fontWeight: FontWeight.w700,
                        color: scheme.primary,
                      ),
                    ),
                    if (first.isNotEmpty) ...[
                      SizedBox(width: context.rs(6)),
                      Flexible(
                        child: Text(
                          first,
                          maxLines: context.lines(1),
                          overflow: context.clip,
                          style: TextStyle(
                            fontSize: context.rf(21),
                            height: 1.15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                SizedBox(height: context.rs(4)),
                Text(
                  t.acGreetingSub,
                  style: TextStyle(
                    fontSize: context.rf(11.5),
                    height: 1.4,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: context.rs(12)),
          // Time-of-day roundel on solid brand color.
          Container(
            width: context.rs(46),
            height: context.rs(46),
            decoration: BoxDecoration(
              color: scheme.primary,
              shape: BoxShape.circle,
            ),
            child: Icon(timeIcon, size: 22, color: scheme.onPrimary),
          ),
        ],
      ),
    );

    return Padding(
          padding: EdgeInsets.fromLTRB(
            context.rs(16),
            context.rs(14),
            context.rs(16),
            context.rs(4),
          ),
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _glow,
              child: content,
              builder: (context, child) {
                // Breathing brand wash: the gradient origin drifts across the
                // panel and back. Flat — no shadow, no border.
                final v = _glow.value;
                return DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: LinearGradient(
                      begin: AlignmentDirectional(-1 + v * 1.2, -1),
                      end: AlignmentDirectional(1, 1 - v * 0.6),
                      colors: isDark
                          ? [
                              scheme.primary.withValues(alpha: 0.24),
                              scheme.surface,
                            ]
                          : [
                              scheme.primary.withValues(alpha: 0.16),
                              scheme.primary.withValues(alpha: 0.03),
                            ],
                    ),
                  ),
                  child: child,
                );
              },
            ),
          ),
        )
        .animate()
        .fadeIn(duration: 320.ms, curve: Curves.easeOut)
        .slideY(
          begin: 0.05,
          end: 0,
          duration: 340.ms,
          curve: Curves.easeOutCubic,
        );
  }
}

/* ─────────────────────── Dynamic action card ─────────────────────── */

final class _DynamicCard extends StatelessWidget {
  const _DynamicCard({
    required this.home,
    required this.lang,
    this.carShadow = true,
    this.padded = true,
  });

  /// The add-car card draws the brand car shadow (wide / Duo / Fold /
  /// iPad, which have no no-car hero); the phone's NoCarHero has it.
  final bool carShadow;

  /// Off inside lists that already pad 16 a side (Duo inner / book /
  /// tabletop): no second inset that squeezed the card.
  final bool padded;

  final HomeState home;
  final String lang;

  @override
  Widget build(BuildContext context) {
    // MOTION_V49 #16: a newly confirmed booking (or any new live card)
    // fades in over 250 ms when Home shows it; keyed by the card's
    // identity, so rebuilds of the same card never replay it.
    final identity = switch (home.cardKind) {
      'booking' => 'booking-${home.booking?.guid ?? home.booking?.receptionId}',
      'workorder' => 'workorder',
      final k => k,
    };
    return ReminderFadeIn(
      key: ValueKey(identity),
      child: _dynamicCardBody(context),
    );
  }

  Widget _dynamicCardBody(BuildContext context) {
    return Padding(
      padding: padded
          ? EdgeInsets.fromLTRB(
              context.rs(16),
              context.rs(12),
              context.rs(16),
              0,
            )
          : EdgeInsets.only(top: context.rs(12)),
      child: switch (home.cardKind) {
        // Mockup Main: the live card opens the car's tracking page (and
        // its decision sheet once FeatureFlags.workshopDecisions is on).
        'workorder'
            when FeatureFlags.multiWorkOrders && home.workOrders.length > 1 =>
          _MultiWorkOrders(home: home, lang: lang),
        'workorder' when home.workOrder != null => _trackable(
          context,
          home.workOrder!,
          WorkOrderCard(
            order: home.workOrder!,
            lang: lang,
            carName: _carNameFor(home, home.workOrder!, lang),
          ),
        ),
        'booking' when home.booking != null => _BookingCard(
          booking: home.booking!,
          lang: lang,
        ),
        // Usage profiles (flag off): an open season's card takes this
        // slot (Home_Season); otherwise the next-maintenance card.
        'car' when home.car != null => SeasonSlot(
          carId: home.car!.vin ?? '',
          carName: home.car!.carTitle(lang),
          fallback: _ActiveCarCard(home: home, lang: lang),
        ),
        _ => _AddCarCard(shadow: carShadow),
      },
    );
  }
}

/// The 'car' dynamic card, but for the SELECTED garage car: when the user
/// taps another car the card follows it — refetching that car's next-PM
/// instead of showing the server-picked first car's plan.
final class _ActiveCarCard extends StatefulWidget {
  const _ActiveCarCard({
    required this.home,
    required this.lang,
    this.withBook = false,
  });

  final HomeState home;
  final String lang;

  /// Service-due placement (HomeServiceDue): a full-width book button.
  final bool withBook;

  @override
  State<_ActiveCarCard> createState() => _ActiveCarCardState();
}

bool _hasLive(HomeState h) =>
    h.cardKind == 'workorder' || h.cardKind == 'booking' || h.garage.isEmpty;

/// Phone home: the trailing active-car card under the offers. Only beside a
/// live work order / booking — when the live slot itself is the 'car' card
/// (cardKind 'car' with an empty garage) it would draw the same card twice.
bool homeShowsTrailingCarCard(HomeState h) =>
    _hasLive(h) && h.car != null && h.cardKind != 'car';

/// How many active-car cards the phone home draws for [h]: the service-due
/// slot under the hero, the live slot's 'car' card and the trailing card.
@visibleForTesting
int homeCarCardCount(HomeState h) => [
  !_hasLive(h) && h.car != null,
  _hasLive(h) && h.cardKind == 'car' && h.car != null,
  homeShowsTrailingCarCard(h),
].where((shown) => shown).length;

final class _ActiveCarCardState extends State<_ActiveCarCard> {
  NextPm? _pm;
  String? _pmVin;

  @override
  Widget build(BuildContext context) {
    final brandKey = context.watch<settings.ThemeCubit>().state.brandKey;
    final activeVin = context.watch<ActiveCarCubit>().state;
    final active =
        resolveActiveCar(widget.home.garage, brandKey, activeVin) ??
        widget.home.car!;

    // The schedule sheet saved a reading or a new basis: refetch the
    // home (the first car's plan) and this card's own plan.
    void scheduleChanged() {
      if (!mounted) return;
      setState(() => _pmVin = null);
      context.read<RegisteredHomeCubit>().refresh();
    }

    // Server already resolved the first car's plan; reuse it when it matches.
    if (active.vin == widget.home.car?.vin) {
      return _CarCard(
        car: active,
        nextPm: widget.home.nextPm,
        lang: widget.lang,
        withBook: widget.withBook,
        onScheduleChanged: scheduleChanged,
      );
    }
    if (_pmVin != active.vin) {
      _pmVin = active.vin;
      _pm = null;
      final user = sl<AuthBloc>().state.user;
      AccountRepository(sl<ApiClient>())
          .nextPm(
            vin: active.vin ?? '',
            modelCode: active.modelCode ?? '',
            userId: user?.userId,
          )
          .then((pm) {
            if (mounted && _pmVin == active.vin) setState(() => _pm = pm);
          });
    }
    return _CarCard(
      car: active,
      nextPm: _pm,
      lang: widget.lang,
      withBook: widget.withBook,
      onScheduleChanged: scheduleChanged,
    );
  }
}

/// Live service tracking card — the ERP stage bar (verified statuses:
/// Open → InProcess → Under Test → Ready to Release → SentForPayment).
final class WorkOrderCard extends StatelessWidget {
  const WorkOrderCard({
    super.key,
    required this.order,
    required this.lang,
    this.carName,
  });

  final WorkOrder order;
  final String lang;

  /// Short model name of the car in the workshop («كامري»), when known.
  final String? carName;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    // Phase, stage, amount and action: the shared presenter.
    final p = OrderPresenter.workOrder(order);
    final idx = p.stageIndex;
    final headline = p.title(t, StageVocabulary.headline);
    final name = (carName ?? '').trim();
    void openJobCard() {
      if ((order.guid ?? '').isNotEmpty) {
        showJobCardPaySheet(context, guid: order.guid!);
      }
    }

    // Board Main: «● مباشر» + work-order no., «كامري الآن في» over the
    // stage headline, a five-segment bar (done ink, now brand), the
    // details link, then the visit line under a hairline.
    return PackCardCorner(
      child: Container(
      padding: EdgeInsets.all(context.rs(16)),
      decoration: softCardDecoration(context, radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            // Board: the «● مباشر» pill row is 26 pt tall.
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 26),
              child: Row(
                children: [
                  LiveDot(size: 8, color: scheme.primary),
                  SizedBox(width: context.rs(6)),
                  // «مباشر» keeps its natural width (a quarter of the row
                  // split it at 2× on iPad_Orders); the number takes the rest.
                  Text(
                    t.hmLive,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.label),
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                  SizedBox(width: context.rs(8)),
                  // ERP numbers can be long («JobOrd-2026/11/07010»): the
                  // number wraps at the end instead of pushing the row over.
                  if ((order.orderId ?? '').isNotEmpty)
                    Expanded(
                      child: Text(
                        t.hmWorkOrderNo(order.orderId!),
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(height: context.rs(12)),
          Semantics(
            container: true,
            child: Text(
              name.isEmpty
                  ? t.hmYourCarNowIn
                  // Board L_Main: the Lexus voice «سيارتك ES الآن في».
                  : _isLexus(context)
                  ? t.hmYourNamedCarNowIn(name)
                  : t.hmCarNowIn(name),
              style: TextStyle(
                fontSize: context.rf(TypeScale.small),
                height: 1.5,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          SizedBox(height: context.rs(4)),
          ValueCrossfade(
            valueKey: '${order.orderId}#$idx',
            child: Text(
              headline,
              style: TextStyle(
                fontSize: context.rf(TypeScale.display),
                height: 1.35,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(height: context.rs(12)),
          Semantics(
            label: '${idx + 1} / 5',
            child: ExcludeSemantics(
              child: Row(
                children: [
                  for (var i = 0; i < 5; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    Expanded(
                      child: Container(
                        height: 6,
                        decoration: BoxDecoration(
                          color: i < idx
                              ? scheme.onSurface
                              : i == idx
                              ? scheme.primary
                              : // Board `.steps span`: --line (dark: white 12 %,
                                // visible on the dark card — Dark_Main).
                                hairlineOf(scheme),
                          borderRadius: Corners.pill,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          // Awaiting payment (SentForPayment): status line, amount due and
          // «ادفع الآن» — the same block on every home layout.
          if (OrderActionPanel.shows(p))
            OrderActionPanel(presentation: p)
          // Ready to Release: the bill is known but not payable yet.
          // A remaining of 0 (already settled) shows no amount.
          else if ((p.phase is OrderReady || p.awaitingPayment) &&
              p.amountDue != null) ...[
            SizedBox(height: context.rs(12)),
            // The label takes the room left by the amount and wraps: a
            // narrow card (phone landscape's side column, large text) must
            // never push the amount past the edge.
            Row(
              children: [
                Expanded(
                  child: Text(
                    t.acAmountDue,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.label),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                SizedBox(width: context.rs(Space.s)),
                PriceText(
                  price: p.amountDue!,
                  currency: '',
                  contactForPrice: '',
                  fontSize: context.rf(TypeScale.subtitle),
                  color: scheme.onSurface,
                ),
              ],
            ),
            if (p.sadadNumber.isNotEmpty)
              CopyableValue(
                label: t.cpySadadNo,
                value: p.sadadNumber,
                showLabel: false,
                leading: '${t.acSadad}:',
                style: TextStyle(
                  fontSize: context.rf(TypeScale.caption),
                  fontWeight: FontWeight.w400,
                  color: scheme.onSurfaceVariant,
                ),
              ),
          ],
          // Board Main: optional decision row, «جاهزة اليوم 4:30 م» with the
          // details link, and the visit line (planned payloads behind
          // FeatureFlags.workshopDecisions / liveTrackingDetails).
          _LiveExtras(order: order, lang: lang, onDetails: openJobCard),
        ],
      ),
    ),
    );
  }
}

final class _LiveExtras extends StatefulWidget {
  const _LiveExtras({
    required this.order,
    required this.lang,
    required this.onDetails,
  });

  final WorkOrder order;
  final String lang;
  final VoidCallback onDetails;

  @override
  State<_LiveExtras> createState() => _LiveExtrasState();
}

final class _LiveExtrasState extends State<_LiveExtras> {
  LiveTrackingDetails? _details;
  AdditionalItem? _pending;

  @override
  void initState() {
    super.initState();
    final guid = widget.order.guid ?? '';
    if (guid.isEmpty) return;
    final api = sl<ApiClient>();
    if (FeatureFlags.liveTrackingDetails) {
      LiveTrackingRepository(api).details(guid).then((d) {
        if (mounted && d != null) setState(() => _details = d);
      });
    }
    if (FeatureFlags.workshopDecisions) {
      WorkshopDecisionsRepository(api).load(guid).then((r) {
        final item = r.data?.items
            .where((i) => i.decision == ItemDecision.pending)
            .firstOrNull;
        if (mounted && item != null) setState(() => _pending = item);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = widget.lang;
    final order = widget.order;
    final eta = _details?.etaAt;
    final branch = _details?.branch(lang) ?? '';
    String clock(DateTime d) => twelveHour(
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}',
      lang,
    );
    final now = DateTime.now();
    final etaToday =
        eta != null &&
        eta.year == now.year &&
        eta.month == now.month &&
        eta.day == now.day;
    final visit = order.dateIn == null
        ? null
        : [
            formatDate(order.dateIn!, DatePatterns.weekdayDayMonth, lang),
            if (order.dateIn!.hour != 0) clock(order.dateIn!),
            if (branch.isNotEmpty) branch,
          ].join(' · ');
    final details = TextButton(
      style: TextButton.styleFrom(
        minimumSize: const Size(44, 44),
        padding: EdgeInsets.zero,
        foregroundColor: AppPalette.of(context).link,
        textStyle: TextStyle(
          fontFamily: kAppFontFamily,
          fontSize: context.rf(TypeScale.bodyLarge),
          fontWeight: FontWeight.w700,
        ),
      ),
      onPressed: widget.onDetails,
      child: Text(t.hmDetails),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_pending != null) ...[
          SizedBox(height: context.rs(12)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: Corners.control,
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Semantics(
                    container: true,
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: t.hmPendingItem,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          TextSpan(text: ' · ${_pending!.shortName(lang)} '),
                          // Board: «⃀ 320» — the riyal sign, a hair space and the
                          // amount as one LTR run (no trailing space, so the row
                          // fits on one line like the board).
                          riyalAmountSpan(formatNumber(_pending!.amount)),
                        ],
                      ),
                      // 12.5 pt so «… ⃀ 320» fits on one line like the board.
                      style: TextStyle(fontSize: context.rf(12.5), height: 1.5),
                      // The riyal glyph must not grow the line (board row is 13/1.5).
                      strutStyle: StrutStyle(
                        fontSize: context.rf(12.5),
                        height: 1.56,
                        forceStrutHeight: true,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (order.guid != null && order.guid!.isNotEmpty) ...[
          SizedBox(height: context.rs(eta != null ? 12 : 4)),
          Row(
            children: [
              if (eta != null)
                Expanded(
                  child: Semantics(
                    container: true,
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text:
                                '${etaToday ? t.hmReadyToday : '${t.hmReadyOn} ${formatDate(eta, DatePatterns.dayMonth, lang)}'} ',
                          ),
                          TextSpan(
                            text: clock(eta),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.label),
                        height: 1.5,
                      ),
                    ),
                  ),
                )
              else
                const Spacer(),
              details,
            ],
          ),
        ],
        if (visit != null) ...[
          // Board: hairline 12 pt under the row above, text 10 pt below it.
          SizedBox(height: context.rs(12)),
          Divider(height: 1, color: hairlineOf(scheme)),
          SizedBox(height: context.rs(10)),
          Row(
            children: [
              Icon(
                Icons.calendar_today_outlined,
                size: 18,
                color: scheme.onSurfaceVariant,
              ),
              SizedBox(width: context.rs(8)),
              Expanded(
                child: Semantics(
                  container: true,
                  child: Text(
                    t.hmVisitOn(visit),
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.small),
                      height: 1.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Live card wrapped as the tap target that opens the car's tracking page.
Widget _trackable(BuildContext context, WorkOrder o, Widget card) => Semantics(
  container: true,
  button: true,
  // Keep the card's lines as their own nodes (status, stage, ETA…) so a
  // screen reader can step through them; the card itself stays the button.
  explicitChildNodes: true,
  hint: AppLocalizations.of(context).trlTitle,
  child: GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => context.push(
      LiveTrackingScreen.location(
        o.guid ?? o.orderId ?? '',
        decide: FeatureFlags.workshopDecisions,
      ),
    ),
    child: card,
  ),
);

/// Board MainMulti (behind [FeatureFlags.multiWorkOrders]): «سيارتان في
/// الورشة · اسحب للتبديل» over a swipeable rail of live cards, one per car.
final class _MultiWorkOrders extends StatelessWidget {
  const _MultiWorkOrders({required this.home, required this.lang});

  final HomeState home;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final orders = home.workOrders;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: context.rs(4)),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  container: true,
                  child: Text(
                    t.hmCarsInWorkshop(orders.length),
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.label),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Semantics(
                container: true,
                child: Text(
                  t.hmSwipeToSwitch,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: context.rs(10)),
        // Overflow the page gutter so the next card peeks at the edge.
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, o) in orders.indexed) ...[
                  if (i > 0) SizedBox(width: context.rs(10)),
                  SizedBox(
                    width: context.rs(318),
                    child: _trackable(
                      context,
                      o,
                      WorkOrderCard(
                        order: o,
                        lang: lang,
                        carName: _carNameFor(home, o, lang),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The garage car [order] is for — its VIN, else its plate; the active car
/// first (garage VINs can repeat). Null when neither matches: the caller
/// then names no car rather than the active or first one (owner report: a
/// Prado invoice under «Toyota Crown Majesta»).
GarageCar? homeCarForOrder(HomeState home, WorkOrder order) =>
    OrderPresenter.homeWorkOrder(home, order).car;

/// Short model name («كامري») of the garage car [order] is for, if any.
String? _carNameFor(HomeState home, WorkOrder order, String lang) =>
    OrderPresenter.homeWorkOrder(home, order).carShortName(lang);

/// Compact stage progress bar (dots + connectors + labels).
final class StageBar extends StatelessWidget {
  const StageBar({
    super.key,
    required this.labels,
    required this.activeIndex,
    this.onBrand = false,
  });

  final List<String> labels;
  final int activeIndex;

  /// White-on-brand variant for the gradient hero card.
  final bool onBrand;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final inactive = onBrand
        ? scheme.onPrimary.withValues(alpha: 0.3)
        : scheme.outline;
    final labelActive = onBrand ? scheme.onPrimary : scheme.onSurface;
    final labelInactive = onBrand
        ? scheme.onPrimary.withValues(alpha: 0.55)
        : scheme.onSurfaceVariant;
    return Column(
      children: [
        // Mockup: one segment per stage — done = ink, current = brand,
        // still to come = hairline grey.
        // Fill sweeps up to the current stage when shown / on advance.
        // MOTION_V49 #8: a quiet stepped line; nothing repeats.
        WorkshopProgress(
          count: labels.length,
          current: activeIndex,
          trackColor: inactive,
          colorOf: (i) => i < activeIndex
              ? (onBrand ? scheme.onPrimary : scheme.onSurface)
              : (onBrand ? scheme.onPrimary : scheme.primary),
        ),
        SizedBox(height: context.rs(6)),
        Row(
          children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(
                child: Text(
                  labels[i],
                  textAlign: i == 0
                      ? TextAlign.start
                      : i == labels.length - 1
                      ? TextAlign.end
                      : TextAlign.center,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.micro),
                    fontWeight: i == activeIndex
                        ? FontWeight.w700
                        : FontWeight.w600,
                    color: i <= activeIndex ? labelActive : labelInactive,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

final class _BookingCard extends StatelessWidget {
  const _BookingCard({required this.booking, required this.lang});

  final UpcomingBooking booking;
  final String lang;

  /// Website myBookings cancel cycle: confirm → App_ServiceRequestDelete
  /// (ownership + status gated in SQL, soft-delete kept for audit, ops
  /// notified) → refresh so the card disappears.
  Future<void> _cancelBooking(BuildContext context, String lang) async {
    final isAr = lang == 'ar';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isAr
              ? 'هل أنت متأكد من إلغاء الحجز؟'
              : 'Are you sure you want to cancel this booking?',
          style: const TextStyle(
            fontSize: TypeScale.bodyLarge,
            fontWeight: FontWeight.w700,
          ),
        ),
        // Owner 11-02: side by side while both labels fit, else stacked.
        actions: [
          ActionPair(
            secondaryLabel: isAr ? 'تراجع' : 'Keep booking',
            primaryLabel: isAr ? 'إلغاء الحجز' : 'Cancel booking',
            labelStyle: Theme.of(ctx).textTheme.labelLarge ?? const TextStyle(),
            hPadding: 24,
            secondary: TextButton(
              style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(isAr ? 'تراجع' : 'Keep booking', textAlign: TextAlign.center),
            ),
            primary: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(isAr ? 'إلغاء الحجز' : 'Cancel booking', textAlign: TextAlign.center),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final user = sl<AuthBloc>().state.user;
    final err = await AccountRepository(sl<ApiClient>()).cancelBooking(
      guid: booking.guid ?? '',
      custId: user?.custId ?? '',
      reason: isAr
          ? 'تم الإلغاء من قِبل العميل عبر التطبيق'
          : 'Cancelled by customer via app',
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            err == null
                ? (isAr ? 'تم إلغاء الحجز' : 'Booking cancelled')
                : (err.isNotEmpty
                      ? err
                      : (isAr
                            ? 'تعذّر إلغاء الحجز'
                            : 'Could not cancel booking')),
          ),
        ),
      );
    if (err == null) {
      context.read<RegisteredHomeCubit>().refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final onBrand = scheme.onSurface;
    final date = booking.orderdate == null
        ? ''
        : booking.orderdate!.toIso8601String().substring(0, 10);

    // "Friday, July 30, 2026 • 18:00" — localized long date like the mock.
    final longDate = booking.orderdate == null
        ? date
        : formatDate(
            booking.orderdate!,
            DatePatterns.weekdayCommaDayMonthYear,
            lang,
          );
    final when = bookingWhenLine(longDate, booking.ordertime, lang);

    // Note line (mock's "Traction control system update"): the booked
    // car's name resolved via chassis, else the booking reference.
    final garage = context.read<RegisteredHomeCubit>().state.home.garage;
    final bookedCar = OrderPresenter.booking(booking, garage: garage).car;
    final note = bookedCar != null
        ? bookedCar.carLine(lang)
        : (booking.receptionId ?? '').trim();

    // Mockup: white card, ink text; the brand colour is kept for the
    // primary action only.
    return Container(
      padding: EdgeInsets.all(context.rs(20)),
      decoration: softCardDecoration(context, radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Badge line — icon + small bold uppercase label (mock style).
          Row(
            children: [
              Icon(Icons.event_repeat_rounded, size: 17, color: onBrand),
              SizedBox(width: context.rs(8)),
              Expanded(
                child: Text(
                  t.acUpcomingBooking.toUpperCase(),
                  maxLines: context.lines(1),
                  overflow: context.clip,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.caption),
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                    color: onBrand,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: context.rs(14)),
          Text(
            booking.description(lang),
            maxLines: context.lines(2),
            overflow: context.clip,
            style: TextStyle(
              fontSize: context.rf(TypeScale.headline),
              height: 1.2,
              fontWeight: FontWeight.w700,
              color: onBrand,
            ),
          ),
          SizedBox(height: context.rs(10)),
          Text(
            when,
            style: TextStyle(
              fontSize: context.rf(TypeScale.label),
              fontWeight: FontWeight.w500,
              color: onBrand.withValues(alpha: 0.8),
            ),
          ),
          if (note.isNotEmpty) ...[
            SizedBox(height: context.rs(8)),
            Row(
              children: [
                Icon(
                  Icons.check_circle_outline_rounded,
                  size: IconSizes.s,
                  color: onBrand.withValues(alpha: 0.85),
                ),
                SizedBox(width: context.rs(7)),
                Expanded(
                  child: Text(
                    note,
                    maxLines: context.lines(1),
                    overflow: context.clip,
                    style: TextStyle(
                      fontSize: context.rf(12.5),
                      fontWeight: FontWeight.w600,
                      color: onBrand.withValues(alpha: 0.92),
                    ),
                  ),
                ),
              ],
            ),
          ],
          SizedBox(height: context.rs(18)),
          SizedBox(
            width: double.infinity,
            child: Builder(
              builder: (context) {
                // Reschedule / cancel — the authoritative gate lives in the
                // SQL procs (ownership + status='Created'); the app only
                // needs a GUID. The upcoming feed's status strings vary, so
                // gating on them here would wrongly disable editable bookings.
                final canEdit = (booking.guid ?? '').isNotEmpty;
                // Side by side while both labels fit their half on one
                // line, else stacked (the reschedule on top): «تعديل
                // الموعد» wrapped beside «إلغاء الحجز» even at 1180.
                final reschedule = FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(44),
                          padding: EdgeInsets.symmetric(
                            horizontal: context.rs(12),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: Corners.media,
                          ),
                          textStyle: TextStyle(
                            fontFamily: kAppFontFamily,
                            fontSize: context.rf(TypeScale.label),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: canEdit
                            ? () async {
                                final changed =
                                    await showRescheduleBookingSheet(
                                      context,
                                      booking,
                                    );
                                if (changed == true && context.mounted) {
                                  context.read<RegisteredHomeCubit>().refresh();
                                }
                              }
                            : null,
                        // A narrow column (Fold «اليوم», a Duo half row):
                        // the label wraps instead of running past the
                        // card's edge.
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.edit_calendar_rounded,
                              size: IconSizes.s,
                            ),
                            SizedBox(width: context.rs(8)),
                            Flexible(
                              child: ButtonText(
                                lang == 'ar' ? 'تعديل الموعد' : 'Reschedule',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      );
                if (!canEdit) return reschedule;
                return ActionPair(
                  primaryStart: true,
                  gap: context.rs(8),
                  primary: reschedule,
                  primaryLabel: lang == 'ar' ? 'تعديل الموعد' : 'Reschedule',
                  secondary: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: Size(context.rs(44), 44),
                          shape: RoundedRectangleBorder(
                            borderRadius: Corners.media,
                          ),
                          side: BorderSide(
                            color: onBrand.withValues(alpha: 0.6),
                          ),
                          foregroundColor: onBrand,
                          textStyle: TextStyle(
                            fontFamily: kAppFontFamily,
                            fontSize: context.rf(12.5),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: () => _cancelBooking(context, lang),
                        child: Text(
                          lang == 'ar' ? 'إلغاء الحجز' : 'Cancel',
                          textAlign: TextAlign.center,
                        ),
                        ),
                  secondaryLabel: lang == 'ar' ? 'إلغاء الحجز' : 'Cancel',
                  labelStyle: TextStyle(
                    fontSize: context.rf(TypeScale.label),
                    fontWeight: FontWeight.w700,
                  ),
                  hPadding: context.rs(12) + IconSizes.s + context.rs(8),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Appointment-card style (reference mock): white floating surface, a row of
/// status chips on top, avatar-style car thumb + bold name + info chips in
/// the middle, and soft-tinted pill actions at the bottom. Fully static
/// widgets — no per-frame work, cheap to rebuild.
final class _CarCard extends StatelessWidget {
  const _CarCard({
    required this.car,
    required this.nextPm,
    required this.lang,
    this.withBook = false,
    this.onScheduleChanged,
  });

  final GarageCar car;
  final NextPm? nextPm;
  final String lang;
  final bool withBook;

  /// A reading or the schedule basis changed in the schedule sheet.
  final VoidCallback? onScheduleChanged;

  void _openSchedule(BuildContext context) =>
      showPmScheduleSheet(context, car: car, onChanged: onScheduleChanged);

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final pm = nextPm;
    final next = pm?.nextPmkm;
    final rawLeft = pm?.remainingKM;
    final overdue = rawLeft != null && rawLeft < 0;
    final left = overdue ? null : rawLeft;
    final pastPlan = pm?.pastPlan ?? false;
    // Progress from where this step starts (the last service, or the
    // step below when worked out from the odometer) to the next one.
    final progress = pm?.progress;
    final lastDate = pm?.lastPmDate ?? car.maintenanceLastDate;

    // Board HomeServiceDue: «حان موعد صيانة 45,000 كم», the bar, one ink2
    // sentence, then the full-width book button.
    if (withBook) {
      final sentence = [
        if (left != null) t.hmPmLeftSentence(formatNumber(left)),
        if (overdue) t.svcPlanOverdueSentence(formatNumber(-rawLeft)),
        if (pastPlan)
          t.svcPlanPastPlanAdvise
        else if (next == null)
          t.acPmNeedsReading,
        if (lastDate != null)
          t.acLastVisit(formatDate(lastDate, DatePatterns.monthDay, lang)),
      ].join(' ');
      return Container(
        padding: EdgeInsets.all(context.rs(16)),
        decoration: softCardDecoration(context, radius: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Board HomeServiceDue: «حان موعد صيانة 45,000 كم» whether the
            // service is due soon or already overdue. Tapping it opens the
            // full schedule (steps, last service, odometer, basis).
            Semantics(
              button: true,
              hint: t.svcPlanOpenA11y,
              child: InkWell(
                onTap: () => _openSchedule(context),
                borderRadius: Corners.control,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        next != null
                            ? t.acPmOverdue(formatNumber(next))
                            : pastPlan
                            ? t.svcPlanPastPlanShort
                            : t.acLastMaintenance,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.subtitle),
                          height: 1.4,
                          fontWeight: FontWeight.w700,
                        ),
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
            if (progress != null) ...[
              SizedBox(height: context.rs(12)),
              ClipRRect(
                borderRadius: Corners.pill,
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  color: scheme.primary,
                  backgroundColor: scheme.outlineVariant,
                ),
              ),
            ],
            if (sentence.isNotEmpty) ...[
              SizedBox(height: context.rs(12)),
              Text(
                sentence,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.label),
                  height: 1.5,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            if (warrantyEndingSoon(car.warrantyUntil, DateTime.now())) ...[
              SizedBox(height: context.rs(10)),
              _WarrantySoonLine(car: car, lang: lang),
            ],
            SizedBox(height: context.rs(14)),
            // Board HomeServiceDue: the brand «book» button and «موعد آخر»
            // (another time) as a secondary one — equal halves, one line
            // each; stacked (book on top) when either label would not fit
            // (owner 11-02: the shared ActionPair rule).
            Builder(
              builder: (context) {
                final label = TextStyle(
                  fontFamily: kAppFontFamily,
                  fontSize: context.rf(TypeScale.bodyLarge),
                  fontWeight: FontWeight.w700,
                );
                return ActionPair(
                  primaryLabel: t.wdBookService,
                  secondaryLabel: t.hmBookOther,
                  labelStyle: label,
                  hPadding: context.rs(12),
                  gap: context.rs(10),
                  primaryStart: true,
                  primary: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: Size.fromHeight(context.rs(46)),
                      padding: EdgeInsets.symmetric(horizontal: context.rs(12)),
                      shape: RoundedRectangleBorder(
                        borderRadius: Corners.control,
                      ),
                      textStyle: label,
                    ),
                    onPressed: () =>
                        showMaintenanceBookingSheet(context, car: car),
                    child: Text(t.wdBookService, textAlign: TextAlign.center),
                  ),
                  secondary: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: Size.fromHeight(context.rs(46)),
                      padding: EdgeInsets.symmetric(horizontal: context.rs(12)),
                      foregroundColor: scheme.onSurface,
                      side: BorderSide(color: scheme.outlineVariant),
                      shape: RoundedRectangleBorder(
                        borderRadius: Corners.control,
                      ),
                      textStyle: label.copyWith(fontWeight: FontWeight.w600),
                    ),
                    onPressed: () =>
                        showMaintenanceBookingSheet(context, car: car),
                    child: Text(t.hmBookOther, textAlign: TextAlign.center),
                  ),
                );
              },
            ),
          ],
        ),
      );
    }

    // Mockup: "45,000 km service · 300 km left", a brand progress bar and
    // a muted line with the last visit. Tap = the car's schedule (booking
    // is its footer button).
    return Material(
      color: scheme.surface,
      borderRadius: Corners.card,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openSchedule(context),
        child: Padding(
          padding: EdgeInsets.all(context.rs(16)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Large text: «باقي 300 كم» goes under the title, which
              // keeps the card's width at the reader's size.
              Flex(
                direction:
                    context.largeText ? Axis.vertical : Axis.horizontal,
                crossAxisAlignment: context.largeText
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  // Wraps at spaces only («صيانة 45,0/00 كم» at 2×).
                  expandedUnless(
                    context.largeText,
                    WordSafeText(
                      next != null
                          ? (overdue
                                ? t.acPmOverdue(formatNumber(next))
                                : t.acPmTitle(formatNumber(next)))
                          : pastPlan
                          ? t.svcPlanPastPlanShort
                          : t.acLastMaintenance,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.subtitle),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (left != null)
                    Text(
                      t.acPmLeft(formatNumber(left)),
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
              if (progress != null) ...[
                SizedBox(height: context.rs(10)),
                ClipRRect(
                  borderRadius: Corners.pill,
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    color: scheme.primary,
                    backgroundColor: scheme.outlineVariant,
                  ),
                ),
              ],
              SizedBox(height: context.rs(8)),
              Text(
                [
                  if (pastPlan)
                    t.svcPlanPastPlanAdvise
                  else if (next == null)
                    t.acPmNeedsReading,
                  if (lastDate != null)
                    t.acLastVisit(
                      formatDate(lastDate, DatePatterns.monthDay, lang),
                    ),
                ].join(' · '),
                style: TextStyle(
                  fontSize: context.rf(TypeScale.small),
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (warrantyEndingSoon(car.warrantyUntil, DateTime.now())) ...[
                SizedBox(height: context.rs(10)),
                _WarrantySoonLine(car: car, lang: lang),
              ],
              if (withBook) ...[
                SizedBox(height: context.rs(14)),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: Size.fromHeight(context.rs(50)),
                    shape: RoundedRectangleBorder(borderRadius: Corners.media),
                    textStyle: TextStyle(
                      fontFamily: kAppFontFamily,
                      fontSize: context.rf(TypeScale.bodyLarge),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  onPressed: () =>
                      showMaintenanceBookingSheet(context, car: car),
                  child: Text(t.wdBookService),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The garage row's warranty ends within 90 days (and has not ended):
/// the honest reason to book a check while repairs are still covered.
/// Only real `warrantyUntil` data — no row, no line.
@visibleForTesting
bool warrantyEndingSoon(DateTime? until, DateTime now) {
  if (until == null) return false;
  final today = DateTime(now.year, now.month, now.day);
  final end = DateTime(until.year, until.month, until.day);
  final days = end.difference(today).inDays;
  return days >= 0 && days <= 90;
}

/// «ينتهي الضمان 12 مارس · احجز فحصًا قبل انتهائه» on the phone car card
/// (the iPad card shows the warranty year already). Tap books a service.
final class _WarrantySoonLine extends StatelessWidget {
  const _WarrantySoonLine({required this.car, required this.lang});

  final GarageCar car;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final date = formatDate(car.warrantyUntil!, DatePatterns.dayMonth, lang);
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: Corners.control,
        onTap: () => showMaintenanceBookingSheet(context, car: car),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: TapTarget.min),
          child: Row(
            children: [
              HjGlyphIcon(
                HjGlyph.shieldCheck,
                size: IconSizes.m,
                color: scheme.primary,
              ),
              SizedBox(width: context.rs(8)),
              Expanded(
                child: Text(
                  t.hmWarrantyEndsSoon(date),
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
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

final class _AddCarCard extends StatelessWidget {
  const _AddCarCard({this.shadow = false});

  /// Show the brand's car as a shadow above the message.
  final bool shadow;

  /// State_NoCar: a white card — neutral disc with the car icon, title,
  /// how-to line and the full-width «أضف سيارة».
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: Corners.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (shadow)
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 300),
                  child: SedanIllustration(
                    tone: scheme.brightness == Brightness.dark
                        ? MediaInk.scrim
                        : kCarShadowTone,
                    // The card is the theme surface: placeholder ink
                    // follows the theme, never a fixed light / dark.
                    onDark: scheme.brightness == Brightness.dark,
                  ),
                ),
              ),
            ),
          StoreStateMessage(
            icon: const Icon(Icons.add_circle_outline_rounded),
            title: t.homeNoCarTitle,
            message: t.homeNoCarBody,
            actionLabel: t.acAddCarShort,
            onAction: () => showAddCarSheet(
              context,
              onAdded: context.read<RegisteredHomeCubit>().load,
            ),
          ),
        ],
      ),
    );
  }
}

/* ───────────────────────── My garage ───────────────────────── */

/* ─────────────────────── Quick actions ─────────────────────── */

/// "Quick Links"-style strip — thin wrapper over the shared
/// [QuickLinksPanel] (one white panel, filled primary tile, plain tiles,
/// scroll-progress bar).
/* ─────────────────────── Active journeys ─────────────────────── */

/* ────────────── Protection packages for MY car (home) ────────────── */

final class _HomeProtection extends StatelessWidget {
  const _HomeProtection({required this.home});

  final HomeState home;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final car = resolveActiveCar(
      home.garage,
      context.select((settings.ThemeCubit c) => c.state.brandKey),
      context.watch<ActiveCarCubit>().state,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: t.homeProtection,
          actionLabel: t.homeViewAll,
          onAction: () => context.push(Routes.protection),
        ),
        StoreProtectionPackages(car: car),
      ],
    );
  }
}

/* ───────────────────────── Offers tabs ───────────────────────── */

/// "لك | عروض السيارات | عروض الصيانة" — one /offers payload, tabbed.
/// "For you" personalizes by the user's own car brand (spec R1 level).
final class _OffersTabs extends StatelessWidget {
  const _OffersTabs({
    required this.home,
    required this.lang,
    this.compact = false,
    this.stacked = false,
  });

  final HomeState home;
  final String lang;

  /// iPad dashboard: one compact card instead of the rail.
  final bool compact;

  /// Fold «اليوم» pane (mockup Fold_Open): the section header over up to
  /// two offer rows, stacked instead of the rail.
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    // Remote `home.sections` (REMOTE_CONFIG_SPEC §3.5) may hide it.
    if (!RemoteHomeSections.visible('offers')) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    // No clock in the offers state: this rebuilds on data changes only;
    // OfferDayBuilder re-filters at Riyadh midnight / on resume.
    final offersState = context.select((OffersCubit c) => c.state);
    if (offersState.status != OffersStatus.ready ||
        offersState.offers.isEmpty) {
      return const SizedBox.shrink();
    }
    return OfferDayBuilder(
      builder: (context, now) => _buildOffers(context, t, offersState, now),
    );
  }

  Widget _buildOffers(
    BuildContext context,
    AppLocalizations t,
    OffersState offersState,
    DateTime now,
  ) {
    // Visibility follows the ACTIVE THEME brand (Toyota theme → Toyota
    // offers), exactly like the offers page; the user's car only powers the
    // "لسيارتك" badge + ordering.
    final themeBrand = context.select(
      (settings.ThemeCubit c) => c.state.brandKey == 'lexus' ? '2' : '1',
    );
    // "لك" matches against ALL the user's cars: an offer shows only when
    // one of their cars is in its supported list.
    final cars = home.garage;

    // The supported map is loaded once by the OffersCubit (never per
    // rebuild: the countdown ticks rebuild this every second).
    final matched = <int>{};
    for (final row in offersState.supportedMap) {
      final offerId = int.tryParse('${row['offerId'] ?? row['OfferId']}');
      if (offerId == null) continue;
      final type = '${row['productTypeId'] ?? row['ProductTypeId'] ?? ''}';
      final group = '${row['groupId'] ?? row['GroupId'] ?? ''}';
      final brand = '${row['brandId'] ?? row['BrandId'] ?? ''}';
      final hit = cars.any(
        (car) =>
            (type.isNotEmpty && type == car.type) ||
            (group.isNotEmpty && group == car.productGroupId) ||
            (type.isEmpty && group.isEmpty && brand == car.brandDbId),
      );
      if (hit) matched.add(offerId);
    }
    // Board: the chip names the car («لكامري 2024») when it is known.
    final active = resolveActiveCar(
      home.garage,
      context.select((settings.ThemeCubit c) => c.state.brandKey),
      context.watch<ActiveCarCubit>().state,
    );
    final carLabel = active == null
        ? null
        : [
            (lang == 'ar' ? active.groupAr : active.groupEn) ??
                active.displayName(lang),
            active.year ?? '',
          ].map((x) => x.trim()).where((x) => x.isNotEmpty).join(' ');
    return _OffersTabsBody(
      carLabel: carLabel,
      // Live offers only: expired / not-yet-started never reach the home.
      offers: offersState.liveOffers(now),
      now: now,
      carBrandDbId: themeBrand,
      matchedOfferIds: matched,
      lang: lang,
      title: t.iaOffersForCar,
      compact: compact,
      stacked: stacked,
    );
  }
}

final class _OffersTabsBody extends StatelessWidget {
  const _OffersTabsBody({
    required this.offers,
    required this.now,
    required this.carBrandDbId,
    required this.lang,
    required this.title,
    this.matchedOfferIds = const {},
    this.compact = false,
    this.stacked = false,
    this.carLabel,
  });

  final bool compact;
  final bool stacked;

  /// «كامري 2024» for the offer chip; null → «لسيارتك».
  final String? carLabel;

  final List<SiteOffer> offers;
  final DateTime now;
  final String? carBrandDbId;
  final Set<int> matchedOfferIds;
  final String lang;
  final String title;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return BlocProvider(
      create: (_) => _TabCubit(),
      child: Builder(
        builder: (context) {
          // v49: only offers for the user's own car; everything else is
          // one tap away through «كل العروض».
          final filtered = offers
              .where(
                (o) =>
                    (carBrandDbId == null || o.visibleForBrand(carBrandDbId)) &&
                    matchedOfferIds.contains(o.id),
              )
              .toList();
          // Owner R9: never hide the brand's offers — with nothing matched
          // to the user's car (no supported-map rows, no car yet), the
          // brand's live offers show without the «لسيارتك» chip.
          final forCar = filtered.isNotEmpty;
          if (!forCar) {
            filtered.addAll(homeFallbackOffers(offers, carBrandDbId, now));
          }
          if (filtered.isEmpty) return const SizedBox.shrink();
          final heading = forCar ? title : t.offersTitle;
          if (compact) {
            return _DashOfferCard(
              offer: filtered.first,
              now: now,
              lang: lang,
              forCar: forCar,
              // Boards iPad_Home / iPad_Rail_Home: a compact text row.
              banner:
                  !ShellNav.sideOf(context) ||
                  ShellNav.kindOf(context) == ShellNavKind.column,
            );
          }
          if (stacked) {
            // Fold_Open: «عروض لسيارتك · عرض الكل», then two offer rows.
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader(
                  title: heading,
                  actionLabel: t.homeViewAll,
                  onAction: () => context.push(Routes.offers),
                ),
                for (final o in filtered.take(2))
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      16,
                      0,
                      16,
                      12,
                    ),
                    child: _DashOfferCard(
                      offer: o,
                      now: now,
                      lang: lang,
                      eyebrow: forCar,
                      forCar: forCar,
                    ),
                  ),
              ],
            );
          }

          final tags = offerHeroTags('home', filtered.map((o) => o.slug));
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: heading,
                actionLabel: t.iaAllOffers,
                onAction: () => context.push(Routes.offers),
              ),
              // Banner cards (~3/4 of the phone, the next one peeks): the
              // offer's full 16:9 artwork with the «for your car» chip,
              // then category, title and days left.
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: context.rs(16)),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, o) in filtered.indexed) ...[
                        if (i > 0) SizedBox(width: context.rs(12)),
                        SizedBox(
                          width: offerRailCardWidth(context),
                          child: _HomeOfferCard(
                            offer: o,
                            now: now,
                            lang: lang,
                            carLabel: carLabel,
                            forCar: forCar,
                            heroTag: tags[i],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Brand-visible offers that have not ended, in catalog order — what the
/// home shows when none is matched to the user's car.
@visibleForTesting
List<SiteOffer> homeFallbackOffers(
  List<SiteOffer> offers,
  String? brandDbId,
  DateTime now,
) => offers
    .where((o) => o.visibleForBrand(brandDbId) && o.isLiveAt(now))
    .take(8)
    .toList();

/// Route of the home «سجل الصيانة» entry: the tracking hub on its
/// completed maintenance orders (existing orders-tracking endpoint).
const serviceHistoryRoute = '${Routes.tracking}?kind=maintenance&done=1';

/// «سجل الصيانة» — one row with the last visit (date · km) that opens the
/// completed maintenance orders. Shown whenever the user has a car.
final class ServiceHistoryRow extends StatelessWidget {
  const ServiceHistoryRow({super.key, required this.home});

  final HomeState home;

  @override
  Widget build(BuildContext context) {
    // Remote `home.sections` (REMOTE_CONFIG_SPEC §3.5) may hide it.
    if (!RemoteHomeSections.visible('serviceHistory')) {
      return const SizedBox.shrink();
    }
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final car =
        resolveActiveCar(
          home.garage,
          context.select((settings.ThemeCubit c) => c.state.brandKey),
          context.watch<ActiveCarCubit>().state,
        ) ??
        home.car;
    final pm = car?.vin == home.car?.vin ? home.nextPm : null;
    final date = pm?.lastPmDate ?? car?.maintenanceLastDate;
    final km = pm?.lastPmkm;
    final sub = [
      if (date != null)
        t.acLastVisit(formatDate(date, DatePatterns.yMMMd, lang)),
      // The periodic step done («صيانة 30,000 كم»), not an odometer.
      if (km != null && km > 0) t.acNextServiceKm(formatNumber(km)),
    ].join(' · ');
    return Semantics(
      container: true,
      button: true,
      child: Container(
        decoration: softCardDecoration(context, radius: 20),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: Corners.card,
            // The car's own visits with us; the tracking hub only when
            // there is no car to ask about.
            onTap: () => car != null
                ? showServiceHistorySheet(context, car: car)
                : context.push(serviceHistoryRoute),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: context.rs(16),
                  vertical: context.rs(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.history_rounded, color: scheme.primary),
                    SizedBox(width: context.rs(12)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.hmServiceHistory,
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.bodyLarge),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            sub.isEmpty ? t.hmServiceHistorySub : sub,
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.small),
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _TabCubit extends Cubit<int> {
  _TabCubit() : super(0);
  void set(int i) => emit(i);
}

/// Board Main «عروض لسيارتك» card: the offer's 16:9 artwork with a white
/// «لسيارتك» chip, then category, title and days left. The artwork flies
/// into the offer detail ([heroTag]).
final class _HomeOfferCard extends StatelessWidget {
  const _HomeOfferCard({
    required this.offer,
    required this.now,
    required this.lang,
    this.carLabel,
    this.forCar = true,
    this.heroTag,
  });

  final String? heroTag;
  final String? carLabel;

  /// False for a brand offer shown without a car match: no «لسيارتك» chip.
  final bool forCar;
  final SiteOffer offer;
  final DateTime now;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final end = offer.endDate;
    final days = end == null || !end.isAfter(now)
        ? null
        : offerDaysLeft(end, now);
    final image = offer.image(lang);
    final daysStyle = TextStyle(
      fontSize: context.rf(TypeScale.small),
      height: 1.4,
      color: scheme.onSurfaceVariant,
    );
    return Semantics(
      container: true,
      button: true,
      child: CardTextScale(
        child: Container(
          decoration: softCardDecoration(context, radius: 20),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: Corners.card,
              onTap: () => showOfferDetailSheet(
                context,
                offer.slug,
                heroTag: heroTag,
                image: image,
              ),
              child: Padding(
                padding: EdgeInsets.all(context.rs(8)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OfferImage(
                      url: image,
                      altUrl: offer.imageAlt(lang),
                      heroTag: heroTag,
                      overlay: forCar
                          ? PositionedDirectional(
                              top: 8,
                              start: 8,
                              end: 8,
                              child: Align(
                                alignment: AlignmentDirectional.topStart,
                                child: _ForCarChip(
                                  label: (carLabel ?? '').isEmpty
                                      ? t.offersForYourCar
                                      : t.hmForCar(
                                          joinableCarName(carLabel!, lang),
                                        ),
                                ),
                              ),
                            )
                          : null,
                    ),
                    Padding(
                      padding: EdgeInsetsDirectional.fromSTEB(
                        context.rs(6),
                        context.rs(10),
                        context.rs(6),
                        context.rs(4),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (offer.typeName(lang).isNotEmpty) ...[
                            Text(
                              offer.typeName(lang),
                              maxLines: context.lines(1),
                              overflow: context.clip,
                              style: TextStyle(
                                fontSize: context.rf(11.5),
                                fontWeight: FontWeight.w700,
                                color: scheme.primary,
                              ),
                            ),
                            SizedBox(height: context.rs(3)),
                          ],
                          Text(
                            offer.title(lang),
                            maxLines: context.lines(2),
                            overflow: context.clip,
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.body),
                              height: 1.35,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (days != null || OfferPriceTag.shows(offer)) ...[
                            SizedBox(height: context.rs(6)),
                            // Board HomeServiceDue: «متبقٍ 12 يومًا · ⃀ 560»
                            // (FeatureFlags.offerPrices).
                            Row(
                              children: [
                                if (days != null) ...[
                                  Icon(
                                    Icons.schedule_rounded,
                                    size: context.rs(14),
                                    color: scheme.onSurfaceVariant,
                                  ),
                                  SizedBox(width: context.rs(4)),
                                ],
                                Expanded(
                                  child: Text(
                                    days == null ? '' : t.homeDaysLeft(days),
                                    maxLines: context.lines(1),
                                    overflow: context.clip,
                                    style: daysStyle,
                                  ),
                                ),
                                if (OfferPriceTag.shows(offer))
                                  OfferPriceTag(offer: offer),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The white «لكامري 2024» chip over an offer image (one line; a long
/// model name ellipsizes inside the image instead of overflowing it).
final class _ForCarChip extends StatelessWidget {
  const _ForCarChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: MediaInk.onMedia,
      borderRadius: Corners.pill,
      boxShadow: [
        BoxShadow(
          color: MediaInk.scrim.withValues(alpha: 0.2),
          blurRadius: 6,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.check_rounded,
          size: 12,
          color: MediaInk.inkOnLightChip,
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            maxLines: context.lines(1),
            overflow: context.clip,
            style: TextStyle(
              fontSize: context.rf(TypeScale.caption),
              fontWeight: FontWeight.w700,
              color: MediaInk.inkOnLightChip,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Board HomeServiceDue: «آخر قراءة 44,700 كم · …» with «حدّث العداد»
/// (opens the odometer sheet, prefilled). Hidden without a
/// reading.
final class _OdometerCard extends StatelessWidget {
  const _OdometerCard({required this.home, required this.lang});

  final HomeState home;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final car = home.car;
    final km = home.nextPm?.currentOdometer ?? car?.meterReading;
    if (car == null || km == null || km <= 0) return const SizedBox.shrink();
    final date = home.nextPm?.odometerDate;
    // No usable reading: the server works it out from the last service
    // with us — say so instead of «last reading».
    final fromService = home.nextPm?.odometerSource == 'last_service';
    final kmText = formatNumber(km);
    final line = [
      fromService ? t.svcPlanOdoFromService(kmText) : t.hmOdoLast(kmText),
      if (date != null) formatDate(date, DatePatterns.monthDay, lang),
    ].join(' · ');
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.rs(16),
        context.rs(14),
        context.rs(16),
        0,
      ),
      child: Container(
        padding: EdgeInsetsDirectional.symmetric(
          horizontal: context.rs(16),
          vertical: context.rs(4),
        ),
        decoration: softCardDecoration(context, radius: 20),
        child: Row(
          children: [
            Expanded(
              child: Text(
                line,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.small),
                  height: 1.5,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                foregroundColor: AppPalette.of(context).link,
                textStyle: TextStyle(
                  fontFamily: kAppFontFamily,
                  fontSize: context.rf(TypeScale.label),
                  fontWeight: FontWeight.w700,
                ),
              ),
              // Straight into the odometer field, prefilled with the
              // reading shown here (not the general car hub).
              onPressed: () => showMeterSheet(
                context,
                car: car,
                initialKm: km,
                onSaved: context.read<RegisteredHomeCubit>().load,
              ),
              child: Text(t.hmOdoUpdate),
            ),
          ],
        ),
      ),
    );
  }
}

/// The app brand is Lexus (no ThemeCubit in scope → Toyota).
bool _isLexus(BuildContext context) {
  try {
    return context.read<settings.ThemeCubit>().state.brandKey == 'lexus';
  } catch (_) {
    return false;
  }
}

/// The garage's model and group names (both languages, lower-cased) for
/// the remote popup audience `carModels`.
Set<String> homeCarModels(HomeState home) => carModelKeys(
  home.garage.map((c) => [c.modelAr, c.modelEn, c.groupAr, c.groupEn]),
);

