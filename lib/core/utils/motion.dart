import 'package:flutter/widgets.dart';

/// Reduce-motion support (WCAG 2.3.3): when the OS asks for less motion,
/// every implicit animation runs at zero duration — the end state is the
/// same, only the movement is skipped.
extension Motion on BuildContext {
  /// Whether the user turned on Reduce Motion / Remove animations.
  bool get reduceMotion => MediaQuery.disableAnimationsOf(this);

  /// [d], or [Duration.zero] under reduced motion.
  Duration motion(Duration d) => reduceMotion ? Duration.zero : d;
}
