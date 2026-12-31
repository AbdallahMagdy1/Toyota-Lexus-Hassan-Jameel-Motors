import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';

import 'fold_posture.dart' show BookPaneMarker, FoldPosture;

/// THE app's window layouts — one per window, decided only from the window
/// size (and the hinge, if any), never from the device. Every layout
/// switch (the shell, home, store, parts…) reads [appLayoutOf], so a given
/// window always gets exactly one layout:
///
/// - [phone]: < 600 wide (every phone in portrait).
/// - [phoneLandscape]: ≥ 600 wide but < 600 tall (844x390, 932x430,
///   812x375), or 600–679 wide and not tall — phone layouts, bottom bar.
/// - [tabletPortrait]: 600–839 wide and tall (h ≥ 1.3 w) — iPad mini
///   744x1133, iPad 820x1180.
/// - [fold]: 680–839 wide, not tall — unfolded 820x1000 / 690x830, and an
///   iPad split-view window 778x820. Every page uses the full width.
///   Also a BOOK window ([isBookWindow]): 600–743 wide and tall, narrower
///   than any full-screen iPad (the smallest, iPad mini, is 744 wide) — an
///   unfolded book foldable that reports no hinge (669x951). It gets the
///   Fold_* layouts (two panes where a board has them, tab bar under the
///   start pane) instead of the iPad-portrait column.
/// - [rail]: 840–1099 wide, ≥ 600 tall (1024x768).
/// - [sidebar]: ≥ 1100 wide, ≥ 600 tall (1180x820, 1194x834, 1366x1024).
///
/// A vertical half-open hinge is handled by the shell: it gives the page
/// the start pane as its whole window ([PaneMediaQuery]), so the page
/// classifies that pane (a phone-width pane → [phone]).
enum AppLayout {
  phone,
  phoneLandscape,
  tabletPortrait,
  fold,
  rail,
  sidebar;

  /// Navigation sits on the start edge (rail or sidebar) instead of the
  /// floating bottom tab bar.
  bool get hasSideNav => this == rail || this == sidebar;

  /// Phone-class windows: the phone layouts, bottom tab bar, full width.
  bool get isPhone => this == phone || this == phoneLandscape;
}

/// Minimum window height for the side navigation (the rail's column of
/// tabs + foot items needs ~470 px); shorter windows keep the bottom bar.
const double kSideNavMinHeight = 600;

/// Pure classifier behind [appLayoutOf] (unit-testable).
AppLayout appLayoutFor(Size size) {
  final w = size.width;
  final h = size.height;
  if (w < 600) return AppLayout.phone;
  if (h < kSideNavMinHeight) return AppLayout.phoneLandscape;
  if (w < 840) {
    if (isBookWindow(size)) return AppLayout.fold;
    if (h >= w * 1.3) return AppLayout.tabletPortrait;
    return w >= 680 ? AppLayout.fold : AppLayout.phoneLandscape;
  }
  return w < 1100 ? AppLayout.rail : AppLayout.sidebar;
}

/// Smallest full-screen iPad width in portrait (iPad mini, 744x1133).
const double kMinTabletPortraitWidth = 744;

/// An unfolded book-shaped window without a reported hinge: medium width
/// (600 up to [kMinTabletPortraitWidth]), at least [kSideNavMinHeight]
/// tall and portrait (h ≥ 1.3 w). Size only — never the device: a phone
/// is < 600 wide, every full-screen iPad portrait is ≥ 744 wide, and a
/// flat/hinged Android fold (690x830, 820x1000) is not this tall.
bool isBookWindow(Size size) =>
    size.width >= 600 &&
    size.width < kMinTabletPortraitWidth &&
    size.height >= kSideNavMinHeight &&
    size.height >= size.width * 1.3;

/// Width from which a page shows its wide (iPad_ / Fold_) layout.
const double kWideLayoutMinWidth = 680;

/// Whether a page laying out in [width] (its LayoutBuilder max width or
/// the window width) gets its wide (iPad_ / Fold_) layout: from
/// [kWideLayoutMinWidth], or from 600 in a book window ([isBookWindow]),
/// which follows the Fold_* boards. A fold pane (< 600) stays phone.
bool wideLayoutAt(BuildContext context, double width) =>
    width >= kWideLayoutMinWidth ||
    (width >= 600 && isBookWindow(MediaQuery.sizeOf(context)));

/// The layout for the window this [context] lays out in.
AppLayout appLayoutOf(BuildContext context) =>
    appLayoutFor(MediaQuery.sizeOf(context));

/// Unfolded book-style foldable (mockup Fold_*), flat: two equal panes at
/// the hinge. False while a vertical hinge / half-open fold cuts the
/// window — the page then lives in one pane ([verticalSeam]).
bool isFoldOpen(BuildContext context) =>
    appLayoutOf(context) == AppLayout.fold && verticalSeam(context) == null;

bool _splits(DisplayFeature f) =>
    f.type == DisplayFeatureType.hinge ||
    (f.type == DisplayFeatureType.fold &&
        f.state == DisplayFeatureState.postureHalfOpened);

/// A vertical hinge, or a vertical fold that is half-open (book posture),
/// cutting the window — null on phones, tablets and flat foldables.
Rect? verticalSeam(BuildContext context) {
  for (final f in MediaQuery.displayFeaturesOf(context)) {
    final vertical = f.bounds.top <= 0 && f.bounds.height > f.bounds.width;
    if (vertical && _splits(f)) return f.bounds;
  }
  return null;
}

/// A horizontal fold that is half-open (tabletop posture, mockup
/// Fold_Half): the glanceable part sits above it, the controls below.
/// Null on every flat screen.
Rect? tabletopFold(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  for (final f in MediaQuery.displayFeaturesOf(context)) {
    final horizontal = f.bounds.left <= 0 && f.bounds.width >= size.width * 0.9;
    if (horizontal && _splits(f) && f.bounds.top > 0) return f.bounds;
  }
  return null;
}

/// Gives [child] one pane of the window as its whole window: the size,
/// the system padding on the hinge side and the display features are
/// rewritten, so everything below lays out (and classifies with
/// [appLayoutOf]) for the pane — a half-open book fold shows the page on
/// one phone-width screen, never a wide layout squeezed into half.
final class PaneMediaQuery extends StatelessWidget {
  const PaneMediaQuery({
    super.key,
    required this.size,
    required this.child,
    this.removeStart = false,
    this.removeEnd = false,
    this.removeTop = false,
  });

  final Size size;
  final Widget child;

  /// Drop the system padding on that side (it belongs to the other pane).
  final bool removeStart, removeEnd, removeTop;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    EdgeInsets strip(EdgeInsets e) => e.copyWith(
      left: (rtl ? removeEnd : removeStart) ? 0 : e.left,
      right: (rtl ? removeStart : removeEnd) ? 0 : e.right,
      top: removeTop ? 0 : e.top,
    );
    return MediaQuery(
      data: mq.copyWith(
        size: size,
        padding: strip(mq.padding),
        viewPadding: strip(mq.viewPadding),
        displayFeatures: const [],
      ),
      // A pane of a half-open book: say so below (the features are gone).
      child: FoldPosture.fromFeatures(mq.displayFeatures, mq.size).isBook
          ? BookPaneMarker(child: child)
          : child,
    );
  }
}

/// Placed by the shell around a page that splits at a book-posture crease:
/// the page gets a flat-fold window centred on the crease (its Fold_*
/// two equal panes then meet exactly there). Pages whose wide layout is
/// not two equal halves read [of] to split in halves instead.
final class CreaseSplit extends InheritedWidget {
  const CreaseSplit({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CreaseSplit>() != null;

  @override
  bool updateShouldNotify(CreaseSplit old) => false;
}

/// Two equal panes split at the hinge (mockup Fold_*): [start] on the
/// reading-start side (right in Arabic), [end] beyond the hinge.
final class FoldPanes extends StatelessWidget {
  const FoldPanes({super.key, required this.start, required this.end});

  final Widget start;
  final Widget end;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Fold_* boards (side-rail redesign): two equal panes, no hinge
        // line drawn between them.
        Expanded(child: start),
        Expanded(child: end),
      ],
    );
  }
}
