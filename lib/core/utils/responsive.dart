import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Material 3 window size classes — the ONE breakpoint vocabulary for
/// layout decisions (compact < 600 ≤ medium < 840 ≤ expanded < 1200 ≤
/// large < 1600 ≤ extraLarge). Branch on these, never on the device.
enum WindowSizeClass { compact, medium, expanded, large, extraLarge }

/// Size class for a logical width.
WindowSizeClass windowSizeClassFor(double width) => switch (width) {
      < 600 => WindowSizeClass.compact,
      < 840 => WindowSizeClass.medium,
      < 1200 => WindowSizeClass.expanded,
      < 1600 => WindowSizeClass.large,
      _ => WindowSizeClass.extraLarge,
    };

/// Ordering helpers so callers can write `sizeClass >= expanded`.
extension WindowSizeClassCompare on WindowSizeClass {
  bool operator >=(WindowSizeClass other) => index >= other.index;
  bool operator <(WindowSizeClass other) => index < other.index;
}

/// The viewport every design size was drawn at: iPhone 13/14, portrait.
const kDesignSize = Size(390, 844);

/// Text is never scaled below this (a design size already under it is
/// kept as drawn) — the floor that keeps captions legible on the smallest
/// phones.
const kMinFontSize = 10.0;

/// Spacing / radius / icon scale for a window of [size].
///
/// Both dimensions count, so a SHORT screen scales down as well as a
/// narrow one: the iPhone SE, 360dp Androids and the folded iPhone Duo
/// (wide but short) used to get full-size — or, on the Duo, enlarged —
/// chrome that filled the first screen before any content. Width weighs
/// fully; height at 60%, so tall phones aren't punished for being tall.
/// Measured on the shortest/longest side, so rotating never jumps sizes.
/// Clamped so tablets don't balloon (wide layouts also cap their columns).
double uiScaleFor(Size size) {
  if (size.isEmpty) return 1;
  final byWidth = size.shortestSide / kDesignSize.width;
  final byHeight = 1 + (size.longestSide / kDesignSize.height - 1) * 0.6;
  return math.min(byWidth, byHeight).clamp(0.8, 1.08);
}

/// Text scale for a window of [size]: follows [uiScaleFor] on a slightly
/// gentler curve — type shrinks a little less than the boxes around it.
double fontScaleFor(Size size) =>
    (1 + (uiScaleFor(size) - 1) * 0.9).clamp(0.85, 1.05);

/// [designSize] at [fontScale], never shrunk below [kMinFontSize].
double scaleFontSize(double designSize, double fontScale) {
  final scaled = designSize * fontScale;
  if (fontScale >= 1) return scaled;
  return math.max(scaled, math.min(designSize, kMinFontSize));
}

/// Short or narrow screens (iPhone SE / mini, small Androids, the folded
/// iPhone Duo) — where every row of vertical space counts.
bool isSmallScreen(Size size) => uiScaleFor(size) < 0.95;

extension Responsive on BuildContext {
  /// The window's size class (rebuilds only on size changes).
  WindowSizeClass get sizeClass => windowSizeClassFor(screenWidth);

  /// The usable width — the app root already took off any side system
  /// strip (the folded iPhone Duo's status bar, a landscape notch).
  double get screenWidth => MediaQuery.sizeOf(this).width;

  bool get isTablet => sizeClass >= WindowSizeClass.medium;

  /// Scale factor for spacing, radii and icons — see [uiScaleFor].
  double get uiScale => uiScaleFor(MediaQuery.sizeOf(this));

  /// Responsive size (spacing, radii, icon sizes).
  double rs(double v) => v * uiScale;

  /// Responsive font size — see [fontScaleFor] and [scaleFontSize].
  double rf(double v) =>
      scaleFontSize(v, fontScaleFor(MediaQuery.sizeOf(this)));

  /// Content column cap: phones fill the width, tablets center a column.
  double get maxContentWidth => isTablet ? 480 : double.infinity;

  /// Horizontal page padding that breathes on bigger screens.
  EdgeInsets get pagePadding =>
      EdgeInsets.symmetric(horizontal: rs(24), vertical: rs(16));
}
