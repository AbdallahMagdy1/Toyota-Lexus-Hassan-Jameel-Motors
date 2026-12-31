import 'package:flutter/painting.dart';

/// Colours that are DATA, not theme (backlog r31 #77): they name a real
/// thing and must look the same in light and dark — package tiers, window
/// film shades and the drawn scene behind them, third-party brand marks.
/// The one place these literals live; exempt from the colour ratchet.
abstract final class DataColors {
  // ── Protection grade shields (TierBadge): the metal the package NAME
  //    states. 4-stop sweep (highlight, body, sheen band, shade) + the
  //    engraved emblem ink. Gold reads GOLD, not champagne (owner 2026-11-07).
  static const metalSteel = [
    Color(0xFFF3F5F8), Color(0xFFB4BCC6), Color(0xFFE2E6EB), Color(0xFF7E8894),
  ];
  static const metalSteelInk = Color(0xFF4F5864);
  static const metalBronze = [
    Color(0xFFF6D8BC), Color(0xFFC0814F), Color(0xFFE9B88C), Color(0xFF7E4A24),
  ];
  static const metalBronzeInk = Color(0xFF5A3014);
  static const metalSilver = [
    Color(0xFFFFFFFF), Color(0xFFC2C8D0), Color(0xFFF0F2F5), Color(0xFF858F9B),
  ];
  static const metalSilverInk = Color(0xFF555E6A);
  static const metalGold = [
    Color(0xFFFFF0B3), Color(0xFFE0AC2E), Color(0xFFF8D96E), Color(0xFF9C6A0E),
  ];
  static const metalGoldInk = Color(0xFF6E4A06);
  static const metalPlatinum = [
    Color(0xFFFBFCFE), Color(0xFFB3BDCA), Color(0xFFFFFFFF), Color(0xFF6F7C8C),
  ];
  static const metalPlatinumInk = Color(0xFF3F4A58);
  static const metalDiamond = [
    Color(0xFFEAF8FF), Color(0xFF76BFEA), Color(0xFFD5EFFF), Color(0xFF2F77AA),
  ];
  static const metalDiamondInk = Color(0xFF15507A);
  static const metalSheen = Color(0x73FFFFFF);
  static const metalBevel = Color(0x99FFFFFF);
  static const metalShadow = Color(0x4013161B);

  // ── Protection package tiers (metal finishes) ──
  static const tierBasic = [
    Color(0xFFF5F6F8),
    Color(0xFFC4C9D0),
    Color(0xFFEEF0F3),
    Color(0xFFA7AEB8),
  ];
  static const tierGold = [
    Color(0xFFF7EED6),
    Color(0xFFCDB37C),
    Color(0xFFF2E6C6),
    Color(0xFFAE8F4E),
  ];
  static const tierPlatinum = [
    Color(0xFFFBFCFD),
    Color(0xFFAEB7C2),
    Color(0xFFFFFFFF),
    Color(0xFF7F8996),
  ];
  static const tierDiamond = [
    Color(0xFFEAF6FF),
    Color(0xFF8DB9DA),
    Color(0xFFEAF6FF),
    Color(0xFF6E9CC0),
  ];

  /// The tier's single swatch (1 silver, 2 gold, 3 platinum, 4 diamond).
  static const tierSilverSwatch = Color(0xFFB9BFC7);
  static const tierGoldSwatch = Color(0xFFC9AE72);
  static const tierPlatinumSwatch = Color(0xFF98A2AE);
  static const tierDiamondSwatch = Color(0xFF8DB9DA);

  /// The coin's edge, drop shadow and inner ring.
  static const coinEdge = Color(0x2413161B);
  static const coinShadow = Color(0x1F13161B);
  static const coinRing = Color(0x8CFFFFFF);

  /// The tier card's resting / selected shadow ink.
  static const tierShadowSoft = Color(0x0D13161B);
  static const tierShadowLifted = Color(0x1413161B);

  /// Ink on a metal tier card (always light metal).
  static const tierInk = Color(0xFF13161B);

  // ── Window-film preview scene (tint_screen) ──
  static const sky = [Color(0xFF7FB0DC), Color(0xFFE4ECF2)];
  static const sunGlow = [Color(0xFFFFFFF4), Color(0x00FFF6D0)];
  static const sand = [Color(0xFFDCC59B), Color(0xFFB99A68)];
  static const road = Color(0xFF4A4E55);
  static const roadDash = Color(0xFFF2F2F2);
  static const filmShade = Color(0xFF0A0C0E);
  static const filmFrame = Color(0xFF15171B);
  static const sceneBands = [
    Color(0xFF8FB6DA),
    Color(0xFFDCE6EE),
    Color(0xFFD8C6A4),
    Color(0xFFC9B48E),
    Color(0xFF50545B),
    Color(0xFF3C4046),
  ];
  static const glassGlare = [
    Color(0x6BFFFFFF),
    Color(0x00FFFFFF),
    Color(0x00FFFFFF),
    Color(0x24FFFFFF),
  ];

  // ── The drawn top-down car (protection zones): always a light car ──
  static const carBody = Color(0xFFFFFFFF);
  static const carBody2 = Color(0xFFF2F3F5);
  static const carInk = Color(0xFF13161B);
  static const carTyre = Color(0xFF1B1D21);
  static const carTintedGlass = Color(0xFF1B1E23);

  /// The protection hero's film-art gradient.
  static const filmArt = [Color(0xFF2B2E33), Color(0xFF0E0F12), Color(0xFF3A3D42)];

  // ── Physical objects ──
  /// A Saudi number plate (always white).
  static const plate = Color(0xFFFFFFFF);

  /// The drawn sedan's ground shadow.
  static const carShadowTone = Color(0xFF111316);
  static const carGroundShadow = [Color(0x73000000), Color(0x00000000)];

  /// «كل الألوان»: a sweep of common car paints.
  static const paintSweep = [
    Color(0xFFC9CCD0),
    Color(0xFF1C1D20),
    Color(0xFF7A1418),
    Color(0xFF2E5A8C),
    Color(0xFFF2F1EC),
    Color(0xFFC9CCD0),
  ];

  /// A bank's logo plate (always white) and its initials.
  static const bankPlate = Color(0xFFFFFFFF);
  static const bankInitials = Color(0xFF3A3F47);

  // ── OS surfaces outside the app theme ──
  /// The Android notification small-icon tint per brand (Toyota red /
  /// Lexus ink) — the system draws it, the app theme does not apply.
  static const notifToyota = Color(0xFFEB0A1E);
  static const notifLexus = Color(0xFF111212);

  // ── Third-party marks ──
  /// Apple Pay / Sign in with Apple buttons (Apple's black + white).
  static const appleBlack = Color(0xFF000000);
  static const appleWhite = Color(0xFFFFFFFF);

  /// WhatsApp's glyph on its green.
  static const whatsAppGlyph = Color(0xFFFFFFFF);

  static const whatsApp = Color(0xFF25D366);

  // ── Lexus benefits band (a fixed dark strip in both themes) ──
  static const lexusBand = Color(0xEB141516);

  /// Board `.lexus .bf` (car card benefit band): champagne-grey band with
  /// ink text in light mode, near-black band with champagne text in dark.
  static const lexusBandLight = Color(0xFFEFECE6);
  static const lexusBandInkLight = Color(0xFF111212);
  static const lexusBandDark = Color(0xFF16171A);
  static const lexusBandInk = Color(0xFFF3F0EA);
  static const lexusBandAccent = Color(0xFFD9D3C7);
  static const lexusTileLight = Color(0xFF141516);
  static const lexusChipLight = Color(0xFFF2F1EE);
  static const lexusChipInkDark = Color(0xFFE9E5DD);
}
