import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart' show MediaInk;

/// The colours of the full-page brand stage behind the onboarding and the
/// «الجديد في هذا التحديث» page.
///
/// Owner rule 2026-10-31: a light board is light all through, a dark board
/// dark all through (boards Onboarding / Welcome and their dark twins). The
/// stage follows the theme: the page surface with ink text in the light
/// theme; the near-black media stage with white text in the dark theme.
@immutable
final class StageInk {
  const StageInk._({
    required this.light,
    required this.bg,
    required this.bgTop,
    required this.fg,
    required this.muted,
    required this.soft,
    required this.tile,
    required this.buttonBg,
    required this.buttonFg,
    required this.buttonSide,
    required this.scrim,
  });

  /// The light theme's stage.
  final bool light;

  /// The page behind everything, and the top of its gradient.
  final Color bg, bgTop;

  /// Text and icons, the secondary text, hairlines / faint marks.
  final Color fg, muted, soft;

  /// A glyph tile.
  final Color tile;

  /// The page's one solid button (white on the dark stage, the surface
  /// with a hairline on the light one).
  final Color buttonBg, buttonFg;
  final BorderSide buttonSide;

  /// The shade laid over a photo so the copy stays legible.
  final Color scrim;

  static StageInk of(BuildContext context) {
    final theme = Theme.of(context);
    if (theme.brightness == Brightness.dark) return dark;
    final s = theme.colorScheme;
    return StageInk._(
      light: true,
      bg: s.surface,
      bgTop: s.surface,
      fg: s.onSurface,
      muted: s.onSurfaceVariant,
      soft: s.outlineVariant,
      tile: s.surfaceContainerHighest,
      buttonBg: s.surface,
      buttonFg: s.onSurface,
      buttonSide: BorderSide(color: s.outlineVariant),
      scrim: s.surface,
    );
  }

  static const dark = StageInk._(
    light: false,
    bg: MediaInk.stage,
    bgTop: MediaInk.stageTop,
    fg: MediaInk.onMedia,
    muted: MediaInk.onMediaMuted,
    soft: MediaInk.onMediaSoft,
    tile: MediaInk.tile,
    buttonBg: MediaInk.onMedia,
    buttonFg: MediaInk.inkOnLightChip,
    buttonSide: BorderSide.none,
    scrim: MediaInk.scrim,
  );
}
