import '../../core/theme/app_palette.dart';
import 'dart:math' as math;

import '../../core/utils/motion.dart';
import 'package:flutter/material.dart';
import '../layout/fold_layout.dart';
import '../../core/theme/theme_factory.dart' show kDarkSheetSurface;

import '../motion/motion_tokens.dart';
import '../../core/design/tokens.dart';

/// The app's unified modal bottom sheet: 80% height, top radius 24, 300ms
/// slide-up, finger-tracking drag-to-dismiss (snaps back under the
/// threshold). Implemented as a PageRoute so **Hero animations fly into
/// it** — showModalBottomSheet can't do that.
///
/// [sharedElement] (MOTION_V49 #10, the car card → car sheet open): the
/// Hero flies over 420 ms (Lexus 450 ms) on `ease.standard` while the sheet
/// body fades in and rises 8 px, instead of the full slide-up. Reduced
/// motion: the sheet shows at once.
///
/// [centredOnWide] (principle 8, the car / model sheets): on a window
/// ≥ 600 wide without a hinge or tabletop crease the sheet is a centred
/// card ≤ [sheetDialogMaxWidth] wide and ≤ 88% high — the same rule as
/// [showAppModalSheet] — still a PageRoute, so the Hero keeps its flight.
/// Phones (and a half-open fold) keep the bottom sheet.
Future<T?> showHeroBottomSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  double heightFactor = 0.8,
  bool sharedElement = false,
  bool centredOnWide = false,
}) {
  final m = MotionTheme.of(context);
  return Navigator.of(context, rootNavigator: true).push<T>(
    _SheetPageRoute<T>(
      builder: builder,
      heightFactor: heightFactor,
      centredOnWide: centredOnWide,
      shared: sharedElement
          ? (duration: m.ms(sharedElementMs), curve: m.standard)
          : null,
    ),
  );
}

/// Whether a [showHeroBottomSheet] with `centredOnWide` shows as a centred
/// card in the window of [window] (the root navigator's context): a
/// medium window or wider, flat (no hinge, no tabletop crease).
bool heroSheetCentred(BuildContext window) =>
    sheetsAsDialogs(window) &&
    verticalSeam(window) == null &&
    tabletopFold(window) == null;

/// MOTION_V49 #10 shared-element open length (Toyota ms).
const sharedElementMs = 420;

final class _SheetPageRoute<T> extends PageRoute<T> {
  _SheetPageRoute({
    required this.builder,
    required this.heightFactor,
    this.centredOnWide = false,
    this.shared,
  });

  final WidgetBuilder builder;
  final double heightFactor;
  final bool centredOnWide;

  /// A centred card on this window right now (re-read on every build, so
  /// a rotation / Split View resize switches between card and sheet).
  bool get _centred {
    if (!centredOnWide) return false;
    final nav = navigator;
    return nav != null && nav.mounted && heroSheetCentred(nav.context);
  }

  /// Shared-element timing (#10), or null for the plain sheet slide.
  final ({Duration duration, Curve curve})? shared;

  @override
  bool get opaque => false;

  /// Book posture: no dim — the sheet takes the end pane and the page
  /// stays as it is beside it ([sheetInEndPane]).
  bool get _book {
    final nav = navigator;
    return nav != null && nav.mounted && verticalSeam(nav.context) != null;
  }

  static final _dim = MediaInk.scrim.withValues(alpha: 0.55);

  @override
  Color? get barrierColor => _book && !_centred ? Colors.transparent : _dim;

  @override
  String? get barrierLabel => 'sheet';

  @override
  bool get barrierDismissible => true;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration =>
      shared?.duration ?? const Duration(milliseconds: 300);

  @override
  Duration get reverseTransitionDuration =>
      shared?.duration ?? const Duration(milliseconds: 220);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation) {
    if (_centred) return _centredCard(context);
    final Widget sheet = sheetInEndPane(context, Align(
      alignment: Alignment.bottomCenter,
      child: FractionallySizedBox(
        heightFactor: heightFactor,
        widthFactor: 1,
        child: _DraggableDismiss(
          onDismiss: () => Navigator.of(context).maybePop(),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            child: Material(
              color: sheetSurface(context),
              child: SafeArea(top: false, child: builder(context)),
            ),
          ),
        ),
      ),
    ));
    // Tabletop posture (a horizontal half-open fold): the sheet sits in
    // the LOWER half, with the controls, its buttons on screen — never
    // squeezed above the crease.
    if (tabletopFold(context) != null) {
      final size = MediaQuery.sizeOf(context);
      return DisplayFeatureSubScreen(
        anchorPoint: Offset(size.width / 2, size.height),
        child: sheet,
      );
    }
    return sheet;
  }

  /// The centred card: ≤ [sheetDialogMaxWidth] wide, 88% of the height
  /// (a fixed height: the car / model pages lay out in a bounded box),
  /// clear of the safe area; no drag (a dialog), no grab handle.
  Widget _centredCard(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: LayoutBuilder(
            builder: (context, box) => SizedBox(
              width: math.min(sheetDialogMaxWidth, box.maxWidth),
              height: math.min(size.height * 0.88, box.maxHeight),
              child: Material(
                color: sheetSurface(context),
                borderRadius: Corners.sheet,
                clipBehavior: Clip.antiAlias,
                child: MediaQuery.removePadding(
                  context: context,
                  removeTop: true,
                  removeBottom: true,
                  removeLeft: true,
                  removeRight: true,
                  child: _CentredSheetScope(child: Builder(builder: builder)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    if (_centred && shared == null) {
      // A dialog fades and scales in (at once under reduced motion).
      if (context.reduceMotion) return child;
      final curved =
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
          child: child,
        ),
      );
    }
    if (shared case (:final curve, duration: _)) {
      // The Hero carries the car; the body fades in and rises 8 px.
      final a = CurvedAnimation(parent: animation, curve: curve);
      return FadeTransition(
        opacity: a,
        child: AnimatedBuilder(
          animation: a,
          child: child,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, 8 * (1 - a.value)),
            child: child,
          ),
        ),
      );
    }
    return SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
          .animate(CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      )),
      child: child,
    );
  }
}

/// Whether a flow that is a sheet on wide windows opens as a full page
/// instead (owner decision: phone widths, < 600 — the PartDetail pattern).
/// Measured on the app window (the root navigator), so a phone-width pane
/// of a half-open fold keeps its sheet in that pane rather than a page
/// across the hinge; iPad, Fold and the Duo's inner screen keep sheets.
bool opensAsPhonePage(BuildContext context) {
  final root = Navigator.maybeOf(context, rootNavigator: true)?.context;
  final window = root != null && root.mounted ? root : context;
  return MediaQuery.sizeOf(window).width < 600;
}

/// The sheet surface: the page colour in light mode, the boards' raised
/// navy (`.dark .sheet`) in dark mode so a sheet never reads as the page.
Color sheetSurface(BuildContext context) {
  final theme = Theme.of(context);
  return theme.brightness == Brightness.dark
      ? kDarkSheetSurface
      : theme.scaffoldBackgroundColor;
}

/// Drop-in replacement for the app's showModalBottomSheet calls with the
/// same Instagram-style drag as [showHeroBottomSheet]: the WHOLE sheet
/// (its rounded surface included) tracks the finger from the chrome or by
/// pulling the content past its top, and dismisses past the threshold or
/// on a downward fling. Content keeps its own height (wrap-content sheets
/// stay wrap-content); the modal barrier still dismisses on tap.
Future<T?> showAppModalSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  Color? backgroundColor,
  bool useSafeArea = true,
  BoxConstraints? constraints,
}) {
  // Read on the caller's window: the modal route's DisplayFeatureSubScreen
  // already confines the sheet to one pane but drops the hinge from its
  // MediaQuery without narrowing the size, so the sheet could not tell.
  final navigator = Navigator.of(context, rootNavigator: true);
  final window = navigator.context;
  final seam = verticalSeam(context) ?? verticalSeam(window);
  final tabletop = tabletopFold(window);
  final localizations = MaterialLocalizations.of(context);
  final dim =
      Theme.of(context).bottomSheetTheme.modalBarrierColor ?? MediaInk.scrim.withAlpha(0x8A); // = black54
  // NAV_AUDIT #20 / principle 8: from a medium window up (iPad, Fold, the
  // Duo's inner screen) a sheet is a centred dialog ≤ [sheetDialogMaxWidth]
  // — never a full-width sheet over the sidebar / rail. A half-open book
  // keeps its start-pane sheet, tabletop its lower-half sheet.
  if (constraints == null &&
      seam == null &&
      tabletop == null &&
      sheetsAsDialogs(window)) {
    return navigator.push<T>(
      _CentredSheetRoute<T>(
        capturedThemes: InheritedTheme.capture(from: context, to: window),
        barrierLabel: localizations.scrimLabel,
        barrierColor: dim,
        builder: builder,
        backgroundColor: backgroundColor,
      ),
    );
  }
  return navigator.push<T>(_AppSheetRoute<T>(
    capturedThemes: InheritedTheme.capture(from: context, to: window),
    barrierLabel: localizations.scrimLabel,
    barrierOnTapHint:
        localizations.scrimOnTapHint(localizations.bottomSheetLabel),
    // Book posture (Duo_Half_Book_Store): the sheet opens in the END pane,
    // beside the page it came from, which stays undimmed in the start pane.
    modalBarrierColor: seam != null ? Colors.transparent : dim,
    // Tabletop posture: the sheet opens in the lower half (with the
    // controls), its buttons visible, not squeezed above the crease.
    anchorPoint: tabletop != null
        ? Offset(
            MediaQuery.sizeOf(window).width / 2,
            MediaQuery.sizeOf(window).height,
          )
        : seam != null
            ? Offset(
                Directionality.of(window) == TextDirection.rtl
                    ? 0
                    : MediaQuery.sizeOf(window).width,
                MediaQuery.sizeOf(window).height / 2,
              )
            : null,
    // Null keeps the theme's sheet width (M3: 640); wide layouts pass more.
    // An unfolded fold always gets the full width (owner requirement: no
    // centred column on foldables).
    // A half-open book fold: the sheet fills the end pane (below).
    constraints:
        constraints ??
        (isFoldOpen(context) || seam != null
            // minWidth: the sheet fills its pane; a bare BoxConstraints()
            // let it shrink to zero width on a half-open hinge.
            ? const BoxConstraints(minWidth: double.infinity)
            : null),
    isScrollControlled: true,
    useSafeArea: useSafeArea,
    // The surface lives INSIDE the drag wrapper so the whole sheet slides;
    // the framework's own chrome-only drag is replaced by ours.
    backgroundColor: Colors.transparent,
    elevation: 0,
    enableDrag: false,
    builder: (ctx) => sheetInEndPane(
      ctx,
      _DraggableDismiss(
        onDismiss: () => Navigator.of(ctx).maybePop(),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: Material(
            color: backgroundColor ?? sheetSurface(ctx),
            child: builder(ctx),
          ),
        ),
      ),
      wrapHeight: true,
      seam: seam,
    ),
  ));
}

/// Widest a sheet presented as a centred dialog gets (principle 8).
const double sheetDialogMaxWidth = 640;

/// Widest a side sheet (the filter drawer) gets (principle 8).
const double sideSheetMaxWidth = 420;

/// Whether sheets open as centred dialogs in the window of [context]
/// (the root navigator's): a medium window or wider (≥ 600).
bool sheetsAsDialogs(BuildContext context) => !opensAsPhonePage(context);

/// Whether [context] is inside a sheet shown as a centred dialog (its
/// grab handle then has nothing to grab: [SheetHandle] keeps the space).
bool inCentredSheet(BuildContext context) =>
    context.dependOnInheritedWidgetOfExactType<_CentredSheetScope>() != null;

final class _CentredSheetScope extends InheritedWidget {
  const _CentredSheetScope({required super.child});

  @override
  bool updateShouldNotify(_CentredSheetScope old) => false;
}

/// [showAppModalSheet] on a medium+ window: the sheet's content in a
/// centred card ≤ [sheetDialogMaxWidth] wide and ≤ 88% of the height,
/// above the keyboard, over a dim that covers the whole window (nav
/// included, like any dialog). Fades and scales in (at once under reduced
/// motion); tap outside or Esc / back closes it.
final class _CentredSheetRoute<T> extends PopupRoute<T> {
  _CentredSheetRoute({
    required this.builder,
    required this.capturedThemes,
    required this.barrierLabel,
    required this.barrierColor,
    this.backgroundColor,
  });

  final WidgetBuilder builder;
  final CapturedThemes capturedThemes;
  final Color? backgroundColor;

  @override
  final String? barrierLabel;

  @override
  final Color? barrierColor;

  @override
  bool get barrierDismissible => true;

  bool get _reduced {
    final c = navigator?.context;
    return c != null && (MediaQuery.maybeDisableAnimationsOf(c) ?? false);
  }

  @override
  Duration get transitionDuration =>
      _reduced ? Duration.zero : const Duration(milliseconds: 220);

  @override
  Duration get reverseTransitionDuration =>
      _reduced ? Duration.zero : const Duration(milliseconds: 160);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final size = MediaQuery.sizeOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return capturedThemes.wrap(
      SafeArea(
        child: AnimatedPadding(
          duration: _reduced ? Duration.zero : const Duration(milliseconds: 120),
          padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + keyboard),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: sheetDialogMaxWidth,
                maxHeight: size.height * 0.88,
              ),
              child: Builder(
                builder: (ctx) => Material(
                  color: backgroundColor ?? sheetSurface(ctx),
                  borderRadius: Corners.sheet,
                  clipBehavior: Clip.antiAlias,
                  child: MediaQuery.removeViewInsets(
                    context: ctx,
                    removeBottom: true,
                    child: MediaQuery.removePadding(
                      context: ctx,
                      removeBottom: true,
                      removeTop: true,
                      child: _CentredSheetScope(child: builder(ctx)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (_reduced) return child;
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
        child: child,
      ),
    );
  }
}

/// [showAppModalSheet]'s route (a plain modal bottom sheet route).
final class _AppSheetRoute<T> extends ModalBottomSheetRoute<T> {
  _AppSheetRoute({
    required super.builder,
    super.capturedThemes,
    super.barrierLabel,
    super.barrierOnTapHint,
    super.backgroundColor,
    super.elevation,
    super.constraints,
    super.modalBarrierColor,
    super.enableDrag,
    super.anchorPoint,
    super.useSafeArea,
    required super.isScrollControlled,
  });
}

/// A vertical hinge / half-open book fold (Duo_Half_Book_Store): the sheet
/// opens inside the END pane, beside the page it came from (which keeps the
/// start pane), at that pane's full width, never across the hinge — and
/// lays out for the pane ([PaneMediaQuery]). Anywhere else [sheet] is
/// returned as is. [wrapHeight] keeps a wrap-content sheet's own height.
/// [seam] overrides the hinge read from [context] (a modal route's
/// MediaQuery no longer carries it).
Widget sheetInEndPane(
  BuildContext context,
  Widget sheet, {
  bool wrapHeight = false,
  Rect? seam,
}) {
  seam ??= verticalSeam(context);
  if (seam == null) return sheet;
  final size = MediaQuery.sizeOf(context);
  final rtl = Directionality.of(context) == TextDirection.rtl;
  final pane = rtl ? seam.left : size.width - seam.right;
  return Align(
    alignment: AlignmentDirectional.bottomEnd,
    heightFactor: wrapHeight ? 1 : null,
    child: SizedBox(
      width: pane,
      child: PaneMediaQuery(
        size: Size(pane, size.height),
        removeStart: true,
        child: sheet,
      ),
    ),
  );
}

/// Finger-tracking drag-to-dismiss, Instagram-style: the sheet follows the
/// finger from ANYWHERE — the chrome (handle/edges) via a GestureDetector,
/// and the CONTENT via scroll-notification coordination: pulling an inner
/// scrollable past its top displaces the whole sheet instead of rubber-
/// banding, dragging back up re-seats it, and release dismisses past 22%
/// of the height or on a fast downward fling (springs back otherwise).
final class _DraggableDismiss extends StatefulWidget {
  const _DraggableDismiss({required this.child, required this.onDismiss});

  final Widget child;
  final VoidCallback onDismiss;

  @override
  State<_DraggableDismiss> createState() => _DraggableDismissState();
}

final class _DraggableDismissState extends State<_DraggableDismiss>
    with SingleTickerProviderStateMixin {
  double _offset = 0;
  // Created eagerly: a `late final` initialized on first use could be
  // touched for the first time inside dispose(), which crashes (ticker
  // lookup on a deactivated element).
  late final AnimationController _spring;
  late Tween<double> _offsetTween = Tween(begin: 0, end: 0);

  double get _height => MediaQuery.sizeOf(context).height * 0.8;

  @override
  void initState() {
    super.initState();
    _spring = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..addListener(() {
        setState(() => _offset = _offsetTween.evaluate(_spring));
      });
  }

  @override
  void dispose() {
    _spring.dispose();
    super.dispose();
  }

  void _settle(double velocity) {
    final fling = velocity > 700;
    if (fling || _offset > _height * 0.22) {
      widget.onDismiss();
      return;
    }
    _offsetTween = Tween(begin: _offset, end: 0);
    _spring.forward(from: 0);
  }

  void _end(DragEndDetails d, double height) =>
      _settle(d.primaryVelocity ?? 0);

  /// The content-drag half: vertical scrollables inside the sheet run on
  /// clamping physics (see build), so a finger-drag past the top surfaces as
  /// OverscrollNotification(overscroll < 0) — that displaces the sheet.
  /// While displaced, upward finger scroll re-seats it before the list moves
  /// visibly, and the drag's end settles exactly like a chrome drag.
  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;

    if (n is OverscrollNotification &&
        n.overscroll < 0 &&
        n.dragDetails != null) {
      _spring.stop();
      setState(() => _offset = (_offset - n.overscroll).clamp(0.0, _height));
    } else if (n is ScrollUpdateNotification &&
        n.dragDetails != null &&
        _offset > 0) {
      final delta = n.scrollDelta ?? 0;
      if (delta > 0) {
        setState(() => _offset = (_offset - delta).clamp(0.0, _height));
      }
    } else if (n is ScrollEndNotification && _offset > 0) {
      _settle(n.dragDetails?.primaryVelocity ?? 0);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final height = _height;
    return GestureDetector(
      onVerticalDragUpdate: (d) {
        _spring.stop();
        setState(() => _offset = (_offset + d.delta.dy).clamp(0.0, height));
      },
      onVerticalDragEnd: (d) => _end(d, height),
      child: Transform.translate(
        offset: Offset(0, _offset),
        child: NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          // Clamping physics inside sheets (also on iOS): the pull-past-top
          // gesture must reach US as an overscroll, not bounce the list.
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(
              physics: const ClampingScrollPhysics(),
              overscroll: false,
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// The sheet close «×» on a 44px disc. Boards pair the surfaces: a WHITE
/// sheet gets a grey (--surface2) disc, a grey sheet a white one, so the
/// disc colour follows the [Material] it sits on unless [background] is
/// given.
final class SheetCloseButton extends StatelessWidget {
  const SheetCloseButton({
    super.key,
    this.onPressed,
    this.background,
    this.iconSize = 24,
  });

  final VoidCallback? onPressed;
  final Color? background;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final under = Material.maybeOf(context)?.color;
    final disc = background ??
        (under == scheme.surface
            ? scheme.surfaceContainerHighest
            : scheme.surface);
    return IconButton(
      tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
      style: IconButton.styleFrom(
        backgroundColor: disc,
        foregroundColor: scheme.onSurface,
        minimumSize: const Size(44, 44),
        fixedSize: const Size(44, 44),
      ),
      onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
      icon: CloseGlyph(size: iconSize),
    );
  }
}

/// The boards' close «×»: the 24-unit `M6 6l12 12M18 6 6 18` path, 2-unit
/// round strokes in the ink colour — bolder and darker than Material's
/// close glyph (CalendarSheet, OnlineFilter, Job_*, CarMeter_Error…).
final class CloseGlyph extends StatelessWidget {
  const CloseGlyph({super.key, this.size = 24, this.color});

  /// The icon box (the strokes span half of it).
  final double size;

  /// Defaults to the ink (onSurface) — not a button's muted foreground.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.onSurface;
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _CloseGlyphPainter(c),
      ),
    );
  }
}

final class _CloseGlyphPainter extends CustomPainter {
  const _CloseGlyphPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.shortestSide / 24;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2 * u
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas
      ..drawLine(Offset(6 * u, 6 * u), Offset(18 * u, 18 * u), paint)
      ..drawLine(Offset(18 * u, 6 * u), Offset(6 * u, 18 * u), paint);
  }

  @override
  bool shouldRepaint(_CloseGlyphPainter old) => old.color != color;
}

/// Standard grab-handle for the sheets.
final class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    // A centred dialog cannot be dragged: keep the space, not the grip.
    if (inCentredSheet(context)) return const SizedBox(height: 20.5);
    return Center(
      child: Container(
        margin: const EdgeInsets.only(top: 10, bottom: 6),
        width: 42,
        height: 4.5,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    );
  }
}

/// Right-edge (start-aware) filter drawer as a route: slides in from the
/// trailing edge over a scrim — used for the online-store filters.
Future<T?> showEndDrawerSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  double widthFactor = 0.84,
  Color? backgroundColor,
}) {
  final isRtl = Directionality.of(context) == TextDirection.rtl;
  return Navigator.of(context, rootNavigator: true).push<T>(
    PageRouteBuilder<T>(
      opaque: false,
      barrierColor: MediaInk.scrim.withValues(alpha: 0.5),
      barrierDismissible: true,
      barrierLabel: 'filters',
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (context, _, _) => Align(
        alignment: isRtl ? Alignment.centerLeft : Alignment.centerRight,
        child: SizedBox(
          // A side sheet: [widthFactor] of a phone, never wider than
          // [sideSheetMaxWidth] (NAV_AUDIT #20: was 84% — ~990 pt on an
          // iPad).
          width: math.min(
            MediaQuery.sizeOf(context).width * widthFactor,
            sideSheetMaxWidth,
          ),
          height: double.infinity,
          child: Material(
            color:
                backgroundColor ?? Theme.of(context).scaffoldBackgroundColor,
            // OnlineFilter board: the panel's inner edge is rounded (20)
            // at the top and bottom.
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadiusDirectional.horizontal(
                  start: Radius.circular(20)),
            ),
            clipBehavior: Clip.antiAlias,
            child: SafeArea(child: builder(context)),
          ),
        ),
      ),
      transitionsBuilder: (context, animation, _, child) => context.reduceMotion
          ? child
          : SlideTransition(
        position: Tween<Offset>(
          begin: Offset(isRtl ? -1 : 1, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
        child: child,
      ),
    ),
  );
}
