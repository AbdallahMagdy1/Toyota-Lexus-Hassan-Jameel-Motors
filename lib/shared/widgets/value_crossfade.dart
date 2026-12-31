import 'package:flutter/material.dart';

import '../../features/home/presentation/widgets/home_bits.dart'
    show formatPrice;
import '../motion/motion_tokens.dart';

/// MOTION_V49 #13 — a calm crossfade between two values of the same slot.
///
/// When [valueKey] changes, the old child fades out and lifts [travel] px
/// while the new one fades in from [travel] px below, over `base` (280 ms
/// Toyota / 340 ms Lexus) on `ease.standard`. [direction] flips the travel
/// (−1: the old value sinks and the new one drops in from above — used for
/// a decrease). Both children share one slot (a `Stack`), so nothing jumps.
///
/// Only the incoming child is in the semantics tree, inside a live region,
/// so a screen reader announces the final value once. Reduced motion: the
/// new value shows at once. A rebuild with the same key never animates.
final class ValueCrossfade extends StatelessWidget {
  const ValueCrossfade({
    super.key,
    required this.valueKey,
    required this.child,
    this.direction = 1,
    this.alignment = AlignmentDirectional.centerStart,
    this.liveRegion = true,
  });

  /// Identity of the shown value (the value itself, a `car.id`, …).
  final Object? valueKey;
  final Widget child;

  /// 1: out up / in from below (default, an increase); −1: the reverse.
  final int direction;
  final AlignmentGeometry alignment;

  /// Whether the slot is a live region (off for labels that change with a
  /// swipe the user already sees, like the hero car name).
  final bool liveRegion;

  /// Vertical travel of the old and new value.
  static const travel = 5.0;

  @override
  Widget build(BuildContext context) {
    final m = MotionTheme.of(context);
    final current = ValueKey<Object?>(valueKey);
    final switcher = AnimatedSwitcher(
      duration: m.base,
      switchInCurve: m.standard,
      switchOutCurve: m.standard,
      layoutBuilder: (cur, previous) =>
          Stack(alignment: alignment, children: [...previous, ?cur]),
      transitionBuilder: (child, a) {
        final incoming = child.key == current;
        return ExcludeSemantics(
          excluding: !incoming,
          child: FadeTransition(
            opacity: a,
            child: AnimatedBuilder(
              animation: a,
              child: child,
              builder: (context, child) => Transform.translate(
                // Incoming: from +travel (below) to 0. Outgoing (a runs
                // 1 → 0): from 0 to −travel (lifted).
                offset: Offset(
                  0,
                  (incoming ? 1 : -1) * travel * direction * (1 - a.value),
                ),
                child: child,
              ),
            ),
          ),
        );
      },
      child: KeyedSubtree(key: current, child: child),
    );
    return Semantics(container: true, liveRegion: liveRegion, child: switcher);
  }
}

/// Builds the visible text for a [FadeNumber] value.
typedef FadeNumberBuilder = Widget Function(BuildContext context, double value);

/// MOTION_V49 #13 — a number (price, instalment, total) that crossfades to
/// its new value instead of rolling or counting.
///
/// The old value fades and lifts 5 px; the new one fades in from 5 px below
/// (reversed for a decrease), 280 ms on `ease.standard`. Figures are
/// tabular so the width stays steady. The first build shows [value] as-is.
/// The semantics value is always the final number (the outgoing text is
/// excluded) in a live region. Reduced motion: the new number at once.
/// Decoration only: the control that changed the value fires any haptic.
final class FadeNumber extends StatefulWidget {
  const FadeNumber({
    super.key,
    required this.value,
    this.builder,
    this.style,
    this.alignment = AlignmentDirectional.centerStart,
  });

  /// The committed value — what the slot shows.
  final double value;

  /// Renders the value (e.g. a `PriceText` with the riyal glyph). Defaults
  /// to a plain [Text] formatted with [formatPrice].
  final FadeNumberBuilder? builder;

  /// Style for the default [Text]; ignored when [builder] is set.
  final TextStyle? style;
  final AlignmentGeometry alignment;

  /// Tabular figures, merged into every [FadeNumber]'s text.
  static const tabular = TextStyle(
    fontFeatures: [FontFeature.tabularFigures()],
  );

  @override
  State<FadeNumber> createState() => _FadeNumberState();
}

final class _FadeNumberState extends State<FadeNumber> {
  int _direction = 1;

  @override
  void didUpdateWidget(FadeNumber old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) {
      _direction = widget.value >= old.value ? 1 : -1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.value;
    final shown =
        widget.builder?.call(context, v) ??
        Text(formatPrice(v), style: widget.style);
    return DefaultTextStyle.merge(
      style: FadeNumber.tabular,
      child: ValueCrossfade(
        valueKey: v,
        direction: _direction,
        alignment: widget.alignment,
        child: shown,
      ),
    );
  }
}
