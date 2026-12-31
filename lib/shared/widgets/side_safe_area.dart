import '../../core/theme/app_palette.dart' show MediaInk;
import 'dart:math' as math;
import 'dart:ui' show DisplayFeature;

import 'package:flutter/widgets.dart';

/// Keeps the whole app clear of SIDE system insets — the folded iPhone
/// Duo's vertical status-bar / camera strip, a landscape iPhone's notch, an
/// Android landscape navigation bar — and paints that strip [color] instead
/// of leaving it black.
///
/// Unlike a plain SafeArea it also narrows `MediaQuery.size` to the usable
/// width, so every width-driven decision below it (size classes, rs / rf,
/// `MediaQuery.sizeOf(context).width * 0.72`…) measures the space the page
/// really gets instead of spilling into the strip.
///
/// The widget tree is identical with and without insets: rotating or
/// folding must never remount the navigator underneath.
final class SideSafeArea extends StatefulWidget {
  const SideSafeArea({super.key, required this.color, required this.child});

  /// Fills the inset strip (the page background), unless a page below
  /// asks for its own colour with a [SideStripTint].
  final Color color;

  final Widget child;

  /// Smallest side column that hosts the app's navigation (iPhone Duo
  /// cover / inner landscape: an ~84 pt status + camera column).
  static const double kNavColumnMinWidth = 60;

  /// Smallest window side (full window, before the strip is taken off)
  /// whose side column hosts navigation — a landscape phone's ~59 pt notch
  /// strip on a 430 tall window does not.
  static const double kNavColumnMinShortestSide = 460;

  /// The side column below which the app draws its navigation, or null
  /// (no such column). Decided on the full window and its side insets
  /// only: a side inset ≥ [kNavColumnMinWidth] on a window whose shortest
  /// side is ≥ [kNavColumnMinShortestSide].
  static SideNavColumn? navColumnOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_SideColumnScope>()
      ?.column;

  @override
  State<SideSafeArea> createState() => _SideSafeAreaState();
}

/// A side system column the shell draws its navigation in.
final class SideNavColumn {
  const SideNavColumn({
    required this.onLeft,
    required this.width,
    required this.slot,
  });

  /// Physical side of the column (follows the camera, not the text
  /// direction).
  final bool onLeft;
  final double width;

  /// What is drawn inside the column (null = nothing).
  final ColumnSlot slot;
}

/// The content of a [SideNavColumn]: written by the shell from its build,
/// read by the column host that [SideSafeArea] mounts beside the page.
///
/// The shell sits inside the page subtree and the host is its sibling, so
/// the shell cannot dirty the host mid-build. [put] therefore takes the
/// widget at once while nothing listens yet (the first frame: the page —
/// and the shell — mount before the host, which then reads [value] as it
/// mounts, so the column is there on that very frame) and otherwise tells
/// the host right after the frame. Writes to a slot whose [SideSafeArea]
/// is gone (it was remounted) are ignored instead of asserting.
final class ColumnSlot extends ValueNotifier<Widget?> {
  ColumnSlot() : super(null);

  bool _disposed = false;
  int _generation = 0;

  /// Whether the owning [SideSafeArea] was disposed.
  bool get disposed => _disposed;

  /// Shows [widget] in the column (null clears it). Safe to call from a
  /// build.
  void put(Widget? widget) {
    if (_disposed) return;
    final generation = ++_generation;
    if (!hasListeners) {
      value = widget;
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // A later put() in the same frame wins.
      if (_disposed || generation != _generation) return;
      value = widget;
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

final class _SideColumnScope extends InheritedWidget {
  const _SideColumnScope({
    required this.column,
    required this.tints,
    this.bleeding = false,
    required super.child,
  });

  final SideNavColumn? column;

  /// The page spans the whole window, strips included (a mounted
  /// [SideBleedBackdrop] asked for it); its content keeps the side insets
  /// through MediaQuery padding.
  final bool bleeding;

  /// The strip colours asked for by the pages below.
  final _StripTints tints;

  @override
  bool updateShouldNotify(_SideColumnScope old) =>
      old.column?.onLeft != column?.onLeft ||
      old.column?.width != column?.width ||
      old.bleeding != bleeding ||
      !identical(old.tints, tints);
}

/// The strip colours requested by the mounted [SideStripTint]s; the last
/// one mounted wins. Read at PAINT time by the strip painter, so a page
/// can register from its build (no ancestor rebuild) and the strip shows
/// the colour on that very frame.
final class _StripTints extends ChangeNotifier {
  final List<_TintEntry> _entries = [];
  bool _disposed = false;

  Color? get color {
    for (var i = _entries.length - 1; i >= 0; i--) {
      final c = _entries[i].color;
      if (c != null) return c;
    }
    return null;
  }

  /// Whether a mounted full-bleed backdrop asks for the whole window
  /// (only counted while a side column is present).
  bool get bleed => _entries.any((e) => e.bleed && e.color != null);

  void add(_TintEntry e) {
    if (_disposed) return;
    _entries.add(e);
    notifyListeners();
  }

  void remove(_TintEntry e) {
    if (_disposed) return;
    if (_entries.remove(e)) notifyListeners();
  }

  void changed() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _entries.clear();
    super.dispose();
  }
}

final class _TintEntry {
  _TintEntry(this.color, {this.bleed = false});

  /// A [SideBleedBackdrop]: the page asks to span the strips too.
  final bool bleed;

  /// Null = registered but not asking (e.g. no side column).
  Color? color;
}

/// Paints the whole [SideSafeArea] (strips included, the page above it)
/// in the requested tint, else the base colour.
final class _StripPainter extends CustomPainter {
  _StripPainter({required this.base, required this.tints})
    : super(repaint: tints);

  final Color base;
  final _StripTints tints;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = tints.color ?? base);
  }

  @override
  bool shouldRepaint(_StripPainter old) =>
      old.base != base || !identical(old.tints, tints);
}

/// Asks the app root's [SideSafeArea] to paint its side strips [color]
/// while this widget is mounted — for full-bleed dark pages (onboarding,
/// welcome) whose white status text would vanish on the light page
/// colour. Only while a side NAVIGATION column is present
/// ([SideSafeArea.navColumnOf]: the iPhone Duo cover / inner landscape),
/// so phones (no strip, or a landscape notch strip) keep the page colour.
final class SideStripTint extends StatefulWidget {
  const SideStripTint({
    super.key,
    required this.color,
    required this.child,
    this.bleed = false,
  });

  /// Also ask for the page to span the strips ([SideBleedBackdrop]).
  final bool bleed;

  /// The near-black of the onboarding / welcome backdrops' scrims.
  static const Color darkBackdrop = MediaInk.stage;

  final Color color;
  final Widget child;

  @override
  State<SideStripTint> createState() => _SideStripTintState();
}

final class _SideStripTintState extends State<SideStripTint> {
  _StripTints? _tints;
  late final _TintEntry _entry = _TintEntry(null, bleed: widget.bleed);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = context
        .dependOnInheritedWidgetOfExactType<_SideColumnScope>();
    final tints = scope?.tints;
    final color = scope?.column != null ? widget.color : null;
    if (!identical(tints, _tints)) {
      _tints?.remove(_entry);
      _entry.color = color;
      _tints = tints;
      tints?.add(_entry);
    } else if (_entry.color != color) {
      _entry.color = color;
      _tints?.changed();
    }
  }

  @override
  void didUpdateWidget(SideStripTint old) {
    super.didUpdateWidget(old);
    if (old.color == widget.color || _entry.color == null) return;
    _entry.color = widget.color;
    _tints?.changed();
  }

  @override
  void dispose() {
    _tints?.remove(_entry);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// A full-bleed page backdrop (a [Stack] child) that also runs under the
/// side navigation column (the Duo's 84 pt strip, left or right) instead
/// of stopping at the page edge, and tints that strip [stripColor] (see
/// [SideStripTint]). The page's own content stays in its safe area; the
/// enclosing [Stack] needs `clipBehavior: Clip.none`.
///
/// Inside the app the routers' Navigators clip each page to its bounds,
/// so on device the strip shows [stripColor]; where nothing clips the
/// backdrop reaches the window edge.
final class SideBleedBackdrop extends StatelessWidget {
  const SideBleedBackdrop({
    super.key,
    this.stripColor = SideStripTint.darkBackdrop,
    required this.child,
  });

  final Color stripColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_SideColumnScope>();
    final col = scope?.column;
    // Once the root spans the window for us (bleeding), the page already
    // covers the strip; until then (first frame) reach out under it.
    final out = col != null && !(scope?.bleeding ?? false);
    return Positioned(
      left: out && col.onLeft ? -col.width : 0,
      right: out && !col.onLeft ? -col.width : 0,
      top: 0,
      bottom: 0,
      child: SideStripTint(color: stripColor, bleed: true, child: child),
    );
  }
}

final class _SideSafeAreaState extends State<SideSafeArea> {
  final ColumnSlot _slot = ColumnSlot();
  final _StripTints _tints = _StripTints();
  bool _bleed = false;

  @override
  void initState() {
    super.initState();
    _tints.addListener(_onTints);
  }

  // A full-bleed page came or went: re-lay the page over / beside the
  // strips (same tree shape, so the navigator is never remounted).
  void _onTints() {
    if (_tints.bleed == _bleed) return;
    _bleed = _tints.bleed;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tints.removeListener(_onTints);
    _slot.dispose();
    _tints.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final left = mq.padding.left;
    final right = mq.padding.right;
    final data = (left == 0 && right == 0)
        ? mq
        : mq.removePadding(removeLeft: true, removeRight: true).copyWith(
              size: Size(
                math.max(0, mq.size.width - left - right),
                mq.size.height,
              ),
              // Hinges / folds are reported in window coordinates.
              displayFeatures: [
                for (final f in mq.displayFeatures)
                  DisplayFeature(
                    bounds: f.bounds.shift(Offset(-left, 0)),
                    type: f.type,
                    state: f.state,
                  ),
              ],
            );
    final wider = math.max(left, right);
    final hasColumn =
        wider >= SideSafeArea.kNavColumnMinWidth &&
        mq.size.shortestSide >= SideSafeArea.kNavColumnMinShortestSide;
    final onLeft = left >= right;
    final column = hasColumn
        ? SideNavColumn(onLeft: onLeft, width: wider, slot: _slot)
        : null;
    // The Navigators clip each page to its bounds, so a full-bleed page
    // (onboarding / welcome video) can only reach under the strip if the
    // page itself spans the window; its content keeps clear of the strip
    // through the MediaQuery side padding its SafeArea reads.
    final bleeding = hasColumn && _bleed;
    return CustomPaint(
      painter: _StripPainter(base: widget.color, tints: _tints),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Padding(
            padding: bleeding
                ? EdgeInsets.zero
                : EdgeInsets.only(left: left, right: right),
            child: MediaQuery(
              data: bleeding ? mq : data,
              child: _SideColumnScope(
                column: column,
                tints: _tints,
                bleeding: bleeding,
                child: widget.child,
              ),
            ),
          ),
          // The shell's navigation inside the column (Duo cover / inner
          // landscape); always present so the tree never changes shape.
          Positioned(
            top: 0,
            bottom: 0,
            left: hasColumn && onLeft ? 0 : null,
            right: hasColumn && !onLeft ? 0 : null,
            width: hasColumn ? wider : 0,
            // Its own Overlay: the column sits above the navigator, and
            // its buttons' tooltips need one.
            child: _SlotHost(slot: _slot, shown: hasColumn),
          ),
        ],
      ),
    );
  }
}

final class _SlotHost extends StatefulWidget {
  const _SlotHost({required this.slot, required this.shown});

  final ColumnSlot slot;
  final bool shown;

  @override
  State<_SlotHost> createState() => _SlotHostState();
}

final class _SlotHostState extends State<_SlotHost> {
  late final OverlayEntry _entry = OverlayEntry(
    builder: (context) => ValueListenableBuilder<Widget?>(
      valueListenable: widget.slot,
      builder: (context, w, _) =>
          widget.shown && w != null ? w : const SizedBox.shrink(),
    ),
  );

  @override
  void didUpdateWidget(_SlotHost old) {
    super.didUpdateWidget(old);
    if (old.shown != widget.shown) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _entry.markNeedsBuild();
      });
    }
  }

  // The entry lives as long as this Overlay (the app root): unmounting the
  // Overlay takes it down with it.
  @override
  Widget build(BuildContext context) => Overlay(initialEntries: [_entry]);
}
