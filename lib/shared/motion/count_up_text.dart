import 'package:flutter/material.dart';

import '../../core/utils/motion.dart';
import '../../features/home/presentation/widgets/home_bits.dart'
    show formatPrice;

/// Builds the visible text for one frame of a [CountUpText].
typedef CountUpBuilder = Widget Function(BuildContext context, double value);

/// A number that counts from its previous value to [value] when a user
/// action changes it (cart total after a coupon, monthly payment after the
/// down-payment slider…) — MOTION.md #5.
///
/// The first build shows [value] as-is (nothing counts up from zero on
/// screen open); every later change animates from wherever the number is
/// now, so rapid changes (a slider drag) retarget smoothly. Intermediate
/// frames are rounded to whole units; the final frame is exactly [value].
///
/// Decoration only: no haptic (the commit that changed the value already
/// fired one), and under Reduce Motion the final value renders immediately.
final class CountUpText extends StatelessWidget {
  const CountUpText({
    super.key,
    required this.value,
    this.builder,
    this.style,
    this.duration = const Duration(milliseconds: 450),
  });

  /// The committed value — what the text settles on.
  final double value;

  /// Renders one frame (e.g. a `PriceText` with the riyal glyph). Defaults
  /// to a plain [Text] formatted with [formatPrice].
  final CountUpBuilder? builder;

  /// Style for the default [Text]; ignored when [builder] is set.
  final TextStyle? style;

  /// The count's length before reduce-motion scaling (MOTION.md: long).
  final Duration duration;

  Widget _frame(BuildContext context, double v) =>
      builder?.call(context, v) ?? Text(formatPrice(v), style: style);

  @override
  Widget build(BuildContext context) {
    if (context.reduceMotion) return _frame(context, value);
    return TweenAnimationBuilder<double>(
      // begin == end: no count on first build; later builds animate from
      // the current in-flight value to the new end.
      tween: Tween(begin: value, end: value),
      duration: context.motion(duration),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) =>
          _frame(context, v == value ? value : v.roundToDouble()),
    );
  }
}
