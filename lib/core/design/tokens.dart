import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

/// Design tokens shared by every screen (plan Phase 1). Values match the
/// approved mockup. These are the ONE source of truth the consistency gate
/// (test/policy/consistency_gate_test.dart) points new code at: radii,
/// type sizes, icon sizes, control heights and spacing are named here, not
/// written as literals in feature code.

/// Spacing scale (4-pt grid). Call sites scale with `context.rs(Space.l)`.
abstract final class Space {
  static const double xxs = 2,
      xs = 4,
      s = 8,
      m = 12,
      l = 16,
      xl = 20,
      xxl = 24,
      xxxl = 32,
      page = 16;
}

/// Corner radii by HIERARCHY: an outer surface is always rounder than what
/// sits inside it (sheet > card > tile > media > control > thumb > badge),
/// so a photo inside a card never out-rounds the card. Pills and circles
/// use [pill].
abstract final class Radii {
  static const double sheet = 26,
      card = 20,
      tile = 16,
      media = 14,
      control = 12,
      thumb = 10,
      badge = 8,
      hairline = 4,
      pill = 999;
}

/// Ready-made [BorderRadius] values for the [Radii] hierarchy — use these
/// instead of `BorderRadius.circular(<literal>)`.
abstract final class Corners {
  static const BorderRadius sheet = BorderRadius.all(
    Radius.circular(Radii.sheet),
  );
  static const BorderRadius card = BorderRadius.all(
    Radius.circular(Radii.card),
  );
  static const BorderRadius tile = BorderRadius.all(
    Radius.circular(Radii.tile),
  );
  static const BorderRadius media = BorderRadius.all(
    Radius.circular(Radii.media),
  );
  static const BorderRadius control = BorderRadius.all(
    Radius.circular(Radii.control),
  );
  static const BorderRadius thumb = BorderRadius.all(
    Radius.circular(Radii.thumb),
  );
  static const BorderRadius badge = BorderRadius.all(
    Radius.circular(Radii.badge),
  );
  static const BorderRadius pill = BorderRadius.all(
    Radius.circular(Radii.pill),
  );

  /// Radius [r] scaled by [scale] (`Corners.scaled(Radii.card, context.uiScale)`).
  static BorderRadius scaled(double r, double scale) =>
      BorderRadius.all(Radius.circular(r * scale));
}

/// Icon sizes: four steps only. 16 inline (inside text and chips), 20 list
/// rows and buttons, 24 app bar and primary actions, 40 empty-state and
/// media-fallback glyphs.
abstract final class IconSizes {
  static const double s = 16, m = 20, l = 24, xl = 40;
}

/// Type scale: design sizes at the 390-pt board; call sites pass them
/// through `context.rf(...)`. Prices use [price] / [priceLarge] and are
/// never truncated.
abstract final class TypeScale {
  static const double micro = 10,
      caption = 11,
      small = 12,
      label = 13,
      body = 14,
      bodyLarge = 15,
      subtitle = 16,
      title = 17,
      headline = 20,
      display = 22,
      hero = 28,
      // The button role (owner 11-02): every button label, one size.
      button = 15,
      price = 15,
      priceLarge = 22;
}

abstract final class TapTarget {
  /// Apple HIG / Material minimum.
  static const double min = 44;
}

/// Control heights: every chip, button and row of a kind is the same
/// height, and none is below [TapTarget.min] as a tap target (a visually
/// smaller chip keeps a 44-pt hit area).
abstract final class ControlHeights {
  static const double chip = 36,
      buttonSmall = 44,
      button = 52,
      field = 52,
      listRow = 56,
      listRowCompact = 48,
      listRowTall = 72;
}

/// Readable line length on wide screens (iPad, Fold, Duo spanned): long
/// text and single-column forms never stretch past these.
abstract final class ReadableWidth {
  /// Article and long-form body text (about 70 characters a line).
  static const double text = 680;

  /// A single-column form, list or sheet body.
  static const double form = 640;

  /// A phone-like content column centred on a tablet.
  static const double column = 480;
}

/// Card text rules: titles clamp (ellipsis is safe — the full title is on
/// the detail and in Semantics); prices, amounts and dates NEVER clamp.
abstract final class CardText {
  static const int titleLines = 2, subtitleLines = 2, metaLines = 1;
}

/// Motion: 150–350 ms, springy but never slow; respect reduce-motion at call sites.
abstract final class Motion {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration base = Duration(milliseconds: 220);
  static const Duration slow = Duration(milliseconds: 350);
  static const Duration staggerStep = Duration(milliseconds: 40);
  static const Curve standard = Curves.easeOutCubic;
  static const Curve emphasized = Cubic(.2, .9, .25, 1);

  /// Lexus runs the same moments 15% slower.
  static Duration forBrand(Duration d, {required bool lexus}) =>
      lexus ? d * 1.15 : d;
}
