import 'package:flutter/material.dart';

import '../remote_config/remote_config.dart';
import 'brand_states.dart';

/// The seasonal theme (docs/REMOTE_CONFIG_SPEC.md §3.3) as a ThemeExtension
/// laid OVER the design tokens: it never replaces a token, it only adds the
/// accent roles the seasonal slots read (header artwork strip, greeting,
/// logo badge). Present in the theme only while a theme is active.
///
/// Its colours are DATA from the control panel (like DataColors), checked
/// here against the live theme's own surfaces: a role that fails contrast
/// gets the brand token instead.
@immutable
final class SeasonalOverlay extends ThemeExtension<SeasonalOverlay> {
  const SeasonalOverlay({
    required this.themeId,
    required this.accent,
    required this.onAccent,
    required this.accentText,
    required this.accentSoft,
    this.artworkUrl,
    this.badgeUrl,
    this.badgeAlt,
    this.greeting,
    this.fallbackRoles = 0,
  });

  final String themeId;

  /// UI accent (bar, badge ring): ≥ 3:1 on the page and the card.
  final Color accent;

  /// Text / icons on [accent]: ≥ 4.5:1 against it.
  final Color onAccent;

  /// Accent text on the page (the greeting): ≥ 4.5:1 on the page and card.
  final Color accentText;

  /// The tint behind the greeting: the theme's text reads ≥ 4.5:1 on it.
  final Color accentSoft;
  final String? artworkUrl;
  final String? badgeUrl;
  final LocalText? badgeAlt;
  final LocalText? greeting;

  /// How many roles fell back to the brand token (telemetry).
  final int fallbackRoles;

  static const textMin = 4.5;
  static const uiMin = 3.0;

  static SeasonalOverlay? of(BuildContext context) =>
      Theme.of(context).extension<SeasonalOverlay>();

  /// Builds the overlay for [theme] on [base] (the brand theme of the
  /// current brightness), validating every server colour.
  static SeasonalOverlay resolve(
    SeasonalTheme theme,
    ThemeData base, {
    required String brand,
    required String lang,
  }) {
    final dark = base.brightness == Brightness.dark;
    final raw = dark ? theme.dark : theme.light;
    final r = validateColors(
      raw,
      page: base.scaffoldBackgroundColor,
      card: base.colorScheme.surface,
      text: base.colorScheme.onSurface,
      brand: base.colorScheme.primary,
      onBrand: base.colorScheme.onPrimary,
    );
    return SeasonalOverlay(
      themeId: theme.id,
      accent: r.accent,
      onAccent: r.onAccent,
      accentText: r.accentText,
      accentSoft: r.accentSoft,
      artworkUrl: theme.artworkFor(brand: brand, lang: lang, dark: dark),
      badgeUrl: theme.badgeUrl,
      badgeAlt: theme.badgeAlt,
      greeting: theme.greeting,
      fallbackRoles: r.fallbacks,
    );
  }

  /// The contrast rules of §3.3 as a pure function: server roles that pass,
  /// brand tokens for those that don't (accent / onAccent fall back as a
  /// pair).
  static ({
    Color accent,
    Color onAccent,
    Color accentText,
    Color accentSoft,
    int fallbacks,
  })
  validateColors(
    SeasonalColors raw, {
    required Color page,
    required Color card,
    required Color text,
    required Color brand,
    required Color onBrand,
  }) {
    double c(Color a, Color b) => BrandStates.contrast(a, b);
    Color? role(String k) => raw[k] == null ? null : Color(raw[k]!);
    var fallbacks = 0;

    final a = role('accent'), oa = role('onAccent');
    final pairOk =
        a != null &&
        oa != null &&
        c(a, page) >= uiMin &&
        c(a, card) >= uiMin &&
        c(oa, a) >= textMin;
    if (!pairOk && (a != null || oa != null)) fallbacks += 2;

    final at = role('accentText');
    final textOk =
        at != null && c(at, page) >= textMin && c(at, card) >= textMin;
    if (!textOk && at != null) fallbacks++;
    // The brand ink for text: the brand when it reads as text, else ink.
    final brandText = c(brand, page) >= textMin && c(brand, card) >= textMin
        ? brand
        : text;

    final soft = role('accentSoft');
    final softOk = soft != null && c(text, soft) >= textMin;
    if (!softOk && soft != null) fallbacks++;

    return (
      accent: pairOk ? a : brand,
      onAccent: pairOk ? oa : onBrand,
      accentText: textOk ? at : brandText,
      accentSoft: softOk
          ? soft
          : Color.alphaBlend(brand.withValues(alpha: .08), page),
      fallbacks: fallbacks,
    );
  }

  @override
  SeasonalOverlay copyWith({String? artworkUrl}) => SeasonalOverlay(
    themeId: themeId,
    accent: accent,
    onAccent: onAccent,
    accentText: accentText,
    accentSoft: accentSoft,
    artworkUrl: artworkUrl ?? this.artworkUrl,
    badgeUrl: badgeUrl,
    badgeAlt: badgeAlt,
    greeting: greeting,
    fallbackRoles: fallbackRoles,
  );

  @override
  SeasonalOverlay lerp(covariant SeasonalOverlay? other, double t) {
    if (other == null) return this;
    return SeasonalOverlay(
      themeId: t < .5 ? themeId : other.themeId,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      accentText: Color.lerp(accentText, other.accentText, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      artworkUrl: t < .5 ? artworkUrl : other.artworkUrl,
      badgeUrl: t < .5 ? badgeUrl : other.badgeUrl,
      badgeAlt: t < .5 ? badgeAlt : other.badgeAlt,
      greeting: t < .5 ? greeting : other.greeting,
      fallbackRoles: t < .5 ? fallbackRoles : other.fallbackRoles,
    );
  }
}
