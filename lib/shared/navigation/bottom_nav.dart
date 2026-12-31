import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import '../../core/theme/theme_factory.dart' show brandInkOf;
import '../layout/text_lines.dart';
import '../../core/theme/app_palette.dart';
import '../../core/utils/motion.dart';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show OrdinalSortKey;
import 'package:go_router/go_router.dart';

import '../layout/fold_posture.dart';
import '../motion/motion_tokens.dart';
import '../motion/fly_to_cart.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/settings/data/app_preferences.dart';
import '../../app/router/routes.dart';
import '../../core/theme/brand_states.dart';
import '../../core/utils/responsive.dart';
import '../../core/di/injector.dart';
import '../../features/auth/bloc/auth_bloc.dart';
import '../../features/cart/bloc/cart_cubit.dart';
import '../../features/notifications/notifications.dart';
import '../../features/settings/bloc/theme_cubit.dart';
import '../../l10n/app_localizations.dart';
import '../layout/fold_layout.dart' show appLayoutFor;
import '../widgets/brand_logo.dart';
import '../widgets/liquid_tab_indicator.dart';
import 'nav_model.dart';
import 'orders_badge.dart';
import 'tab_nav.dart';
import '../../features/parts/bloc/parts_cart_cubit.dart';
import '../../features/parts/domain/parts_cart_models.dart' show PartsCartItem;
import '../../features/store/presentation/store_search.dart'
    show openStoreSearch;
import '../../features/store/presentation/store_screen.dart' show storeServices;
import 'shell_nav.dart';
import '../../core/design/tokens.dart';
import '../widgets/hj_car_icon.dart' show iconGlyph;
import '../icons/hj_icons.dart' show HjGlyph;
import '../../core/theme/theme_pack.dart';
import '../remote/pack_decor.dart';

/// Instagram-style floating pill nav: a wide stadium bar hugging the bottom,
/// active tab in a soft circular highlight, live cart badge — and dynamic
/// with scrolling: [collapsed] shrinks the whole bar toward the bottom edge
/// while the user scrolls down, springing back on scroll-up (the shell
/// drives this from the page's scroll notifications).
final class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.location,
    this.collapsed = false,
  });

  final String location;

  /// True while the user is scrolling down — the bar scales down compactly.
  final bool collapsed;

  /// The store tab carries the BRAND EMBLEM (Toyota ovals / Lexus "L")
  /// instead of a generic storefront glyph — a null icon means "draw the
  /// brand mark here", see [_NavItem].
  /// v49 IA: الرئيسية · المتجر · طلباتي · حسابي. The cart is no longer a
  /// tab (it is an icon in the store header).
  static const tabs = <(String, Object?)>[
    (Routes.home, Icons.home_outlined),
    (Routes.store, null),
    (Routes.tracking, HjGlyph.orders),
    (Routes.profile, Icons.person_outline_rounded),
  ];

  /// The tabs this user sees: guests have no personal home, so they get
  /// المتجر · طلباتي · حسابي (the last two invite them to sign in).
  static List<(String, Object?)> tabsFor({required bool registered}) =>
      registered ? tabs : tabs.where((t) => t.$1 != Routes.home).toList();

  /// The route whose page hides the floating bar right now (PartsGuest
  /// picker: its own sticky CTA, no tab bar on the board), else null.
  /// Set through [HideTabBarWhile].
  static final ValueNotifier<String?> hiddenOn = ValueNotifier(null);

  /// Routes where the bar is visible.
  static bool showsOn(String location) => tabs.any((t) => location == t.$1);

  /// Mockup: section pages opened from a tab keep the floating bar with
  /// their tab lit (Parts, Maintenance, Used cars → المتجر …). Flows
  /// (booking, buying, finance steps, protection, settings, contact) hide it:
  /// they carry their own back header and sticky CTA.
  static const sectionPages = {
    Routes.onlineStore,
    Routes.models,
    Routes.offers,
    Routes.finance,
    Routes.parts,
    Routes.maintenance,
    Routes.usedCars,
    Routes.news,
    Routes.cart,
    Routes.favorites,
    Routes.coupons,
    Routes.notifications,
    Routes.financeRequests,
  };

  /// Routes where the floating bar shows (tab roots + section pages).
  static bool barOn(String location) =>
      showsOn(location) || sectionPages.contains(location);

  /// The tab a page belongs to — the one the bar lights.
  static String tabOf(String location) => AppSideNav._parentTab(location);

  /// The tab lit for this user: [tabOf], except that a guest (no Home tab)
  /// sees Home's sections (docs/integration/offer_prices_and_kit.md) under المتجر.
  static String litTab(String location, {required bool registered}) {
    final tab = tabOf(location);
    return !registered && tab == Routes.home ? Routes.store : tab;
  }

  /// Open maintenance bookings (showMaintenanceBookingSheet). Side
  /// navigation lights الرئيسية while one is open (boards iPad_Booking,
  /// Duo_*_Booking); the phone bar keeps [litTab].
  static final ValueNotifier<int> bookingOpen = ValueNotifier<int>(0);

  /// [litTab] for the side navigation (sidebar, rail, Duo column).
  static String sideLitTab(String location, {required bool registered}) =>
      registered && bookingOpen.value > 0
      ? Routes.home
      : litTab(location, registered: registered);

  /// Space a section page must leave under its content for the bar.
  static double clearance(BuildContext context) =>
      // The 52 bar, its float gap, and the label's growth at large text
      // (labels stop at 1.4×).
      context.rs(76) +
      (MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4).scale(
                context.rf(TypeScale.small),
              ) -
              context.rf(TypeScale.small)) *
          1.2;

  /// Tab label (shared by the bar, the iPad sidebar and the fold rail).
  static String labelFor(BuildContext context, String route) {
    final t = AppLocalizations.of(context);
    return switch (route) {
      Routes.home => t.navHome,
      Routes.store => t.storeTitle,
      Routes.tracking => t.pfMyOrders,
      _ => t.profileTitle,
    };
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final registered = context.select(
      (AuthBloc b) => b.state.status == AuthStatus.authenticated,
    );

    return AnimatedScale(
      // Instagram-like breathing: shrink toward the bottom center while
      // scrolling down, grow back on scroll-up. Transform-only — cheap.
      scale: collapsed ? 0.84 : 1,
      duration: context.motion(const Duration(milliseconds: 300)),
      curve: Curves.easeOutCubic,
      alignment: Alignment.bottomCenter,
      child: AnimatedOpacity(
        opacity: collapsed ? 0.9 : 1,
        duration: context.motion(const Duration(milliseconds: 300)),
        curve: Curves.easeOut,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            // Board .navwrap: left/right 16 on the 390-wide phone frame.
            context.rs(16),
            0,
            context.rs(16),
            // Board .navwrap: the pill floats 28pt above the screen edge on
            // a phone with a home indicator (34pt inset), 10pt where there
            // is none.
            math.max(
              context.rs(10),
              MediaQuery.viewPaddingOf(context).bottom - 6,
            ),
          ),
          // Mockup: Liquid Glass on the navigation layer only — a blurred,
          // translucent pill with a light rim; "Classic" (Settings) or the
          // OS reduce-transparency/high-contrast setting gives a solid bar.
          child: BlocBuilder<AppPreferences, AppPreferencesState>(
            bloc: sl<AppPreferences>(),
            builder: (context, prefs) {
              final glass =
                  prefs.glassNav && !MediaQuery.highContrastOf(context);
              // Occasion pack: the tab bar tint (REMOTE_CONFIG_SPEC §3.7).
              final base = packTabBarTint(
                context,
                Theme.of(context).colorScheme.surface,
              );
              final pill = Container(
                height: context.rs(62),
                decoration: BoxDecoration(
                  color: glass
                      ? base.withValues(alpha: isDark ? 0.62 : 0.68)
                      : base,
                  borderRadius: Corners.pill,
                  // Board `.nav`: a hairline --lg-line ring (black 6% /
                  // white 8%) and the --lg-sh float shadow (0 8 24, 8%)
                  // in both styles, so the pill never reads as a flat bar.
                  border: Border.all(
                    width: 0.5,
                    color: AppPalette.of(context).softEdge,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppPalette.of(context).shadow,
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Builder(
                  builder: (context) {
                    final items = tabsFor(registered: registered);
                    // The page on screen lights exactly one tab.
                    final lit = NavModel.litRoute(
                      location,
                      NavLook.bar,
                      registered: registered,
                    );
                    return Stack(
                      // Board .nav: the 52 px tabs sit centred in the 62 px
                      // pill (5 px above and below).
                      alignment: Alignment.center,
                      children: [
                        // Occasion pack: the tab bar pattern (zero-size
                        // without a pack).
                        const PackSlotFill(
                          slot: 'tabBar',
                          radius: Corners.pill,
                          opacity: .9,
                        ),
                        // Board .nav: 6 px side padding, 64 px tabs spread
                        // with space-around.
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: context.rs(6),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              for (final (route, icon) in items)
                                SizedBox(
                                  // The slot: 64 pt, or an equal share of a
                                  // narrow bar — never wider than its room.
                                  width: math.min(
                                    context.rs(64),
                                    (MediaQuery.sizeOf(context).width - 44) /
                                        items.length,
                                  ),
                                  // «طلباتي» badge (FeatureFlags.ordersBadge).
                                  child: OrdersBadgeBuilder(
                                    route: route,
                                    registered: registered,
                                    builder: (badge) => _NavItem(
                                      badge: badge,
                                      // Occasion pack: an image icon per tab,
                                      // the glyph as its fallback.
                                      icon: packTabIcon(
                                        context,
                                        packTabKey(route),
                                        icon,
                                      ),
                                      label: labelFor(context, route),
                                      active: lit == route,
                                      // Dark: the brand ink (≥ 4.5:1 label).
                                      activeColor: brandInkOf(scheme),
                                      // Board tab bar (.tab): inactive --ink2,
                                      // active brand.
                                      inactiveColor: scheme.onSurfaceVariant,
                                      // MOTION_V49 #3: tabs are navigation —
                                      // no haptic. Another tab keeps its own
                                      // stack; re-tapping the lit tab returns
                                      // to its root, then scrolls it up.
                                      onTap: () =>
                                          TabNav.select(context, route),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              );
              if (!glass) return pill;
              // The blur's clip would cut the pill's own float shadow off
              // (State_Error looked like a flat bar), so the shadow is
              // painted outside the clip.
              return DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: Corners.pill,
                  boxShadow: [
                    BoxShadow(
                      color: AppPalette.of(context).shadow,
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: Corners.pill,
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                    child: pill,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Large screens (iPad, unfolded foldables): the same four tabs as a
/// vertical capsule on the start edge — the iPadOS sidebar position, within
/// thumb reach, never stretched across a wide screen.
final class AppSideNav extends StatelessWidget {
  const AppSideNav({super.key, required this.location});

  final String location;

  /// Width from which the labelled sidebar replaces [AppMiniRail].
  static const double breakpoint = AppMiniRail.maxWidth;

  /// Between two rows, and the hairline's band (~1.5x a row gap plus the
  /// line, so the two blocks read apart).
  static const double _itemGap = 4;
  static const double _dividerGap = 17;

  /// Owner decision: every large window (iPad portrait and landscape,
  /// unfolded or half-open foldables, book windows without a hinge) gets
  /// side navigation; phone-class windows (< 600 wide, or < 600 tall) keep
  /// the floating bottom bar. Decided on the WINDOW size only.
  static bool showsFor(Size window) => !appLayoutFor(window).isPhone;

  /// A short, wide phone window held upright (the iPhone Duo cover,
  /// 466x678): ≥ 460 wide, height < 1.6 × width, shortest side < 600 and
  /// portrait. Normal phones (≥ 2.1 tall for their width), phone landscape
  /// and Android fold covers (tall) are not. Pass the FULL window, before
  /// any side safe-area column is taken off (the app root's SideSafeArea
  /// narrows MediaQuery.size): it gets the slim [AppMiniRail].
  static bool shortWidePhone(Size window) =>
      window.width >= 460 &&
      window.height >= window.width &&
      window.height / window.width < 1.6 &&
      window.shortestSide < 600;

  /// The tab a sub-page belongs to, so the rail keeps its section lit
  /// (models / offers / parts → store; orders / settings → account…).
  static String _parentTab(String location) {
    // Nested pages follow their first path segment (live tracking, below,
    // aside): /online-store/… (the purchase flow) is the
    // store — never the profile fallback. Query strings are ignored.
    final path = Uri.tryParse(location)?.path ?? location;
    // Boards iPad_/Fold_Tracking (both brands): the live page of a car in
    // the workshop opens from the home hero and keeps الرئيسية lit.
    if (path.startsWith('${Routes.tracking}/')) return Routes.home;
    final first = path.split('/').where((p) => p.isNotEmpty).firstOrNull;
    final root = first == null ? path : '/$first';
    if (root != location) return _parentTab(root);
    if (AppBottomNav.showsOn(location)) return location;
    // Boards: the offers (and their detail sheets) belong to الرئيسية.
    if (location == Routes.offers) return Routes.home;
    const store = {
      Routes.onlineStore,
      Routes.models,
      Routes.finance,
      Routes.parts,
      Routes.protection,
      Routes.maintenance,
      Routes.usedCars,
    };
    // News opens from حسابي (board News: the account tab is lit).
    const storeExtra = {Routes.cart, Routes.partsCart, Routes.partsCheckout};
    if (store.contains(location) || storeExtra.contains(location)) {
      return Routes.store;
    }
    // FinanceRequests board: the finance tracker belongs to حسابي.
    return Routes.profile;
  }

  // Re-lights while a maintenance booking opens / closes over the page.
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: AppBottomNav.bookingOpen,
    builder: (context, _, _) => _build(context),
  );

  /// The sidebar collapsed to the labelled rail (its own button; the
  /// rail's first button expands it again). App-lifetime, per window.
  static final ValueNotifier<bool> collapsed = ValueNotifier(false);

  /// Sections the user opened / closed by hand (null = automatic: open
  /// while a page of that section is on screen).
  static final ValueNotifier<Map<String, bool>> _open = ValueNotifier({});

  static const _storeKey = 'store';
  static const _accountKey = 'account';

  static bool _sectionOpen(String key, bool auto) => _open.value[key] ?? auto;

  Widget _build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _open,
    builder: (context, _, _) => ValueListenableBuilder<NavContextGroup?>(
      valueListenable: NavModel.context,
      builder: (context, group, _) => _sidebar(context, group),
    ),
  );

  Widget _sidebar(BuildContext context, NavContextGroup? group) {
    // iPadOS-style sidebar (NAV_AUDIT principle 5): search on top, Main
    // (Home, Store, Cart, Orders, Account), Store ▾ and Account ▾ with
    // their sections, the page's own CONTEXT group, Tools at the foot.
    // Exactly ONE row lit: the page on screen.
    final scheme = Theme.of(context).colorScheme;
    final t = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final brandKey = context.select((ThemeCubit c) => c.state.brandKey);
    final registered = context.select(
      (AuthBloc b) => b.state.status == AuthStatus.authenticated,
    );
    final path = Uri.tryParse(location)?.path ?? location;
    final storeOpen = _sectionOpen(
      _storeKey,
      NavModel.storeSections.any((d) => d.route == path),
    );
    final accountOpen =
        registered &&
        _sectionOpen(
          _accountKey,
          NavModel.accountSections.any((d) => d.route == path),
        );
    final lit = registered && AppBottomNav.bookingOpen.value > 0
        ? Routes.home
        : NavModel.litRoute(
            location,
            NavLook.sidebar,
            registered: registered,
            storeOpen: storeOpen,
            accountOpen: accountOpen,
          );

    Widget row(
      Widget icon,
      String label,
      bool active,
      VoidCallback onTap, {
      int? badge,
      bool indent = false,
      bool dot = false,
      bool? filterOn,
      bool compact = false,
    }) {
      // [filterOn] (board iPad_Orders «تصفية الطلبات»): a CONTEXT item —
      // a filter of the page, not a destination. Its active item wears the
      // pill too, but semantics-wise it is the checked option of its own
      // mutually exclusive group, never the navigation's one lit
      // (selected) item.
      final pill = active || (filterOn ?? false);
      final fg = pill ? brandInkOf(scheme) : scheme.onSurface;
      // One button node: the section name, its selected state and the
      // badge count are all announced (the pill colour alone says nothing
      // to VoiceOver / TalkBack).
      return Semantics(
        button: true,
        selected: active,
        checked: filterOn,
        inMutuallyExclusiveGroup: filterOn != null ? true : null,
        label: badge != null && badge > 0 ? '$label, $badge' : label,
        onTap: onTap,
        excludeSemantics: true,
        child: Material(
          color: pill ? scheme.surfaceContainerHighest : Colors.transparent,
          // Lexus: brand ink = page ink, so the grey pill was the only cue
          // (~1.1:1); an achromatic brand's active pill gets an edge.
          shape: StadiumBorder(
            side: pill
                ? BrandStates.activeEdge(scheme.primary) ?? BorderSide.none
                : BorderSide.none,
          ),
          child: InkWell(
            borderRadius: Corners.pill,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: TapTarget.min),
              child: Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  indent ? 28 : (compact ? 10 : 16),
                  10,
                  compact ? 8 : 16,
                  10,
                ),
                child: Row(
                  children: [
                    IconTheme(
                      data: IconThemeData(
                        color: fg,
                        size: indent || compact ? IconSizes.m : 22,
                      ),
                      child: icon,
                    ),
                    SizedBox(width: compact ? 6 : 12),
                    Expanded(
                      // Wraps at spaces only (2× text in the sidebar split
                      // «التنبيها/ت»).
                      child: WordSafeText(
                        label,
                        style: TextStyle(
                          fontSize: indent || compact
                              ? TypeScale.body
                              : TypeScale.bodyLarge,
                          fontWeight: (filterOn ?? false) || (active && !indent)
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: fg,
                        ),
                      ),
                    ),
                    // The context group's visible part (never a second lit
                    // row: a dot, not the pill).
                    if (dot)
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    if (badge != null && badge > 0)
                      Container(
                        constraints: const BoxConstraints(minWidth: 20),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          borderRadius: Corners.pill,
                        ),
                        child: Text(
                          '$badge',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: scheme.onPrimary,
                            fontSize: TypeScale.caption,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    // A section header: its name and a disclosure ▾ (the only chevron in
    // the sidebar; items themselves never carry one).
    Widget header(String label, {bool? open, VoidCallback? onTap}) {
      final ink = scheme.onSurfaceVariant;
      final text = Text(
        label,
        style: TextStyle(
          fontSize: TypeScale.caption,
          fontWeight: FontWeight.w700,
          color: ink,
        ),
      );
      if (onTap == null) {
        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 4),
          child: Semantics(header: true, child: text),
        );
      }
      return Semantics(
        button: true,
        expanded: open,
        label: label,
        onTap: onTap,
        excludeSemantics: true,
        child: InkWell(
          borderRadius: Corners.pill,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: TapTarget.min),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 12, 6),
              child: Row(
                children: [
                  Expanded(child: text),
                  AnimatedRotation(
                    turns: open == true ? 0 : (isRtl ? 0.25 : -0.25),
                    duration: context.motion(const Duration(milliseconds: 200)),
                    child: Icon(
                      Icons.expand_more_rounded,
                      size: IconSizes.m,
                      color: ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    void toggle(String key, bool now) =>
        _open.value = {..._open.value, key: !now};

    Widget dest(
      NavDest d, {
      bool indent = false,
      int? badge,
      bool compact = false,
      String? shortLabel,
    }) {
      final icon = d.brandMark
          ? Builder(
              builder: (context) => BrandMark(
                size: 22,
                color: IconTheme.of(context).color ?? scheme.onSurface,
              ),
            )
          : iconGlyph(d.icon ?? Icons.circle_outlined);
      return row(
        // Add-to-cart flights land in the cart row's icon.
        d.route == Routes.cart ? CartFlyTarget(child: icon) : icon,
        shortLabel ?? d.label(t),
        lit == d.route,
        // No haptic on tabs (MOTION_V49 #3). Re-tapping the lit row
        // returns to its root, then scrolls it to the top.
        () => TabNav.select(context, d.route),
        badge: badge,
        indent: indent,
        compact: compact,
      );
    }

    // Board iPad_Home: «المتجر» and «حسابي» carry their own disclosure
    // chevron; their sections open nested right under them.
    Widget disclosure(String label, bool open, VoidCallback onTap) => Semantics(
      button: true,
      expanded: open,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: TapTarget.min,
          height: TapTarget.min,
          child: AnimatedRotation(
            turns: open ? 0 : (isRtl ? 0.25 : -0.25),
            duration: context.motion(const Duration(milliseconds: 200)),
            child: Icon(
              Icons.expand_more_rounded,
              size: IconSizes.m,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
    Widget withDisclosure(
      Widget item,
      String label,
      bool open,
      VoidCallback onTap,
    ) => Row(
      children: [
        Expanded(child: item),
        disclosure(label, open, onTap),
      ],
    );
    final main = <Widget>[
      for (final d in NavModel.mainFor(NavLook.sidebar, registered: registered))
        if (d.route == Routes.store) ...[
          withDisclosure(
            dest(d),
            t.navSectionStore,
            storeOpen,
            () => toggle(_storeKey, storeOpen),
          ),
          if (storeOpen)
            for (final s in NavModel.storeSections) dest(s, indent: true),
        ] else if (d.route == Routes.profile && registered) ...[
          withDisclosure(
            dest(d),
            t.navSectionAccount,
            accountOpen,
            () => toggle(_accountKey, accountOpen),
          ),
          if (accountOpen)
            for (final s in NavModel.accountSections) dest(s, indent: true),
        ] else
          d.route == Routes.cart
              ? CartBadgeBuilder(builder: (n) => dest(d, badge: n))
              : OrdersBadgeBuilder(
                  // «طلباتي» badge (FeatureFlags.ordersBadge).
                  route: d.route,
                  registered: registered,
                  builder: (badge) => dest(d, badge: badge),
                ),
    ];

    final search = Semantics(
      button: true,
      label: t.navSearchApp,
      excludeSemantics: true,
      onTap: () => _openSearch(context),
      child: Material(
        color: scheme.surfaceContainerHighest,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => _openSearch(context),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: TapTarget.min),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Icon(
                    Icons.search_rounded,
                    size: IconSizes.m,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      t.navSearchApp,
                      maxLines: context.lines(1),
                      overflow: context.clip,
                      style: TextStyle(
                        fontSize: TypeScale.body,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  // The shortcut hint only where a keyboard is the norm (the
                  // ⌘ glyph is missing from the app font and iPad is touch).
                  if (defaultTargetPlatform == TargetPlatform.macOS)
                    Text(
                      '⌘F',
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        fontSize: TypeScale.caption,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    final toolsBlock = <Widget>[
              const RailDivider(height: AppSideNav._dividerGap, inset: 16),
              header(t.navTools),
              // iPad_* boards: the two tools share one row (the bell with
              // its count, «الفروع»).
              // A label too wide for half the panel (a long Latin name,
              // 2× text) stacks the two tools instead of shrinking it.
              Builder(builder: (context) {
                // The panel's inner width (300 / 250 less 2 × 12), halved.
                final half = ((context.largeText ? 300 : 250) - 24) / 2;
                final need = [
                  NavModel.tools[0].label(t),
                  t.contactBranchesShort,
                ].map((l) => widestWordWidth(context, l,
                    const TextStyle(fontSize: TypeScale.body,
                        fontWeight: FontWeight.w700))).reduce(math.max);
                // Arabic labels share the row at 1× (boards); a Latin
                // «Notifications» or 2× text stacks.
                final stack = (context.largeText ||
                        Localizations.localeOf(context).languageCode != 'ar') &&
                    need + IconSizes.m + 6 + 18 + 30 > half;
                Widget cell(Widget c) => stack ? c : Expanded(child: c);
                return Flex(
                direction: stack ? Axis.vertical : Axis.horizontal,
                crossAxisAlignment: stack
                    ? CrossAxisAlignment.stretch : CrossAxisAlignment.center,
                children: [
                  cell(
                        BlocBuilder<
                          NotificationsCubit,
                          (List<AppNotification>, int)
                        >(
                          bloc: sl<NotificationsCubit>(),
                          builder: (context, state) => dest(
                            NavModel.tools[0],
                            badge: state.$2,
                            compact: true,
                          ),
                        ),
                  ),
                  cell(dest(
                      NavModel.tools[1],
                      compact: true,
                      shortLabel: t.contactBranchesShort,
                    )),
                ],
              );
              }),
    ];
    return SafeArea(
      right: isRtl,
      left: !isRtl,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 0, 16),
        child: Container(
          // iPad_* boards: a 250 px panel, 16 px from the screen edge;
          // 300 at large text so the labels keep the reader's size.
          width: context.largeText ? 300 : 250,
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const SizedBox(width: 8),
                  Image.asset(
                    brandKey == 'lexus'
                        ? 'assets/logos/lexus-ico.png'
                        : 'assets/logos/toyota-ico.png',
                    height: 26,
                    color: BrandStates.markTint(brandKey, onDark: isDark),
                  ),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 9),
                    width: 1.1,
                    height: 22,
                    color: scheme.outline,
                  ),
                  Flexible(
                    child: Image.asset(
                      'assets/logos/logo-${isRtl ? 'right' : 'left'}-${isDark ? 'white' : 'black'}.png',
                      height: 26,
                    ),
                  ),
                  const Spacer(),
                  // Collapse to the rail (principle 4).
                  IconButton(
                    tooltip: t.navCollapseSidebar,
                    onPressed: () => collapsed.value = true,
                    icon: const Icon(Icons.view_sidebar_outlined),
                    iconSize: IconSizes.m,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              search,
              const SizedBox(height: 8),
              Expanded(
                child: SingleChildScrollView(
                  primary: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ..._intersperse(
                        main,
                        const SizedBox(height: AppSideNav._itemGap),
                      ),
                      // The page's own buttons (principle 5): changes with
                      // the page on screen.
                      if (group != null) ...[
                        header(group.title),
                        // Its own semantics group: the active filter is
                        // the checked one of THESE items.
                        Semantics(
                          container: true,
                          explicitChildNodes: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final (i, item) in group.items.indexed)
                                row(
                                  iconGlyph(item.icon),
                                  item.label,
                                  false,
                                  item.onTap,
                                  indent: true,
                                  filterOn: group.selected == null
                                      ? null
                                      : i == group.selected,
                                ),
                            ],
                          ),
                        ),
                      ],
                      // Large text: the tools scroll with the rest, so
                      // no row is half-cut above the pinned foot.
                      if (context.largeText) ...toolsBlock,
                    ],
                  ),
                ),
              ),
              // Below large text the tools stay pinned at the foot.
              if (!context.largeText) ...toolsBlock,
            ],
          ),
        ),
      ),
    );
  }
}

/// ⌘F and the sidebar's search row: the store's one search, inside the
/// tab on screen (so the navigation stays).
void _openSearch(BuildContext context) {
  final i = TabNav.shell?.currentIndex;
  final nav = i == null ? null : TabNav.branchKeys[i].currentContext;
  final t = AppLocalizations.of(context);
  openStoreSearch(nav ?? context, services: storeServices(t)).ignore();
}

/// The cart count every look shows (principle 12, issue 15): vehicles in
/// the car cart PLUS parts in the parts cart.
final class CartBadgeBuilder extends StatelessWidget {
  const CartBadgeBuilder({super.key, required this.builder});

  final Widget Function(int count) builder;

  @override
  Widget build(BuildContext context) {
    final vehicles = context.select((CartCubit c) => c.state.length);
    final parts = sl<PartsCartCubit>();
    return BlocBuilder<PartsCartCubit, List<PartsCartItem>>(
      bloc: parts,
      builder: (context, _) =>
          builder(NavModel.cartBadge(vehicles: vehicles, parts: parts.count)),
    );
  }
}

/// [items] with [gap] between neighbours.
List<Widget> _intersperse(List<Widget> items, Widget gap) => [
  for (var i = 0; i < items.length; i++) ...[if (i > 0) gap, items[i]],
];

/// The hairline between the navigation block (tabs + cart) and the tools
/// (notifications, branches) of a side rail: [height] tall, the 1 pt line
/// centred, [inset] in from each side (or [length] long).
final class RailDivider extends StatelessWidget {
  const RailDivider({
    super.key,
    required this.height,
    this.inset = 0,
    this.length,
  });

  /// Key of every rail / column divider (tests).
  static const marker = ValueKey('rail-divider');

  final double height;
  final double inset;
  final double? length;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: marker,
      height: height,
      child: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: inset),
          child: SizedBox(
            width: length ?? double.infinity,
            height: 1,
            child: ColoredBox(color: AppPalette.of(context).hairline),
          ),
        ),
      ),
    );
  }
}

/// A column that fills the rail's height (so a [Spacer] pins the foot
/// items to the bottom) but scrolls when it does not fit — phone
/// landscape heights and large accessibility text.
final class _PinnedFootScroll extends StatelessWidget {
  const _PinnedFootScroll({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: IntrinsicHeight(child: child),
        ),
      ),
    );
  }
}

final class _NavItem extends StatefulWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    required this.activeColor,
    required this.inactiveColor,
    this.badge = 0,
  });

  /// «طلباتي» count (FeatureFlags.ordersBadge); 0 = no badge.
  final int badge;

  /// Null → render the active brand's emblem; else an [IconData] or an
  /// [HjGlyph] (rendered through `iconGlyph`).
  final Object? icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final Color activeColor;
  final Color inactiveColor;

  @override
  State<_NavItem> createState() => _NavItemState();
}

final class _NavItemState extends State<_NavItem> {
  @override
  Widget build(BuildContext context) {
    final w = widget;
    final active = w.active;
    final icon = w.icon;
    final fg = active ? w.activeColor : w.inactiveColor;
    // Board .tab: a 44×30 grey ring behind the icon only (not the label),
    // 24px outline icon, 2px gap, 11px bold label; inactive --ink2.
    final ringColor = active
        ? AppPalette.of(context).pressedTint
        : AppPalette.of(context).pressedTint.withValues(alpha: 0);
    return Semantics(
      selected: active,
      button: true,
      label: w.badge > 0 ? '${w.label}, ${w.badge}' : w.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: w.onTap,
        borderRadius: Corners.pill,
        child: SizedBox(
          height: context.rs(52),
          // MOTION_V49 #3: icon, label and ring colours crossfade (quick).
          child: TabColorFade(
            color: fg,
            // Board .tab (64×52): the 44×30 ring at the top of the tab,
            // 2 px gap, the label centred in the 20 px left below it.
            builder: (context, c) => Column(
              children: [
                AnimatedContainer(
                  duration: context.motion(const Duration(milliseconds: 200)),
                  curve: Curves.easeOut,
                  width: context.rs(44),
                  height: context.rs(30),
                  decoration: BoxDecoration(
                    color: ringColor,
                    borderRadius: Corners.pill,
                    // Board `.tab.on .ring`: the soft 14 % fill; the Lexus
                    // boards add a 1.5 px currentColor ring
                    // (`.lexus .tab.on .ring`) — the achromatic fill alone
                    // is ~1.2:1. Toyota: no edge (activeEdge is null).
                    border: active
                        ? _edgeBorder(BrandStates.activeEdge(w.activeColor))
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: w.badge > 0
                      ? Stack(
                          clipBehavior: Clip.none,
                          children: [
                            icon == null
                                ? BrandMark(
                                    size: context.rs(24),
                                    color: _markInk(context, c),
                                  )
                                : iconGlyph(
                                    icon,
                                    size: context.rs(IconSizes.l),
                                    color: c,
                                  ),
                            PositionedDirectional(
                              top: -5,
                              end: -9,
                              child: _CountBubble(count: w.badge),
                            ),
                          ],
                        )
                      : icon == null
                      ? BrandMark(
                          size: context.rs(24),
                          color: _markInk(context, c),
                        )
                      : iconGlyph(
                          icon,
                          size: context.rs(IconSizes.l),
                          color: c,
                        ),
                ),
                SizedBox(height: context.rs(2)),
                Expanded(
                  // Large text grows the label in height but never past its
                  // own slot: tab labels stop at 1.4× (as the system tab
                  // bar does) so neighbours never overlap at 2× text; the
                  // full label is announced by the tab's semantics.
                  child: OverflowBox(
                    maxHeight: double.infinity,
                    child: Text(
                      w.label,
                      maxLines: 1,
                      overflow: TextOverflow.visible,
                      softWrap: false,
                      textAlign: TextAlign.center,
                      textScaler: MediaQuery.textScalerOf(
                        context,
                      ).clamp(maxScaleFactor: 1.4),
                      // Board `.tab` 12 (the caption role, shared with
                      // the screens' meta text: one size fewer).
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        color: c,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The «طلباتي» count on a phone tab (board tab bar: a brand-red pill with
/// a white number on the icon's top-end corner).
final class _CountBubble extends StatelessWidget {
  const _CountBubble({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: Corners.pill,
        border: Border.all(color: scheme.surface, width: 1.5),
      ),
      alignment: Alignment.center,
      child: Text(
        '$count',
        style: TextStyle(
          color: scheme.onPrimary,
          fontSize: 10.5,
          height: 1.2,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Large windows below the labelled sidebar (owner decision: navigation
/// on every large screen sits at the SIDE, never as a bottom bar): iPad
/// portrait, unfolded / half-open foldables, book windows without a hinge
/// and 840–1099 landscape. A compact ~88 px rail in the sidebar's visual
/// language — white rounded panel, brand mark on top, each tab an icon in
/// the phone bar's 44×30 ring over an 11.5 px bold label, active in brand
/// red, unread badges — with notifications and branches at the foot.
/// Every item is a labelled, selectable button at least 56 px tall.
final class AppMiniRail extends StatelessWidget {
  const AppMiniRail({
    super.key,
    required this.location,
    this.slim = false,
    this.expandable = false,
  });

  final String location;

  /// The collapsed iPad sidebar: the first button expands it again.
  final bool expandable;

  /// The cover-display rail ([AppSideNav.shortWidePhone]): a [slimPanelWidth]
  /// panel with a 6 px margin, 10.5 px labels — as much width as possible
  /// left to the page while every target stays ≥ 44 px.
  final bool slim;

  /// [slim]'s panel width.
  static const double slimPanelWidth = 60;

  /// Width the rail takes from the window, besides its side's inset.
  static double extentOf({required bool slim, bool large = false}) =>
      slim ? slimPanelWidth + 6 : widthFor(large: large) + 12;

  /// The labelled rail's panel width: wider at large text so a label
  /// («التنبيهات» at 2×) keeps the reader's size instead of shrinking.
  static double widthFor({required bool large}) =>
      large ? largePanelWidth : panelWidth;

  /// [panelWidth] at large text.
  static const double largePanelWidth = 120;

  /// Below this width (and from 600) the shell uses this rail instead of
  /// the labelled sidebar.
  static const double maxWidth = 1100;

  /// The rail panel's own width (without its outer margin / safe area).
  static const double panelWidth = 88;

  /// True where this rail is the width's side navigation (600 ≤ width <
  /// 1100); wider windows get [AppSideNav], narrower ones the bottom tab
  /// bar. The shell decides with [AppSideNav.showsFor] on the window size,
  /// which also needs ≥ 600 px of height for any side navigation.
  static bool showsAt(double width) => width >= 600 && width < maxWidth;

  /// The logo (30) and the gap under it. The same height, plus the
  /// panel's larger top padding (18 vs 10), closes the panel under the
  /// centred group (not the slim cover rail).
  static const double _logoGap = 14;
  static const double _footBalance = 30 + _logoGap + (18 - 10);

  /// The hairline's band between the tabs + cart and the tools.
  static const double _dividerGap = 12;

  // Re-lights while a maintenance booking opens / closes over the page.
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: AppBottomNav.bookingOpen,
    builder: (context, _, _) => _build(context),
  );

  Widget _build(BuildContext context) => ValueListenableBuilder(
    valueListenable: NavModel.context,
    builder: (context, group, _) => _rail(context, group),
  );

  /// The CONTEXT group the rail and the Duo column show for [path]: the
  /// page's own (lent through [ProvideNavContext]), else «أقسام المتجر»
  /// on the store and its sub-pages (iPad_Portrait_Store, Duo_Cover_Store,
  /// System_Nav compact_rail(ctx=store)). [go] opens a section.
  static NavContextGroup? groupFor(
    BuildContext context,
    String path,
    NavContextGroup? lent, {
    required ValueChanged<String> go,
  }) {
    if (lent != null) return lent;
    final inStore =
        (path == Routes.store ||
            NavModel.storeSections.any((d) => d.route == path) ||
            NavModel.ownerTab(path) == Routes.store) &&
        path != Routes.cart;
    if (!inStore) return null;
    final t = AppLocalizations.of(context);
    final sections = [
      for (final d in NavModel.storeSections)
        if (d.route != Routes.finance && d.route != Routes.maintenance) d,
    ];
    final at = sections.indexWhere((d) => d.route == path);
    return NavContextGroup(
      title: t.navSectionStore,
      selected: at < 0 ? null : at,
      items: [
        for (final d in sections)
          NavContextItem(
            label: _shortSection(t, d.route),
            icon: d.icon ?? Icons.circle_outlined,
            onTap: () => go(d.route),
          ),
      ],
    );
  }

  static String _shortSection(AppLocalizations t, String route) =>
      switch (route) {
        Routes.onlineStore => t.mbuyOnline,
        Routes.models => t.storeAllModels,
        Routes.parts => t.storeSvcParts,
        Routes.protection => t.storeSvcProtection,
        _ => NavModel.labelOf(t, route),
      };

  Widget _rail(BuildContext context, NavContextGroup? lent) {
    final scheme = Theme.of(context).colorScheme;
    final t = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final brandKey = context.select((ThemeCubit c) => c.state.brandKey);
    final registered = context.select(
      (AuthBloc b) => b.state.status == AuthStatus.authenticated,
    );
    final path = Uri.tryParse(location)?.path ?? location;
    // The page on screen lights exactly one item (a booking open over the
    // page lights الرئيسية, boards iPad_Booking).
    final current = registered && AppBottomNav.bookingOpen.value > 0
        ? Routes.home
        : NavModel.litRoute(location, NavLook.rail, registered: registered);
    // Board tab bar (.tab): inactive --ink2, active brand.
    final inactive = Theme.of(context).colorScheme.onSurfaceVariant;
    // Owner rule (NAV_AUDIT principle 4, issue 13): every rail 600–1099 is
    // labelled — icons alone only in the Duo's 84 pt system column.
    // Arabic labels keep their two-line layout unchanged.
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final group = slim
        ? null
        : groupFor(context, path, lent, go: (r) => TabNav.select(context, r));
    // Tabletop (Fold_Half): every button below the crease and clear of
    // it — the rail is never centred on the fold (issue 7).
    final posture = FoldPosture.of(context);
    final crease = posture.isTabletop ? posture.crease : null;

    Widget item(
      Widget icon,
      String label,
      bool active,
      VoidCallback onTap, {
      int badge = 0,
      String? shortLabel,
      bool dot = false,
    }) {
      final fg = active ? brandInkOf(scheme) : inactive;
      Widget node = Semantics(
        button: true,
        selected: active,
        label: badge > 0 ? '$label, $badge' : label,
        onTap: onTap,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: Corners.tile,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: slim ? 50 : 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: TabColorFade(
                color: fg,
                builder: (context, c) => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // The phone bar's 44×30 ring behind the icon only.
                    AnimatedContainer(
                      duration: context.motion(
                        const Duration(milliseconds: 200),
                      ),
                      curve: Curves.easeOut,
                      width: 44,
                      height: 30,
                      decoration: BoxDecoration(
                        color: active
                            ? AppPalette.of(context).pressedTint
                            : AppPalette.of(
                                context,
                              ).pressedTint.withValues(alpha: 0),
                        borderRadius: Corners.pill,
                        border: active
                            ? _edgeBorder(
                                BrandStates.activeEdge(scheme.primary),
                              )
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Badge(
                        isLabelVisible: badge > 0 || dot,
                        smallSize: 6,
                        label: badge > 0 ? Text('$badge') : null,
                        backgroundColor: scheme.primary,
                        textColor: scheme.onPrimary,
                        offset: const Offset(-4, -4),
                        alignment: AlignmentDirectional.topEnd,
                        child: IconTheme(
                          data: IconThemeData(color: c, size: 24),
                          child: icon,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (arabic)
                      WordSafeText(
                        shortLabel ?? label,
                        textAlign: TextAlign.center,
                        maxLines: context.lines(2),
                        style: TextStyle(
                          fontSize: slim ? 10.5 : 11.5,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                          color: c,
                        ),
                      )
                    else
                      // Latin labels («Notifications») never break
                      // mid-word: one line, a size smaller, and only a
                      // label still wider than the panel scales down.
                      // The full name stays in the semantics label.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          shortLabel ?? label,
                          textAlign: TextAlign.center,
                          maxLines: context.lines(1),
                          softWrap: false,
                          style: TextStyle(
                            fontSize: slim ? 10 : 10.5,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                            color: c,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      if (shortLabel != null) {
        node = Tooltip(
          message: label,
          // The Semantics node already carries the full name.
          excludeFromSemantics: true,
          child: node,
        );
      }
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        // One button node: name, selected state and the unread count.
        child: node,
      );
    }

    Widget dest(NavDest d, {int badge = 0, String? shortLabel}) => item(
      d.brandMark
          ? Builder(
              builder: (context) => BrandMark(
                size: 24,
                color: IconTheme.of(context).color ?? scheme.onSurface,
              ),
            )
          : d.route == Routes.cart
          // Add-to-cart flights land in the rail's cart icon.
          ? CartFlyTarget(child: iconGlyph(d.icon ?? Icons.circle_outlined))
          : iconGlyph(d.icon ?? Icons.circle_outlined),
      d.label(t),
      current == d.route,
      // No haptic on tabs (MOTION_V49 #3); re-tapping the lit item
      // returns to its root, then scrolls it to the top.
      () => TabNav.select(context, d.route),
      badge: badge,
      shortLabel: shortLabel,
    );

    final mains = NavModel.mainFor(NavLook.rail, registered: registered);
    Widget tab(NavDest d) => d.route == Routes.cart
        ? CartBadgeBuilder(builder: (n) => dest(d, badge: n))
        : OrdersBadgeBuilder(
            // «طلباتي» badge (FeatureFlags.ordersBadge).
            route: d.route,
            registered: registered,
            builder: (badge) => dest(d, badge: badge),
          );
    final bell = BlocBuilder<NotificationsCubit, (List<AppNotification>, int)>(
      bloc: sl<NotificationsCubit>(),
      builder: (context, state) => dest(NavModel.tools[0], badge: state.$2),
    );
    // «الفروع» fits one line; the full name stays in the tooltip and the
    // semantics label.
    final branches = dest(
      NavModel.tools[1],
      shortLabel: t.contactBranchesShort,
    );

    // The context group: its items, or — when the height cannot take
    // them — one «الأقسام» button that opens them as a menu.
    List<Widget> contextItems(bool fold) {
      final g = group;
      if (g == null) return const [];
      if (fold) {
        return [
          Builder(
            builder: (context) => item(
              iconGlyph(g.icon ?? Icons.apps_rounded),
              t.navSections,
              false,
              () => _showGroupMenu(context, g),
              dot: g.selected != null,
            ),
          ),
        ];
      }
      return [
        for (final (i, it) in g.items.indexed)
          item(
            iconGlyph(it.icon),
            it.label,
            false,
            it.onTap,
            dot: i == g.selected,
          ),
      ];
    }

    final expand = expandable
        ? item(
            const Icon(Icons.view_sidebar_outlined),
            t.navExpandSidebar,
            false,
            () => AppSideNav.collapsed.value = false,
          )
        : null;

    // Only the rail's own side's inset (start edge): the content keeps
    // the other side's (asymmetric left / right safe areas).
    return SafeArea(
      right: isRtl,
      left: !isRtl,
      child: Padding(
        padding: slim
            ? const EdgeInsetsDirectional.fromSTEB(6, 8, 0, 8)
            : const EdgeInsetsDirectional.fromSTEB(12, 12, 0, 12),
        child: Container(
          width: slim ? slimPanelWidth : widthFor(large: context.largeText),
          padding: slim
              ? const EdgeInsets.fromLTRB(4, 12, 4, 6)
              : const EdgeInsets.fromLTRB(6, 18, 6, 10),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(28),
          ),
          child: LayoutBuilder(
            builder: (context, box) {
              // ~64 pt per labelled item: fold the context group into
              // one button when the whole rail would not fit.
              final count = mains.length + 2 + (group?.items.length ?? 0) + 1;
              // Large text: an item's label grows (up to two lines), so
              // each takes more than 64 pt (the last one clipped at 2×).
              final grow =
                  MediaQuery.textScalerOf(context).scale(11.5) - 11.5;
              final perItem = 64.0 + math.max(0.0, grow) * 2.4;
              final fold = group != null && count * perItem > box.maxHeight;
              final logo = ExcludeSemantics(
                child: Image.asset(
                  brandKey == 'lexus'
                      ? 'assets/logos/lexus-ico.png'
                      : 'assets/logos/toyota-ico.png',
                  height: slim ? 26 : 30,
                  color: BrandStates.markTint(brandKey, onDark: isDark),
                ),
              );
              // At a tabletop crease the buttons start below it (in the
              // rail's own coordinates: the panel starts ~30 pt down).
              final belowCrease = crease == null
                  ? 0.0
                  : math.max(
                      0.0,
                      crease.bottom +
                          FoldPosture.keepClear -
                          MediaQuery.paddingOf(context).top -
                          30,
                    );
              return _PinnedFootScroll(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (crease == null) ...[
                      logo,
                      SizedBox(height: slim ? 8 : AppMiniRail._logoGap),
                    ] else
                      SizedBox(height: belowCrease),
                    if (slim) ...[
                      for (final d in mains)
                        if (d.route != Routes.cart) tab(d),
                      const Spacer(),
                      tab(mains.firstWhere((d) => d.route == Routes.cart)),
                      bell,
                      branches,
                    ] else ...[
                      ?expand,
                      // Owner decision: ONE group centred in the panel, by
                      // function — the tabs with the cart right after the
                      // store, a hairline, the page's context group, a
                      // hairline, then notifications and branches.
                      if (crease == null) const Spacer(),
                      for (final d in mains) tab(d),
                      if (group != null) ...[
                        const RailDivider(
                          height: AppMiniRail._dividerGap,
                          inset: 18,
                        ),
                        ...contextItems(fold),
                      ],
                      const RailDivider(
                        height: AppMiniRail._dividerGap,
                        inset: 18,
                      ),
                      bell,
                      branches,
                      const Spacer(),
                      // Balances the logo block above: the group sits on
                      // the panel's centre line.
                      if (crease == null)
                        const SizedBox(height: AppMiniRail._footBalance),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The folded context group's items, as a menu beside the rail.
void _showGroupMenu(BuildContext context, NavContextGroup g) {
  final box = context.findRenderObject() as RenderBox?;
  if (box == null) return;
  showNavGroupMenu(context, box.localToGlobal(Offset.zero) & box.size, g);
}

/// [g]'s items as a menu anchored at [anchor] (global coordinates): the
/// rail's folded group and the Duo column's «الأقسام» button.
void showNavGroupMenu(BuildContext context, Rect anchor, NavContextGroup g) {
  final overlay =
      Overlay.of(context, rootOverlay: true).context.findRenderObject()
          as RenderBox?;
  if (overlay == null) return;
  final r = Rect.fromPoints(
    overlay.globalToLocal(anchor.topLeft),
    overlay.globalToLocal(anchor.bottomRight),
  );
  final scheme = Theme.of(context).colorScheme;
  showMenu<int>(
    context: context,
    useRootNavigator: true,
    position: RelativeRect.fromRect(r, Offset.zero & overlay.size),
    items: [
      for (final (i, it) in g.items.indexed)
        PopupMenuItem<int>(
          value: i,
          child: Semantics(
            selected: i == g.selected,
            child: Row(
              children: [
                iconGlyph(it.icon, size: IconSizes.m),
                const SizedBox(width: 10),
                Expanded(child: Text(it.label)),
                if (i == g.selected)
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
    ],
  ).then((i) {
    if (i != null) g.items[i].onTap();
  });
}

/// Navigation INSIDE a side system column (the iPhone Duo's ~84 pt status
/// + camera column, on the cover and the inner display in landscape;
/// owner reference: the system's own apps). Round 45 pt glass buttons
/// stacked under the status block (following the window's top inset),
/// icon only — the name lives in the tooltip and the semantics label —
/// the active tab brand-tinted. Cover: the tabs under the status block,
/// the cart, notifications and branches at the foot. Inner display
/// (portrait, landscape, book; owner decision): ONE group centred in the
/// column — الرئيسية · المتجر · السلة · طلباتي · حسابي, a hairline, then
/// التنبيهات · الفروع. Transparent: the column keeps its system background.
/// The page keeps the full safe width.
///
/// Mounted by the app root's [SideSafeArea] (above the router), so every
/// action arrives as a callback from the shell.
final class AppColumnNav extends StatelessWidget {
  const AppColumnNav({
    super.key,
    required this.location,
    required this.onGo,
    required this.onNotifications,
    required this.onBranches,
    this.router,
    this.onSections,
  });

  final String location;
  final ValueChanged<String> onGo;
  final VoidCallback onNotifications;
  final VoidCallback onBranches;

  /// The app's router. A column drawn outside the router (the system
  /// column, mounted by SideSafeArea) reads the page on screen from it,
  /// so its highlight moves on the same frame as the page (NAV_AUDIT
  /// #27) instead of waiting for the shell to hand it a new [location].
  final GoRouter? router;

  /// «الأقسام» (Duo_Cover_Store): opens the page's CONTEXT group as a
  /// menu anchored at the button (global rect). The column may sit above
  /// the router's Navigator, so the shell opens it.
  final void Function(Rect anchor, NavContextGroup group)? onSections;

  /// Button diameter: close to the system status widget's width (~42 pt on
  /// the Duo cover), a little over the 44 pt touch-target floor.
  static const double button = 45;

  /// Worst-case height of the system status block in a side system column
  /// (Duo cover and inner landscape / book), measured from the window's top
  /// inset. iOS does NOT grow `viewPadding` when the Dynamic Island
  /// expands (call, timer, music, Live Activity) and pushes the clock and
  /// the battery / Wi-Fi ring down, so the column always reserves the
  /// expanded state: island ~110 + clock ~30 + ring ~60 + gaps ~10.
  static const double statusReserve = 210;

  /// Distance from the window's top system inset
  /// (`MediaQuery.viewPaddingOf(context).top`) to the first cover button:
  /// the worst-case [statusReserve], so no button can sit under the status
  /// block in any island state. When the system does grow its top inset,
  /// the column follows by the same amount.
  static const double topBelowStatus = statusReserve;

  /// Cover: button (touch target and circle) and the gap inside a group —
  /// a 51 pt pitch, so the seven fit 678 tall below [statusReserve].
  static const double coverButton = 44;
  static const double coverGap = 7;

  /// Cover: smallest space between the tab group and the tool group.
  static const double coverGroupGap = 8;

  /// Cover: height [count] buttons need, both groups at their tightest.
  static double coverStackHeight(int count) =>
      count * coverButton + (count - 2) * coverGap + coverGroupGap;

  /// Top of the first button for a window whose top system inset is
  /// [viewPaddingTop] (no tabletop crease).
  static double firstTopFor(double viewPaddingTop) =>
      viewPaddingTop + topBelowStatus;

  /// Smallest window side from which a (non-tabletop) column lays out as
  /// the inner display's one centred group ([innerGroupHeight]); the cover
  /// (466 wide) keeps tabs at the top and tools at the foot.
  static const double innerMinShortestSide = 600;

  /// Inner display, the system column (landscape / book, 669 tall): the
  /// same status block as the cover, so the same worst-case reserve; the
  /// centred group never starts above this much below the top inset.
  static const double innerStatusReserve = statusReserve;

  /// Inner portrait, the app's own column ([ShellNav.appColumn]): the
  /// status sits in the top bar, so the group only keeps this much clear
  /// of the top inset.
  static const double appColumnClearOfInset = 24;

  /// Inner display: the gap around the hairline between حسابي and
  /// التنبيهات (~1.5x [groupGap]).
  static const double dividerGap = 22;

  /// Length of that hairline.
  static const double dividerLength = 22;

  /// Inner display: height of the one group of [count] buttons (one
  /// [groupGap] between neighbours, [dividerGap] at the hairline).
  static double innerGroupHeight(
    int count, {
    double item = button,
    double gap = groupGap,
  }) => count * item + (count - 2) * gap + dividerGap;

  /// The labelled app column (Duo inner portrait): each button node is
  /// the [button] circle, a 2 pt gap and a [labelBox] label, [labelledGap]
  /// apart.
  static const double labelBox = 14;
  static const double labelledItem = button + 2 + labelBox;
  static const double labelledGap = 6;

  /// [innerTopFor] for the labelled app column.
  static double labelledTopFor({
    required double height,
    required double minTop,
    required int count,
  }) => math.max(
    minTop,
    (height - innerGroupHeight(count, item: labelledItem, gap: labelledGap)) /
        2,
  );

  /// Inner display: top of the group in a column [height] tall — centred,
  /// but never above [minTop] (the top inset plus the status clearance);
  /// a column too short for that starts at [minTop] and scrolls.
  static double innerTopFor({
    required double height,
    required double minTop,
    required int count,
  }) => math.max(minTop, (height - innerGroupHeight(count)) / 2);

  /// Space between two buttons of a group (Duo_Cover_* / Duo_Inner_*: a
  /// 60 pt pitch for the 45 pt buttons).
  static const double groupGap = 15;

  /// Distance from the window's bottom inset to the last button.
  static const double footMargin = 22;

  /// Tabletop (Duo_Half_Tabletop_*): each button is a [tabletopSlot]
  /// touch target holding a [tabletopCircle] glass circle, stacked without
  /// gaps so the seven fit the lower half below the crease.
  static const double tabletopSlot = 44;
  static const double tabletopCircle = 40;
  static const double tabletopFootMargin = 12;

  /// Height the column needs for its [count] buttons, without the free
  /// space between the two groups.
  @visibleForTesting
  static double stackHeight(int count, {required bool tabletop}) =>
      tabletop ? count * tabletopSlot : coverStackHeight(count);

  /// How long the column eases when the top inset changes (zero under
  /// reduced motion, through [MotionTheme.ms]).
  static const int insetEaseMs = 200;

  /// The system status widget is centred ~48 pt from the screen edge while
  /// the 84 pt column's centre is 42 pt: move the buttons this far toward
  /// the page so both share one axis.
  static const double statusAxisShift = 6;

  // Re-lights while a maintenance booking opens / closes over the page,
  // the page on screen changes, or the page lends another context group.
  // Under a sheet / dialog the column leaves the focus order and the
  // screen-reader tree (NAV_AUDIT #24); it stays first in both otherwise
  // (principle 11: navigation first).
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      AppBottomNav.bookingOpen,
      NavModel.context,
      ?router?.routerDelegate,
    ]),
    builder: (context, _) => ValueListenableBuilder<int>(
      valueListenable: TabNav.modalsOpen,
      builder: (context, modals, _) {
        final blocked = modals > 0;
        return ExcludeFocus(
          excluding: blocked,
          child: ExcludeSemantics(
            excluding: blocked,
            child: Semantics(
              sortKey: const OrdinalSortKey(0),
              container: true,
              explicitChildNodes: true,
              child: FocusTraversalOrder(
                order: const NumericFocusOrder(0),
                child: FocusTraversalGroup(child: _build(context)),
              ),
            ),
          ),
        );
      },
    ),
  );

  /// The page on screen: from [router] when given, else [location].
  String get _onScreen =>
      router?.routerDelegate.currentConfiguration.lastOrNull?.matchedLocation ??
      location;

  Widget _build(BuildContext context) {
    final location = _onScreen;
    final scheme = Theme.of(context).colorScheme;
    final t = AppLocalizations.of(context);
    final registered = context.select(
      (AuthBloc b) => b.state.status == AuthStatus.authenticated,
    );
    // The page on screen lights exactly one button (the bell and the
    // branches too, when theirs is the page on screen).
    final lit = registered && AppBottomNav.bookingOpen.value > 0
        ? Routes.home
        : NavModel.litRoute(location, NavLook.rail, registered: registered);
    final palette = AppPalette.of(context);
    final glass = palette.glassFill;
    final rim = palette.hairline;
    final ink = palette.glassInk;
    // Tabletop (Duo_Half_Tabletop_*): every button below the crease, clear
    // of it, in 44 pt slots without gaps so all seven fit the lower half.
    final posture = FoldPosture.of(context);
    final crease = posture.isTabletop ? posture.crease : null;
    // Inner display (portrait app column, landscape / book system column):
    // one centred group with explicit spacers instead of per-button gaps.
    final appColumn = ShellNav.appColumnOf(context);
    final inner =
        crease == null &&
        (appColumn ||
            MediaQuery.sizeOf(context).shortestSide >= innerMinShortestSide);
    // Cover: 44 pt buttons at a 51 pt pitch below the worst-case status.
    final slot = crease != null
        ? tabletopSlot
        : inner
        ? button
        : coverButton;
    final circle = crease != null ? tabletopCircle : slot;
    // Duo inner portrait, the app's own column (NAV_AUDIT principle 4):
    // labelled like every rail; icons alone stay in the system column.
    final labelled = inner && appColumn;
    final gap = crease != null
        ? 0.0
        : labelled
        ? labelledGap
        : inner
        ? groupGap
        : coverGap;
    // Follows the system's top inset (Dynamic Island / status area) instead
    // of a fixed top; at a tabletop crease, still below it.
    final viewTop = MediaQuery.viewPaddingOf(context).top;
    final belowStatus = firstTopFor(viewTop);
    final firstTop = crease == null
        ? belowStatus
        : math.max(belowStatus, crease.bottom + FoldPosture.keepClear);
    final motion = MotionTheme.of(context);

    Widget round(
      Widget icon,
      String label,
      bool active,
      VoidCallback onTap, {
      int badge = 0,
    }) {
      final fg = active ? brandInkOf(scheme) : ink;
      // Toyota: the active button is a soft brand fill without a stroke
      // (Duo_Cover_Home); Lexus keeps its dark 1.5 pt ring (L_Duo_*).
      final edge = active ? BrandStates.activeEdge(scheme.primary) : null;
      return Padding(
        padding: EdgeInsets.only(bottom: inner ? 0 : gap),
        child: Tooltip(
          message: label,
          excludeFromSemantics: true,
          child: Semantics(
            button: true,
            selected: active,
            label: badge > 0 ? '$label, $badge' : label,
            onTap: onTap,
            excludeSemantics: true,
            // The whole slot takes the tap (tabletop: a 44 pt target
            // around the 40 pt circle).
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: _labelled(
                labelled ? label : null,
                fg,
                SizedBox.square(
                  dimension: slot,
                  child: Center(
                    child: Material(
                      color: active
                          ? Color.alphaBlend(
                              scheme.primary.withValues(alpha: 0.12),
                              glass,
                            )
                          : glass,
                      shape: CircleBorder(
                        side: active
                            ? edge ?? BorderSide.none
                            : BorderSide(color: rim),
                      ),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: onTap,
                        child: SizedBox.square(
                          dimension: circle,
                          child: Badge(
                            isLabelVisible: badge > 0,
                            label: Text('$badge'),
                            backgroundColor: scheme.primary,
                            textColor: scheme.onPrimary,
                            offset: const Offset(-6, 6),
                            alignment: AlignmentDirectional.topEnd,
                            child: Center(
                              child: IconTheme(
                                data: IconThemeData(color: fg, size: 22),
                                child: icon,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget tab(String route, Object? icon) => OrdersBadgeBuilder(
      // «طلباتي» badge (FeatureFlags.ordersBadge).
      route: route,
      registered: registered,
      builder: (badge) => round(
        icon == null
            ? Builder(
                builder: (context) => BrandMark(
                  size: 22,
                  color: IconTheme.of(context).color ?? ink,
                ),
              )
            : Builder(
                builder: (context) => iconGlyph(
                  icon,
                  size: IconTheme.of(context).size,
                  color: IconTheme.of(context).color,
                ),
              ),
        AppBottomNav.labelFor(context, route),
        lit == route,
        // No haptic on tabs (MOTION_V49 #3).
        () => onGo(route),
        badge: badge,
      ),
    );
    // The cart lives here, not in the page corner.
    final cart = CartBadgeBuilder(
      builder: (n) => round(
        // Add-to-cart flights land here.
        const CartFlyTarget(child: Icon(Icons.shopping_cart_outlined)),
        t.cartTitle,
        lit == Routes.cart,
        () => onGo(Routes.cart),
        badge: n,
      ),
    );
    final bell = BlocBuilder<NotificationsCubit, (List<AppNotification>, int)>(
      bloc: sl<NotificationsCubit>(),
      builder: (context, state) => round(
        const Icon(Icons.notifications_none_rounded),
        t.stNotifications,
        lit == Routes.notifications,
        onNotifications,
        badge: state.$2,
      ),
    );
    final branches = round(
      const Icon(Icons.location_on_outlined),
      t.pfBranchesContact,
      lit == Routes.contact,
      onBranches,
    );
    final tabs = AppBottomNav.tabsFor(registered: registered);
    // «الأقسام» (Duo_Cover_Store): the page's CONTEXT group — the store's
    // sections on the store and its sub-pages — folded into one button
    // that opens it as a menu. None on Home (Duo_Cover_Home).
    final group = AppMiniRail.groupFor(
      context,
      Uri.tryParse(location)?.path ?? location,
      NavModel.context.value,
      go: onGo,
    );
    final sections = group == null
        ? null
        : Builder(
            builder: (context) => round(
              iconGlyph(group.icon ?? Icons.grid_view_rounded),
              group.title,
              false,
              () {
                final box = context.findRenderObject() as RenderBox?;
                if (box == null) return;
                final anchor = box.localToGlobal(Offset.zero) & box.size;
                final open = onSections;
                if (open != null) {
                  open(anchor, group);
                } else {
                  showNavGroupMenu(context, anchor, group);
                }
              },
            ),
          );

    // The column sits on the physical side of the camera strip (this widget
    // is mounted beside the page, so it sees the window's own insets).
    final inset = MediaQuery.paddingOf(context);
    final onLeft = inset.left > inset.right;
    final bottom = MediaQuery.viewPaddingOf(context).bottom;

    if (inner) {
      // Owner decision: by function — the tabs with the cart right after
      // the store (buying together), a hairline, then notifications and
      // branches; one pitch, the whole group centred in the column.
      final buttons = <Widget>[
        for (final (route, icon) in tabs) ...[
          tab(route, icon),
          if (route == Routes.store) cart,
        ],
      ];
      final minTop =
          viewTop + (appColumn ? appColumnClearOfInset : innerStatusReserve);
      return Material(
        type: MaterialType.transparency,
        child: LayoutBuilder(
          builder: (context, box) {
            double topFor(int count) => labelled
                ? labelledTopFor(
                    height: box.maxHeight,
                    minTop: minTop,
                    count: count,
                  )
                : innerTopFor(
                    height: box.maxHeight,
                    minTop: minTop,
                    count: count,
                  );
            double groupFor(int count) => labelled
                ? innerGroupHeight(count, item: labelledItem, gap: labelledGap)
                : innerGroupHeight(count);
            // «الأقسام» only where the whole group still fits (the 669 pt
            // landscape column under its status block has no room).
            final base = buttons.length + 2;
            final withSections =
                sections != null &&
                topFor(base + 1) + groupFor(base + 1) + bottom + footMargin <=
                    box.maxHeight;
            final count = base + (withSections ? 1 : 0);
            return AnimatedPadding(
              // Eases when the top inset grows / shrinks; at once under
              // reduced motion.
              duration: motion.ms(insetEaseMs),
              curve: motion.standard,
              padding: EdgeInsets.only(
                top: topFor(count),
                bottom: bottom + footMargin,
                left: onLeft ? statusAxisShift * 2 : 0,
                right: onLeft ? 0 : statusAxisShift * 2,
              ),
              // A column too short for the group scrolls instead of
              // overflowing.
              child: SingleChildScrollView(
                primary: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < buttons.length; i++) ...[
                      if (i > 0) SizedBox(height: gap),
                      buttons[i],
                    ],
                    const RailDivider(
                      height: dividerGap,
                      length: dividerLength,
                    ),
                    if (withSections) ...[sections, SizedBox(height: gap)],
                    bell,
                    SizedBox(height: gap),
                    branches,
                  ],
                ),
              ),
            );
          },
        ),
      );
    }

    // Duo_Cover_*: the tabs grouped under the status block — the cart
    // right after the store, as on the inner display (NAV_AUDIT #14: the
    // cart never changes group when folding / unfolding) — notifications
    // and branches grouped at the foot; the free height sits
    // between the two groups only. Tabletop: all below the crease. The
    // home-indicator zone stays reserved.
    final foot = crease == null ? footMargin : tabletopFootMargin;
    return Material(
      type: MaterialType.transparency,
      // Eases when the top inset grows / shrinks; at once under reduced
      // motion.
      child: AnimatedPadding(
        duration: motion.ms(insetEaseMs),
        curve: motion.standard,
        padding: EdgeInsets.only(
          top: firstTop,
          // The last button's own gap counts toward the foot margin.
          bottom: math.max(0, bottom + foot - gap),
          left: onLeft ? statusAxisShift * 2 : 0,
          right: onLeft ? 0 : statusAxisShift * 2,
        ),
        child: _PinnedFootScroll(
          child: Column(
            children: [
              for (final (route, icon) in tabs) ...[
                tab(route, icon),
                if (route == Routes.store) cart,
              ],
              if (sections != null) ...[
                // Duo_Cover_Store: a hairline, then «الأقسام».
                const RailDivider(height: coverGroupGap, length: dividerLength),
                sections,
              ],
              // Never closer than coverGroupGap to the foot group.
              if (crease == null)
                const SizedBox(height: coverGroupGap - coverGap),
              const Spacer(),
              bell,
              branches,
            ],
          ),
        ),
      ),
    );
  }
}

/// [slot] with [label] under it (the labelled app column), else [slot].
Widget _labelled(String? label, Color color, Widget slot) {
  if (label == null) return slot;
  return Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      slot,
      const SizedBox(height: 2),
      SizedBox(
        height: AppColumnNav.labelBox,
        width: AppColumnNav.button + 24,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontSize: TypeScale.caption,
              fontWeight: FontWeight.w700,
              height: 1.2,
              color: color,
            ),
          ),
        ),
      ),
    ],
  );
}

/// [BrandStates.activeEdge] as a box border (null: no edge).
Border? _edgeBorder(BorderSide? side) =>
    side == null ? null : Border.fromBorderSide(side);

/// Hides the floating tab bar while [child] is mounted and [route] is the
/// page on screen (AppBottomNav.hiddenOn; the shell listens to it).
final class HideTabBarWhile extends StatefulWidget {
  const HideTabBarWhile({super.key, required this.route, required this.child});

  final String route;
  final Widget child;

  @override
  State<HideTabBarWhile> createState() => _HideTabBarWhileState();
}

final class _HideTabBarWhileState extends State<HideTabBarWhile> {
  static final _mounted = <String, int>{};

  // After the frame: the shell rebuilds outside this build / unmount.
  static void _sync() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final r = _mounted.entries
        .where((e) => e.value > 0)
        .map((e) => e.key)
        .firstOrNull;
    if (AppBottomNav.hiddenOn.value != r) AppBottomNav.hiddenOn.value = r;
  });

  late final String _route = widget.route;

  @override
  void initState() {
    super.initState();
    _mounted[_route] = (_mounted[_route] ?? 0) + 1;
    _sync();
  }

  @override
  void dispose() {
    _mounted[_route] = (_mounted[_route] ?? 1) - 1;
    _sync();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The tab key a pack's tab icons use for [route].
String packTabKey(String route) => switch (route) {
  Routes.home => 'home',
  Routes.store => 'store',
  Routes.cart => 'cart',
  Routes.tracking => 'orders',
  Routes.profile => 'account',
  _ => route,
};

/// The brand mark keeps the brand's own ink under an occasion pack (the
/// pack recolours the accent, never the logo); [c] without a pack.
Color _markInk(BuildContext context, Color c) {
  final pack = ThemePackDecor.of(context);
  if (pack == null) return c;
  final packInk = brandInkOf(Theme.of(context).colorScheme);
  return c == packInk ? brandInkUnpacked(context) : c;
}
