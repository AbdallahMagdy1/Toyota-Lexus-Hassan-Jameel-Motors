import '../../../../core/theme/app_palette.dart';
import 'package:flutter/material.dart';

import '../../../../shared/motion/haptic_theme.dart';
import '../../../../shared/widgets/value_crossfade.dart';
import '../../../../core/design/tokens.dart';

/// MOTION_V49 #14 — the down-payment slider.
///
/// A thin Material [Slider] (0–50 %, 5 % detents) with a live «25%» label
/// riding above the thumb. The thumb and the label follow the finger 1:1
/// (no animation while dragging); one light `selection` haptic fires per
/// 5 % detent crossed (coalesced to one per 60 ms by `Haptics`). The
/// Slider keeps its own semantics — increase / decrease in 5 % steps, value
/// read as «25%» — so the floating label is excluded from the tree. It has
/// no decorative motion, so reduced motion shows the same slider.
final class DownPaymentSlider extends StatelessWidget {
  const DownPaymentSlider({
    super.key,
    required this.value,
    required this.onChanged,
    required this.color,
    required this.labelColor,
  });

  /// Down payment in percent, 0..[max].
  final double value;
  final ValueChanged<double> onChanged;

  /// Active track / thumb ring colour (the brand).
  final Color color;
  final Color labelColor;

  static const max = 50.0;
  static const step = 5.0;
  static const divisions = 10;

  /// Horizontal inset of the track (thumb centre at the ends).
  static const _inset = 16.0;

  /// The «25%» text for a value.
  static String labelFor(double v) => '${v.round()}%';

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, max);
    final frac = v / max;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The live value label above the thumb.
        ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: _inset),
            child: LayoutBuilder(
              // The label's centre sits over the thumb's centre.
              builder: (context, box) => Transform.translate(
                offset: Offset(
                  (Directionality.of(context) == TextDirection.rtl
                              ? 1 - frac
                              : frac) *
                          box.maxWidth -
                      box.maxWidth / 2,
                  0,
                ),
                child: Center(
                  child: Text(
                    labelFor(v),
                    key: const ValueKey('down-payment-label'),
                    style: FadeNumber.tabular.copyWith(
                      fontSize: TypeScale.label,
                      fontWeight: FontWeight.w700,
                      color: labelColor,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 4,
            padding: const EdgeInsets.symmetric(horizontal: _inset),
            activeTrackColor: color,
            inactiveTrackColor: scheme.onSurface.withValues(alpha: .12),
            thumbColor: AppPalette.of(context).sliderThumb,
            overlayColor: color.withValues(alpha: .12),
            thumbShape: const _RingThumb(),
            tickMarkShape: SliderTickMarkShape.noTickMark,
            showValueIndicator: ShowValueIndicator.never,
          ),
          child: Slider(
            value: v,
            min: 0,
            max: max,
            divisions: divisions,
            semanticFormatterCallback: labelFor,
            onChanged: (n) {
              // One light selection per 5 % detent crossed.
              if (n != v) HapticTheme.fire(MotionEvent.downPaymentStep);
              onChanged(n);
            },
          ),
        ),
      ],
    );
  }
}

/// 28 px white thumb with a hairline ring and a soft shadow.
final class _RingThumb extends SliderComponentShape {
  const _RingThumb();

  static const _r = 14.0;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size.fromRadius(_r);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    canvas.drawCircle(
      center.translate(0, 1),
      _r,
      Paint()
        ..color = MediaInk.scrim.withValues(alpha: .18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.drawCircle(center, _r, Paint()..color = sliderTheme.thumbColor!);
    canvas.drawCircle(
      center,
      _r - .5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = (sliderTheme.activeTrackColor ?? MediaInk.scrim).withValues(
          alpha: .35,
        ),
    );
  }
}
