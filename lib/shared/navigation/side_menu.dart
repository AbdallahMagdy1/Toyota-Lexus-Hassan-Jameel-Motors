import '../../core/theme/theme_reveal.dart';
import '../../core/theme/theme_factory.dart' show brandInkOf;
import '../widgets/sedan_illustration.dart' show ModelPhotoIcon;
import '../layout/text_lines.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
import 'package:animated_theme_switcher/animated_theme_switcher.dart'
    show ThemeSwitcher;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/router/routes.dart';
import '../../core/utils/responsive.dart';
import '../../features/auth/bloc/auth_bloc.dart';
import '../../features/settings/bloc/locale_cubit.dart';
import '../../features/settings/bloc/store_links_cubit.dart';
import '../../features/settings/bloc/theme_cubit.dart';
import '../../features/settings/data/store_links_repository.dart';
import '../../l10n/app_localizations.dart';
import '../widgets/hj_car_icon.dart';
import '../widgets/user_avatar.dart';

import '../../shared/widgets/brand_logo.dart';
import '../../core/design/tokens.dart';
import '../icons/hj_icons.dart';
/// Open/close state of the side menu.
final class MenuCubit extends Cubit<bool> {
  MenuCubit() : super(false);

  void open() => emit(true);
  void dismiss() => emit(false);
  void toggle() => emit(!state);
}

/// The reference's overlay drawer: a theme-aware panel that slides over the
/// dimmed content with rounded trailing corners — avatar header with a
/// circular ✕, "MENU" group with the active item softly highlighted, an
/// account group, and the Dark Mode / Settings footer.
final class SideMenu extends StatelessWidget {
  const SideMenu({super.key, required this.location});

  final String location;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = context.watch<ThemeCubit>().state;
    final auth = context.watch<AuthBloc>().state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Panel palette — near-black glass in dark mode, white panel in light.
    final panel = isDark
        ? scheme.surface.withValues(alpha: 0.98)
        : scheme.surface;
    final fg = scheme.onSurface;
    final muted = fg.withValues(alpha: 0.55);
    final highlight = fg.withValues(alpha: isDark ? 0.12 : 0.06);

    void go(String route) {
      context.read<MenuCubit>().dismiss();
      if (location != route) context.go(route);
    }

    final name = auth.user?.displayName(lang);
    final display = (name == null || name.isEmpty) ? t.homeGuest : name;
    final subtitle = auth.user?.email ??
        (theme.brandKey == 'lexus' ? t.brandLexus : t.brandToyota);

    Widget groupLabel(String text) => Padding(
          padding: EdgeInsets.fromLTRB(
              context.rs(14), context.rs(18), context.rs(14), context.rs(8)),
          child: Text(
            text.toUpperCase(),
            style: TextStyle(
              fontSize: context.rf(TypeScale.micro),
              fontWeight: FontWeight.w700,
              letterSpacing: 0,
              color: muted.withValues(alpha: 0.45),
            ),
          ),
        );

    Widget item(Object icon, String label, String route) {
      final selected = location == route;
      return Padding(
        padding: EdgeInsets.only(bottom: context.rs(2)),
        child: Material(
          color: selected ? highlight : Colors.transparent,
          borderRadius: Corners.control,
          child: InkWell(
            onTap: () => go(route),
            borderRadius: Corners.control,
            child: Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: context.rs(14), vertical: context.rs(11)),
              child: Row(
                children: [
                  iconGlyph(icon,
                      size: 18, color: fg.withValues(alpha: selected ? 1 : 0.75)),
                  SizedBox(width: context.rs(12)),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        color: fg.withValues(alpha: selected ? 1 : 0.85),
                        fontSize: context.rf(13.5),
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w600,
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

    // Cross-promo: the Toyota app shows "Download Lexus" and vice-versa. The URL
    // comes from the dashboard "App Settings" screen; the device decides App
    // Store (iOS) vs Google Play (Android). Hidden when the URL isn't set.
    final otherKey = theme.brandKey == 'lexus' ? 'toyota' : 'lexus';
    final isIos = defaultTargetPlatform == TargetPlatform.iOS;
    final linksCubit = context.watch<StoreLinksCubit>();
    // Startup fetch can miss (offline launch / server updated later) — retry
    // whenever the menu is built while still empty.
    linksCubit.ensureLoaded();
    final StoreLinks? storeLinks = linksCubit.state;
    final String? otherAppUrl = storeLinks?.urlFor(otherKey, isIos: isIos);
    final otherBrand = theme.themes[otherKey];
    final otherName = otherBrand != null
        ? (lang == 'ar' ? otherBrand.nameAr : otherBrand.nameEn)
        : (otherKey == 'lexus' ? 'Lexus' : 'Toyota');
    final otherColor =
        otherBrand?.colorFor(Theme.of(context).brightness) ?? scheme.primary;

    Widget downloadOtherApp(String url) => Padding(
          padding: EdgeInsets.only(bottom: context.rs(2)),
          child: Material(
            color: Colors.transparent,
            borderRadius: Corners.control,
            child: InkWell(
              onTap: () async {
                context.read<MenuCubit>().dismiss();
                final uri = Uri.tryParse(url);
                if (uri != null) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              },
              borderRadius: Corners.control,
              child: Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: context.rs(14), vertical: context.rs(10)),
                child: Row(
                  children: [
                    Container(
                      width: context.rs(30),
                      height: context.rs(30),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: otherColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(Icons.download_rounded,
                          size: 17, color: otherColor),
                    ),
                    SizedBox(width: context.rs(12)),
                    Expanded(
                      child: Text(
                        lang == 'ar'
                            ? 'حمّل تطبيق $otherName'
                            : 'Download $otherName app',
                        style: TextStyle(
                          color: fg.withValues(alpha: 0.9),
                          fontSize: context.rf(13.5),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Icon(Icons.open_in_new_rounded, size: 15, color: muted),
                  ],
                ),
              ),
            ),
          ),
        );

    return Material(
      color: panel,
      borderRadius:
          const BorderRadiusDirectional.horizontal(end: Radius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(
              horizontal: context.rs(14), vertical: context.rs(10)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: avatar + name/subtitle + circular close.
              Padding(
                padding: EdgeInsets.symmetric(horizontal: context.rs(4)),
                child: Row(
                  children: [
                    UserAvatar(
                      size: context.rs(34),
                      background: scheme.primary.withValues(alpha: 0.16),
                      foreground: brandInkOf(scheme),
                    ),
                    SizedBox(width: context.rs(10)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            display,
                            maxLines: context.lines(1),
                            overflow: context.clip,
                            style: TextStyle(
                                color: fg,
                                fontSize: context.rf(13.5),
                                fontWeight: FontWeight.w700),
                          ),
                          // An e-mail breaks only after «@» or «.».
                          Builder(builder: (context) {
                            final sub = TextStyle(
                                color: muted, fontSize: context.rf(10.5));
                            return auth.user?.email != null
                                ? EmailText(subtitle, style: sub)
                                : Text(
                                    subtitle,
                                    maxLines: context.lines(1),
                                    overflow: context.clip,
                                    style: sub,
                                  );
                          }),
                        ],
                      ),
                    ),
                    // Circular ✕ like the reference.
                    Material(
                      color: fg.withValues(alpha: isDark ? 0.14 : 0.08),
                      shape: const CircleBorder(),
                      child: InkWell(
                        onTap: () => context.read<MenuCubit>().dismiss(),
                        customBorder: const CircleBorder(),
                        child: SizedBox(
                          width: context.rs(32),
                          height: context.rs(32),
                          child: Icon(Icons.close_rounded, size: 17, color: fg),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Items scroll on short screens; the footer stays pinned.
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      groupLabel(lang == 'ar' ? 'القائمة' : 'Menu'),
                      item(Icons.home_rounded,
                          lang == 'ar' ? 'الرئيسية' : 'Home', Routes.home),
                      item(HjGlyph.store, t.homeOnlineStore,
                          Routes.onlineStore),
                      item(const BrandMarkIcon(), t.homeMeetTheModels,
                          Routes.models),
                      item(const ModelPhotoIcon(), t.ucTitle,
                          Routes.usedCars),
                      item(HjGlyph.offer, t.offersTitle,
                          Routes.offers),
                      item(Icons.account_balance_outlined, t.finTitle,
                          Routes.finance),
                      item(HjGlyph.parts, t.partsTitle,
                          Routes.parts),
                      item(HjGlyph.shieldCheck, t.protTitle,
                          Routes.protection),
                      item(HjGlyph.tool, t.mhTitle,
                          Routes.maintenance),
                      item(Icons.newspaper_outlined, t.newsTitle, Routes.news),
                      item(Icons.support_agent_outlined, t.contactTitle,
                          Routes.contact),
                      item(Icons.shopping_cart_outlined, t.cartTitle,
                          Routes.cart),
                      Padding(
                        padding: EdgeInsets.symmetric(
                            horizontal: context.rs(14),
                            vertical: context.rs(10)),
                        child:
                            Divider(height: 1, color: fg.withValues(alpha: 0.1)),
                      ),
                      groupLabel(lang == 'ar' ? 'حسابي' : 'Account'),
                      item(Icons.favorite_border_rounded, t.favTitle,
                          Routes.favorites),
                      item(Icons.person_outline_rounded, t.pfTitle,
                          Routes.profile),
                      if (otherAppUrl != null) ...[
                        Padding(
                          padding: EdgeInsets.symmetric(
                              horizontal: context.rs(14),
                              vertical: context.rs(10)),
                          child: Divider(
                              height: 1, color: fg.withValues(alpha: 0.1)),
                        ),
                        groupLabel(lang == 'ar' ? 'تطبيقاتنا' : 'Our Apps'),
                        downloadOtherApp(otherAppUrl),
                      ],
                    ],
                  ),
                ),
              ),
              // Dark Mode toggle row — the reference footer.
              Padding(
                padding: EdgeInsets.symmetric(horizontal: context.rs(14)),
                child: Row(
                  children: [
                    Icon(Icons.dark_mode_outlined,
                        size: 18, color: fg.withValues(alpha: 0.75)),
                    SizedBox(width: context.rs(12)),
                    Expanded(
                      child: Text(
                        t.homeThemeMode,
                        style: TextStyle(
                            color: fg.withValues(alpha: 0.85),
                            fontSize: context.rf(13.5),
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                    Directionality(
  // Board `.toggle`: ON = knob on the physical right, in Arabic too.
  textDirection: TextDirection.ltr,
  // The same circular reveal as Settings › المظهر, from the toggle.
  child: ThemeSwitcher.switcher(
                    builder: (context, switcher) => Switch(
                      // EFFECTIVE brightness, not the stored mode: on first
                      // launch the mode is `system`, so a device in dark
                      // rendered the app dark while `mode == dark` was
                      // false — the toggle looked off and needed two taps.
                      value: isDark,
                      activeThumbColor: scheme.primary,
                      onChanged: (v) {
                        final cubit = context.read<ThemeCubit>();
                        ThemeReveal.run(
                          switcher,
                          toDark: v,
                          apply: () => cubit.setMode(
                            v ? ThemeMode.dark : ThemeMode.light,
                          ),
                        );
                      },
                    ),
                  ),
),
                  ],
                ),
              ),
              item(Icons.settings_outlined, t.drawerSettings, Routes.settings),
              SizedBox(height: context.rs(4)),
            ],
          ),
        ),
      ),
    );
  }
}
