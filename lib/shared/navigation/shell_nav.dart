import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../core/design/tokens.dart';
import '../../core/utils/responsive.dart';

/// Which navigation the app shell shows around the current page — THE one
/// place pages ask instead of re-deriving it from sizes. Set by the shell
/// (app_router.dart) from the window; read by the page headers so they
/// never duplicate what the navigation already carries.
enum ShellNavKind {
  /// Phone floating bottom tab bar (or no navigation on this route).
  bottomBar,

  /// Compact labelled rail on the start edge (iPad portrait, folds, book
  /// windows, 600–1099).
  rail,

  /// Slim rail on a short, wide phone without a side column.
  slimRail,

  /// The 250 labelled sidebar (≥ 1100).
  sidebar,

  /// Round buttons inside a side system column (iPhone Duo cover / inner
  /// landscape).
  column;

  /// The navigation sits at the side and carries notifications and
  /// branches itself.
  bool get isSide => this != bottomBar;
}

final class ShellNav extends InheritedWidget {
  const ShellNav({
    super.key,
    required this.kind,
    this.appColumn = false,
    required super.child,
  });

  final ShellNavKind kind;

  /// [ShellNavKind.column] drawn by the app inside the window (the Duo
  /// inner portrait, no system column): pushed pages stay beside it.
  final bool appColumn;

  /// A phone page beside compact navigation that is part of the window:
  /// the labelled rail, or the app's own column (Duo inner portrait). Not
  /// the cover / landscape system column (the page there is the phone).
  static bool besideCompactNav(BuildContext context) =>
      kindOf(context) == ShellNavKind.rail || appColumnOf(context);

  /// Whether the column navigation is the app's own (see [appColumn]).
  static bool appColumnOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellNav>()?.appColumn ??
      false;

  /// The shell's navigation kind, or null outside the shell (sheets on the
  /// root navigator, tests that pump a page alone).
  static ShellNavKind? kindOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellNav>()?.kind;

  /// True when side navigation (rail, slim rail, sidebar or column
  /// buttons) already offers notifications and branches: page headers
  /// drop their own bell / location actions.
  static bool sideOf(BuildContext context) => kindOf(context)?.isSide ?? false;

  /// Space a scrolling page leaves under its last item: [bar] (the
  /// floating bottom tab bar's clearance) under the phone bar, and only a
  /// small end margin plus the system inset beside side navigation (rail,
  /// sidebar, Duo column), where nothing floats over the page — a fixed
  /// 140 there reads as dead space at the end of every page.
  static double bottomClearance(BuildContext context, double bar) =>
      sideOf(context) ? 24 + MediaQuery.paddingOf(context).bottom : bar;

  /// [bottomClearance] for the phone tab bar from its real geometry
  /// (bottom_nav.dart: the 62 pt pill floating max(10, inset − 6) above
  /// the edge) plus 16 pt air — instead of a fixed 140 that left ~50 pt of
  /// blank page under the last item.
  static double barClearance(BuildContext context) => bottomClearance(
    context,
    context.rs(62 + Space.l) +
        math.max(context.rs(10), _rawBottomInset(context) - 6),
  );

  // The window's own bottom inset: section pages get the tab bar's
  // clearance added to their MediaQuery padding by the shell, so read the
  // view, not the inherited MediaQuery.
  static double _rawBottomInset(BuildContext context) {
    final v = View.maybeOf(context);
    if (v == null) return MediaQuery.viewPaddingOf(context).bottom;
    return v.viewPadding.bottom / v.devicePixelRatio;
  }

  @override
  bool updateShouldNotify(ShellNav old) =>
      old.kind != kind || old.appColumn != appColumn;
}
