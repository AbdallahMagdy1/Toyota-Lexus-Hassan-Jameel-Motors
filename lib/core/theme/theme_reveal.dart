import 'dart:async';
import 'dart:ui' as ui;

import 'package:animated_theme_switcher/animated_theme_switcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Circular light ⇄ dark reveal on top of `animated_theme_switcher`.
///
/// The package's [ThemeProvider] owns the screenshot (a [RepaintBoundary]
/// around the whole app) and the reveal controller, and its
/// [ThemeSwitcher] gives the origin and starts the switch with
/// [ThemeSwitcherState.changeTheme]. The package's `ThemeSwitchingArea` is
/// NOT used: it moves its child between a plain `Theme` and a `Stack` when
/// the animation starts and ends, which would remount the whole app below
/// it (navigation stacks, blocs, scroll positions) on every switch.
///
/// Instead the live app never moves. [ThemeRevealLayer] paints the old
/// theme's screenshot ABOVE the app (which already renders the new theme
/// under it) and clips it with the package's clipper:
///   * to dark  — the old (light) screenshot outside a circle growing from
///                the finger, so the dark theme spreads out of the tap;
///   * to light — the old (dark) screenshot inside a circle shrinking into
///                the finger.
/// One `drawImageRect` per frame in its own layer; the app below does not
/// rebuild or repaint while the circle moves.
abstract final class ThemeReveal {
  /// Reveal length (the circle crossing the whole screen).
  static const duration = Duration(milliseconds: 560);

  static bool _inProgress = false;

  /// True from the tap until the circle finishes. The app turns its own
  /// 200 ms `ThemeData` lerp off meanwhile: the new theme must be there in
  /// one frame under the screenshot (and a full-app lerp per frame is the
  /// most expensive thing a theme change can do).
  static bool get inProgress => _inProgress;

  /// Last pointer-down anywhere in the app (global), recorded by
  /// [ThemeRevealHost] — the circle starts under the finger that chose the
  /// option, whichever control or sheet it was in.
  static Offset? _lastPointer;

  /// Switches the look with the reveal. [apply] performs the real change
  /// (ThemeCubit.setMode, the occasion pack toggle, ...) and runs exactly
  /// once: right after the old look is captured, or at once when there is
  /// nothing to animate (Reduce Motion, no [ThemeRevealHost] above — tests,
  /// a reveal already running, [visible] false).
  ///
  /// [toDark] picks the direction; [visible] false (e.g. «system» while
  /// the device is already in that brightness) skips the capture.
  static void run(
    ThemeSwitcherState switcher, {
    required VoidCallback apply,
    required bool toDark,
    bool visible = true,
  }) {
    final context = switcher.context;
    final model = context
        .getInheritedWidgetOfExactType<ThemeModelInheritedNotifier>()
        ?.notifier;
    if (_inProgress ||
        !visible ||
        model == null ||
        MediaQuery.maybeDisableAnimationsOf(context) == true) {
      apply();
      return;
    }
    _inProgress = true;
    final origin = _originIn(context);
    final theme = Theme.of(context);

    var applied = false;
    void applyOnce() {
      if (applied) return;
      applied = true;
      apply();
    }

    // Safety net: if the capture never lands (no frame, a platform that
    // cannot read the layer back), the choice still applies, unanimated.
    Timer? fallback;
    late final VoidCallback onCaptured;
    var done = false;
    void finish() {
      if (done) return;
      done = true;
      fallback?.cancel();
      model.removeListener(onCaptured);
      applyOnce();
      // ~4 bytes per physical pixel: release it now, not at some GC.
      model.image?.dispose();
      model.image = null;
      _inProgress = false;
    }

    // The package notifies once the old look is in `model.image`: switch
    // the real theme in that same frame, so the screenshot covers the
    // screen when the new theme first paints under it.
    onCaptured = () {
      if (model.image == null) return;
      model.removeListener(onCaptured);
      fallback?.cancel();
      applyOnce();
    };

    // Capture a painted frame: a sheet that just closed or the tap's own
    // ripple can leave the root boundary dirty in this very frame
    // (`toImage` asserts on that in debug and reads a stale layer in
    // release).
    SchedulerBinding.instance.endOfFrame.then((_) {
      if (!switcher.mounted) {
        finish();
        return;
      }
      model.image?.dispose();
      model.image = null;
      model.addListener(onCaptured);
      fallback = Timer(const Duration(milliseconds: 600), finish);
      switcher.changeTheme(
        theme: theme,
        // Package semantics: forward grows the new look out of the origin;
        // reversed shrinks the old one into it.
        isReversed: !toDark,
        offset: origin,
        onAnimationFinish: finish,
      );
    });
    SchedulerBinding.instance.scheduleFrame();
  }

  /// The last tap, relative to [context]'s box (what the package's
  /// `offset` expects), when it landed inside the screen; else null (the
  /// switcher's centre — keyboard / screen-reader activation).
  static Offset? _originIn(BuildContext context) {
    final tap = _lastPointer;
    final box = context.findRenderObject();
    if (tap == null || box is! RenderBox || !box.hasSize) return null;
    return tap - box.localToGlobal(Offset.zero);
  }
}

/// Root of the reveal: the package's [ThemeProvider] (screenshot boundary
/// + controller) and the global tap recorder. Put it ABOVE MaterialApp so
/// the capture includes every route, sheet and dialog.
///
/// [child] is passed straight through (never rebuilt by the provider's
/// notifications), so this costs nothing outside a switch.
final class ThemeRevealHost extends StatelessWidget {
  const ThemeRevealHost({super.key, required this.child});

  final Widget child;

  static final ThemeData _seed = ThemeData.fallback();

  @override
  Widget build(BuildContext context) => Listener(
    // Translucent: records the position, never takes the hit.
    behavior: HitTestBehavior.translucent,
    onPointerDown: (e) => ThemeReveal._lastPointer = e.position,
    child: ThemeProvider(
      // The provider's own theme is not used to paint anything — the
      // MaterialApp keeps resolving brand / mode / high-contrast / pack
      // themes itself; the package only animates between frames.
      initTheme: _seed,
      duration: ThemeReveal.duration,
      child: child,
    ),
  );
}

/// The screenshot layer over the whole app, while a reveal runs. Put it
/// as the OUTERMOST widget of MaterialApp.builder (it needs nothing from
/// above, and must cover the lock screen, sheets and toasts too).
///
/// The [child] always stays the first child of the same [Stack], so it is
/// never remounted when the layer comes and goes.
final class ThemeRevealLayer extends StatelessWidget {
  const ThemeRevealLayer({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final model = context
        .dependOnInheritedWidgetOfExactType<ThemeModelInheritedNotifier>()
        ?.notifier;
    final image = model?.image;
    final showing = model != null && image != null && ThemeReveal.inProgress;
    return Stack(
      // The app keeps the exact constraints it had without the layer.
      fit: StackFit.passthrough,
      alignment: Alignment.topLeft,
      children: [
        child,
        if (showing)
          Positioned.fill(
            // No taps into a half-switched screen (≈½ s).
            child: AbsorbPointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _RevealPainter(
                    image: image,
                    progress: model.controller,
                    clipper: model.clipper,
                    origin: model.switcherOffset,
                    // Forward (to dark): the old look outside the circle.
                    outside: !model.isReversed,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

final class _RevealPainter extends CustomPainter {
  _RevealPainter({
    required this.image,
    required this.progress,
    required this.clipper,
    required this.origin,
    required this.outside,
  }) : super(repaint: progress);

  final ui.Image image;
  final Animation<double> progress;
  final ThemeSwitcherClipper clipper;
  final Offset origin;
  final bool outside;

  static const _ease = Curves.easeInOutCubic;
  final Paint _paint = Paint()..filterQuality = FilterQuality.low;

  @override
  void paint(Canvas canvas, Size size) {
    final v = _ease.transform(progress.value.clamp(0.0, 1.0));
    final full = Offset.zero & size;
    final circle = clipper.getClip(size, origin, v);
    final clip = outside
        ? (Path()
            ..fillType = PathFillType.evenOdd
            ..addRect(full)
            ..addPath(circle, Offset.zero))
        : circle;
    canvas
      ..save()
      ..clipPath(clip)
      ..drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        full,
        _paint,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_RevealPainter old) =>
      old.image != image ||
      old.origin != origin ||
      old.outside != outside ||
      old.clipper != clipper;
}
