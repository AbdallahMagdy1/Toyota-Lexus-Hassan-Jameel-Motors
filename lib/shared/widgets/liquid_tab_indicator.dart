import 'package:flutter/material.dart';

import '../motion/motion_tokens.dart';
import '../../core/design/tokens.dart';

/// MOTION_V49 #3 — the tab-bar indicator (calm revision: a plain glide).
///
/// A fixed-size pill glides between [count] equal slots over `base`
/// (280 ms Toyota / 340 ms Lexus) on `ease.standard`. No squash, stretch or
/// press pop, and no haptic (tabs are navigation, not a commit). Direction
/// follows reading order (slot 0 at the start edge). A new tap mid-glide
/// retargets from where the pill is, so it is always interruptible.
/// Reduced motion: the pill jumps to the new tab.
final class LiquidTabIndicator extends StatelessWidget {
  const LiquidTabIndicator({
    super.key,
    required this.index,
    required this.count,
    required this.color,
    this.inset = 6,
  });

  /// Selected slot; `-1` hides the pill (no tab is current).
  final int index;
  final int count;
  final Color color;
  final double inset;

  @override
  Widget build(BuildContext context) {
    if (index < 0 || count == 0) return const SizedBox.shrink();
    final m = MotionTheme.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final slot = box.maxWidth / count;
        return Stack(
          children: [
            AnimatedPositionedDirectional(
              duration: m.base,
              curve: m.standard,
              start: index * slot + inset,
              width: slot - inset * 2,
              top: inset,
              bottom: inset,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: Corners.pill,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// MOTION_V49 #3 — a tab's icon and label colour crossfade over `quick`
/// (160 ms Toyota / 200 ms Lexus) on `ease.standard`. Reduced motion: the
/// colour changes at once.
final class TabColorFade extends StatelessWidget {
  const TabColorFade({super.key, required this.color, required this.builder});

  final Color color;
  final Widget Function(BuildContext context, Color color) builder;

  @override
  Widget build(BuildContext context) {
    final m = MotionTheme.of(context);
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: color),
      duration: m.quick,
      curve: m.standard,
      builder: (context, c, _) => builder(context, c ?? color),
    );
  }
}
