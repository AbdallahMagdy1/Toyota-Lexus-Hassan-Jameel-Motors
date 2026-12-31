import 'package:flutter/material.dart';

import '../remote_config/remote_config.dart';
import 'app_brand.dart';
import 'brand_states.dart';
import 'theme_factory.dart';

/// Occasion theme packs (docs/REMOTE_CONFIG_SPEC.md §3.7): a remote pack
/// remaps the app's semantic colour tokens — the brand roles every screen
/// reads through the ColorScheme (buttons, links, the lit tab, chips,
/// progress, badges), the page tint, the app bar and tab bar tints — and
/// fills named decor slots. Each role is checked for contrast against the
/// theme's own surfaces in its mode and falls back to the brand token on
/// its own (one bad role never drops the pack).
///
/// Never remapped: the error colour, the status colours, price ink and the
/// logo lockup (bundled images, untouched). The brand's own scheme stays
/// available in [ThemePackDecor.brandScheme] for the few places where the
/// brand red means "destructive" or tints the brand mark.

/// The colours a pack keeps for one mode after validation (null = the
/// brand token stays).
@immutable
final class PackColors {
  const PackColors({
    this.primary,
    this.onPrimary,
    this.secondary,
    this.primarySoft,
    this.background,
    this.appBar,
    this.tabBar,
    this.progress,
    this.badge,
    this.onBadge,
    this.illustration,
    this.fallbacks = 0,
  });

  final Color? primary;
  final Color? onPrimary;
  final Color? secondary;
  final Color? primarySoft;
  final Color? background;
  final Color? appBar;
  final Color? tabBar;
  final Color? progress;
  final Color? badge;
  final Color? onBadge;
  final Color? illustration;

  /// Roles the pack sent that failed their contrast rule.
  final int fallbacks;

  bool get touchesBrand => primary != null || secondary != null;
}

abstract final class ThemePacks {
  static const textMin = 4.5;
  static const uiMin = 3.0;

  static double _c(Color a, Color b) => BrandStates.contrast(a, b);

  /// The per-role contrast rules (§3.7), against [base] — the brand theme
  /// of the same brightness. Pure; unit-tested.
  static PackColors validate(SeasonalColors raw, ThemeData base) {
    final dark = base.brightness == Brightness.dark;
    final page = base.scaffoldBackgroundColor;
    final card = base.colorScheme.surface;
    final text = base.colorScheme.onSurface;
    final muted = base.colorScheme.onSurfaceVariant;
    Color? role(String k) => raw[k] == null ? null : Color(raw[k]!);
    var fallbacks = 0;
    Color? keep(String k, bool Function(Color c) ok) {
      final c = role(k);
      if (c == null) return null;
      if (ok(c)) return c;
      fallbacks++;
      return null;
    }

    // Primary is the brand: a fill (UI 3:1) everywhere, and TEXT in light
    // mode (brandInkOf uses it as is; dark mode lightens it for text).
    final pMin = dark ? uiMin : textMin;
    var primary = keep(
      'primary',
      (c) => _c(c, page) >= pMin && _c(c, card) >= pMin,
    );
    Color? onPrimary;
    if (primary != null) {
      final sent = role('onPrimary');
      final candidates = [
        ?sent,
        Colors.white,
        text,
        base.colorScheme.onPrimary,
      ];
      onPrimary = candidates
          .where((c) => _c(c, primary!) >= textMin)
          .firstOrNull;
      if (sent != null && onPrimary != sent) fallbacks++;
      if (onPrimary == null) {
        // No readable ink on it: the pair falls back together.
        primary = null;
        fallbacks++;
      }
    } else if (role('onPrimary') != null) {
      fallbacks++;
    }
    final effective = primary ?? base.colorScheme.primary;

    final secondary = keep('secondary', (c) => _c(c, card) >= uiMin);
    final soft = keep('primarySoft', (c) => _c(text, c) >= textMin);
    final background = keep(
      'background',
      (c) =>
          _c(text, c) >= textMin &&
          _c(muted, c) >= textMin &&
          _c(effective, c) >= pMin,
    );
    final appBar = keep(
      'appBar',
      (c) => _c(text, c) >= textMin && _c(muted, c) >= textMin,
    );
    final tabBar = keep(
      'tabBar',
      (c) => _c(muted, c) >= textMin && _c(effective, c) >= uiMin,
    );
    final progress = keep(
      'progress',
      (c) => _c(c, background ?? page) >= uiMin,
    );
    var badge = keep('badge', (c) => _c(c, card) >= uiMin);
    Color? onBadge;
    if (badge != null) {
      final sent = role('onBadge');
      onBadge = [
        ?sent,
        Colors.white,
        text,
      ].where((c) => _c(c, badge!) >= textMin).firstOrNull;
      if (sent != null && onBadge != sent) fallbacks++;
      if (onBadge == null) {
        badge = null;
        fallbacks++;
      }
    }
    final illustration = keep('illustration', (c) => _c(c, card) >= uiMin);
    return PackColors(
      primary: primary,
      onPrimary: primary == null ? null : onPrimary,
      secondary: secondary,
      primarySoft: soft,
      background: background,
      appBar: appBar,
      tabBar: tabBar,
      progress: progress,
      badge: badge,
      onBadge: badge == null ? null : onBadge,
      illustration: illustration,
      fallbacks: fallbacks,
    );
  }

  /// [brand] with the pack's brand roles for [brightness] (the other mode
  /// untouched). The brand key — logos, motion, the brand mark — stays.
  static AppBrand packBrand(
    AppBrand brand,
    PackColors c,
    Brightness brightness,
  ) {
    if (!c.touchesBrand) return brand;
    final dark = brightness == Brightness.dark;
    Map<int, Color> scale(Map<int, Color> s, int step) =>
        c.secondary == null ? s : {...s, step: c.secondary!};
    return AppBrand(
      key: brand.key,
      nameEn: brand.nameEn,
      nameAr: brand.nameAr,
      brandColor: !dark ? (c.primary ?? brand.brandColor) : brand.brandColor,
      brandForeground: !dark
          ? (c.onPrimary ?? brand.brandForeground)
          : brand.brandForeground,
      brandSoft: !dark ? (c.primarySoft ?? brand.brandSoft) : brand.brandSoft,
      scale: !dark ? scale(brand.scale, 600) : brand.scale,
      brandColorDark: dark
          ? (c.primary ?? brand.brandColorDark)
          : brand.brandColorDark,
      brandForegroundDark: dark
          ? (c.onPrimary ?? brand.brandForegroundDark)
          : brand.brandForegroundDark,
      scaleDark: dark
          ? scale(brand.scaleDark ?? brand.scale, 400)
          : brand.scaleDark,
      logoLight: brand.logoLight,
      logoDark: brand.logoDark,
      mark: brand.mark,
    );
  }

  /// The app theme for [brightness] with [pack] applied over [brand]'s.
  /// [highContrast]: the colour roles are skipped (the accessibility theme
  /// keeps its stronger tokens); the decor still applies.
  static ThemeData theme(
    SeasonalTheme pack,
    AppBrand brand,
    Brightness brightness, {
    double fontScale = 1,
    bool highContrast = false,
  }) {
    final base = ThemeFactory.resolve(
      brand,
      brightness,
      fontScale: fontScale,
      highContrast: highContrast,
    );
    final raw = brightness == Brightness.dark ? pack.dark : pack.light;
    final colors = highContrast ? const PackColors() : validate(raw, base);
    final built = ThemeFactory.resolve(
      packBrand(brand, colors, brightness),
      brightness,
      fontScale: fontScale,
      highContrast: highContrast,
    );
    final dark = brightness == Brightness.dark;
    String? slot(String k) => pack.decor[k]?.forMode(dark: dark);
    final decor = ThemePackDecor(
      packId: pack.id,
      brandScheme: base.colorScheme,
      appBar: colors.appBar,
      tabBar: colors.tabBar,
      illustration: colors.illustration,
      slots: {
        for (final k in pack.decor.keys)
          if (slot(k) != null) k: slot(k)!,
      },
      tabIcons: {
        for (final e in pack.tabIcons.entries)
          if (e.value.forMode(dark: dark) != null)
            e.key: e.value.forMode(dark: dark)!,
      },
      fallbackRoles: colors.fallbacks,
    );
    return built.copyWith(
      scaffoldBackgroundColor:
          colors.background ?? built.scaffoldBackgroundColor,
      progressIndicatorTheme: colors.progress == null
          ? null
          : built.progressIndicatorTheme.copyWith(color: colors.progress),
      badgeTheme: colors.badge == null
          ? null
          : built.badgeTheme.copyWith(
              backgroundColor: colors.badge,
              textColor: colors.onBadge,
            ),
      extensions: [...built.extensions.values, decor],
    );
  }
}

/// The pack's decor for one mode, read by the slot widgets
/// (lib/shared/remote/pack_decor.dart). Absent from the theme without a
/// pack — every slot then draws exactly today's widget.
@immutable
final class ThemePackDecor extends ThemeExtension<ThemePackDecor> {
  const ThemePackDecor({
    required this.packId,
    required this.brandScheme,
    this.appBar,
    this.tabBar,
    this.illustration,
    this.slots = const {},
    this.tabIcons = const {},
    this.fallbackRoles = 0,
  });

  final String packId;

  /// The brand's own (un-packed) scheme: the brand-mark tint and the
  /// places where the brand red means "destructive".
  final ColorScheme brandScheme;
  final Color? appBar;
  final Color? tabBar;
  final Color? illustration;

  /// Slot name → image URL for this mode.
  final Map<String, String> slots;

  /// Tab key → image URL for this mode.
  final Map<String, String> tabIcons;
  final int fallbackRoles;

  static ThemePackDecor? of(BuildContext context) =>
      Theme.of(context).extension<ThemePackDecor>();

  @override
  ThemePackDecor copyWith({String? packId}) => ThemePackDecor(
    packId: packId ?? this.packId,
    brandScheme: brandScheme,
    appBar: appBar,
    tabBar: tabBar,
    illustration: illustration,
    slots: slots,
    tabIcons: tabIcons,
    fallbackRoles: fallbackRoles,
  );

  @override
  ThemePackDecor lerp(covariant ThemePackDecor? other, double t) =>
      t < .5 || other == null ? this : other;
}

/// The brand ink that keeps its meaning under a pack: the brand red as
/// "destructive" (sign out, delete) and the brand mark tint.
Color brandInkUnpacked(BuildContext context) {
  final scheme =
      ThemePackDecor.of(context)?.brandScheme ?? Theme.of(context).colorScheme;
  return brandInkOf(scheme);
}
