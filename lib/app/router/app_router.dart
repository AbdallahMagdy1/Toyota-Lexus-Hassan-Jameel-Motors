import '../../core/theme/app_palette.dart';
import '../../features/account/presentation/registered_home_view.dart'
    show RegisteredHomeScope, TabletopGlance, TodayPanel;
import '../../core/utils/motion.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/semantics.dart' show OrdinalSortKey;
import 'package:flutter/services.dart'
    show
        HardwareKeyboard,
        KeyDownEvent,
        KeyEvent,
        LogicalKeyboardKey,
        SystemNavigator;
import 'package:go_router/go_router.dart';

import '../../core/remote_config/remote_flags.dart';
import '../../core/session/session_expiry.dart';
import '../../core/telemetry/marketing_attribution.dart';
import '../../core/storage/local_store.dart';
import '../../shared/remote/remote_update.dart'
    show FeatureUnavailableScreen, StaffPreviewLink;
import '../../core/di/injector.dart';
import '../../features/account/bloc/recalls_controller.dart';
import '../../features/notifications/notifications.dart'
    show PushService, notificationsPage;
import '../../core/network/api_client.dart';
import '../../features/onboarding/bloc/onboarding_cubit.dart';
import '../../features/onboarding/data/onboarding_repository.dart';
import '../../features/settings/bloc/theme_cubit.dart';
import '../../shared/motion/motion_tokens.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/auth/bloc/auth_bloc.dart';
import '../../features/cart/presentation/cart_screen.dart';
import '../../features/favorites/presentation/favorites_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/sign_in_screen.dart';
import '../../features/auth/presentation/sign_up_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/account/presentation/finance_requests_screen.dart';
import '../../features/bookings/presentation/booking_detail_screen.dart';
import '../../features/bookings/presentation/bookings_screen.dart';
import '../../features/account/presentation/service_tracking_screen.dart';
import '../../features/content/contact_screen.dart';
import '../../features/content/news_screen.dart';
import '../../features/finance/presentation/finance_screen.dart';
import '../../features/offers/presentation/offers_screen.dart';
import '../../features/online_store/presentation/online_store_screen.dart';
import '../../features/store/presentation/store_screen.dart';
import '../../features/parts/presentation/parts_cart_screen.dart';
import '../../features/parts/presentation/parts_screen.dart';
import '../../features/used_cars/used_cars_screen.dart';
import '../../features/maintenance_hub/presentation/maintenance_hub_screen.dart';
import '../../features/protection/presentation/protection_screen.dart';
import '../../features/vehicles/presentation/models_screen.dart';
import '../../features/welcome/presentation/welcome_screen.dart';
import '../../shared/layout/fold_layout.dart';
import '../../shared/layout/fold_posture.dart';
import '../../shared/layout/text_lines.dart';
import '../../shared/navigation/bottom_nav.dart';
import '../../shared/navigation/nav_chrome.dart';
import '../../shared/navigation/shell_nav.dart';
import '../../shared/navigation/side_menu.dart';
import '../../shared/navigation/nav_model.dart';
import '../../shared/navigation/tab_nav.dart';
import '../../shared/widgets/side_safe_area.dart';
import '../../features/settings/presentation/settings_screen.dart';
import 'routes.dart';
import 'site_link_routes.dart';
import '../../l10n/app_localizations.dart';
import '../../features/store/presentation/store_search.dart'
    show openStoreSearch;
import '../../shared/payments/pay_methods_screen.dart';
import '../../features/coupons/presentation/coupons_screen.dart';
import '../../features/workshop/presentation/live_tracking_screen.dart';
import '../../features/maintenance_packages/presentation/maintenance_packages_screen.dart';

/// Re-triggers go_router's redirect whenever the AuthBloc emits.
final class _BlocRefresh extends ChangeNotifier {
  _BlocRefresh(Stream<dynamic> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }
  late final StreamSubscription<dynamic> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

/// One Scaffold for the whole app (ShellRoute). Screens are plain widgets
/// swapped inside it. Two transitions, chosen by HOW the page was opened:
/// - go() (tab switch, menu jump, history back, deep link) replaces the
///   page, so it has no direction — a calm crossfade on the MOTION_V49
///   `duration.base` / `ease.decelerate` tokens;
/// - push() builds a real stack — the platform page slide (the same one
///   every Navigator-pushed page in the app uses) with the iOS edge
///   swipe-back, sliding back out on pop.
/// Reduced motion: both show the end state at once.
StreamSubscription<AuthState>? _authJourneys;

GoRouter buildRouter({required AuthBloc authBloc, required LocalStore store}) {
  Page<void> page(Widget child, GoRouterState state) {
    if (!isReplacedPage(state.pageKey)) {
      return _PushPage(key: state.pageKey, child: child);
    }
    // MOTION_V49 tokens for the brand (Toyota 280 ms, Lexus 340 ms).
    final m = MotionTheme.forBrand(sl<ThemeCubit>().state.brandKey);
    return CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: m.base,
      reverseTransitionDuration: m.base,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        if (context.reduceMotion) return child;
        return FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: MotionTheme.of(context).decelerate,
          ),
          // Solid backdrop so the page below never bleeds through.
          child: ColoredBox(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: child,
          ),
        );
      },
    );
  }

  if (store.onboardingDone) {
    // The onboarding CTA used to do this for a returning user: make sure
    // this phone's push token is registered (never blocks the launch).
    if (authBloc.state.status == AuthStatus.authenticated) {
      PushService.ensureDeviceRegistered().ignore();
    }
    OnboardingCubit.checkForNewSlides(
      OnboardingRepository(sl<ApiClient>()),
      store,
      brandKey: sl<ThemeCubit>().state.brandKey,
    ).ignore();
  }

  late final GoRouter router;
  router = GoRouter(
    // Onboarding slides open on the first run (and again on the launch
    // after the dashboard publishes a new set); otherwise straight in.
    // Debug builds only: `simctl launch <device> <bundle> -flutter.hj_debug_route /models`
    // opens that screen first (App Store screenshots). Ignored in release.
    initialLocation:
        (kDebugMode ? store.debugLaunchRoute : null) ??
        initialLocationFor(
          status: authBloc.state.status,
          onboardingDone: store.onboardingDone,
        ),
    // Auth changes, and the control panel switching a feature off
    // (RemoteFlags), re-run the redirect.
    refreshListenable: Listenable.merge([
      _BlocRefresh(authBloc.stream),
      RemoteFlags.revision,
    ]),
    // Sheets / dialogs anywhere (TabNav.modalsOpen, NAV_AUDIT #24).
    observers: [TabNav.modalObserver()],
    redirect: (context, state) {
      // Campaign parameters of an incoming deep link (utm_*): kept 30
      // days for the marketing events (MARKETING_TRACKING.md §3).
      if (state.uri.hasQuery) MarketingAttribution.instance?.capture(state.uri);
      // Remote kill switch (docs/REMOTE_CONFIG_SPEC.md §3.1): a feature
      // the control panel switched off opens «غير متاحة مؤقتًا».
      return killedFeatureRedirect(state.uri.path) ??
          resolveRedirect(
            status: authBloc.state.status,
            location: state.matchedLocation,
            onboardingDone: store.onboardingDone,
            returnTo: NavHistory.authOrigin,
          );
    },
    routes: [
      // FeatureFlags.recalls: a recall push / inbox row
      // (`/garage/recall?vin=…&id=…[&book=1]`) lands on Home, which opens
      // that car's recall sheet (or its booking) once the garage is in.
      // Staff preview link (REMOTE_CONFIG_SPEC §8.7): saves the token and
      // lands on Home with the «معاينة» badge.
      GoRoute(
        path: StaffPreviewLink.path,
        redirect: (context, state) {
          StaffPreviewLink.open(context, state.uri.queryParameters['token']);
          return Routes.home;
        },
      ),
      GoRoute(
        path: RecallLink.path,
        redirect: (context, state) {
          RecallLinks.request(RecallLink.fromUri(state.uri));
          return Routes.home;
        },
      ),
      ShellRoute(
        observers: [TabNav.modalObserver()],
        builder: (context, state, child) {
          // Feed the manual back-history (go() replaces, so pop can't).
          NavHistory.record(state.matchedLocation);
          // One registered-home cubit for Home, «اليوم» and the tabletop
          // glance (no duplicate requests).
          return RegisteredHomeScope(
            child: _AppShell(location: state.matchedLocation, child: child),
          );
        },
        routes: [
          GoRoute(
            path: Routes.onboarding,
            pageBuilder: (context, state) =>
                page(const OnboardingScreen(), state),
          ),
          GoRoute(
            path: Routes.welcome,
            pageBuilder: (context, state) => page(const WelcomeScreen(), state),
          ),
          GoRoute(
            path: Routes.signIn,
            pageBuilder: (context, state) => page(
              SignInScreen(
                prefillMobile: state.uri.queryParameters['mobile'],
                notice: state.uri.queryParameters['notice'],
              ),
              state,
            ),
          ),
          GoRoute(
            path: Routes.signUp,
            pageBuilder: (context, state) => page(
              SignUpScreen(
                prefillMobile: state.uri.queryParameters['mobile'],
                notFound: state.uri.queryParameters['notFound'] == '1',
              ),
              state,
            ),
          ),
          GoRoute(
            path: Routes.forgot,
            pageBuilder: (context, state) =>
                page(const ForgotPasswordScreen(), state),
          ),
          // A feature switched off from the control panel.
          GoRoute(
            path: FeatureUnavailableScreen.path,
            pageBuilder: (context, state) =>
                page(const FeatureUnavailableScreen(), state),
          ),
          // One back stack per tab (principle 2, issue 5): each main
          // destination keeps its own Navigator, page stack and scroll
          // while another tab is on screen (TabNav.select).
          StatefulShellRoute.indexedStack(
            builder: (context, state, shell) {
              TabNav.shell = shell;
              return shell;
            },
            branches: [
              // 1: home (⌘1).
              StatefulShellBranch(
                observers: [TabNav.modalObserver()],
                navigatorKey: TabNav.branchKeys[0],
                routes: [
                  GoRoute(
                    path: Routes.home,
                    pageBuilder: (context, state) =>
                        page(const HomeScreen(), state),
                  ),
                  GoRoute(
                    path: Routes.offers,
                    pageBuilder: (context, state) => page(
                      OffersScreen(
                        key: ValueKey('offers?${state.uri.query}'),
                        initialTypeId: int.tryParse(
                          state.uri.queryParameters['type'] ?? '',
                        ),
                        initialSlug: state.uri.queryParameters['slug'],
                      ),
                      state,
                    ),
                  ),
                  GoRoute(
                    // Live page for one car in the workshop (docs/integration/workshop_tracking_and_packages.md).
                    path: LiveTrackingScreen.path,
                    pageBuilder: (context, state) => page(
                      LiveTrackingScreen(
                        key: ValueKey('live?${state.uri}'),
                        ref: state.pathParameters['ref'] ?? '',
                        openDecision:
                            state.uri.queryParameters['decide'] == '1',
                      ),
                      state,
                    ),
                  ),
                ],
              ),
              // 2: store (⌘2).
              StatefulShellBranch(
                observers: [TabNav.modalObserver()],
                navigatorKey: TabNav.branchKeys[1],
                routes: [
                  GoRoute(
                    path: Routes.store,
                    pageBuilder: (context, state) =>
                        page(const StoreScreen(), state),
                  ),
                  GoRoute(
                    path: Routes.onlineStore,
                    pageBuilder: (context, state) => page(
                      OnlineStoreScreen(
                        // Model page «متوفر أونلاين: N»: the list filtered to it.
                        key: ValueKey('online?${state.uri.query}'),
                        initialQuery: state.uri.queryParameters['q'],
                        initialSlug: state.uri.queryParameters['slug'],
                      ),
                      state,
                    ),
                  ),
                  GoRoute(
                    path: Routes.models,
                    pageBuilder: (context, state) => page(
                      ModelsScreen(
                        // Keyed by the query: a deep link (push tap) to the screen
                        // that's already open still re-runs its ?slug= handling.
                        key: ValueKey('models?${state.uri.query}'),
                        initialCategory: state.uri.queryParameters['category'],
                        initialSlug: state.uri.queryParameters['slug'],
                        initialYear: state.uri.queryParameters['year'],
                      ),
                      state,
                    ),
                  ),
                  GoRoute(
                    path: Routes.finance,
                    pageBuilder: (context, state) =>
                        page(const FinanceScreen(), state),
                  ),
                  GoRoute(
                    path: Routes.parts,
                    pageBuilder: (context, state) => page(
                      PartsScreen(
                        key: ValueKey('parts?${state.uri.query}'),
                        initialGuid: state.uri.queryParameters['guid'],
                      ),
                      state,
                    ),
                  ),
                  GoRoute(
                    path: Routes.partsCart,
                    pageBuilder: (context, state) =>
                        page(const PartsCartScreen(), state),
                  ),
                  GoRoute(
                    path: Routes.partsCheckout,
                    pageBuilder: (context, state) =>
                        page(const PartsCheckoutScreen(), state),
                  ),
                  GoRoute(
                    path: Routes.protection,
                    pageBuilder: (context, state) =>
                        page(const ProtectionScreen(), state),
                  ),
                  GoRoute(
                    path: Routes.maintenance,
                    pageBuilder: (context, state) =>
                        page(const MaintenanceHubScreen(), state),
                  ),
                  GoRoute(
                    path: MaintenancePackagesScreen.path,
                    pageBuilder: (context, state) =>
                        page(const MaintenancePackagesScreen(), state),
                  ),
                  GoRoute(
                    path: Routes.usedCars,
                    pageBuilder: (context, state) => page(
                      UsedCarsScreen(
                        key: ValueKey('used?${state.uri.query}'),
                        initialGuid: state.uri.queryParameters['guid'],
                      ),
                      state,
                    ),
                  ),
                ],
              ),
              // 3: cart (⌘3).
              StatefulShellBranch(
                observers: [TabNav.modalObserver()],
                navigatorKey: TabNav.branchKeys[2],
                routes: [
                  GoRoute(
                    path: Routes.cart,
                    pageBuilder: (context, state) =>
                        page(const CartScreen(), state),
                  ),
                ],
              ),
              // 4: orders (⌘4).
              StatefulShellBranch(
                observers: [TabNav.modalObserver()],
                navigatorKey: TabNav.branchKeys[3],
                routes: [
                  GoRoute(
                    path: Routes.tracking,
                    // ?kind=maintenance|protection|order|finance&ref=<RefNo> — push
                    // taps open the tracking hub on that order (chip + scroll).
                    pageBuilder: (context, state) => page(
                      ServiceTrackingScreen(
                        key: ValueKey('tracking?${state.uri.query}'),
                        initialKind: state.uri.queryParameters['kind'],
                        initialRef: state.uri.queryParameters['ref'],
                        initialDone: state.uri.queryParameters['done'] == '1',
                      ),
                      state,
                    ),
                  ),
                ],
              ),
              // 5: account (⌘5).
              StatefulShellBranch(
                observers: [TabNav.modalObserver()],
                navigatorKey: TabNav.branchKeys[4],
                routes: [
                  GoRoute(
                    path: Routes.profile,
                    pageBuilder: (context, state) =>
                        page(const ProfileScreen(), state),
                  ),
                  GoRoute(
                    path: Routes.settings,
                    pageBuilder: (context, state) =>
                        page(const SettingsScreen(), state),
                  ),
                  GoRoute(
                    path: Routes.coupons,
                    pageBuilder: (context, state) =>
                        page(const CouponsScreen(), state),
                  ),
                  GoRoute(
                    path: Routes.favorites,
                    pageBuilder: (context, state) =>
                        page(const FavoritesScreen(), state),
                  ),
                  GoRoute(
                    path: Routes.financeRequests,
                    pageBuilder: (context, state) =>
                        page(const FinanceRequestsScreen(), state),
                  ),
                  // «حجوزاتي» (?kind=offer|maint) and one booking's
                  // tracking as its child, so back from a booking opened
                  // with go() (the offer «تابع حجزك») lands on the list.
                  GoRoute(
                    path: Routes.bookings,
                    pageBuilder: (context, state) => page(
                      BookingsScreen(
                        key: ValueKey('bookings?${state.uri.query}'),
                        initialKind: state.uri.queryParameters['kind'],
                      ),
                      state,
                    ),
                    routes: [
                      GoRoute(
                        path: ':guid',
                        pageBuilder: (context, state) => page(
                          BookingDetailScreen(
                            key: ValueKey(
                              'booking:${state.pathParameters['guid']}',
                            ),
                            guid: state.pathParameters['guid'] ?? '',
                          ),
                          state,
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: Routes.news,
                    pageBuilder: (context, state) => page(
                      NewsScreen(
                        key: ValueKey('news?${state.uri.query}'),
                        initialSlug: state.uri.queryParameters['slug'],
                      ),
                      state,
                    ),
                  ),
                  GoRoute(
                    path: Routes.contact,
                    pageBuilder: (context, state) =>
                        page(const ContactScreen(), state),
                  ),
                  GoRoute(
                    path: Routes.notifications,
                    pageBuilder: (context, state) =>
                        page(notificationsPage(), state),
                  ),
                  GoRoute(
                    path: PayMethodsScreen.path,
                    pageBuilder: (context, state) =>
                        page(const PayMethodsScreen(), state),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      // r31 #32: shared website links → the detail screens; after the
      // shell so its own sub-pages (/parts/cart …) match first.
      ...siteLinkRoutes(),
    ],
    // An address no route knows: the friendly not-found page.
    errorBuilder: (context, state) => const NotFoundScreen(),
  );

  // Journeys around sign-in / sign-out that the redirect cannot see:
  // - a sign-in PUSHED over a gated screen (parts checkout, the store's
  //   sign-in card, Orders) keeps that screen as the base location, so the
  //   redirect never fires — pop the auth pages and land back on it;
  // - an explicit sign-out returns to the entry flow with a clean history.
  var was = authBloc.state.status;
  // The router is an app-lifetime singleton; a rebuilt one (tests, a
  // re-created injector) replaces the previous listener instead of
  // stacking another.
  unawaited(_authJourneys?.cancel());
  _authJourneys = authBloc.stream.listen((s) {
    final prev = was;
    was = s.status;
    if (prev == s.status) return;
    if (s.status == AuthStatus.authenticated) {
      SessionExpiry.reset();
      Future.microtask(() {
        while (router.canPop() &&
            isAuthLocation(
              router
                  .routerDelegate
                  .currentConfiguration
                  .lastOrNull
                  ?.matchedLocation,
            )) {
          router.pop();
        }
      });
    } else if (prev == AuthStatus.authenticated &&
        s.status == AuthStatus.unauthenticated) {
      NavHistory.clear();
      // An expired session reopens sign-in with its notice; an explicit
      // sign-out returns to the entry flow.
      router.go(
        SessionExpiry.handling
            ? '${Routes.signIn}?notice=expired'
            : Routes.welcome,
      );
    }
  });
  return router;
}

/// Book posture, a page with two natural parts: the flat-fold window
/// centred on the crease — [start] / [end] are the page's room on each
/// side of it, the window takes the narrower of the two on both sides, so
/// the page's two equal panes meet at the crease. Null when that window
/// is not a fold layout (too narrow for two panes): the page then keeps
/// the start pane alone.
@visibleForTesting
Size? creaseWindow({
  required double start,
  required double end,
  required double crease,
  required double height,
}) {
  final half = math.min(start, end);
  if (half <= 0) return null;
  final size = Size(2 * half + crease, height);
  return appLayoutFor(size) == AppLayout.fold ? size : null;
}

/// Whether [location] is one of the sign-in / sign-up / reset pages.
@visibleForTesting
bool isAuthLocation(String? location) =>
    location == Routes.signIn ||
    location == Routes.signUp ||
    location == Routes.forgot;

/// go_router keys a go()-built page by its path ('/store'); a pushed page
/// gets a random key. A go() page replaces the screen (no direction), a
/// pushed one sits on a stack it pops back from.
@visibleForTesting
bool isReplacedPage(ValueKey<String> pageKey) => pageKey.value.startsWith('/');

/// THE app Scaffold — the only one in the entire app. Hosts the overlay
/// side menu (panel slides over the dimmed content from the start edge)
/// and the floating bottom nav on the four tab routes.
/// The shell's exit roots: back there leaves the app.
const exitRoots = {Routes.home, Routes.welcome, Routes.onboarding};

/// Backlog #74: whether system back on [location] is left to the system
/// (an exit root with the side menu shut — Android shows its predictive
/// back-to-home preview), instead of the shell's own history walk.
bool shellLetsSystemBack({
  required String location,
  required bool signedIn,
  required bool menuOpen,
}) =>
    !menuOpen &&
    (exitRoots.contains(location) ||
        (!signedIn && location == Routes.store));

final class _AppShell extends StatefulWidget {
  const _AppShell({required this.child, required this.location});

  final Widget child;
  final String location;

  /// Roots where the system back should EXIT the app instead of navigating.
  static const _exitRoots = exitRoots;

  @override
  State<_AppShell> createState() => _AppShellState();
}

final class _AppShellState extends State<_AppShell> {
  /// Drives the Instagram-style nav breathing: true while scrolling down.
  /// A ValueNotifier (not setState) so only the nav bar rebuilds per flip.
  final ValueNotifier<bool> _navCollapsed = ValueNotifier(false);

  @override
  void didUpdateWidget(_AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    // New tab/route — always come back expanded.
    if (oldWidget.location != widget.location) _navCollapsed.value = false;
  }

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  /// Keyboard shortcuts (iPad hardware keyboard), only while the shell's
  /// page is the top route and an in-app page is on screen: a dialog or
  /// sheet on top keeps its own Esc.
  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent || !mounted) return false;
    if (!NavHistory.participates(widget.location)) return false;
    if (ModalRoute.of(context)?.isCurrent == false) return false;
    final i = TabNav.shell?.currentIndex;
    final nav = i == null ? null : TabNav.branchKeys[i].currentState;
    var popupOnTop = false;
    nav?.popUntil((r) {
      popupOnTop = r is PopupRoute;
      return true;
    });
    if (popupOnTop) return false;
    for (final e in _shortcuts(context).entries) {
      if (e.key.accepts(event, HardwareKeyboard.instance)) {
        e.value();
        return true;
      }
    }
    return false;
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _navCollapsed.dispose();
    final column = _column;
    final mine = _columnNav;
    if (column != null && mine != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Only this shell's own navigation: a shell mounted in the same
        // frame may already have put its own. A slot whose SideSafeArea
        // went down too ignores the write (ColumnSlot.disposed).
        if (column.slot.disposed) return;
        if (identical(column.slot.value, mine)) column.slot.value = null;
      });
    }
    super.dispose();
  }

  /// The navigation look on the last frame (the ladder's hysteresis).
  NavLook? _look;

  /// Whether the last frame navigated from a rail / sidebar (null before
  /// the first frame): the bar ⇄ rail switch eases in ([NavEntrance]).
  bool? _lastSideNav;

  /// ⌘1–5 / Ctrl+1–5: the main destinations; ⌘F: search; Esc / ⌘[: back
  /// (principle 11, issue 22).
  Map<ShortcutActivator, VoidCallback> _shortcuts(BuildContext context) {
    void tab(int i) {
      final registered =
          context.read<AuthBloc>().state.status == AuthStatus.authenticated;
      final route = NavModel.main[i].route;
      // Guests have no Home: ⌘1 is the store.
      TabNav.select(
        context,
        !registered && route == Routes.home ? Routes.store : route,
      );
    }

    void search() {
      final i = TabNav.shell?.currentIndex;
      final nav = i == null ? null : TabNav.branchKeys[i].currentContext;
      final t = AppLocalizations.of(context);
      openStoreSearch(nav ?? context, services: storeServices(t)).ignore();
    }

    void back() => _back(context);

    return {
      for (final (i, key) in _digits.indexed) ...{
        SingleActivator(key, meta: true): () => tab(i),
        SingleActivator(key, control: true): () => tab(i),
      },
      const SingleActivator(LogicalKeyboardKey.keyF, meta: true): search,
      const SingleActivator(LogicalKeyboardKey.keyF, control: true): search,
      const SingleActivator(LogicalKeyboardKey.escape): back,
      const SingleActivator(LogicalKeyboardKey.bracketLeft, meta: true): back,
    };
  }

  /// Esc / ⌘[ / the edge swipe: back within the tab on screen. Only a
  /// real stack: at a tab root nothing happens.
  static void _back(BuildContext context) {
    final i = TabNav.shell?.currentIndex;
    final nav = i == null ? null : TabNav.branchKeys[i].currentState;
    if (nav != null && nav.canPop()) {
      nav.maybePop();
    } else if (GoRouter.of(context).canPop()) {
      GoRouter.of(context).pop();
    }
  }

  static const _digits = [
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
    LogicalKeyboardKey.digit4,
    LogicalKeyboardKey.digit5,
  ];

  /// The side system column the navigation is drawn in (null = none).
  SideNavColumn? _column;

  /// The navigation this shell last put into [_column].
  Widget? _columnNav;

  /// Puts the column navigation into [column] (or clears the previous
  /// column). The column is painted by the app root's SideSafeArea, above
  /// the router, so its actions come back here. [ColumnSlot.put] shows it
  /// on this very frame when the shell mounts with the app (cold launch
  /// straight into a tab), else right after the frame. A previous column
  /// whose SideSafeArea was remounted (its slot disposed) is skipped:
  /// clearing it used to assert in the post-frame callback before the new
  /// slot was written, which left the Duo cover without any column buttons
  /// until the next route change.
  void _syncColumn(SideNavColumn? column, String location) {
    // [location] is the page on screen (the highlight follows it).
    final previous = _column;
    _column = column;
    if (previous != null && previous.slot != column?.slot) {
      previous.slot.put(null);
    }
    if (column == null) {
      _columnNav = null;
      return;
    }
    final nav = AppColumnNav(
      location: location,
      // Reads the page on screen itself: lit on the router's own frame
      // (NAV_AUDIT #27), not a frame after the shell rebuilt.
      router: GoRouter.of(context),
      // The column is drawn above the router: its «الأقسام» menu opens
      // from here.
      onSections: (anchor, group) => showNavGroupMenu(context, anchor, group),
      // Sheets / pages over the shell close first (TabNav.select).
      onGo: (route) => TabNav.select(context, route),
      onNotifications: () => TabNav.select(context, Routes.notifications),
      onBranches: () => TabNav.select(context, Routes.contact),
    );
    // NAV_AUDIT #10 on the Duo cover / landscape: the system column sits
    // over the physical edge the back swipe starts from (the camera side),
    // above the router — so the shell's own edge strip never sees it. The
    // column carries the same strip on its outer edge (iOS only).
    final Widget hosted = EdgeSwipeBack(
      enabled: Theme.of(context).platform == TargetPlatform.iOS,
      onRight: !column.onLeft,
      onBack: () => _back(context),
      child: nav,
    );
    _columnNav = hosted;
    column.slot.put(hosted);
  }

  /// Scroll notifications bubble up from whatever screen is mounted —
  /// vertical drags collapse the bar (scroll down) or expand it (scroll up);
  /// horizontal rails are ignored. Purely observational: returns false so
  /// the scrollables behave exactly as before.
  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    if (n is UserScrollNotification) {
      if (n.direction == ScrollDirection.reverse) {
        _navCollapsed.value = true;
      } else if (n.direction == ScrollDirection.forward) {
        _navCollapsed.value = false;
      }
    } else if (n is ScrollUpdateNotification && n.metrics.pixels <= 0) {
      // Back at the very top — always fully grown.
      _navCollapsed.value = false;
    }
    return false;
  }

  /// iPad portrait hubs that spread over the whole width (mockup
  /// iPad_Portrait_*); other pages keep a readable 600 px column there.
  /// Pages with their own book-posture layout (Duo_Half_Book_*).
  // Notifications: list + detail, one each side of the crease.
  static const _bookRoutes = {Routes.home, Routes.store, Routes.notifications};

  /// Pages with two natural parts (their Fold_* two equal panes): in book
  /// posture they get a flat-fold window centred on the crease, so the
  /// panes meet exactly there ([_creaseWindow]); Orders pairs with «اليوم»
  /// like the flat fold. Every other page keeps the start pane.
  static const _bookSplitRoutes = {
    Routes.cart,
    Routes.profile,
    Routes.parts,
    Routes.tracking,
    Routes.protection,
  };

  static const _portraitWideRoutes = {
    Routes.home,
    Routes.store,
    Routes.protection,
    // Account has its own two-pane wide layout (iPad_Portrait_Account).
    Routes.profile,
    // The inbox splits into list + detail.
    Routes.notifications,
    // Orders splits into the list + «اليوم» itself (like Fold 820).
    Routes.tracking,
  };

  @override
  Widget build(BuildContext context) {
    final location = widget.location;
    final menuOpen = context.watch<MenuCubit>().state;
    final size = MediaQuery.sizeOf(context);
    final width = size.width;
    // THE layout decision (lib/shared/layout/fold_layout.dart): one layout
    // per window — phone, phone landscape, iPad portrait, fold, rail,
    // sidebar. Every in-app page adapts; only the entry flows (onboarding,
    // sign-in, welcome) keep filling the whole screen.
    final layout = appLayoutFor(size);
    // The page ON SCREEN (a page pushed over the tab's base location):
    // the highlight and the posture follow it, not the base route.
    final onScreen =
        GoRouter.of(
          context,
        ).routerDelegate.currentConfiguration.lastOrNull?.matchedLocation ??
        location;
    // NAV_AUDIT #19: every layout decision below follows the page on
    // screen (its path), never the tab's base route — the same page lays
    // out the same way however it was reached.
    final screen = Uri.tryParse(onScreen)?.path ?? onScreen;
    // Bar / rail / sidebar from the width ladder, with hysteresis.
    final look = NavLadder.lookFor(size, previous: _look);
    _look = look;
    final inApp = NavHistory.participates(location);
    final signedIn = context.select(
      (AuthBloc b) => b.state.status == AuthStatus.authenticated,
    );
    // Owner decision: the «اليوم» column only beside Home (its own side
    // column) and Orders / Tracking — every other page uses the full width.
    final todayHere = screen == Routes.tracking;
    // Foldables: a vertical hinge / half-open book fold splits the screen —
    // the page lives in the start pane, as its whole window.
    // Book posture (Duo_Half_Book_*): Home and Store split themselves
    // into two panes at the crease (BookPanes); every other page keeps
    // the start pane as its whole window.
    final rawSeam = inApp ? verticalSeam(context) : null;
    // A page pushed over a book page keeps to the start pane (issue 8):
    // nothing crosses the crease.
    final bookPage = rawSeam != null && _bookRoutes.contains(screen);
    final seam = bookPage ? null : rawSeam;
    // Owner decision: on EVERY large window (iPad portrait + landscape,
    // unfolded / half-open foldables, book windows without a hinge) the
    // navigation sits on the start edge — a rail below 1100, the labelled
    // sidebar from 1100. Phone-class windows (< 600 wide, or a phone in
    // landscape, < 600 tall) keep the floating bottom bar. Window size only.
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    // Width of the start pane at a vertical hinge (null = no hinge).
    final double? paneWidth = seam != null
        ? (isRtl ? width - seam.right : seam.left)
        : null;
    // At a hinge the rail shares the start pane with the page; a pane too
    // narrow for both (< 300 left for the page) keeps the bar under it.
    final pad = MediaQuery.paddingOf(context);
    // The keyboard's height (this shell sits above its Scaffold, which
    // takes it off the body): side navigation ignores it (#23).
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    // Owner decision (iPhone Duo): a short, wide phone held upright (the
    // cover display) navigates from a slim side rail too. Decided on the
    // FULL window — the app root's SideSafeArea has already taken any
    // camera / status column off MediaQuery.size.
    // iPhone Duo cover / inner landscape (owner reference): a side
    // system column (≥ 60 pt, on a window ≥ 460 on its shortest side)
    // hosts the navigation itself — round buttons under the status block,
    // drawn by the app root's SideSafeArea; the page keeps the whole safe
    // width. Follows the column's side, not the text direction.
    // A half-folded book window keeps the column too (Duo_Half_Book_*):
    // the page sits beside it in the start pane.
    final navColumn = inApp ? SideSafeArea.navColumnOf(context) : null;
    if (navColumn != null || _column != null) {
      _syncColumn(navColumn, onScreen);
    }
    // iPhone Duo inner portrait (a book window: no hinge, no system
    // column — the camera sits under the screen): the app draws the same
    // 84 pt column as the cover / landscape (Duo_Inner_*), round buttons
    // on the physical right, the page in the rest as one phone window.
    final ownColumn =
        inApp && navColumn == null && rawSeam == null && isBookWindow(size);
    final columnNav = navColumn != null || ownColumn;
    final view = View.of(context);
    final startInset = isRtl ? pad.right : pad.left;
    // NAV_AUDIT #21: a half-open fold whose start pane is too narrow for
    // the labelled rail beside a 300 pt page takes the slim rail instead —
    // a large window never brings the bottom bar back.
    final narrowPane =
        paneWidth != null &&
        look.isSide &&
        paneWidth - AppMiniRail.extentOf(slim: false, large: context.largeText) - startInset < 300;
    final slimRail =
        inApp &&
        navColumn == null &&
        ((seam == null &&
                layout.isPhone &&
                AppSideNav.shortWidePhone(
                  view.physicalSize / view.devicePixelRatio,
                )) ||
            narrowPane);
    final railExtent = AppMiniRail.extentOf(slim: slimRail, large: context.largeText) + startInset;
    final sideNav = inApp && !columnNav && (look.isSide || slimRail);
    // NAV_AUDIT #25: the bar ⇄ rail switch at a breakpoint eases in (the
    // navigation that takes over mounts on this very frame).
    final navSwitched = _lastSideNav != null && _lastSideNav != sideNav;
    _lastSideNav = sideNav;
    // The 1100-capped iPad content column beside a rail / sidebar.
    final wide = sideNav && seam == null && layout.hasSideNav;
    // A content area narrower than 600 beside the rail (a book window
    // without a hinge, 669 wide) lays out as one phone window instead of
    // two cramped Fold_* panes; wider areas keep the window's MediaQuery
    // (iPad / fold layouts). Rail + its margin + both side insets.
    final narrowBesideRail =
        sideNav &&
        paneWidth == null &&
        look != NavLook.sidebar &&
        width - railExtent - (isRtl ? pad.left : pad.right) < 600;
    // Unfolded, flat (mockup Fold_*): EVERY page fills the full width —
    // pages with a Fold_* board split into two panes themselves; on Orders
    // the page and «اليوم» take one pane each.
    final fold = inApp && seam == null && layout == AppLayout.fold;
    final foldSplit =
        fold && signedIn && todayHere && !narrowBesideRail && !ownColumn;
    // iPad portrait / small tablet: hubs spread out, other pages keep a
    // readable centred column.
    final portrait =
        inApp && seam == null && layout == AppLayout.tabletPortrait;
    // Half-open, tabletop posture (Fold_Half): the live status above the
    // horizontal fold, the page (its controls + the tab bar) below it.
    // Duo_Half_Tabletop_Home / _Tracking: Home and Orders split too.
    final tabletop =
        inApp &&
            signedIn &&
            // Every in-app page (issue 9): the glance above the crease,
            // the page — its controls and the navigation — below.
            seam == null
        ? tabletopFold(context)
        : null;

    Widget page = widget.child;
    if (tabletop != null) {
      page = Column(
        children: [
          // Nothing interactive within FoldPosture.keepClear of the crease.
          SizedBox(
            height: math.max(0, tabletop.top - FoldPosture.keepClear),
            child: TabletopGlance(bars: location == Routes.home),
          ),
          SizedBox(height: tabletop.height + 2 * FoldPosture.keepClear),
          Expanded(
            // The page's Navigator ModalBarrier (BlockSemantics) would
            // otherwise hide the glance above the crease from screen
            // readers; a container node stops it there.
            child: Semantics(
              container: true,
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: widget.child,
              ),
            ),
          ),
        ],
      );
    }
    Widget content;
    if (wide) {
      // iPad: the page centred at a readable width instead of stretched
      // edge to edge (hubs use the full 1100).
      content = Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          // iPad_* boards: every page uses the whole content area
          // (x 16–898 beside the 250 px sidebar), capped on big screens.
          constraints: const BoxConstraints(maxWidth: 1100),
          child: page,
        ),
      );
    } else if (paneWidth != null) {
      // Half-open book fold / dual screen: the page sits in the start pane,
      // never across the hinge — and that pane is its whole window. With
      // the rail on the start edge, the page takes the rest of that pane.
      final endPane = width - paneWidth;
      final split = _bookSplitRoutes.contains(screen);
      content = LayoutBuilder(
        builder: (context, box) {
          final w = (box.maxWidth - (sideNav ? endPane : 0)).clamp(
            0.0,
            paneWidth,
          );
          final window = split
              ? creaseWindow(
                  start: w,
                  end: endPane - seam!.width,
                  crease: seam.width,
                  height: size.height,
                )
              : null;
          if (window != null) {
            final half = (window.width - seam!.width) / 2;
            return Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: EdgeInsetsDirectional.only(start: w - half),
                child: SizedBox(
                  width: window.width,
                  child: PaneMediaQuery(
                    size: window,
                    removeStart: w - half > 0.5,
                    removeEnd: endPane - seam.width - half > 0.5,
                    child: CreaseSplit(
                      child: signedIn && todayHere
                          ? FoldPanes(start: page, end: const TodayPanel())
                          : page,
                    ),
                  ),
                ),
              ),
            );
          }
          return Align(
            alignment: AlignmentDirectional.centerStart,
            child: SizedBox(
              width: w,
              child: PaneMediaQuery(
                size: Size(w, size.height),
                removeEnd: true,
                child: page,
              ),
            ),
          );
        },
      );
    } else if (foldSplit && tabletop == null) {
      content = FoldPanes(start: page, end: const TodayPanel());
    } else if (portrait &&
        !_portraitWideRoutes.contains(screen) &&
        // The live tracking page has its own iPad_Portrait_Tracking board.
        !screen.startsWith('${Routes.tracking}/')) {
      content = Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: page,
        ),
      );
    } else {
      // Phones, phone landscape, fold (full width — owner requirement)
      // and the iPad-portrait hubs.
      content = page;
    }

    Widget body;
    if (sideNav) {
      body = Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Traversal: the whole rail / sidebar first, then the page.
          FocusTraversalGroup(
            // NAV_AUDIT #23: laid out for the window without the keyboard,
            // so the keyboard never shrinks or re-centres it.
            child: NavEntrance(
              animate: navSwitched,
              fromBottom: false,
              child: KeyboardProof(
              inset: keyboard,
              // NAV_AUDIT #25: rail ⇄ sidebar ease into each other at a
              // breakpoint (at once under reduced motion).
              child: NavLookSwitcher(
                // At a hinge always the compact rail (the pane is narrow).
                child: look == NavLook.sidebar && seam == null
                    // The sidebar collapses to the labelled rail (its own
                    // button), which expands it again.
                    ? ValueListenableBuilder<bool>(
                        valueListenable: AppSideNav.collapsed,
                        builder: (context, collapsed, _) => NavLookSwitcher(
                          child: collapsed
                              ? AppMiniRail(
                                  key: const ValueKey('rail-collapsed'),
                                  location: onScreen,
                                  expandable: true,
                                )
                              : AppSideNav(
                                  key: const ValueKey('sidebar'),
                                  location: onScreen,
                                ),
                        ),
                      )
                    : AppMiniRail(
                        key: ValueKey(slimRail ? 'rail-slim' : 'rail'),
                        location: onScreen,
                        slim: slimRail,
                      ),
              ),
              ),
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                // The rail took the start-side inset; the page stops at
                // the other side's (asymmetric left / right safe areas,
                // e.g. a status column on either side of the screen).
                // At a hinge the pane (PaneMediaQuery) already drops it.
                final endInset = paneWidth == null
                    ? (isRtl ? pad.left : pad.right)
                    : 0.0;
                // The pane size goes INSIDE removePadding: removePadding
                // copies this builder context's (window-sized) MediaQuery,
                // so wrapping it would undo the narrowing.
                Widget inner = content;
                if (narrowBesideRail) {
                  inner = PaneMediaQuery(
                    size: Size(
                      (box.maxWidth - endInset).clamp(0.0, box.maxWidth),
                      size.height,
                    ),
                    // The real window, for pages whose board keeps two
                    // panes beside the rail (FoldWindowRestore).
                    child: NarrowedWindow(size: size, child: inner),
                  );
                }
                inner = MediaQuery.removePadding(
                  context: context,
                  removeLeft: isRtl ? endInset > 0 : true,
                  removeRight: isRtl ? true : endInset > 0,
                  child: inner,
                );
                if (endInset > 0) {
                  inner = Padding(
                    padding: EdgeInsetsDirectional.only(end: endInset),
                    child: inner,
                  );
                }
                return FocusTraversalGroup(
                  // The page is a nested Navigator: its ModalBarrier's
                  // BlockSemantics would hide the rail / sidebar (painted
                  // earlier) from screen readers. A container node stops it.
                  child: Semantics(container: true, child: inner),
                );
              },
            ),
          ),
          // iPad «اليوم» column (mockup) beside Orders only; mounted only
          // there (it shares the shell's registered-home cubit).
          if (wide &&
              width >= 1180 &&
              signedIn &&
              todayHere &&
              tabletop == null)
            const SizedBox(width: TodayPanel.width, child: TodayPanel()),
        ],
      );
    } else if (ownColumn) {
      // Physical right, like the cover's camera column.
      const columnWidth = 84.0;
      body = FocusTraversalGroup(
        // NAV_AUDIT #24 / principle 11: the column first in the focus and
        // VoiceOver order, though it is painted after the page.
        policy: OrderedTraversalPolicy(),
        child: Row(
          textDirection: TextDirection.ltr,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: FocusTraversalOrder(
                order: const NumericFocusOrder(1),
                child: FocusTraversalGroup(
                  child: Semantics(
                    sortKey: const OrdinalSortKey(1),
                    container: true,
                    // A left inset stays with the page (padded); the right
                    // edge belongs to the column.
                    child: Padding(
                      padding: EdgeInsets.only(left: pad.left),
                      child: MediaQuery.removePadding(
                        context: context,
                        removeLeft: true,
                        removeRight: true,
                        child: PaneMediaQuery(
                          size: Size(
                            math.max(0, width - columnWidth - pad.left),
                            size.height,
                          ),
                          child: NarrowedWindow(size: size, child: content),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              width: columnWidth,
              child: KeyboardProof(
                inset: keyboard,
                child: AppColumnNav(
                  location: onScreen,
                  onGo: (route) => TabNav.select(context, route),
                  onNotifications: () =>
                      TabNav.select(context, Routes.notifications),
                  onBranches: () => TabNav.select(context, Routes.contact),
                ),
              ),
            ),
          ],
        ),
      );
    } else {
      body = content;
    }
    // THE navigation decision, for the page headers (ShellNav).
    final navKind = columnNav
        ? ShellNavKind.column
        : !sideNav
        ? ShellNavKind.bottomBar
        : slimRail
        ? ShellNavKind.slimRail
        : look == NavLook.sidebar && seam == null
        ? ShellNavKind.sidebar
        : ShellNavKind.rail;
    // NAV_AUDIT #10: on iOS the back swipe starts at the physical edge
    // the navigation sits on (the start edge; the Duo's own column is on
    // the physical right), even though the rail / column is there.
    body = EdgeSwipeBack(
      enabled:
          (sideNav || ownColumn) &&
          Theme.of(context).platform == TargetPlatform.iOS,
      onRight: ownColumn || isRtl,
      onBack: () => _back(context),
      child: body,
    );
    body = ShellNav(kind: navKind, appColumn: ownColumn, child: body);

    return PopScope(
      // System back (Android button/gesture, iOS swipe): pushed routes and
      // sheets pop naturally BEFORE this fires; this only catches the case
      // where the whole app would close — i.e. go()-based navigation with
      // no stack. Walk the manual history instead; exit only from a root.
      // Backlog #74: at an exit root (menu shut) the shell does NOT take
      // the back, so Android 14+ shows its predictive back-to-home preview
      // and the system closes the app itself; everywhere else the shell
      // keeps it (canPop false) to walk the history.
      canPop: shellLetsSystemBack(
        location: location,
        signedIn: signedIn,
        menuOpen: menuOpen,
      ),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (menuOpen) {
          context.read<MenuCubit>().dismiss();
          return;
        }
        if (_AppShell._exitRoots.contains(location) ||
            (!signedIn && location == Routes.store)) {
          SystemNavigator.pop();
          return;
        }
        final prev = NavHistory.back(location);
        context.go(prev ?? Routes.home);
      },
      child: ListenableBuilder(
        // Snackbars float above the floating tab bar wherever it shows
        // (AccPhotoUpdated board), never over it: the root Scaffold that
        // hosts them gets the bar's clearance as its snackbar inset.
        listenable: Listenable.merge([
          GoRouter.of(context).routerDelegate,
          AppBottomNav.hiddenOn,
        ]),
        builder: (context, child) {
          final top = GoRouter.of(
            context,
          ).routerDelegate.currentConfiguration.lastOrNull?.matchedLocation;
          final barShown =
              !sideNav &&
              !columnNav &&
              AppBottomNav.barOn(location) &&
              showsTabBarOver(location: location, top: top);
          if (!barShown) return child!;
          final theme = Theme.of(context);
          final inset =
              theme.snackBarTheme.insetPadding ??
              const EdgeInsets.fromLTRB(15, 5, 15, 10);
          return Theme(
            data: theme.copyWith(
              snackBarTheme: theme.snackBarTheme.copyWith(
                // Never below a sticky footer's lift (SnackClearance).
                insetPadding: inset.copyWith(
                  bottom: math.max(
                    inset.bottom,
                    AppBottomNav.clearance(context) + 12,
                  ),
                ),
              ),
            ),
            child: child!,
          );
        },
        child: Scaffold(
          resizeToAvoidBottomInset: true,
          body: Stack(
            children: [
              // Main content + bottom nav. The NotificationListener observes
              // every vertical scroll inside the current screen and drives the
              // nav's grow/shrink without touching any screen logic.
              Stack(
                children: [
                  NotificationListener<ScrollNotification>(
                    onNotification: _onScroll,
                    // Section pages (Parts, Maintenance…) keep the floating bar
                    // (mockup): lift their scroll ends and sticky CTAs above it
                    // through the bottom safe-area padding.
                    // Side navigation: no bar, so no clearance either.
                    child: sideNav || columnNav
                        ? body
                        : ListenableBuilder(
                            listenable: Listenable.merge([
                              GoRouter.of(context).routerDelegate,
                              AppBottomNav.hiddenOn,
                            ]),
                            builder: (context, child) {
                              final top = GoRouter.of(context)
                                  .routerDelegate
                                  .currentConfiguration
                                  .lastOrNull
                                  ?.matchedLocation;
                              final shown = top ?? location;
                              // Every page the floating bar sits over (tab
                              // roots too): its scroll end and sticky CTAs
                              // clear the bar plus the safe area.
                              if (!showsTabBarOver(
                                    location: location,
                                    top: top,
                                  ) ||
                                  !AppBottomNav.barOn(shown)) {
                                return child!;
                              }
                              final mq = MediaQuery.of(context);
                              final extra = AppBottomNav.clearance(context);
                              return MediaQuery(
                                data: mq.copyWith(
                                  padding: mq.padding.copyWith(
                                    bottom: mq.padding.bottom + extra,
                                  ),
                                  viewPadding: mq.viewPadding.copyWith(
                                    bottom: mq.viewPadding.bottom + extra,
                                  ),
                                ),
                                child: child!,
                              );
                            },
                            child: body,
                          ),
                  ),
                  // Bottom tab bar wherever there is no rail — in tabletop it
                  // sits at the foot of the lower half, with the page.
                  if (!sideNav && !columnNav && AppBottomNav.barOn(location))
                    Align(
                      // Half-open hinge: under the start pane only.
                      alignment: paneWidth != null
                          ? AlignmentDirectional.bottomStart
                          : Alignment.bottomCenter,
                      // A page pushed over a tab (protection, maintenance…)
                      // keeps the shell's tab location, so read the top page:
                      // pushed pages carry their own back header and sticky
                      // CTA (mockup), and the floating bar would cover it.
                      child: NavEntrance(
                        animate: navSwitched,
                        fromBottom: true,
                        child: ListenableBuilder(
                        listenable: Listenable.merge([
                          GoRouter.of(context).routerDelegate,
                          AppBottomNav.hiddenOn,
                        ]),
                        builder: (context, _) {
                          final top = GoRouter.of(context)
                              .routerDelegate
                              .currentConfiguration
                              .lastOrNull
                              ?.matchedLocation;
                          if (!showsTabBarOver(location: location, top: top)) {
                            return const SizedBox.shrink();
                          }
                          return ValueListenableBuilder<bool>(
                            valueListenable: _navCollapsed,
                            builder: (context, collapsed, _) {
                              final nav = AppBottomNav(
                                // The page on screen lights its tab (a section
                                // page pushed over a tab lights its own tab).
                                location: top ?? location,
                                collapsed: collapsed,
                              );
                              if (paneWidth != null) {
                                return SizedBox(width: paneWidth, child: nav);
                              }
                              // Side safe-area columns (a status / camera
                              // strip on one side): centred in the safe
                              // width. No inset → unchanged.
                              final backed = nav;
                              return pad.left == 0 && pad.right == 0
                                  ? backed
                                  : Padding(
                                      padding: EdgeInsets.only(
                                        left: pad.left,
                                        right: pad.right,
                                      ),
                                      child: backed,
                                    );
                            },
                          );
                        },
                      ),
                      ),
                    ),
                  // v49: no floating contact button on the tab screens (it
                  // covered content) — contact lives on Home «تواصل معنا», the
                  // header branches pin and Account.
                  // Floating back button — appears whenever the manual history
                  // has a previous screen (mirrors the system-back behavior).
                  // Mockup: every pushed page carries its own back header, so
                  // the floating back button is retired.
                ],
              ),
              // Dim scrim — fades in with the panel, tap to close. IgnorePointer
              // keeps the tree cheap when the menu is shut (opacity-only anim).
              IgnorePointer(
                ignoring: !menuOpen,
                child: AnimatedOpacity(
                  opacity: menuOpen ? 1 : 0,
                  duration: context.motion(const Duration(milliseconds: 240)),
                  curve: Curves.easeOut,
                  child: GestureDetector(
                    onTap: () => context.read<MenuCubit>().dismiss(),
                    child: Container(
                      color: MediaInk.scrim.withValues(alpha: 0.45),
                    ),
                  ),
                ),
              ),
              // The panel — slides in from the start edge, rounded trailing
              // corners, ~74% width like the reference.
              AnimatedSlide(
                offset: menuOpen
                    ? Offset.zero
                    : Offset(isRtl ? 1.06 : -1.06, 0),
                duration: context.motion(const Duration(milliseconds: 300)),
                curve: Curves.easeOutCubic,
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: SizedBox(
                    width: width * 0.74,
                    height: double.infinity,
                    child: SideMenu(location: location),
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

/// The kill-switch redirect (pure; unit-tested): a route owned by a feature
/// the control panel switched off goes to [FeatureUnavailableScreen].
@visibleForTesting
String? killedFeatureRedirect(String path) =>
    RemoteFlags.killedRouteOwner(path) == null
    ? null
    : FeatureUnavailableScreen.path;

/// The app's top-level redirect rules as a pure function (unit-tested in
/// test/v49_ia_test.dart). Returns the location to go to, or null to stay.
///
/// - The onboarding greeting swiper is always reachable; only the welcome
///   screen is one-time and bounces anyone already inside the app.
/// - Guests may open the auth pages; fully-authenticated users are bounced
///   home from them.
/// - v49 IA: guests have no personal home, so every "go home" for a guest
///   resolves to the store (المتجر).
/// Whether the floating tab bar shows. The shell keeps the tab's location
/// when a page is pushed over it, so [top] is the page actually on screen:
/// a pushed sub-page (protection, maintenance…) hides the bar — it has its
/// own back header and sticky CTA — while any tab root keeps it, even when
/// it was pushed rather than gone to.
@visibleForTesting
bool showsTabBarOver({required String location, String? top}) {
  if (!AppBottomNav.barOn(location)) return false;
  // A page that brings its own sticky CTA (PartsGuest picker) hides it.
  if (AppBottomNav.hiddenOn.value == (top ?? location)) return false;
  return top == null || top == location || AppBottomNav.barOn(top);
}

/// Where a cold launch starts: the onboarding slides until they were seen,
/// then Home (registered), the store (guest) or the welcome screen.
@visibleForTesting
String initialLocationFor({
  required AuthStatus status,
  required bool onboardingDone,
}) {
  if (!onboardingDone) return Routes.onboarding;
  return switch (status) {
    AuthStatus.authenticated => Routes.home,
    AuthStatus.guest => Routes.store,
    AuthStatus.unauthenticated => Routes.welcome,
  };
}

@visibleForTesting
String? resolveRedirect({
  required AuthStatus status,
  required String location,
  required bool onboardingDone,
  String? returnTo,
}) {
  final signedIn =
      status == AuthStatus.authenticated || status == AuthStatus.guest;
  final authed = status == AuthStatus.authenticated;
  final onAuthPage =
      location == Routes.signIn ||
      location == Routes.signUp ||
      location == Routes.forgot;
  final onEntry = location == Routes.welcome;

  // Signed in from a guest prompt: back to the screen that asked for it.
  if (authed && onAuthPage) {
    final back = returnTo;
    return back != null && back.startsWith('/') && NavHistory.participates(back)
        ? back
        : Routes.home;
  }
  if (authed && onEntry) return Routes.home;
  if (signedIn && onEntry) {
    return status == AuthStatus.guest ? Routes.store : Routes.home;
  }
  if (status == AuthStatus.guest && location == Routes.home) {
    return Routes.store;
  }
  if (!signedIn && location == Routes.home) {
    return onboardingDone ? Routes.welcome : Routes.onboarding;
  }
  return null;
}

/// A pushed shell page: the theme's page transition (the platform slide
/// with the iOS swipe-back gesture), on a solid backdrop. Reduced motion:
/// zero-length push and pop (the gesture still works).
final class _PushPage extends Page<void> {
  const _PushPage({super.key, required this.child});

  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) => _PushRoute(this);
}

final class _PushRoute extends PageRoute<void>
    with MaterialRouteTransitionMixin<void> {
  _PushRoute(_PushPage page) : super(settings: page);

  _PushPage get _page => settings as _PushPage;

  bool get _reduced {
    final c = navigator?.context;
    return c != null && (MediaQuery.maybeDisableAnimationsOf(c) ?? false);
  }

  /// MOTION_V49 `duration.emphasized` (Toyota 380 ms, Lexus 450 ms)
  /// instead of the platform's 500 ms, which is over the 450 ms cap.
  @override
  Duration get transitionDuration => _reduced
      ? Duration.zero
      : MotionTheme.forBrand(sl<ThemeCubit>().state.brandKey).emphasized;

  @override
  Duration get reverseTransitionDuration => _reduced
      ? Duration.zero
      : MotionTheme.forBrand(sl<ThemeCubit>().state.brandKey).base;

  @override
  Widget buildContent(BuildContext context) => ColoredBox(
    color: Theme.of(context).scaffoldBackgroundColor,
    child: _page.child,
  );

  @override
  bool get maintainState => true;

  @override
  bool get fullscreenDialog => false;

  @override
  String get debugLabel => '${super.debugLabel}(${_page.name})';
}
