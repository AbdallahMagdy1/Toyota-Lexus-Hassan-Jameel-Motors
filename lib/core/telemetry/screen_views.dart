import 'package:go_router/go_router.dart';

import '../analytics/analytics.dart';

/// Screen views for analytics, from THE router: one `screen_view` per
/// distinct location, named by the route's `name:` or else its PATTERN
/// («/tracking/:ref») — never the concrete path, path parameters or query
/// (which may carry a reference, a phone or a VIN). Listens to the router
/// delegate rather than a NavigatorObserver so tab branches (their own
/// navigators) are seen too. Analytics.track still applies the flag, the
/// consent and the PII filter.
abstract final class ScreenViews {
  /// Starts reporting [router]'s location changes; returns a stop function.
  static void Function() attach(GoRouter router) {
    String? last;
    void report() {
      final name = screenNameOf(router.routerDelegate.currentConfiguration);
      if (name == null || name == last) return;
      last = name;
      Analytics.screen(name);
    }

    router.routerDelegate.addListener(report);
    return () => router.routerDelegate.removeListener(report);
  }

  /// The analytics screen name of [matches]; null before the first match.
  static String? screenNameOf(RouteMatchList matches) {
    if (matches.isEmpty) return null;
    final named = matches.last.route.name;
    if (named != null && named.isNotEmpty) return named;
    final pattern = matches.fullPath;
    return pattern.isEmpty ? null : pattern;
  }
}
