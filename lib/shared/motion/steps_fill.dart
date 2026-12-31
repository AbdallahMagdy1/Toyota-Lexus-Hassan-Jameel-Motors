import 'package:flutter/material.dart';

import '../../core/utils/motion.dart';
import '../../core/design/tokens.dart';

/// A segmented step rail (one bar per stage) whose fill sweeps from the
/// start edge up to the current stage — MOTION.md #8. Used by the service
/// tracking rail, the home work-order card and the finance request tracker.
///
/// Fills from empty when first shown and from the previous stage when
/// [filled] changes; 450 ms easeOutCubic. RTL-safe: the fill grows from the
/// reading-start edge. Under Reduce Motion the rail is filled instantly.
/// The end state is the plain segmented bar — nothing is motion-only.
final class StepsFill extends StatelessWidget {
  const StepsFill({
    super.key,
    required this.count,
    required this.filled,
    required this.colorOf,
    required this.trackColor,
    this.height = 4,
    this.gap = 4,
  });

  /// Number of segments.
  final int count;

  /// How many segments (from the start) are filled, 0..[count].
  final int filled;

  /// Fill colour of segment `i` (done vs current vs error…).
  final Color Function(int i) colorOf;

  /// Colour of the unfilled track.
  final Color trackColor;

  /// Bar thickness, in logical pixels.
  final double height;

  /// Space between segments, in logical pixels.
  final double gap;

  @override
  Widget build(BuildContext context) {
    final radius = Corners.pill;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: filled.clamp(0, count).toDouble()),
      duration: context.motion(const Duration(milliseconds: 450)),
      curve: Curves.easeOutCubic,
      builder: (context, p, _) => Row(
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) SizedBox(width: gap),
            Expanded(
              child: Container(
                height: height,
                decoration: BoxDecoration(
                  color: trackColor,
                  borderRadius: radius,
                ),
                alignment: AlignmentDirectional.centerStart,
                child: FractionallySizedBox(
                  widthFactor: (p - i).clamp(0.0, 1.0),
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colorOf(i),
                      borderRadius: radius,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
