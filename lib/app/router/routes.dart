import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

abstract final class Routes {
  static const onboarding = '/onboarding';
  static const welcome = '/welcome';
  static const signIn = '/sign-in';
  static const signUp = '/sign-up';
  static const forgot = '/forgot-password';
  static const home = '/home';
  static const onlineStore = '/online-store';
  static const models = '/models';
  static const offers = '/offers';
  static const finance = '/finance';
  static const parts = '/parts';
  static const partsCart = '/parts/cart';
  static const partsCheckout = '/parts/checkout';
  static const protection = '/protection';
  static const maintenance = '/maintenance';
  static const news = '/news';
  static const usedCars = '/used-cars';
  static const contact = '/contact';
  static const financeRequests = '/finance-requests';
  static const tracking = '/tracking';
  static const cart = '/cart';
  static const favorites = '/favorites';
  static const store = '/store';
  static const profile = '/profile';
  static const settings = '/settings';
  static const coupons = '/coupons';
  static const notifications = '/notifications';

  /// «حجوزاتي»: offer + maintenance bookings and their tracking.
  static const bookings = '/bookings';

  /// One booking's tracking page (by its GUID).
  static String booking(String guid) =>
      '$bookings/${Uri.encodeComponent(guid.trim())}';
}

/// Manual back-history for the shell: go_router's `go` REPLACES the match
/// (menu / bottom-nav navigation), so there is nothing to pop. The shell
/// records every visited location here and the header back button walks it.
final class NavHistory {
  NavHistory._();

  static final List<String> _stack = [];

  /// Entry/auth screens never participate in back history.
  static const _excluded = {
    Routes.onboarding,
    Routes.welcome,
    Routes.signIn,
    Routes.signUp,
    Routes.forgot,
  };

  /// The shell location last recorded (in-app or entry/auth).
  static String? _current;

  /// The in-app screen the user left for sign-in / sign-up (a guest prompt
  /// tapped on Profile, Orders, a car sheet…): a successful sign-in returns
  /// there instead of Home. Null when the auth flow began at an entry screen
  /// (onboarding / welcome) — then Home is the right landing.
  static String? _authOrigin;
  static String? get authOrigin => _authOrigin;

  /// Set just before opening sign-in from a guest prompt: the location the
  /// sign-in returns to instead of the screen underneath (an offer opened
  /// as a page / sheet has no route of its own on the stack).
  static String? _nextOrigin;
  static void returnAfterAuth(String location) => _nextOrigin = location;

  static void record(String location) {
    final prev = _current;
    _current = location;
    if (_excluded.contains(location)) {
      if (location == Routes.onboarding || location == Routes.welcome) {
        _authOrigin = null;
      } else if (_nextOrigin != null) {
        _authOrigin = _nextOrigin;
      } else if (prev != null && !_excluded.contains(prev)) {
        _authOrigin = prev;
      }
      _nextOrigin = null;
      return;
    }
    _authOrigin = null;
    if (_stack.isNotEmpty && _stack.last == location) return;
    _stack.add(location);
    if (_stack.length > 24) _stack.removeAt(0);
  }

  /// Pops the current location and returns the previous one (kept on the
  /// stack — it becomes current after navigation). Null when empty.
  static String? back(String current) {
    while (_stack.isNotEmpty && _stack.last == current) {
      _stack.removeLast();
    }
    return _stack.isEmpty ? null : _stack.last;
  }

  /// Whether walking back from [current] has somewhere to go.
  static bool hasBack(String current) => _stack.any((l) => l != current);

  /// Whether [location] takes part in back history at all (entry/auth
  /// screens never do).
  static bool participates(String location) => !_excluded.contains(location);

  /// Sign-out: the previous account's screens must not come back through
  /// the back button.
  static void clear() {
    _stack.clear();
    _authOrigin = null;
    _nextOrigin = null;
  }

  @visibleForTesting
  static void debugReset() {
    clear();
    _current = null;
  }
}

/// The sign-in / sign-up / forgot-password pages.
bool isAuthPage(String location) =>
    location == Routes.signIn ||
    location == Routes.signUp ||
    location == Routes.forgot;

/// Where a successful sign-in lands: the in-app screen the auth flow was
/// opened from ([NavHistory.authOrigin]) when it is one, else Home.
String signInLanding(String? origin) =>
    origin != null && origin.startsWith('/') && NavHistory.participates(origin)
    ? origin
    : Routes.home;

/// Back from the first sign-in step: a pushed sign-in (guest prompt) pops
/// back to the gated screen; one reached by go() returns to the in-app
/// screen it was opened from; otherwise the welcome screen (which sends a
/// guest on to the store).
void authBack(BuildContext context) {
  AfterSignIn.clear();
  final router = GoRouter.of(context);
  if (router.canPop()) {
    router.pop();
    return;
  }
  context.go(NavHistory.authOrigin ?? Routes.welcome);
}

/// The ONE safe back action for in-screen back buttons: pops a real pushed
/// stack when it exists, otherwise walks [NavHistory] to the previous
/// screen (go() replaces the match, so pop would throw), else goes home.
void appBack(BuildContext context) {
  try {
    final router = GoRouter.of(context);
    if (router.canPop()) {
      router.pop();
      return;
    }
  } catch (_) {}
  String location = '';
  try {
    location = GoRouterState.of(context).matchedLocation;
  } catch (_) {}
  final prev = NavHistory.back(location);
  context.go(prev ?? Routes.home);
}

/// Back to [location] when it is already on the stack below (the parts
/// list under its cart and checkout): pops to it, so its search, category
/// and scroll survive and the motion reads as "back". Otherwise opens it.
void returnTo(BuildContext context, String location) {
  final router = GoRouter.of(context);
  final stack = <String>[];
  void walk(List<RouteMatchBase> ms) {
    for (final m in ms) {
      m is ShellRouteMatch ? walk(m.matches) : stack.add(m.matchedLocation);
    }
  }

  walk(router.routerDelegate.currentConfiguration.matches);
  final i = stack.lastIndexOf(location);
  if (i >= 0 && i < stack.length - 1) {
    for (var n = stack.length - 1 - i; n > 0 && router.canPop(); n--) {
      router.pop();
    }
    return;
  }
  context.go(location);
}

/// One action to resume after a guest signs in from a gate that had to
/// close (the car sheet's reserve step): the router runs it once the user
/// is authenticated and back on the origin screen. Backing out of sign-in
/// or signing out drops it.
abstract final class AfterSignIn {
  static void Function(BuildContext context)? _pending;

  static void set(void Function(BuildContext context) action) =>
      _pending = action;

  static void clear() => _pending = null;

  /// The pending action (once), or null.
  static void Function(BuildContext context)? take() {
    final a = _pending;
    _pending = null;
    return a;
  }
}
