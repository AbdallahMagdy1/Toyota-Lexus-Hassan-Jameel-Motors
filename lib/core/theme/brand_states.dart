import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// Brand-aware state rules shared by the tab bar, the iPad sidebar, the mini
/// rail and the theme (WCAG 2.2 SC 1.4.11: 3:1 for state indicators).
///
/// Toyota marks the active tab with HUE (red vs grey). Lexus is achromatic —
/// ink #111212 in light, champagne #D9D3C7 in dark — so its active tab can
/// only differ by lightness, and the board's 7–14 % grey tint behind it is
/// ~1.2:1 against the glass bar. For such brands the active item also gets a
/// 1.5 px edge in the active colour, which clears 3:1 against the bar.
abstract final class BrandStates {
  /// The dark surface brand colours must stay legible on (mockup --surface).
  static const darkSurface = Color(0xFF1F232A);

  /// WCAG relative-luminance contrast ratio of [a] against [b] (opaque).
  static double contrast(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
  }

  /// True when [c] has (almost) no hue, so it can mark state only by
  /// lightness (Lexus ink / champagne; not Toyota red).
  static bool isAchromatic(Color c) => HSVColor.fromColor(c).saturation < 0.2;

  /// The edge an ACTIVE tab / rail / sidebar item draws around its tint, or
  /// null when the brand colour already carries the state (chromatic brands
  /// keep the board's plain tint).
  static BorderSide? activeEdge(Color active) =>
      isAchromatic(active) ? BorderSide(color: active, width: 1.5) : null;

  /// Whether a dashboard dark-mode brand colour is usable as the dark
  /// primary: it must reach 3:1 against the dark surface (tabs, icons,
  /// badges, buttons). Lexus' dashboard grey #5E6562 is 2.8:1, so the app
  /// keeps the owner-approved champagne instead (DECISIONS: Lexus = black,
  /// champagne on dark).
  static bool legibleOnDark(Color c) => contrast(c, darkSurface) >= 3;

  /// Tint for the bundled brand roundel (`assets/logos/*-ico.png`). The
  /// Lexus "L" is an ink (#231F20) silhouette, ~1.1:1 on a dark surface, so
  /// there it is drawn white (mockup `.dark`: brightness(0) invert(1)).
  /// Toyota's red roundel keeps its own colours (null = untinted).
  static Color? markTint(String brandKey, {required bool onDark}) =>
      brandKey == 'lexus' && onDark ? const Color(0xFFFFFFFF) : null;

  /// The emblem over a dark photo/gradient HERO (home header, its loading
  /// skeleton, onboarding): white for every brand — boards Main,
  /// State_Loading, State_NoCar (`filter: brightness(0) invert(1)`).
  static const Color heroMarkTint = Color(0xFFFFFFFF);
}
