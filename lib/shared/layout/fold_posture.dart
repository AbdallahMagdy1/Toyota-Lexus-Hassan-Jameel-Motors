import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

import 'fold_layout.dart';

/// How a foldable window is folded right now — the ONE posture vocabulary
/// for half-folded layouts (mockup Duo_Half_Tabletop_* / Duo_Half_Book_*,
/// Fold_Half). Decided only from the reported fold / hinge, never from
/// the device:
///
/// - [flat]: no fold cuts the window (phones, tablets, an open foldable).
/// - [tabletop]: a HORIZONTAL fold / hinge — the live status sits above
///   the crease, the actions and navigation below it.
/// - [book]: a VERTICAL fold / hinge — two panes, one on each side of the
///   crease; nothing crosses it.
enum FoldPostureKind { flat, tabletop, book }

/// The posture plus the crease, in the coordinate space of the
/// [MediaQuery] it was read from (the app root's SideSafeArea shifts the
/// features with the page, so a page that fills the safe area can use
/// [crease] as local coordinates).
@immutable
final class FoldPosture {
  const FoldPosture._(this.kind, this.crease);

  static const flat = FoldPosture._(FoldPostureKind.flat, null);

  final FoldPostureKind kind;

  /// The fold / hinge bounds (a zero-width line for a fold); null when
  /// [flat].
  final Rect? crease;

  bool get isTabletop => kind == FoldPostureKind.tabletop;
  bool get isBook => kind == FoldPostureKind.book;

  /// No interactive control may sit within this distance of the crease
  /// (it is hard to hit on the bend).
  static const double keepClear = 12;

  /// Classifies [features] for a window of [size]. A hinge always splits;
  /// a fold only while half-opened (a flat open fold is one screen).
  static FoldPosture fromFeatures(List<DisplayFeature> features, Size size) {
    for (final f in features) {
      final splits =
          f.type == DisplayFeatureType.hinge ||
          (f.type == DisplayFeatureType.fold &&
              f.state == DisplayFeatureState.postureHalfOpened);
      if (!splits) continue;
      final b = f.bounds;
      final vertical = b.top <= 0 && b.height > b.width;
      if (vertical) return FoldPosture._(FoldPostureKind.book, b);
      final horizontal = b.left <= 0 && b.width >= size.width * 0.9;
      if (horizontal && b.top > 0) {
        return FoldPosture._(FoldPostureKind.tabletop, b);
      }
    }
    return flat;
  }

  /// The posture of the window [context] lays out in. Reads
  /// `MediaQuery.displayFeatures`: Android reports them natively; any
  /// other platform plugs in through [FoldPostureScope.source].
  static FoldPosture of(BuildContext context) => fromFeatures(
    MediaQuery.displayFeaturesOf(context),
    MediaQuery.sizeOf(context),
  );

  @override
  bool operator ==(Object other) =>
      other is FoldPosture && other.kind == kind && other.crease == crease;

  @override
  int get hashCode => Object.hash(kind, crease);

  @override
  String toString() => 'FoldPosture($kind, $crease)';
}

/// A platform source of fold / hinge features, in WINDOW coordinates
/// (logical pixels, like `MediaQuery.displayFeatures`). Android needs none
/// (Flutter reports its folds itself); an iOS foldable plugs a source in
/// once we know what its SDK reports (e.g. a method / event channel that
/// updates [value] on every posture change).
abstract interface class FoldFeatureSource
    implements ValueListenable<List<DisplayFeature>> {}

/// A [FoldFeatureSource] driven by hand — for an iOS bridge to update, and
/// for tests that inject a posture.
final class ManualFoldFeatureSource extends ValueNotifier<List<DisplayFeature>>
    implements FoldFeatureSource {
  ManualFoldFeatureSource([super.value = const []]);
}

/// Placed at the app root ABOVE SideSafeArea: merges the injected
/// [source]'s features into `MediaQuery.displayFeatures`, so every layout
/// rule (the shell's hinge pane, the tabletop split, [FoldPosture.of],
/// SideSafeArea's coordinate shift) works the same for an Android fold and
/// a plugged-in source. Without a source it is a pass-through.
final class FoldPostureScope extends StatelessWidget {
  const FoldPostureScope({super.key, this.source, required this.child});

  /// The app-wide source (null = the platform's own features only). Set it
  /// once at startup, before `runApp`, when a platform needs a bridge.
  static FoldFeatureSource? platformSource;

  final FoldFeatureSource? source;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final src = source;
    if (src == null) return child;
    return ValueListenableBuilder<List<DisplayFeature>>(
      valueListenable: src,
      child: child,
      builder: (context, injected, child) {
        if (injected.isEmpty) return child!;
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            displayFeatures: [...mq.displayFeatures, ...injected],
          ),
          child: child!,
        );
      },
    );
  }
}

/// Book posture (mockup Duo_Half_Book_*): [start] on the reading-start
/// side of the crease, [end] beyond it, each laid out as its own window
/// (a phone-width pane gets the phone layout). Nothing is drawn across the
/// crease. Needs a [FoldPosture.isBook] posture; the page must fill the
/// safe area up to the crease's far side (a rail, if any, on the start
/// edge): the end pane keeps its full width, the start pane takes the
/// rest.
final class BookPanes extends StatelessWidget {
  const BookPanes({
    super.key,
    required this.crease,
    required this.start,
    required this.end,
  });

  final Rect crease;
  final Widget start;
  final Widget end;

  /// Whether [context] lays out in one pane of a book posture (the panes
  /// drop the display features, so [FoldPosture.of] reads flat there).
  static bool inPane(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BookPaneMarker>() != null;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final endWidth = rtl ? crease.left : mq.size.width - crease.right;
    return LayoutBuilder(
      builder: (context, box) {
        final endW = endWidth.clamp(0.0, box.maxWidth);
        final startW = (box.maxWidth - endW - crease.width).clamp(
          0.0,
          box.maxWidth,
        );
        Widget pane(Widget child, double w, {required bool isStart}) =>
            SizedBox(
              width: w,
              child: MediaQuery(
                data: mq.copyWith(
                  size: Size(w, mq.size.height),
                  displayFeatures: const [],
                  // The crease side of each pane has no system inset.
                  padding: _strip(mq.padding, rtl, isStart),
                  viewPadding: _strip(mq.viewPadding, rtl, isStart),
                ),
                child: BookPaneMarker(child: child),
              ),
            );
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            pane(start, startW, isStart: true),
            SizedBox(width: crease.width),
            pane(end, endW, isStart: false),
          ],
        );
      },
    );
  }

  static EdgeInsets _strip(EdgeInsets e, bool rtl, bool isStart) {
    // The start pane's end edge and the end pane's start edge meet the
    // crease.
    final dropLeft = rtl ? isStart : !isStart;
    return dropLeft ? e.copyWith(left: 0) : e.copyWith(right: 0);
  }
}

/// Marks a subtree laid out in one pane of a book posture (the pane's
/// MediaQuery drops the display features); read with [BookPanes.inPane].
final class BookPaneMarker extends InheritedWidget {
  const BookPaneMarker({super.key, required super.child});

  @override
  bool updateShouldNotify(BookPaneMarker oldWidget) => false;
}

/// A page pushed over a book-posture window — a full page opened from a
/// phone-width pane on the root navigator (store search, part detail, the
/// buy flow), or one pushed inside the shell over a page that splits at
/// the crease: laid out in the START pane only, as its whole window, the
/// end pane a plain page surface — never across the crease. Anywhere else
/// (no book posture, or the page already sits in one pane) [child] as is.
final class BookStartPane extends StatelessWidget {
  const BookStartPane({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final posture = FoldPosture.of(context);
    if (!posture.isBook) return child;
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: BookPanes(
        crease: posture.crease!,
        start: child,
        end: const SizedBox.shrink(),
      ),
    );
  }
}

/// Set by the shell where it hands a page beside the rail a narrower
/// phone window than the real one (a medium window whose content area is
/// < 600 wide): the window's real size, so a page with a two-pane board
/// for that window can take it back ([FoldWindowRestore]).
final class NarrowedWindow extends InheritedWidget {
  const NarrowedWindow({super.key, required this.size, required super.child});

  /// The window size before the shell narrowed it.
  final Size size;

  static Size? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NarrowedWindow>()?.size;

  @override
  bool updateShouldNotify(NarrowedWindow old) => old.size != size;
}

/// Gives [child] the real window back when the shell narrowed it beside
/// the rail and that window is an open fold that is NOT a book window
/// (Fold_Open_Narrow / Fold_BuyContract_Narrow, 690x830: two panes beside
/// the rail). A book window (the Duo inner 669x951) keeps the phone
/// window it was given.
final class FoldWindowRestore extends StatelessWidget {
  const FoldWindowRestore({super.key, required this.child});

  final Widget child;

  /// Whether a page narrowed from [window] gets it back.
  static bool restores(Size window) =>
      appLayoutFor(window) == AppLayout.fold && !isBookWindow(window);

  @override
  Widget build(BuildContext context) {
    final window = NarrowedWindow.of(context);
    if (window == null || !restores(window)) return child;
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(size: window),
      child: child,
    );
  }
}
