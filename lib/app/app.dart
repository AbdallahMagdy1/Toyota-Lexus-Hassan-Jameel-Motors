import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import '../core/di/injector.dart';
import '../core/security/app_lock.dart';
import '../core/telemetry/analytics_consent.dart';
import '../core/theme/theme_factory.dart';
import '../core/theme/theme_reveal.dart';
import '../core/utils/responsive.dart';
import '../features/auth/bloc/auth_bloc.dart';
import '../features/cart/bloc/cart_cubit.dart';
import '../features/launch/quiet_launch.dart';
import '../features/parts/bloc/parts_cart_cubit.dart';
import '../features/online_store/bloc/collections_cubits.dart';
import '../features/settings/bloc/locale_cubit.dart';
import '../features/settings/bloc/theme_cubit.dart';
import '../features/settings/bloc/store_links_cubit.dart';
import '../features/settings/presentation/analytics_consent_card.dart';
import '../shared/navigation/side_menu.dart';
import '../core/theme/theme_pack.dart';
import '../shared/remote/occasion_moments.dart' show OccasionSplashGate;
import '../shared/remote/remote_slots.dart'
    show RemoteConfigBuilder, SeasonalThemeHost, activeThemePack;
import '../shared/remote/remote_update.dart'
    show ForceUpdateGate, PreviewBadgeOverlay;
import '../shared/layout/fold_posture.dart';
import '../shared/widgets/side_safe_area.dart';
import '../shared/widgets/snack_clearance.dart';
import '../l10n/app_localizations.dart';

final class HjApp extends StatelessWidget {
  const HjApp({super.key});

  @override
  Widget build(BuildContext context) {
    // App-lifetime singletons from DI — .value providers never recreate them,
    // so locale/theme changes re-render in place without resetting navigation.
    return MultiBlocProvider(
      providers: [
        BlocProvider<ThemeCubit>.value(value: sl<ThemeCubit>()),
        BlocProvider<LocaleCubit>.value(value: sl<LocaleCubit>()),
        BlocProvider<AuthBloc>.value(value: sl<AuthBloc>()),
        BlocProvider<FavoritesCubit>.value(value: sl<FavoritesCubit>()),
        BlocProvider<CartCubit>.value(value: sl<CartCubit>()),
        BlocProvider<PartsCartCubit>.value(value: sl<PartsCartCubit>()),
        BlocProvider<MenuCubit>.value(value: sl<MenuCubit>()),
        BlocProvider<StoreLinksCubit>.value(value: sl<StoreLinksCubit>()),
      ],
      // Settings › المظهر: the circular light ⇄ dark reveal
      // (animated_theme_switcher) — its capture boundary wraps every route.
      child: const ThemeRevealHost(child: _AppView()),
    );
  }
}

final class _AppView extends StatelessWidget {
  const _AppView();

  @override
  Widget build(BuildContext context) {
    final themeState = context.watch<ThemeCubit>().state;
    final locale = context.watch<LocaleCubit>().state;
    // Material's own text (buttons, fields, chips, dialogs) follows the
    // same small-screen scale as the pages' rf() sizes.
    final fontScale = fontScaleFor(MediaQuery.sizeOf(context));

    // Remote occasion theme pack (REMOTE_CONFIG_SPEC §3.7): the brand
    // theme with the pack's token roles and decor; no pack = exactly the
    // brand theme (same cached ThemeData).
    return RemoteConfigBuilder(
      builder: (context, rc) {
        final pack = activeThemePack(rc, brand: themeState.brandKey);
        ThemeData themeFor(Brightness b, {bool highContrast = false}) =>
            pack == null
            ? ThemeFactory.resolve(
                themeState.brand,
                b,
                fontScale: fontScale,
                highContrast: highContrast,
              )
            : ThemePacks.theme(
                pack,
                themeState.brand,
                b,
                fontScale: fontScale,
                highContrast: highContrast,
              );
        return MaterialApp.router(
          title: 'Hassan Jameel',
          debugShowCheckedModeBanner: false,
          // Rails (store cars, offers, parts) scroll by dragging with a mouse
          // or trackpad too (web, desktop, iPad pointer), not only touch.
          scrollBehavior: const AppScrollBehavior(),
          routerConfig: sl<GoRouter>(),
          // Honour the device text size (WCAG 1.4.4) up to 1.3x — layouts are
          // built to reflow to that. Short / narrow screens (iPhone SE, 360dp
          // Androids, the folded iPhone Duo) stop at 1.2x: beyond it the
          // headings and chips crowd out the content.
          // REVIEW_TEXT_SCALE (debug/web review builds only) forces a scale so
          // the design sweep can shoot the largest-text cells.
          builder: (context, child) {
            const forced = String.fromEnvironment('REVIEW_TEXT_SCALE');
            // Pages stay clear of side system strips (iPhone Duo folded,
            // landscape notch) — see SideSafeArea.
            // Fold postures: Android reports its folds itself; another
            // platform's bridge plugs in through FoldPostureScope.platformSource.
            // Remote config (docs/REMOTE_CONFIG_SPEC.md): the active seasonal
            // theme as a ThemeExtension over the brand theme (nothing added
            // while none is active).
            final page = SeasonalThemeHost(
              child: FoldPostureScope(
                source: FoldPostureScope.platformSource,
                child: SideSafeArea(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  // Toasts float above the current page's sticky footer.
                  child: SnackClearanceTheme(
                    child: child ?? const SizedBox.shrink(),
                  ),
                ),
              ),
            );
            Widget app = forced.isNotEmpty
                ? MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      textScaler: TextScaler.linear(
                        double.tryParse(forced) ?? 1,
                      ),
                    ),
                    child: page,
                  )
                // Accessibility (WCAG 1.4.4, backlog r31 #40): the system text
                // size is followed as set, up to the largest AX sizes (2×) —
                // no app-wide cap. Layouts wrap and grow instead (covered by
                // test/a11y/text_scale_sweep_test.dart).
                : page;
            // Paint the system status + navigation bars to match the theme —
            // white bars with dark icons in light mode, dark bars with light
            // icons in dark mode. Re-applies live on theme toggles. On iOS this
            // is the base style under the per-screen regions (onboarding and
            // welcome force light icons); without it iOS kept the white clock
            // after leaving them, invisible on a light page.
            if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
              final isDark = Theme.of(context).brightness == Brightness.dark;
              final barColor = isDark
                  ? Theme.of(context).scaffoldBackgroundColor
                  : Theme.of(context).colorScheme.surface;
              app = AnnotatedRegion<SystemUiOverlayStyle>(
                value: SystemUiOverlayStyle(
                  statusBarColor: barColor,
                  // iOS reads this one: the brightness of what is behind the
                  // status bar, so a light page gets dark icons.
                  statusBarBrightness: isDark
                      ? Brightness.dark
                      : Brightness.light,
                  statusBarIconBrightness: isDark
                      ? Brightness.light
                      : Brightness.dark,
                  systemNavigationBarColor: barColor,
                  systemNavigationBarDividerColor: barColor,
                  systemNavigationBarIconBrightness: isDark
                      ? Brightness.light
                      : Brightness.dark,
                ),
                child: app,
              );
            }
            // Reduce motion also skips shared-element (Hero) flights.
            app = HeroMode(
              enabled: !MediaQuery.disableAnimationsOf(context),
              child: app,
            );
            // The one-time analytics consent card (PDPL), under the lock.
            if (sl.isRegistered<AnalyticsConsentCubit>()) {
              app = AnalyticsConsentHost(
                consent: sl<AnalyticsConsentCubit>(),
                child: app,
              );
            }
            // Occasion pack: the in-app splash, first open of the day.
        app = OccasionSplashGate(child: app);
        // Staff preview mode: the «معاينة» badge over every screen.
            app = PreviewBadgeOverlay(child: app);
            // Remote minimum version: the blocking update page.
            app = ForceUpdateGate(child: app);
            // MOTION_V49 #2: quiet brand-mark launch, once per cold start.
            app = QuietLaunch(child: app);
            // Face ID lock + app-switcher privacy cover over every route.
            app = AppLockGate(child: app);
            // The theme reveal's screenshot, over everything (lock included)
            // while a switch runs; the app below never moves in the tree.
            return ThemeRevealLayer(child: app);
          },
          theme: themeFor(Brightness.light),
          darkTheme: themeFor(Brightness.dark),
          // Increase Contrast (iOS) / high-contrast text (Android).
          highContrastTheme: themeFor(Brightness.light, highContrast: true),
          highContrastDarkTheme: themeFor(Brightness.dark, highContrast: true),
          // The occasion option (Settings › المظهر, §3.7.8) follows the
          // device's light / dark; the customer's own mode stays saved and
          // applies again when they leave it or the pack ends.
          themeMode: pack != null ? ThemeMode.system : themeState.mode,
          // During the reveal the new theme lands in ONE frame under the
          // old look's screenshot — no 200 ms full-app ThemeData lerp.
          // Every other theme change keeps the default crossfade.
          themeAnimationDuration: ThemeReveal.inProgress
              ? Duration.zero
              : kThemeAnimationDuration,
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
        );
      },
    );
  }
}

/// Material scrolling plus mouse / trackpad drag, so horizontal rails can be
/// dragged with a pointer as well as swiped.
final class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
    PointerDeviceKind.touch,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.unknown,
  };
}
