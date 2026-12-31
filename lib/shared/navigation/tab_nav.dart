import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/routes.dart';
import 'nav_model.dart';

/// The ONE navigation action (principles 2 and 3) shared by the bar, the
/// rail, the sidebar, the Duo column and the ⌘1–5 shortcuts:
///
/// 1. sheets, dialogs and pages pushed over the shell close first, so the
///    page the item lights is really the page on screen (issues 1, 2, 11);
/// 2. another tab: switch to it, its own back stack and scroll intact
///    (StatefulShellRoute.indexedStack, issue 5);
/// 3. the tab on screen again: back to its root; at the root, a second
///    tap scrolls it to the top;
/// 4. a tool / section (notifications, branches, a store section): opened
///    once — never pushed again while it is already on screen (issue 6).
abstract final class TabNav {
  /// The shell's branch navigators, one per [NavModel.main] item.
  static final branchKeys = [
    for (final d in NavModel.main)
      GlobalKey<NavigatorState>(debugLabel: 'branch ${d.route}'),
  ];

  /// The live tab shell (set by the router's StatefulShellRoute builder).
  static StatefulNavigationShell? shell;

  /// Sheets, dialogs and menus open anywhere in the app (root, shell and
  /// branch navigators). Navigation drawn outside the router — the Duo's
  /// system column — leaves the focus order and the screen-reader tree
  /// while one is open (NAV_AUDIT #24), as the modal barrier would.
  static final ValueNotifier<int> modalsOpen = ValueNotifier(0);

  /// A fresh observer feeding [modalsOpen] (one per navigator: an
  /// observer can watch only one).
  static NavigatorObserver modalObserver() => _ModalObserver();

  /// The page on screen: the deepest leaf of the router's configuration
  /// (a page pushed over a tab, not the tab's base location).
  static String? onScreen(GoRouter router) {
    final c = router.routerDelegate.currentConfiguration;
    if (c.isEmpty) return null;
    return c.last.matchedLocation;
  }

  /// Number of router pages above the tab's base page in the current
  /// branch.
  static bool _branchHasStack(GoRouter router) {
    final c = router.routerDelegate.currentConfiguration;
    var depth = 0;
    void walk(List<RouteMatchBase> ms) {
      for (final m in ms) {
        if (m is ShellRouteMatch) {
          walk(m.matches);
        } else {
          depth++;
        }
      }
    }

    walk(c.matches);
    return depth > 1;
  }

  /// Closes everything above the shell: every pageless route (sheet,
  /// dialog, a page pushed with Navigator.push) on the root navigator,
  /// and sheets / dialogs on the current branch's navigator.
  static void closeOverlays(BuildContext context) {
    final root = Navigator.maybeOf(context, rootNavigator: true);
    root?.popUntil((r) => r.settings is Page || r.isFirst);
    final i = shell?.currentIndex;
    final branch = i == null ? null : branchKeys[i].currentState;
    branch?.popUntil((r) => r is! PopupRoute);
  }

  /// Taps on [route] from any navigation look.
  static void select(BuildContext context, String route) {
    final router = GoRouter.of(context);
    closeOverlays(context);
    final here = onScreen(router);
    final herePath = here == null ? null : Uri.tryParse(here)?.path ?? here;
    final tab = NavModel.main.indexWhere((d) => d.route == route);
    final s = shell;
    if (tab >= 0 && s != null) {
      if (s.currentIndex == tab) {
        final nav = branchKeys[tab].currentState;
        final pageless = nav != null && _hasPageless(nav);
        if (herePath == route && !pageless && !_branchHasStack(router)) {
          scrollToTop(tab);
          return;
        }
        nav?.popUntil((r) => r.settings is Page || r.isFirst);
        // Back to the branch root (its initial location).
        s.goBranch(tab, initialLocation: true);
        return;
      }
      s.goBranch(tab);
      return;
    }
    if (herePath == route) {
      // Already on screen: never pushed twice; scroll it up instead.
      final i = s?.currentIndex;
      if (i != null) scrollToTop(i);
      return;
    }
    if (route == Routes.notifications || route == Routes.contact) {
      // Tools open over the page on screen (back returns there); one
      // already below in the stack is popped back to instead.
      _openOnce(router, route);
      return;
    }
    router.go(route);
  }

  /// [route] already below in the stack: pop back to it; else push it.
  static void _openOnce(GoRouter router, String route) {
    final stack = <String>[];
    void walk(List<RouteMatchBase> ms) {
      for (final m in ms) {
        m is ShellRouteMatch ? walk(m.matches) : stack.add(m.matchedLocation);
      }
    }

    walk(router.routerDelegate.currentConfiguration.matches);
    final i = stack.lastIndexOf(route);
    if (i >= 0) {
      for (var n = stack.length - 1 - i; n > 0 && router.canPop(); n--) {
        router.pop();
      }
      return;
    }
    router.push(route);
  }

  static bool _hasPageless(NavigatorState nav) {
    var found = false;
    nav.popUntil((r) {
      // popUntil walks from the top; stop at once (no pop).
      found = r.settings is! Page && !r.isFirst;
      return true;
    });
    return found;
  }

  /// Scrolls the page on screen in branch [index] back to its top.
  static void scrollToTop(int index) {
    final nav = branchKeys[index].currentState;
    if (nav == null) return;
    ModalRoute<Object?>? top;
    nav.popUntil((r) {
      if (r is ModalRoute<Object?>) top = r;
      return true;
    });
    final ctx = top?.subtreeContext;
    if (ctx == null) return;
    final primary = PrimaryScrollController.maybeOf(ctx);
    var done = false;
    if (primary != null && primary.hasClients) {
      for (final p in primary.positions) {
        if (p.pixels > p.minScrollExtent) _toTop(p);
      }
      done = true;
    }
    if (done) return;
    // Pages with their own controller: the first vertical scrollable.
    ScrollPosition? first;
    void visit(Element e) {
      if (first != null) return;
      if (e is StatefulElement && e.state is ScrollableState) {
        final p = (e.state as ScrollableState).position;
        if (p.axis == Axis.vertical) {
          first = p;
          return;
        }
      }
      e.visitChildElements(visit);
    }

    (ctx as Element).visitChildElements(visit);
    final p = first;
    if (p != null && p.pixels > p.minScrollExtent) _toTop(p);
  }

  static void _toTop(ScrollPosition p) {
    final ctx = p.context.notificationContext;
    final reduce =
        ctx != null && (MediaQuery.maybeDisableAnimationsOf(ctx) ?? false);
    if (reduce) {
      p.jumpTo(p.minScrollExtent);
    } else {
      p.animateTo(
        p.minScrollExtent,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }
}

final class _ModalObserver extends NavigatorObserver {
  final _open = <Route<dynamic>>{};

  /// Every live observer (one per navigator): the count is their sum.
  static final _observers = <_ModalObserver>{};

  void _add(Route<dynamic>? r) {
    if (r is PopupRoute) _open.add(r);
  }

  void _remove(Route<dynamic>? r) {
    if (r != null) _open.remove(r);
  }

  void _publish() {
    _observers
      ..add(this)
      // A disposed navigator (a rebuilt router) no longer counts.
      ..removeWhere((o) => !identical(o, this) && o.navigator == null);
    void write() {
      var n = 0;
      for (final o in _observers) {
        n += o._open.length;
      }
      if (TabNav.modalsOpen.value != n) TabNav.modalsOpen.value = n;
    }

    // Routes pushed while a navigator builds: tell the listeners after
    // the frame (never dirty a widget mid-build).
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => write());
    } else {
      write();
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _add(route);
    _publish();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _remove(route);
    _publish();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _remove(route);
    _publish();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _remove(oldRoute);
    _add(newRoute);
    _publish();
  }
}
