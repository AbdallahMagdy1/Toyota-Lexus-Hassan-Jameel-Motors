import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Two actions in a row — dialogs, sheets, sticky bars, cards (owner 11-02).
///
/// A button never wraps its label. Each button's natural one-line width (its
/// max intrinsic width: label, icon and padding, at the current text scale)
/// is measured against half the row:
///  * when both fit, the buttons sit side by side, equal width;
///  * otherwise the pair stacks: [primary] on top, [secondary] under it, both
///    full width — and a label still too long for the full width grows the
///    button's height (it wraps inside the button) instead of shrinking.
///
/// A render object (not a LayoutBuilder), so a pair inside an
/// IntrinsicHeight / IntrinsicWidth row (the Duo and iPad cards) lays out.
/// [primaryLabel] / [secondaryLabel] / [labelStyle] / [hPadding] document
/// the buttons for readers and tests; the measure is the buttons' own.
final class ActionPair extends StatelessWidget {
  const ActionPair({
    super.key,
    required this.secondary,
    required this.primary,
    required this.secondaryLabel,
    required this.primaryLabel,
    required this.labelStyle,
    this.hPadding = 16,
    this.gap = 8,
    this.primaryStart = false,
  });

  final Widget secondary;
  final Widget primary;
  final String secondaryLabel;
  final String primaryLabel;
  final TextStyle labelStyle;
  final double hPadding;
  final double gap;

  /// Side by side, [primary] at the reading start (a card's «book» first);
  /// by default it sits at the end, after [secondary] (dialogs: «إلغاء»
  /// then the action). Stacked, [primary] is always on top.
  final bool primaryStart;

  @override
  Widget build(BuildContext context) => _PairLayout(
    gap: gap,
    primaryStart: primaryStart,
    textDirection: Directionality.of(context),
    children: [primary, secondary],
  );
}

final class _PairLayout extends MultiChildRenderObjectWidget {
  const _PairLayout({
    required this.gap,
    required this.primaryStart,
    required this.textDirection,
    required super.children,
  });

  final double gap;
  final bool primaryStart;
  final TextDirection textDirection;

  @override
  RenderActionPair createRenderObject(BuildContext context) => RenderActionPair(
    gap: gap,
    primaryStart: primaryStart,
    textDirection: textDirection,
  );

  @override
  void updateRenderObject(BuildContext context, RenderActionPair ro) => ro
    ..gap = gap
    ..primaryStart = primaryStart
    ..textDirection = textDirection;
}

final class _PairData extends ContainerBoxParentData<RenderBox> {}

/// Lays out [primary, secondary]: side by side (equal halves) when both fit
/// their half on one line, else stacked (primary on top, full width).
final class RenderActionPair extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _PairData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _PairData> {
  RenderActionPair({
    required double gap,
    required bool primaryStart,
    required TextDirection textDirection,
  }) : _gap = gap,
       _primaryStart = primaryStart,
       _textDirection = textDirection;

  double _gap;
  set gap(double v) {
    if (v == _gap) return;
    _gap = v;
    markNeedsLayout();
  }

  bool _primaryStart;
  set primaryStart(bool v) {
    if (v == _primaryStart) return;
    _primaryStart = v;
    markNeedsLayout();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection v) {
    if (v == _textDirection) return;
    _textDirection = v;
    markNeedsLayout();
  }

  /// Whether the last layout stacked the pair (tests).
  bool get stacked => _stacked;
  bool _stacked = false;

  RenderBox get _primary => firstChild!;
  RenderBox get _secondary => childAfter(firstChild!)!;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _PairData) child.parentData = _PairData();
  }

  /// Either button's one-line width is over half the row.
  bool _stacks(double width) {
    if (!width.isFinite) return false;
    final half = (width - _gap) / 2;
    return _primary.getMaxIntrinsicWidth(double.infinity) > half + 0.5 ||
        _secondary.getMaxIntrinsicWidth(double.infinity) > half + 0.5;
  }

  @override
  double computeMinIntrinsicWidth(double height) => math.max(
    _primary.getMinIntrinsicWidth(double.infinity),
    _secondary.getMinIntrinsicWidth(double.infinity),
  );

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _primary.getMaxIntrinsicWidth(double.infinity) +
      _gap +
      _secondary.getMaxIntrinsicWidth(double.infinity);

  double _height(double width, double Function(RenderBox, double) h) {
    if (_stacks(width)) {
      return h(_primary, width) + _gap + h(_secondary, width);
    }
    final half = width.isFinite ? (width - _gap) / 2 : double.infinity;
    return math.max(h(_primary, half), h(_secondary, half));
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      _height(width, (c, w) => c.getMinIntrinsicHeight(w));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _height(width, (c, w) => c.getMaxIntrinsicHeight(w));

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final w = constraints.maxWidth;
    if (_stacks(w)) {
      final c = BoxConstraints.tightFor(width: w);
      final a = _primary.getDryLayout(c), b = _secondary.getDryLayout(c);
      return constraints.constrain(Size(w, a.height + _gap + b.height));
    }
    if (!w.isFinite) {
      final a = _primary.getDryLayout(const BoxConstraints());
      final b = _secondary.getDryLayout(const BoxConstraints());
      return constraints.constrain(
        Size(a.width + _gap + b.width, math.max(a.height, b.height)),
      );
    }
    final c = BoxConstraints.tightFor(width: (w - _gap) / 2);
    final a = _primary.getDryLayout(c), b = _secondary.getDryLayout(c);
    return constraints.constrain(Size(w, math.max(a.height, b.height)));
  }

  @override
  void performLayout() {
    final w = constraints.maxWidth;
    _stacked = _stacks(w);
    if (_stacked) {
      final c = BoxConstraints.tightFor(width: w);
      _primary.layout(c, parentUsesSize: true);
      _secondary.layout(c, parentUsesSize: true);
      (_primary.parentData! as _PairData).offset = Offset.zero;
      (_secondary.parentData! as _PairData).offset = Offset(
        0,
        _primary.size.height + _gap,
      );
      size = constraints.constrain(
        Size(w, _primary.size.height + _gap + _secondary.size.height),
      );
      return;
    }
    final finite = w.isFinite;
    final loose = finite
        ? BoxConstraints.tightFor(width: (w - _gap) / 2)
        : const BoxConstraints();
    _primary.layout(loose, parentUsesSize: true);
    _secondary.layout(loose, parentUsesSize: true);
    // Both at the row's height (equal buttons).
    final h = math.max(_primary.size.height, _secondary.size.height);
    for (final child in [_primary, _secondary]) {
      if (child.size.height != h) {
        child.layout(
          BoxConstraints.tightFor(width: child.size.width, height: h),
          parentUsesSize: true,
        );
      }
    }
    final first = _primaryStart ? _primary : _secondary;
    final second = _primaryStart ? _secondary : _primary;
    final total = first.size.width + _gap + second.size.width;
    final rtl = _textDirection == TextDirection.rtl;
    (first.parentData! as _PairData).offset = Offset(
      rtl ? total - first.size.width : 0,
      0,
    );
    (second.parentData! as _PairData).offset = Offset(
      rtl ? 0 : first.size.width + _gap,
      0,
    );
    size = constraints.constrain(Size(finite ? w : total, h));
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}

/// A single button's label that never wraps (owner 11-02): the first of
/// [options] that fits the button on one line at the current text scale
/// («أكمل الشراء بعربون 2,500», else «أكمل الشراء بعربون»); the last one
/// is used when none fits. Measured with the button's own text style.
final class FirstFitLabel extends StatelessWidget {
  const FirstFitLabel(this.options, {super.key, this.textAlign});

  final List<String> options;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final style = DefaultTextStyle.of(context).style;
      final scaler = MediaQuery.textScalerOf(context);
      final dir = Directionality.of(context);
      var pick = options.last;
      for (final o in options) {
        final tp = TextPainter(
          text: TextSpan(text: o, style: style),
          textDirection: dir,
          textScaler: scaler,
          maxLines: 1,
        )..layout(maxWidth: box.maxWidth.isFinite ? box.maxWidth : 1e9);
        final fits = !tp.didExceedMaxLines;
        tp.dispose();
        if (fits) {
          pick = o;
          break;
        }
      }
      return Text(pick, textAlign: textAlign);
    },
  );
}
