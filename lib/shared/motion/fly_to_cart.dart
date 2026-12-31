import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import 'motion_tokens.dart';

/// Which cart a product goes into; a [CartFlyTarget] says which it shows.
enum CartFlyKind { vehicles, parts }

/// Add-to-cart flight: the product's photo lifts off, flies a curve over
/// everything and drops into the cart, which bounces as it lands.
///
/// * The cart icon is a [CartFlyTarget] (a GlobalKey on its box).
/// * The product photo is a [FlyToCartSource] (a GlobalKey on a
///   RepaintBoundary) inside a [FlyToCartScope] that also holds the add
///   button.
/// * [FlyToCart.launch] reads both rects with `localToGlobal(Offset.zero)`,
///   snapshots the photo ONCE (`toImageSync`, a GPU image — the network
///   image is not decoded again) and flies the snapshot in an
///   [OverlayEntry] of the root overlay, so it passes above sheets, bars
///   and the page that may close under it.
///
/// Per frame only a transform, a clip radius and an opacity change on one
/// small layer — nothing in the app rebuilds. Reduce Motion: no flight
/// and no bounce (the cart's count still updates).
abstract final class FlyToCart {
  /// Base flight length (Toyota); Lexus runs it ×1.2, like every moment.
  static const _flight = Duration(milliseconds: 720);

  /// Fly the scope's product photo from [origin] (the add button's
  /// context, inside a [FlyToCartScope]) into the best visible cart for
  /// [kind]. Call it right where the item is added; it never throws and
  /// never blocks the add.
  ///
  /// The cart picked is one on screen and not covered by a full-screen
  /// route (an offstage tab or a page under another page is skipped), the
  /// current route's first. None on screen (a full-screen product page
  /// with no cart icon): the photo flies into the button that was tapped.
  ///
  /// The returned future completes when the whole moment is over — the
  /// photo has dropped into the cart and the cart's bounce has settled —
  /// so a sheet or page can close right after it instead of cutting the
  /// flight short. It completes at once when nothing flies (Reduce
  /// Motion, no scope), and never later than a safety timeout.
  static Future<void> launch(
    BuildContext origin, {
    required CartFlyKind kind,
  }) {
    if (!origin.mounted) return Future.value();
    if (MediaQuery.maybeDisableAnimationsOf(origin) ?? false) {
      return Future.value();
    }
    final sourceKey = origin
        .getInheritedWidgetOfExactType<_FlyScopeMarker>()
        ?.sourceKey;
    final overlay = Overlay.maybeOf(origin, rootOverlay: true);
    if (sourceKey == null || overlay == null) return Future.value();
    final screen = Offset.zero & MediaQuery.sizeOf(origin);
    final dpr = MediaQuery.devicePixelRatioOf(origin);
    final scale = MotionTheme.of(origin).scale;
    final duration = _flight * scale;
    final originRect = _rectOf(origin);
    final done = Completer<void>();
    void finish() {
      if (!done.isCompleted) done.complete();
    }

    // No flight possible: still bounce the cart, done when it settles.
    void bounceOnly(CartFlyTargetState? target) =>
        (target?.bounce() ?? Future<void>.value()).whenComplete(finish);

    // Snapshot a PAINTED frame: the tap's own rebuilds (the button's
    // «✓ في السلة», a badge) may have dirtied layers in this frame, and
    // `toImageSync` needs the source's layer as it is on screen.
    SchedulerBinding.instance.endOfFrame.then((_) {
      final boundary = sourceKey.currentContext?.findRenderObject();
      final target = CartFlyTargetState._pick(kind, screen);
      if (boundary is! RenderRepaintBoundary ||
          !boundary.attached ||
          !boundary.hasSize ||
          !overlay.mounted) {
        bounceOnly(target);
        return;
      }
      final from = boundary.localToGlobal(Offset.zero) & boundary.size;
      final to = target?.rect ?? originRect;
      if (to == null || from.isEmpty || !from.overlaps(screen)) {
        bounceOnly(target);
        return;
      }
      // The root overlay may be inset from the window (SideSafeArea in a
      // landscape-notch layout): the flight runs in its coordinates.
      final space = overlay.context.findRenderObject();
      if (space is! RenderBox || !space.attached) {
        bounceOnly(target);
        return;
      }
      final ui.Image image;
      try {
        image = boundary.toImageSync(pixelRatio: dpr);
      } catch (_) {
        bounceOnly(target);
        return;
      }
      late final OverlayEntry entry;
      entry = OverlayEntry(
        builder: (_) => _Flight(
          image: image,
          from: from,
          to: to,
          target: target,
          screen: screen,
          space: space,
          duration: duration,
          // The flight disposes the snapshot itself (also when the
          // overlay is torn down mid-air). The moment ends when the
          // cart's landing bounce has settled.
          onDone: (bounced) {
            if (entry.mounted) entry.remove();
            entry.dispose();
            bounced.whenComplete(finish);
          },
        ),
      );
      overlay.insert(entry);
    });
    // Safety net: a flight torn down mid-air (its overlay gone) never
    // reports back — whoever waits on it must not wait forever.
    return done.future.timeout(
      duration * 2 + const Duration(milliseconds: 600),
      onTimeout: () {},
    );
  }

  static Rect? _rectOf(BuildContext context) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }
}

/// Holds the GlobalKey of one product photo for the add buttons below it.
/// Wrap the product page / sheet / card that contains both the
/// [FlyToCartSource] and the button calling [FlyToCart.launch].
final class FlyToCartScope extends StatefulWidget {
  const FlyToCartScope({super.key, required this.child});

  final Widget child;

  @override
  State<FlyToCartScope> createState() => _FlyToCartScopeState();
}

final class _FlyToCartScopeState extends State<FlyToCartScope> {
  final GlobalKey _sourceKey = GlobalKey(debugLabel: 'fly-to-cart-source');

  @override
  Widget build(BuildContext context) =>
      _FlyScopeMarker(sourceKey: _sourceKey, child: widget.child);
}

final class _FlyScopeMarker extends InheritedWidget {
  const _FlyScopeMarker({required this.sourceKey, required super.child});

  final GlobalKey sourceKey;

  @override
  bool updateShouldNotify(_FlyScopeMarker old) => false;
}

/// The product photo that flies. Paints exactly as [child]; the added
/// RepaintBoundary is what the flight snapshots (and keeps the photo's
/// pixels cached while the page around it repaints). Outside a
/// [FlyToCartScope] it is [child] as is.
///
/// Put it OUTSIDE a Hero (a GlobalKey must not be inside a hero's child,
/// which the flight shuttle may build twice).
final class FlyToCartSource extends StatelessWidget {
  const FlyToCartSource({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final key = context
        .getInheritedWidgetOfExactType<_FlyScopeMarker>()
        ?.sourceKey;
    if (key == null) return child;
    return RepaintBoundary(key: key, child: child);
  }
}

/// A cart icon the product lands in. Wrap the icon only (not its label or
/// row): the bounce scales exactly this box. Layout and paint are [child]'s
/// own; outside a bounce the scale is the identity (no extra layer).
final class CartFlyTarget extends StatefulWidget {
  const CartFlyTarget({
    super.key,
    required this.child,
    this.accepts = const {CartFlyKind.vehicles, CartFlyKind.parts},
  });

  final Widget child;

  /// The carts this icon stands for (the parts screen's icon: parts only).
  final Set<CartFlyKind> accepts;

  @override
  State<CartFlyTarget> createState() => CartFlyTargetState();
}

final class CartFlyTargetState extends State<CartFlyTarget>
    with SingleTickerProviderStateMixin {
  /// Every cart icon mounted now, oldest first.
  static final List<CartFlyTargetState> _live = [];

  final GlobalKey _box = GlobalKey(debugLabel: 'cart-fly-target');

  late final AnimationController _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  );

  // The landing: a squash-and-settle — up, a little under, home.
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 1.28,
      ).chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 32,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.28,
        end: 0.9,
      ).chain(CurveTween(curve: Curves.easeInOutCubic)),
      weight: 28,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 0.9,
        end: 1.06,
      ).chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 22,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.06,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeInCubic)),
      weight: 18,
    ),
  ]).animate(_bounce);

  /// The icon's box in global coordinates, while laid out.
  Rect? get rect {
    if (!mounted) return null;
    final box = _box.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  /// One landing bounce (none under Reduce Motion); completes when it
  /// settles (or at once when it cannot run).
  Future<void> bounce() {
    if (!mounted || MediaQuery.disableAnimationsOf(context)) {
      return Future.value();
    }
    _bounce.duration =
        const Duration(milliseconds: 460) * MotionTheme.of(context).scale;
    return _bounce.forward(from: 0).orCancel.catchError((Object _) {});
  }

  /// The best cart icon for [kind] on [screen]: visible (its ticker is on
  /// — an offstage tab or a route under a full-screen route has it off)
  /// and inside the screen; the current route's first, then a cart for
  /// [kind] only (the parts screen's), then the newest.
  static CartFlyTargetState? _pick(CartFlyKind kind, Rect screen) {
    CartFlyTargetState? best;
    var bestScore = -1;
    for (final t in _live) {
      if (!t.mounted || !t.widget.accepts.contains(kind)) continue;
      if (!TickerMode.valuesOf(t.context).enabled) continue;
      final r = t.rect;
      if (r == null || r.isEmpty || !r.overlaps(screen)) continue;
      final current = ModalRoute.of(t.context)?.isCurrent ?? true;
      final score = (current ? 2 : 0) + (t.widget.accepts.length == 1 ? 1 : 0);
      // `>=`: on a tie the newest-mounted icon wins.
      if (score >= bestScore) {
        best = t;
        bestScore = score;
      }
    }
    return best;
  }

  @override
  void initState() {
    super.initState();
    _live.add(this);
  }

  @override
  void dispose() {
    _live.remove(this);
    _bounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: _scale,
    child: KeyedSubtree(key: _box, child: widget.child),
  );
}

/// One flight in the root overlay: a quadratic Bézier from the photo's
/// centre over a lifted control point into the cart's centre. The photo
/// lifts a touch (1 → 1.06), then shrinks to the icon's size while its
/// corners round into a pill and it fades as it drops in.
final class _Flight extends StatefulWidget {
  const _Flight({
    required this.image,
    required this.from,
    required this.to,
    required this.target,
    required this.screen,
    required this.space,
    required this.duration,
    required this.onDone,
  });

  final ui.Image image;

  /// Global rects (window coordinates).
  final Rect from;
  final Rect to;
  final CartFlyTargetState? target;
  final Rect screen;

  /// The overlay's box: global points are mapped into it per frame.
  final RenderBox space;
  final Duration duration;

  /// The photo is in the cart; [bounced] completes when its bounce ends.
  final void Function(Future<void> bounced) onDone;

  @override
  State<_Flight> createState() => _FlightState();
}

final class _FlightState extends State<_Flight>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  // Path progress: eases out of the hand, accelerates into the cart.
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: Curves.easeInOutCubic,
  );

  late final Animation<double> _opacity = Tween(
    begin: 1.0,
    end: 0.0,
  ).animate(CurvedAnimation(parent: _c, curve: const Interval(0.8, 1)));

  late Offset _p0;
  late Offset _p1;
  late double _endScale;
  late final Animation<double> _scale;
  bool _landed = false;

  /// The cart's landing bounce (started at 90 % of the flight).
  Future<void> _bounced = Future.value();

  @override
  void initState() {
    super.initState();
    final from = widget.from;
    final to = widget.to;
    _p0 = from.center;
    final p2 = to.center;
    // Lift: higher arcs for longer throws, kept inside the screen top.
    final distance = (p2 - _p0).distance;
    final lift = (distance * 0.35).clamp(56.0, 240.0);
    _p1 = Offset(
      _p0.dx + (p2.dx - _p0.dx) * 0.25,
      math.max(math.min(_p0.dy, p2.dy) - lift, widget.screen.top + 24),
    );
    // Land at about the icon's size (never a speck, never bigger).
    _endScale = (to.shortestSide * 0.9 / from.longestSide).clamp(0.05, 0.6);
    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(
          begin: 1.0,
          end: 1.06,
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 14,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.06,
          end: _endScale,
        ).chain(CurveTween(curve: Curves.easeInCubic)),
        weight: 86,
      ),
    ]).animate(_c);
    _c.addListener(_onTick);
    // Completion only: a flight cancelled by its overlay going away has
    // no entry left to remove.
    _c.forward().then((_) => widget.onDone(_bounced));
  }

  void _onTick() {
    // The cart takes the hit just before the photo vanishes into it.
    if (!_landed && _c.value >= 0.9) {
      _landed = true;
      _bounced = widget.target?.bounce() ?? Future.value();
    }
  }

  /// The cart's centre now (it may have moved — a sheet closing under the
  /// flight), else where it was at take-off.
  Offset get _p2 => widget.target?.rect?.center ?? widget.to.center;

  /// A global point in the overlay's coordinates.
  Offset _local(Offset global) =>
      widget.space.attached ? widget.space.globalToLocal(global) : global;

  @override
  void dispose() {
    _c.dispose();
    widget.image.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.from.size;
    final image = RawImage(
      image: widget.image,
      width: size.width,
      height: size.height,
      fit: BoxFit.fill,
      filterQuality: FilterQuality.medium,
    );
    final pill = size.shortestSide / 2;
    return Positioned(
      left: 0,
      top: 0,
      width: size.width,
      height: size.height,
      child: IgnorePointer(
        child: RepaintBoundary(
          child: FadeTransition(
            opacity: _opacity,
            child: AnimatedBuilder(
              animation: _c,
              child: image,
              builder: (context, child) {
                final t = _t.value;
                final u = 1 - t;
                final p2 = _p2;
                // B(t) = (1−t)²·P0 + 2(1−t)t·P1 + t²·P2, in window space,
                // then into the overlay's.
                final pos = _local(
                  _p0 * (u * u) + _p1 * (2 * u * t) + p2 * (t * t),
                );
                final s = _scale.value;
                final m = Matrix4.identity()
                  ..translateByDouble(pos.dx, pos.dy, 0, 1)
                  ..scaleByDouble(s, s, 1, 1)
                  ..translateByDouble(-size.width / 2, -size.height / 2, 0, 1);
                return Transform(
                  transform: m,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(
                      ui.lerpDouble(14, pill, _c.value)!,
                    ),
                    child: child,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
