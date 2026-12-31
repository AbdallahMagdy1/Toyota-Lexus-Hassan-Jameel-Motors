import '../widgets/sedan_illustration.dart' show ModelPhotoIcon;
import 'package:flutter/material.dart';

import '../../app/router/routes.dart';
import '../../l10n/app_localizations.dart';
import '../icons/hj_icons.dart';

/// THE navigation model (NAV_AUDIT principle 1): one set of destinations,
/// four looks. Every look (phone bar, labelled rail, iPadOS sidebar, Duo
/// system column) reads the same destinations and the same "lit" rule
/// from here, so the highlight can never disagree between sizes.
enum NavLook {
  /// < 600 wide (or < 600 tall): the floating bottom tab bar.
  bar,

  /// 600–1099: the labelled rail on the start edge (also the Duo inner
  /// app column, which is labelled too).
  rail,

  /// ≥ 1100: the iPadOS-style sidebar (Main / Store ▾ / Account ▾ /
  /// Tools), collapsible to the rail.
  sidebar;

  bool get isSide => this != bar;
}

/// The width ladder with hysteresis (principle 4, issue 25): a window
/// crosses a breakpoint upward at the breakpoint itself, but only falls
/// back below it [band] points lower — so a window resized (Stage Manager,
/// Split View, a fold settling) around 600 or 1100 never flickers between
/// two navigations.
abstract final class NavLadder {
  /// Width from which side navigation (the rail) replaces the bar.
  static const double rail = 600;

  /// Width from which the sidebar replaces the rail.
  static const double sidebar = 1100;

  /// Minimum height for side navigation (the rail's column needs it).
  static const double minHeight = 600;

  /// How far below a breakpoint a window must shrink to step down.
  static const double band = 24;

  /// The look for a window of [size]; [previous] is the look the window
  /// had last (null on the first frame).
  static NavLook lookFor(Size size, {NavLook? previous}) {
    final w = size.width;
    final h = size.height;
    NavLook plain() {
      if (w < rail || h < minHeight) return NavLook.bar;
      return w < sidebar ? NavLook.rail : NavLook.sidebar;
    }

    final up = plain();
    if (previous == null || up.index >= previous.index) return up;
    // Stepping down: only once clearly below the breakpoint.
    final hOk = h >= minHeight - band;
    if (previous == NavLook.sidebar && hOk && w >= sidebar - band) {
      return NavLook.sidebar;
    }
    if (previous.index >= NavLook.rail.index && hOk && w >= rail - band) {
      return up.index >= NavLook.rail.index ? up : NavLook.rail;
    }
    return up;
  }
}

/// One destination of the navigation.
@immutable
final class NavDest {
  const NavDest(this.route, this.icon, {this.brandMark = false});

  final String route;

  /// Null with [brandMark]: draw the brand emblem (the store tab).
  /// An [IconData] or an [HjGlyph] (rendered through `iconGlyph`).
  final Object? icon;
  final bool brandMark;

  String label(AppLocalizations t) => NavModel.labelOf(t, route);
}

/// A per-page CONTEXT group (principle 5/6, «هذه السيارة», notification
/// kinds…): the page on screen lends the side navigation a few buttons of
/// its own. Shown in the sidebar (its own section) and the rail (after a
/// hairline, folded into one «الأقسام» button when the height is short).
@immutable
final class NavContextGroup {
  const NavContextGroup({
    required this.title,
    required this.items,
    this.selected,
    this.icon,
  });

  final String title;

  /// The glyph of the group folded into one button (the Duo column, a
  /// short rail): the sections grid by default, a filter for filters
  /// (Duo_Cover_Orders).
  /// An [IconData] or an [HjGlyph] (rendered through `iconGlyph`).
  final Object? icon;
  final List<NavContextItem> items;

  /// Index of the item lit inside the group (its own dot, never the
  /// navigation's one lit item).
  final int? selected;

  // Equal when it shows the same thing (the callbacks are rebuilt with
  // every page build), so a page rebuild never re-lends an unchanged group.
  @override
  bool operator ==(Object other) =>
      other is NavContextGroup &&
      other.title == title &&
      other.selected == selected &&
      other.icon == icon &&
      other.items.length == items.length &&
      Iterable<int>.generate(items.length).every(
        (i) =>
            other.items[i].label == items[i].label &&
            other.items[i].icon == items[i].icon,
      );

  @override
  int get hashCode => Object.hash(
    title,
    selected,
    icon,
    Object.hashAll([for (final i in items) Object.hash(i.label, i.icon)]),
  );
}

@immutable
final class NavContextItem {
  const NavContextItem({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  /// An [IconData] or an [HjGlyph] (rendered through `iconGlyph`).
  final Object icon;
  final VoidCallback onTap;
}

/// The rule set: destinations per look, the one lit item, badges.
abstract final class NavModel {
  /// The five main destinations, in order (⌘1–⌘5). The phone bar shows
  /// all but the cart (v49: the cart lives in the store header there).
  static const main = <NavDest>[
    NavDest(Routes.home, Icons.home_outlined),
    NavDest(Routes.store, null, brandMark: true),
    NavDest(Routes.cart, Icons.shopping_cart_outlined),
    NavDest(Routes.tracking, HjGlyph.orders),
    NavDest(Routes.profile, Icons.person_outline_rounded),
  ];

  /// Sidebar «Store ▾» (principle 5).
  static const storeSections = <NavDest>[
    NavDest(Routes.onlineStore, Icons.shopping_bag_outlined),
    NavDest(Routes.models, Icons.grid_view_rounded),
    NavDest(Routes.usedCars, ModelPhotoIcon()),
    NavDest(Routes.parts, HjGlyph.parts),
    NavDest(Routes.maintenance, HjGlyph.tool),
    NavDest(Routes.protection, HjGlyph.shieldCheck),
    NavDest(Routes.offers, HjGlyph.offer),
    NavDest(Routes.finance, Icons.account_balance_outlined),
  ];

  /// Sidebar «Account ▾» (principle 5).
  static const accountSections = <NavDest>[
    NavDest(Routes.financeRequests, Icons.request_quote_outlined),
    NavDest(Routes.favorites, Icons.favorite_border_rounded),
    NavDest(Routes.coupons, Icons.confirmation_number_outlined),
    NavDest(Routes.settings, Icons.settings_outlined),
  ];

  /// Tools, at the foot of every side look.
  static const tools = <NavDest>[
    NavDest(Routes.notifications, Icons.notifications_none_rounded),
    NavDest(Routes.contact, Icons.location_on_outlined),
  ];

  /// The main destinations this user sees in [look]: guests have no
  /// personal home; the phone bar has no cart.
  static List<NavDest> mainFor(NavLook look, {required bool registered}) => [
    for (final d in main)
      if ((registered || d.route != Routes.home) &&
          (look.isSide || d.route != Routes.cart))
        d,
  ];

  /// Every destination [look] shows (sections only in the sidebar, while
  /// [storeOpen] / [accountOpen]).
  static List<String> visibleRoutes(
    NavLook look, {
    required bool registered,
    bool storeOpen = true,
    bool accountOpen = true,
  }) => [
    for (final d in mainFor(look, registered: registered)) d.route,
    if (look == NavLook.sidebar) ...[
      if (storeOpen)
        for (final d in storeSections) d.route,
      if (accountOpen && registered)
        for (final d in accountSections) d.route,
    ],
    if (look.isSide)
      for (final d in tools) d.route,
  ];

  /// THE highlight rule (principle 1, issues 3/4): the page ON SCREEN
  /// lights exactly one item — its own item when the look shows one,
  /// else the main tab it belongs to.
  static String litRoute(
    String onScreen,
    NavLook look, {
    required bool registered,
    bool storeOpen = true,
    bool accountOpen = true,
  }) {
    final path = Uri.tryParse(onScreen)?.path ?? onScreen;
    final visible = visibleRoutes(
      look,
      registered: registered,
      storeOpen: storeOpen,
      accountOpen: accountOpen,
    );
    if (visible.contains(path)) return path;
    final tab = ownerTab(path);
    if (!registered && tab == Routes.home) return Routes.store;
    if (!look.isSide && tab == Routes.cart) return Routes.store;
    return tab;
  }

  /// The main tab a page belongs to (models / offers / parts → store;
  /// settings / coupons → account…).
  static String ownerTab(String location) {
    final path = Uri.tryParse(location)?.path ?? location;
    // Boards iPad_/Fold_Tracking: the live page of a car in the workshop
    // opens from the home hero and keeps الرئيسية lit.
    if (path.startsWith('${Routes.tracking}/')) return Routes.home;
    if (path.startsWith('${Routes.maintenance}/')) return Routes.store;
    if (path.startsWith('${Routes.parts}/')) return Routes.store;
    if (main.any((d) => d.route == path)) return path;
    // Boards: the offers (and their detail sheets) belong to الرئيسية.
    if (path == Routes.offers) return Routes.home;
    const store = {
      Routes.onlineStore,
      Routes.models,
      Routes.finance,
      Routes.parts,
      Routes.protection,
      Routes.maintenance,
      Routes.usedCars,
    };
    if (store.contains(path) || path.startsWith('${Routes.onlineStore}/')) {
      return Routes.store;
    }
    // News, finance requests, settings… belong to حسابي.
    return Routes.profile;
  }

  /// The branch (⌘1–⌘5 / StatefulShellRoute index) a route lives in.
  static int branchOf(String location) =>
      main.indexWhere((d) => d.route == ownerTab(location));

  /// Cart badge (principle 12, issue 15): vehicles + parts.
  static int cartBadge({required int vehicles, required int parts}) =>
      vehicles + parts;

  static String labelOf(AppLocalizations t, String route) => switch (route) {
    Routes.home => t.navHome,
    Routes.store => t.storeTitle,
    Routes.cart => t.cartTitle,
    Routes.tracking => t.pfMyOrders,
    Routes.profile => t.profileTitle,
    Routes.onlineStore => t.navOnlineCars,
    Routes.models => t.storeAllModels,
    Routes.usedCars => t.storeSvcUsed,
    Routes.parts => t.storeSvcParts,
    Routes.maintenance => t.storeSvcMaintenance,
    Routes.protection => t.ghSvcProtection,
    Routes.offers => t.offersTitle,
    Routes.finance => t.storeSvcFinance,
    Routes.financeRequests => t.pfFinanceRequests,
    Routes.favorites => t.pfFavorites,
    Routes.coupons => t.pfCoupons,
    Routes.settings => t.drawerSettings,
    Routes.notifications => t.stNotifications,
    Routes.contact => t.pfBranchesContact,
    _ => t.profileTitle,
  };

  /// The page's own CONTEXT group, if it lent one (see
  /// [ProvideNavContext]); the side navigation listens.
  static final ValueNotifier<NavContextGroup?> context = ValueNotifier(null);
}

/// Lends [group] to the side navigation while this page is ON SCREEN
/// (principle 5: the sidebar's buttons can change per page). The last
/// mounted page on screen wins; a page under another route, or in a tab
/// kept offstage by the tab shell (TickerMode off), lends nothing, and
/// unmounting restores the previous page's group.
final class ProvideNavContext extends StatefulWidget {
  const ProvideNavContext({
    super.key,
    required this.group,
    required this.child,
  });

  final NavContextGroup group;
  final Widget child;

  @override
  State<ProvideNavContext> createState() => _ProvideNavContextState();
}

final class _ProvideNavContextState extends State<ProvideNavContext> {
  static final _stack = <_ProvideNavContextState>[];

  static void _sync() => WidgetsBinding.instance.addPostFrameCallback((_) {
    NavContextGroup? g;
    for (final s in _stack.reversed) {
      if (s.mounted && s._onScreen) {
        g = s.widget.group;
        break;
      }
    }
    if (NavModel.context.value != g) NavModel.context.value = g;
  });

  /// In the visible tab and on its top route.
  bool _onScreen = true;

  @override
  void initState() {
    super.initState();
    _stack.add(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _onScreen =
        TickerMode.of(context) && (ModalRoute.of(context)?.isCurrent ?? true);
    _sync();
  }

  @override
  void didUpdateWidget(ProvideNavContext oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.group != widget.group) _sync();
  }

  @override
  void dispose() {
    _stack.remove(this);
    _sync();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
