import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../shared/motion/motion_tokens.dart';
import '../../shared/widgets/brand_logo.dart';

/// MOTION_V49 #2 (revised by the owner) — the quiet launch.
///
/// Replaces the headlight welcome: on a cold start the brand mark settles
/// in over about 450 ms (opacity 0 → 1, scale 0.98 → 1, a slight blur
/// sharpening; no flash, no sweep, no haptic), then the overlay hands
/// straight to the first frame. The app underneath builds and loads data
/// from frame one — the overlay only covers it, so nothing is delayed.
///
/// Once per cold start ([played] is process-static, so resume never replays
/// it). A tap anywhere skips it. Reduced motion: the mark appears at once
/// and the overlay hands over on the next frame.
final class QuietLaunch extends StatefulWidget {
  const QuietLaunch({super.key, required this.child});

  final Widget child;

  /// Whether the launch already played in this process.
  static bool played = false;

  /// Settle length comes from `MotionTheme.launch` (Toyota 450 ms, Lexus
  /// 600 ms); this is the hand-off fade.
  static const handOffMs = 160;

  @override
  State<QuietLaunch> createState() => _QuietLaunchState();
}

final class _QuietLaunchState extends State<QuietLaunch>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this);
  bool _showing = !QuietLaunch.played;
  bool _fading = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started || !_showing) return;
    _started = true;
    QuietLaunch.played = true;
    if (MotionTheme.of(context).reduced) {
      _c.value = 1;
      WidgetsBinding.instance.addPostFrameCallback((_) => _done());
      return;
    }
    final m = MotionTheme.of(context);
    _c
      ..duration = m.launch
      ..forward().whenComplete(_handOff);
  }

  void _handOff() {
    if (!mounted || !_showing) return;
    setState(() => _fading = true);
  }

  void _done() {
    if (mounted && _showing) setState(() => _showing = false);
  }

  /// Tap: resolve to the end state immediately.
  void _skip() {
    _c.value = 1;
    _done();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The same tree shape before and after the hand-off: returning the
    // bare child here would remount the whole app below (the SideSafeArea
    // and its Duo column slot among it); only GlobalKey'd navigators would
    // be carried over.
    return Stack(
      textDirection: TextDirection.ltr,
      children: [widget.child, if (_showing) _cover(context)],
    );
  }

  Widget _cover(BuildContext context) {
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final reduced = MotionTheme.of(context).reduced;
    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _skip,
        child: AnimatedOpacity(
          opacity: _fading ? 0 : 1,
          duration: reduced
              ? Duration.zero
              : const Duration(milliseconds: QuietLaunch.handOffMs),
          onEnd: _done,
          child: ColoredBox(
            color: bg,
            child: Center(
              child: ExcludeSemantics(
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (context, child) {
                    final t = MotionTheme.of(
                      context,
                    ).standard.transform(_c.value);
                    final blur = 6 * (1 - t);
                    Widget mark = Opacity(
                      opacity: t,
                      child: Transform.scale(
                        scale: .98 + .02 * t,
                        child: child,
                      ),
                    );
                    if (blur > .05) {
                      mark = ImageFiltered(
                        imageFilter: ImageFilter.blur(
                          sigmaX: blur,
                          sigmaY: blur,
                        ),
                        child: mark,
                      );
                    }
                    return mark;
                  },
                  child: BrandMark(
                    size: 88,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
