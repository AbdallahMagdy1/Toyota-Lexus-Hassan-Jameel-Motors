import '../../core/utils/motion.dart';
import '../../core/utils/responsive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/design/tokens.dart';
import '../../core/theme/app_palette.dart';
import 'brand_logo.dart';

/// The reference swipe control: dark rounded track, a white circular thumb
/// carrying the BRAND EMBLEM in the brand color, the label centered and animated
/// chevrons on the end. Dragging fills the track with the brand color;
/// releasing early — or a failed [onConfirm] — springs the thumb back.
final class SwipeAction extends StatefulWidget {
  const SwipeAction({
    super.key,
    required this.label,
    required this.onConfirm,
    this.enabled = true,
  });

  final String label;

  /// Return false to reject (the thumb springs back), true to stay complete.
  final Future<bool> Function() onConfirm;
  final bool enabled;

  @override
  State<SwipeAction> createState() => _SwipeActionState();
}

final class _SwipeActionState extends State<SwipeAction> {
  double _drag = 0; // 0..1
  bool _snapping = false;

  Future<void> _release() async {
    if (_drag > 0.8) {
      setState(() {
        _snapping = true;
        _drag = 1;
      });
      final ok = await widget.onConfirm();
      if (!mounted) return;
      setState(() {
        _snapping = true;
        _drag = ok ? 1 : 0;
      });
      if (ok) {
        await Future<void>.delayed(const Duration(milliseconds: 400));
        if (mounted) setState(() => _drag = 0);
      }
    } else {
      setState(() {
        _snapping = true;
        _drag = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    const h = 56.0;
    const thumb = 46.0;

    return LayoutBuilder(builder: (context, constraints) {
      final maxX = constraints.maxWidth - thumb - 10;
      return Opacity(
        opacity: widget.enabled ? 1 : 0.45,
        child: GestureDetector(
          onHorizontalDragUpdate: widget.enabled
              ? (d) => setState(() {
                    _snapping = false;
                    final delta = (isRtl ? -d.delta.dx : d.delta.dx) / maxX;
                    _drag = (_drag + delta).clamp(0.0, 1.0);
                  })
              : null,
          onHorizontalDragEnd: widget.enabled ? (_) => _release() : null,
          child: SizedBox(
            height: h,
            child: Stack(children: [
              // Dark track, like the reference pill.
              Container(
                height: h,
                decoration: BoxDecoration(
                  color: MediaInk.panel,
                  borderRadius: Corners.pill,
                ),
              ),
              // Brand fill growing behind the thumb.
              PositionedDirectional(
                start: 0,
                top: 0,
                bottom: 0,
                child: AnimatedContainer(
                  duration: context.motion(_snapping
                      ? const Duration(milliseconds: 240)
                      : Duration.zero),
                  curve: Curves.easeOutCubic,
                  width: (thumb + 10 + maxX * _drag)
                      .clamp(thumb + 10, constraints.maxWidth),
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: Corners.pill,
                  ),
                ),
              ),
              // Label + chevrons.
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(
                      start: thumb + 14, end: 16),
                  child: Row(children: [
                    Expanded(
                      child: Text(
                        widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.label),
                          fontWeight: FontWeight.w700,
                          color: MediaInk.onMedia,
                        ),
                      ),
                    ),
                    // The chevrons ALWAYS point where the thumb travels
                    // (toward the row end — left in Arabic, right in
                    // English) and drift that way in a repeating wave so
                    // the user reads "swipe me".
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final o in [0.35, 0.6, 1.0])
                          Icon(
                            // chevron_right AUTO-MIRRORS in RTL
                            // (matchTextDirection) — a manual isRtl flip
                            // here double-flips and points the wrong way.
                            Icons.chevron_right_rounded,
                            size: IconSizes.m,
                            color:
                                (_drag > 0.5 ? MediaInk.onMedia : scheme.primary)
                                    .withValues(alpha: o),
                          ),
                      ],
                    )
                        .animate(
                            onPlay: (c) => c.repeat(),
                            autoPlay: widget.enabled && !context.reduceMotion)
                        .slideX(
                            begin: 0,
                            end: isRtl ? -0.35 : 0.35,
                            duration: 850.ms,
                            curve: Curves.easeInOut)
                        .fade(begin: 1, end: 0.25, duration: 850.ms),
                  ]),
                ),
              ),
              // White circular thumb carrying the brand emblem.
              AnimatedPositionedDirectional(
                duration: _snapping
                    ? const Duration(milliseconds: 240)
                    : Duration.zero,
                curve: Curves.easeOutCubic,
                start: 5 + maxX * _drag,
                top: 5,
                child: Container(
                  width: thumb,
                  height: thumb,
                  decoration: const BoxDecoration(
                    color: MediaInk.onMedia,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: BrandMark(size: 22, color: scheme.primary),
                  ),
                ),
              ),
            ]),
          ),
        ),
      );
    });
  }
}
