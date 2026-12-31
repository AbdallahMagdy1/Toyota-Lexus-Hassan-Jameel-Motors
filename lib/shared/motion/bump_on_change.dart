import 'package:flutter/material.dart';

import '../../core/utils/motion.dart';

/// One scale pulse (1 → [scale] → 1) on [child] each time [value]
/// increases — the cart badge after add-to-cart (MOTION.md #6) and the
/// favourite heart when it fills (#10, value 0 → 1).
///
/// Decreases and the first build never pulse. No haptic here: the commit
/// that changed [value] fires its own. Under Reduce Motion the new value
/// simply appears, with no pulse.
final class BumpOnChange extends StatefulWidget {
  const BumpOnChange({
    super.key,
    required this.value,
    required this.child,
    this.scale = 1.25,
    this.duration = const Duration(milliseconds: 240),
  });

  /// The watched number; a rise triggers one pulse.
  final num value;

  /// Peak scale of the pulse.
  final double scale;

  /// Whole pulse length (up and back) before reduce-motion scaling.
  final Duration duration;

  final Widget child;

  @override
  State<BumpOnChange> createState() => _BumpOnChangeState();
}

final class _BumpOnChangeState extends State<BumpOnChange>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: widget.scale,
      ).chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 1,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: widget.scale,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeInCubic)),
      weight: 1,
    ),
  ]).animate(_c);

  @override
  void didUpdateWidget(BumpOnChange oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value > oldWidget.value && !context.reduceMotion) {
      _c.duration = context.motion(widget.duration);
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _scale, child: widget.child);
}
