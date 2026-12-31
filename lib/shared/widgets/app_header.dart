import '../../core/theme/app_palette.dart';
import '../../l10n/app_localizations.dart';
import '../../core/theme/brand_states.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/di/injector.dart';
import '../../core/utils/responsive.dart';
import '../layout/fold_layout.dart';
import '../../features/content/contact_screen.dart' show showBranchesSheet;
import '../../features/notifications/notifications.dart';
import '../../features/settings/bloc/theme_cubit.dart';
import '../navigation/shell_nav.dart';
import '../navigation/side_menu.dart';
import 'package:go_router/go_router.dart';
import '../../app/router/routes.dart';
import '../../features/cart/bloc/cart_cubit.dart';
import 'value_crossfade.dart';
import '../motion/fly_to_cart.dart';
import '../../core/design/tokens.dart';
import '../remote/pack_decor.dart';
import '../remote/remote_slots.dart' show SeasonalLogoBadge;

/// The app bar from the reference: surface panel with big rounded bottom
/// corners, the website's mobile dual logo (brand logo | HJ logo separated
/// by a vertical line) on the start side, and bell / location / hamburger
/// (brand-colored bars) on the end side.
final class AppHeader extends StatelessWidget {
  const AppHeader({
    super.key,
    this.showMenu = true,
    this.showCart = false,
    this.flat = false,
    this.roundActions = false,
  });

  /// No bar fill (Fold_Store's end pane): logos and actions on the page.
  final bool flat;

  /// iPad_Portrait_* boards: the bell / branches pin as separate round
  /// white buttons with a soft shadow (use with [flat]).
  final bool roundActions;

  /// Store header (v49): the cart is no longer a tab — it lives here as an
  /// icon with a live count badge.
  final bool showCart;

  /// The approved design drops the hamburger (the tab bar reaches every
  /// section); screens that follow it pass false. Default keeps the old bar.
  final bool showMenu;

  Widget _round(Widget button, ColorScheme scheme) {
    if (!roundActions) return button;
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surface,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppPalette.forBrightness(scheme.brightness).shadow,
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: SizedBox.square(dimension: 44, child: Center(child: button)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // iPad / unfolded: the side rail already carries the logos, the bell
    // and the sections (mockup) — the phone bar would only duplicate them.
    // Only where the shell really shows a rail / sidebar (a phone in
    // landscape is just as wide but keeps the bottom bar and this header).
    // Owner decision: every non-phone window (iPad portrait, open folds)
    // now has the side rail too, which carries the logo, bell and branches.
    if (!appLayoutOf(context).isPhone) {
      return SizedBox(height: MediaQuery.paddingOf(context).top + 8);
    }
    // Side navigation (rail, slim rail, sidebar or the Duo column) already
    // carries notifications and branches: keep the logos, drop those two.
    final navActions = !ShellNav.sideOf(context);
    final navKind = ShellNav.kindOf(context);
    final scheme = Theme.of(context).colorScheme;
    // A phone page beside the compact rail (Duo_Inner_*): the rail carries
    // the brand mark, so no logos bar — only the store's cart stays, as a
    // round button at the end of the title row.
    // A phone page beside compact navigation that is part of the window
    // (the rail, or the Duo inner's own column): it carries the brand, so
    // no logos bar. Pages that need the cart put it in their title row.
    if (ShellNav.besideCompactNav(context)) {
      // Duo_Inner_*: the app's own column carries the status block, so
      // the page starts at the window top (like the Duo home) and its own
      // 22 pt top padding follows directly.
      if (ShellNav.appColumnOf(context)) return const SizedBox.shrink();
      return SizedBox(height: MediaQuery.paddingOf(context).top + 8);
    }
    // Navigation in the side system column (Duo_Cover_*): logos only, on
    // the page — no bar fill.
    final bare = flat || navKind == ShellNavKind.column;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final brandKey = context.watch<ThemeCubit>().state.brandKey;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    // The website mobile navbar's exact assets: the brand roundel icon +
    // the full HJ logo (per language + theme).
    final brandIcon = brandKey == 'lexus'
        ? 'assets/logos/lexus-ico.png'
        : 'assets/logos/toyota-ico.png';
    final hjLogo =
        'assets/logos/logo-${isRtl ? 'right' : 'left'}-${isDark ? 'white' : 'black'}.png';

    // Duo cover: the cart moved into the side column, so the logos take the
    // free top-left corner (the end side in Arabic) and are larger.
    final duoCover = navKind == ShellNavKind.column;
    final logosAtLeft = duoCover && isRtl;
    // Duo_Cover_*: a ~130 pt lockup (mark 24, HJ logo 27) whose row starts
    // 24 pt under the status inset; the page content follows at ~84.
    final markHeight = context.rs(duoCover ? 24 : 26);
    final hjHeight = context.rs(duoCover ? 27 : 28);

    return Container(
      decoration: BoxDecoration(
        // Occasion pack: the app bar tint (REMOTE_CONFIG_SPEC §3.7).
        color: bare ? null : packAppBarTint(context, scheme.surface),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      // Occasion pack: the app bar pattern behind the bar (logos untouched).
      child: PackBackdrop(
        slot: 'appBar',
        radius: bare
            ? null
            : const BorderRadius.vertical(bottom: Radius.circular(28)),
        child: SafeArea(
          bottom: false,
          child: Padding(
            // Duo cover: clear of the rounded top-left corner of the screen.
            padding: EdgeInsets.fromLTRB(
              context.rs(duoCover ? 22 : 16),
              // Owner 2026-10-25: the board's 8 pt put the lockup level with
              // the camera, too high; 24 gives it room, content moves ~10.
              context.rs(duoCover ? 24 : 10),
              context.rs(6),
              context.rs(duoCover ? 12 : 8),
            ),
            child: Row(
              children: [
                // No in-bar back button — back is the SYSTEM back (Android
                // button/gesture, iOS swipe), handled by the shell PopScope
                // which walks NavHistory for go()-based navigation.
                // Website mobile logo: brand roundel | full HJ logo.
                if (logosAtLeft) const Spacer(),
                Image.asset(
                  brandIcon,
                  height: markHeight,
                  fit: BoxFit.contain,
                  color: BrandStates.markTint(brandKey, onDark: isDark),
                ),
                Container(
                  margin: EdgeInsets.symmetric(horizontal: context.rs(9)),
                  width: 1.1,
                  height: context.rs(22),
                  color: scheme.outline.withValues(alpha: 0.8),
                ),
                Image.asset(hjLogo, height: hjHeight, fit: BoxFit.contain),
                // Remote seasonal badge (nothing when none is active).
                const SeasonalLogoBadge(),
                if (!logosAtLeft) const Spacer(),
                // Duo_Cover_Store: the cart as a round white button.
                if (showCart && navKind == ShellNavKind.column)
                  const RoundCartButton()
                // Beside a rail / sidebar the cart is a nav item there.
                else if (showCart && navActions)
                  Builder(
                    builder: (context) {
                      final count = context.select(
                        (CartCubit c) => c.state.length,
                      );
                      final t = AppLocalizations.of(context);
                      return IconButton(
                        tooltip: count > 0
                            ? '${t.cartTitle} ($count)'
                            : t.cartTitle,
                        onPressed: () => context.push(Routes.cart),
                        // Add-to-cart flights land here (and it bounces).
                        icon: CartFlyTarget(
                          child: Badge(
                            isLabelVisible: count > 0,
                            // MOTION_V49 #17: the count crossfades (1 → 2) —
                            // no pulse; at once under reduced motion.
                            label: FadeNumber(
                              value: count.toDouble(),
                              alignment: Alignment.center,
                              builder: (_, v) => Text('${v.toInt()}'),
                            ),
                            child: const Icon(
                              Icons.shopping_cart_outlined,
                              size: IconSizes.l,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                // Notifications inbox (FCM) with unread badge.
                if (navActions)
                  _round(
                    BlocBuilder<
                      NotificationsCubit,
                      (List<AppNotification>, int)
                    >(
                      bloc: sl<NotificationsCubit>(),
                      builder: (context, state) => IconButton(
                        tooltip: AppLocalizations.of(context).notifTitle,
                        onPressed: () => showNotificationsSheet(context),
                        icon: Badge(
                          isLabelVisible: state.$2 > 0,
                          label: Text('${state.$2}'),
                          child: const Icon(
                            Icons.notifications_none_rounded,
                            size: IconSizes.l,
                          ),
                        ),
                      ),
                    ),
                    scheme,
                  ),
                // Branches (فرع الخبر / فرع الدمام) → open in Maps.
                if (navActions)
                  _round(
                    IconButton(
                      tooltip: AppLocalizations.of(context).a11yBranches,
                      onPressed: () => showBranchesSheet(context),
                      icon: const Icon(
                        Icons.location_on_outlined,
                        size: IconSizes.l,
                      ),
                    ),
                    scheme,
                  ),
                // Brand-colored hamburger → opens the 3D drawer.
                if (showMenu)
                  Semantics(
                    button: true,
                    label: MaterialLocalizations.of(
                      context,
                    ).openAppDrawerTooltip,
                    child: InkWell(
                      onTap: () => context.read<MenuCubit>().open(),
                      customBorder: const CircleBorder(),
                      child: SizedBox(
                        // 44pt floor for the tap target.
                        width: context.rs(44).clamp(44, double.infinity),
                        height: context.rs(44).clamp(44, double.infinity),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              for (final w in [20.0, 20.0, 20.0])
                                Container(
                                  margin: const EdgeInsets.symmetric(
                                    vertical: 2.2,
                                  ),
                                  width: context.rs(w),
                                  height: 2.6,
                                  decoration: BoxDecoration(
                                    color: scheme.primary,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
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
        ),
      ),
    );
  }
}

/// Fold_* boards beside the rail: the page header keeps only the dealer
/// (Hassan Jameel) logo — the rail carries the brand mark, the bell and
/// the branches.
final class DealerLogoHeader extends StatelessWidget {
  const DealerLogoHeader({super.key, this.padding});

  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return Padding(
      padding: padding ?? const EdgeInsetsDirectional.fromSTEB(16, 22, 16, 0),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/logos/logo-${isRtl ? 'right' : 'left'}-${isDark ? 'white' : 'black'}.png',
              height: 26,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            ),
            const SeasonalLogoBadge(),
          ],
        ),
      ),
    );
  }
}

/// iPad_Portrait_Store: the cart as a round white button (soft shadow)
/// with its live count badge, at the end of the page title row.
final class RoundCartButton extends StatelessWidget {
  const RoundCartButton({super.key});

  @override
  Widget build(BuildContext context) {
    // Beside a rail / sidebar / column the cart is a nav item there, not a
    // button in the page corner.
    if (ShellNav.sideOf(context)) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final t = AppLocalizations.of(context);
    final count = context.select((CartCubit c) => c.state.length);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppPalette.of(context).shadow,
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: SizedBox.square(
        dimension: 44,
        child: IconButton(
          tooltip: count > 0 ? '${t.cartTitle} ($count)' : t.cartTitle,
          onPressed: () => context.push(Routes.cart),
          // Add-to-cart flights land here (and it bounces).
          icon: CartFlyTarget(
            child: Badge(
              isLabelVisible: count > 0,
              label: FadeNumber(
                value: count.toDouble(),
                alignment: Alignment.center,
                builder: (_, v) => Text('${v.toInt()}'),
              ),
              child: const Icon(Icons.shopping_cart_outlined, size: 22),
            ),
          ),
        ),
      ),
    );
  }
}

/// The brand roundel | dealer logo pair at the end of a row (Duo_Land_*,
/// Duo_Half_Book_Home): where the navigation sits in a side system column
/// no rail carries the brand mark.
final class DuoLogosRow extends StatelessWidget {
  const DuoLogosRow({super.key, this.padding});

  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final brandKey = context.watch<ThemeCubit>().state.brandKey;
    return ExcludeSemantics(
      child: Padding(
        padding: padding ?? const EdgeInsetsDirectional.fromSTEB(20, 4, 20, 18),
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                brandKey == 'lexus'
                    ? 'assets/logos/lexus-ico.png'
                    : 'assets/logos/toyota-ico.png',
                height: 22,
                color: BrandStates.markTint(brandKey, onDark: isDark),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 8),
                width: 1,
                height: 18,
                color: scheme.outline.withValues(alpha: 0.8),
              ),
              Image.asset(
                'assets/logos/logo-${isRtl ? 'right' : 'left'}-${isDark ? 'white' : 'black'}.png',
                height: 22,
              ),
              const SeasonalLogoBadge(height: 22),
            ],
          ),
        ),
      ),
    );
  }
}
