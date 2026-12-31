import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/design/tokens.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_states.dart';
import 'routes.dart';

/// Shared links → the app's detail screens (backlog r31 #32). The website
/// addresses the app shares (lib/shared/share/site_links.dart), opened as
/// a Universal / App Link or a push, and the app's own detail paths, all
/// land on the screen that opens that item:
///
/// | link                                  | opens                        |
/// |---------------------------------------|------------------------------|
/// | /vehicles/{cat}/{model}/{year}        | /models?slug={model}&year=…  |
/// | /vehicles/{slug}, /models/{slug}      | /models?slug={slug}          |
/// | /online/{slug}, /online-store/{slug}  | /online-store?slug={slug}    |
/// | /offers/{slug}                        | /offers?slug={slug}          |
/// | /news/{slug}                          | /news?slug={slug}            |
/// | /used-cars/{guid}                     | /used-cars?guid={guid}       |
/// | /parts/{guid}                         | /parts?guid={guid}           |
///
/// Anything else that matches no route gets [NotFoundScreen], never the
/// framework's red error page. Null = not a shared-link path.
String? siteLinkLocation(Uri uri) {
  final seg = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (seg.isEmpty) return null;
  String to(String path, Map<String, String> q) =>
      Uri(path: path, queryParameters: q.isEmpty ? null : q).toString();
  final head = seg.first;
  final rest = seg.skip(1).toList();
  switch (head) {
    case 'vehicles':
      if (rest.isEmpty) return Routes.models;
      if (rest.length == 1) return to(Routes.models, {'slug': rest[0]});
      if (rest.length == 3) {
        return to(Routes.models, {'slug': rest[1], 'year': rest[2]});
      }
      return null;
    case 'models':
      return rest.length == 1 ? to(Routes.models, {'slug': rest[0]}) : null;
    case 'online':
      if (rest.isEmpty) return Routes.onlineStore;
      return rest.length == 1
          ? to(Routes.onlineStore, {'slug': rest[0]})
          : null;
    case 'online-store':
      return rest.length == 1
          ? to(Routes.onlineStore, {'slug': rest[0]})
          : null;
    case 'offers':
      return rest.length == 1 ? to(Routes.offers, {'slug': rest[0]}) : null;
    case 'news':
      return rest.length == 1 ? to(Routes.news, {'slug': rest[0]}) : null;
    case 'used-cars':
      return rest.length == 1 && _guid.hasMatch(rest[0])
          ? to(Routes.usedCars, {'guid': rest[0]})
          : null;
    case 'parts':
      return rest.length == 1 && _guid.hasMatch(rest[0])
          ? to(Routes.parts, {'guid': rest[0]})
          : null;
  }
  return null;
}

final _guid = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

/// The path for the friendly not-found page (redirect target).
const kNotFoundPath = '/not-found';

/// Redirect-only routes for the shared-link paths. Listed AFTER the shell
/// so the app's own sub-pages (/parts/cart, /tracking/{ref} …) match
/// first.
List<RouteBase> siteLinkRoutes() {
  String go(GoRouterState s) => siteLinkLocation(s.uri) ?? kNotFoundPath;
  return [
    GoRoute(path: '/vehicles', redirect: (_, s) => go(s)),
    GoRoute(path: '/vehicles/:a', redirect: (_, s) => go(s)),
    GoRoute(path: '/vehicles/:a/:b/:c', redirect: (_, s) => go(s)),
    GoRoute(path: '/models/:slug', redirect: (_, s) => go(s)),
    GoRoute(path: '/online', redirect: (_, s) => go(s)),
    GoRoute(path: '/online/:slug', redirect: (_, s) => go(s)),
    GoRoute(path: '/online-store/:slug', redirect: (_, s) => go(s)),
    GoRoute(path: '/offers/:slug', redirect: (_, s) => go(s)),
    GoRoute(path: '/news/:slug', redirect: (_, s) => go(s)),
    GoRoute(path: '/used-cars/:guid', redirect: (_, s) => go(s)),
    GoRoute(path: '/parts/:guid', redirect: (_, s) => go(s)),
    GoRoute(
      path: kNotFoundPath,
      builder: (context, state) => const NotFoundScreen(),
    ),
  ];
}

/// A link the app has no screen for: a calm page that says so and offers
/// the way home (the router sends a guest on to the store).
final class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(context.rs(Space.xl)),
            child: AppEmptyState(
              key: const ValueKey('not-found'),
              icon: Icons.link_off_rounded,
              title: t.linkNotFoundTitle,
              message: t.linkNotFoundBody,
              actionLabel: t.linkNotFoundHome,
              onAction: () => context.go(Routes.home),
            ),
          ),
        ),
      ),
    );
  }
}
