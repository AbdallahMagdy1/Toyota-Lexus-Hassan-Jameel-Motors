import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../core/design/tokens.dart';
import '../../core/utils/motion.dart' as m;

/// Lays [child] out as if the keyboard were not there (NAV_AUDIT #23):
/// the shell's Scaffold shrinks its body by the keyboard's [inset], which
/// used to shrink the rail / sidebar / Duo column and re-centre their
/// buttons. The child gets the full height back; its foot simply sits
/// under the keyboard. Hit-testing stays inside the visible part.
final class KeyboardProof extends SingleChildRenderObjectWidget {
  const KeyboardProof({super.key, required this.inset, super.child});

  /// The keyboard's height (the window's bottom view inset).
  final double inset;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderKeyboardProof(inset);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderKeyboardProof).inset = inset;
}

final class _RenderKeyboardProof extends RenderProxyBox {
  _RenderKeyboardProof(this._inset);

  double _inset;
  set inset(double v) {
    if (v == _inset) return;
    _inset = v;
    markNeedsLayout();
  }

  BoxConstraints _childConstraints(BoxConstraints c) {
    if (_inset <= 0 || !c.hasBoundedHeight) return c;
    final full = c.maxHeight + _inset;
    return c.copyWith(minHeight: full, maxHeight: full);
  }

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    final c = child;
    if (c == null) return constraints.smallest;
    final s = c.getDryLayout(_childConstraints(constraints));
    return constraints.constrain(Size(s.width, constraints.maxHeight));
  }

  @override
  void performLayout() {
    final c = child;
    if (c == null) {
      size = constraints.smallest;
      return;
    }
    c.layout(_childConstraints(constraints), parentUsesSize: true);
    size = constraints.constrain(
      Size(
        c.size.width,
        constraints.hasBoundedHeight ? constraints.maxHeight : c.size.height,
      ),
    );
  }
}

/// Eases one navigation look into the next at a breakpoint (NAV_AUDIT
/// #25: rail ⇄ sidebar, sidebar ⇄ collapsed rail, rail ⇄ slim rail): the
/// old look fades out while the new one fades in and the width follows.
/// Give each look its own key. Reduced motion: the new look at once.
final class NavLookSwitcher extends StatelessWidget {
  const NavLookSwitcher({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Reduced motion: the new look at once (a zero-length AnimatedSize
    // would re-dirty itself mid-layout).
    if (m.Motion(context).reduceMotion) return child;
    const d = Motion.base;
    return AnimatedSize(
      duration: d,
      curve: Motion.standard,
      alignment: AlignmentDirectional.topStart,
      child: AnimatedSwitcher(
        duration: d,
        switchInCurve: Motion.standard,
        switchOutCurve: Motion.standard,
        layoutBuilder: (current, previous) => Stack(
          alignment: AlignmentDirectional.topStart,
          children: [
            // The outgoing look never takes taps or focus.
            for (final p in previous)
              IgnorePointer(child: ExcludeFocus(child: p)),
            ?current,
          ],
        ),
        child: child,
      ),
    );
  }
}

/// The bottom bar ⇄ rail switch at a breakpoint (NAV_AUDIT #25, like
/// rail ⇄ sidebar in [NavLookSwitcher]): the navigation that takes over
/// eases in — the rail from the start edge, the bar up from the bottom —
/// while fading in. [animate] is read once, when this widget mounts (the
/// shell passes true only on the frame the look changed, so a cold start
/// or a route change never animates). Reduced motion: at once.
final class NavEntrance extends StatefulWidget {
  const NavEntrance({
    super.key,
    required this.animate,
    required this.fromBottom,
    required this.child,
  });

  final bool animate;

  /// The bar (up from the bottom); else the rail (in from the start edge).
  final bool fromBottom;
  final Widget child;

  /// How far the navigation travels in, as a fraction of its own size.
  static const double travel = 0.35;

  @override
  State<NavEntrance> createState() => _NavEntranceState();
}

final class _NavEntranceState extends State<NavEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Motion.base,
    value: 1,
  );
  late final Animation<double> _a = CurvedAnimation(
    parent: _c,
    curve: Motion.standard,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.animate && !m.Motion(context).reduceMotion) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final begin = widget.fromBottom
        ? const Offset(0, NavEntrance.travel)
        : Offset(rtl ? NavEntrance.travel : -NavEntrance.travel, 0);
    return FadeTransition(
      opacity: _a,
      child: SlideTransition(
        position: Tween(begin: begin, end: Offset.zero).animate(_a),
        child: widget.child,
      ),
    );
  }
}

/// iOS edge-swipe back from the screen edge the navigation sits on
/// (NAV_AUDIT #10, principle 10): a rail / sidebar / Duo column there
/// used to take the drag, so the page's own back gesture (which starts at
/// the page's edge, beside the navigation) never saw it. A thin strip on
/// that physical edge takes horizontal drags toward the page and goes
/// back on release past [distance] or on a fling; taps fall through to
/// the navigation under it.
final class EdgeSwipeBack extends StatefulWidget {
  const EdgeSwipeBack({
    super.key,
    required this.enabled,
    required this.onRight,
    required this.onBack,
    required this.child,
  });

  final bool enabled;

  /// The strip's physical side (the start edge in Arabic is the right).
  final bool onRight;
  final VoidCallback onBack;
  final Widget child;

  /// Width of the edge strip (the system's own back-gesture zone).
  static const double edge = 20;

  /// Travel toward the page that commits the back.
  static const double distance = 64;

  /// Fling speed (px/s) toward the page that commits the back.
  static const double fling = 500;

  @override
  State<EdgeSwipeBack> createState() => _EdgeSwipeBackState();
}

final class _EdgeSwipeBackState extends State<EdgeSwipeBack> {
  double _travel = 0;

  /// Toward the page: leftward from a right edge, rightward from a left.
  double _toward(double dx) => widget.onRight ? -dx : dx;

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    return Stack(
      // The child keeps the constraints it had without the strip (the Duo
      // system column is sized by its host).
      fit: StackFit.passthrough,
      children: [
        widget.child,
        Positioned(
          top: 0,
          bottom: 0,
          width: EdgeSwipeBack.edge,
          left: widget.onRight ? null : 0,
          right: widget.onRight ? 0 : null,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            excludeFromSemantics: true,
            onHorizontalDragStart: (_) => _travel = 0,
            onHorizontalDragUpdate: (d) => _travel += _toward(d.delta.dx),
            onHorizontalDragEnd: (d) {
              final v = _toward(d.velocity.pixelsPerSecond.dx);
              if (_travel >= EdgeSwipeBack.distance ||
                  (_travel > 0 && v >= EdgeSwipeBack.fling)) {
                widget.onBack();
              }
              _travel = 0;
            },
          ),
        ),
      ],
    );
  }
}
