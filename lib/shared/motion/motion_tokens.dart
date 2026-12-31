import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Per-brand motion rhythm — MOTION_V49 moment #1 (calm revision).
///
/// Toyota is clear (160 / 280 / 380 ms); Lexus is silkier and runs every
/// duration ×1.2 (200 / 340 / 450 ms), capped at 450 ms. The quiet launch
/// is the one exception (Toyota 450 ms, Lexus 600 ms). There is no spring
/// and no sweep curve: nothing bounces, overshoots or flashes.
///
/// Widgets read [MotionTheme.of] and never a raw `Duration` / `Curves.*`.
/// Under reduced motion, [MotionTheme.of] returns the same tokens with every
/// duration collapsed to zero, so the end state shows at once.
@immutable
final class MotionTheme extends ThemeExtension<MotionTheme> {
  const MotionTheme({
    required this.brandKey,
    required this.scale,
    required this.quick,
    required this.base,
    required this.emphasized,
    required this.launch,
    required this.standard,
    required this.decelerate,
  });

  /// Toyota: clear.
  static const toyota = MotionTheme(
    brandKey: 'toyota',
    scale: 1,
    quick: Duration(milliseconds: 160),
    base: Duration(milliseconds: 280),
    emphasized: Duration(milliseconds: 380),
    launch: Duration(milliseconds: 450),
    standard: Cubic(.2, .8, .2, 1),
    decelerate: Cubic(0, 0, .2, 1),
  );

  /// Lexus: ×1.2 and silkier.
  static const lexus = MotionTheme(
    brandKey: 'lexus',
    scale: 1.2,
    quick: Duration(milliseconds: 200),
    base: Duration(milliseconds: 340),
    emphasized: Duration(milliseconds: 450),
    launch: Duration(milliseconds: 600),
    standard: Cubic(.16, 1, .3, 1),
    decelerate: Cubic(0, 0, .15, 1),
  );

  /// The token set for a brand key from `AppBrand.key`. Anything that is
  /// not Lexus (Toyota, the HJ umbrella, dashboard custom keys) gets Toyota.
  static MotionTheme forBrand(String key) =>
      key.toLowerCase() == 'lexus' ? lexus : toyota;

  static const _zero = Duration.zero;

  /// The longest any timed moment may run (the launch excepted).
  static const maxMs = 450;

  final String brandKey;

  /// Multiplier for the moment-specific Toyota durations (Lexus ×1.2).
  final double scale;

  /// `duration.quick` — press, colour, small crossfades.
  final Duration quick;

  /// `duration.base` — crossfades, glides, value changes.
  final Duration base;

  /// `duration.emphasized` — screen-level, shared element.
  final Duration emphasized;

  /// Quiet launch length (Toyota 450 ms, Lexus 600 ms) — the one moment
  /// allowed past [maxMs].
  final Duration launch;

  /// `ease.standard` — glides, settles, crossfades.
  final Curve standard;

  /// `ease.decelerate` — things entering.
  final Curve decelerate;

  /// `ease.linear` — scroll-linked and drag-follow only.
  Curve get linear => Curves.linear;

  /// Whether this set was resolved under reduced motion.
  bool get reduced => base == _zero;

  /// A moment-specific Toyota duration ([ms]) scaled for this brand and
  /// capped at [maxMs] (a Toyota value is never shortened); zero under
  /// reduced motion.
  Duration ms(int ms) {
    if (reduced) return _zero;
    if (scale == 1) return Duration(milliseconds: ms);
    final scaled = (ms * scale).round();
    return Duration(milliseconds: math.max(ms, math.min(scaled, maxMs)));
  }

  /// The tokens for [context]'s brand, collapsed to zero durations when the
  /// platform asks for less motion. Falls back to Toyota when no theme
  /// extension is installed (tests, bare widgets).
  static MotionTheme of(BuildContext context) {
    final t = Theme.of(context).extension<MotionTheme>() ?? toyota;
    return MediaQuery.maybeDisableAnimationsOf(context) ?? false
        ? t._reducedCopy()
        : t;
  }

  MotionTheme _reducedCopy() => MotionTheme(
    brandKey: brandKey,
    scale: scale,
    quick: _zero,
    base: _zero,
    emphasized: _zero,
    launch: _zero,
    standard: standard,
    decelerate: decelerate,
  );

  @override
  MotionTheme copyWith({String? brandKey}) =>
      brandKey == null ? this : forBrand(brandKey);

  @override
  MotionTheme lerp(MotionTheme? other, double t) =>
      t < .5 ? this : (other ?? this);
}

/// `context.motionTokens` — shorthand for [MotionTheme.of].
extension MotionTokensX on BuildContext {
  MotionTheme get motionTokens => MotionTheme.of(this);
}
