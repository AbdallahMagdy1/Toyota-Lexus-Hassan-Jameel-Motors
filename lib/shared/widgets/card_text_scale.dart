import 'package:flutter/widgets.dart';

/// The largest system text scale a rail card follows. Backlog r31 #40:
/// the cards follow the system size up to the largest AX size (2×) like
/// the rest of the app — titles wrap and the cards grow (swept at 2× on a
/// 375 pt phone in test/a11y/text_scale_sweep_test.dart); only beyond 2×
/// does it hold.
const kCardMaxTextScale = 2.0;

/// Caps the text scale of a rail card's subtree at [maxScaleFactor]
/// (smaller system settings pass through unchanged).
final class CardTextScale extends StatelessWidget {
  const CardTextScale({
    super.key,
    required this.child,
    this.maxScaleFactor = kCardMaxTextScale,
  });

  final Widget child;
  final double maxScaleFactor;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: maxScaleFactor,
    child: child,
  );
}
