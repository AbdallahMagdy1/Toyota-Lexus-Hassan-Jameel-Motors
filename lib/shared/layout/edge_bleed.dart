import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Runs [child] [extent] past each side of the padded column it sits in —
/// a horizontal rail reaches the page's edges instead of stopping at the
/// gutter. Pair it with a clipping scroller (the default `Clip.hardEdge`)
/// and the rail's own [extent] padding: the cards then slide under the
/// gutters and stop there, never painting over a neighbouring pane or
/// image the way a `Clip.none` rail does on two-pane windows (Duo, iPad).
final class EdgeBleed extends SingleChildRenderObjectWidget {
  const EdgeBleed({super.key, required this.extent, required super.child});

  final double extent;

  @override
  RenderEdgeBleed createRenderObject(BuildContext context) =>
      RenderEdgeBleed(extent);

  @override
  void updateRenderObject(BuildContext context, RenderEdgeBleed renderObject) =>
      renderObject.extent = extent;
}

final class RenderEdgeBleed extends RenderProxyBox {
  RenderEdgeBleed(this._extent);

  double _extent;
  set extent(double value) {
    if (value == _extent) return;
    _extent = value;
    markNeedsLayout();
  }

  /// Unbounded width (no column to bleed out of): laid out as is.
  double get _bleed => constraints.hasBoundedWidth ? _extent : 0;

  @override
  void performLayout() {
    final c = child;
    if (c == null) {
      size = constraints.smallest;
      return;
    }
    if (!constraints.hasBoundedWidth) {
      c.layout(constraints, parentUsesSize: true);
      size = c.size;
      return;
    }
    final width = constraints.maxWidth + 2 * _extent;
    c.layout(constraints.copyWith(minWidth: width, maxWidth: width),
        parentUsesSize: true);
    size = constraints.constrain(Size(constraints.maxWidth, c.size.height));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final c = child;
    if (c != null) context.paintChild(c, offset + Offset(-_bleed, 0));
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.translateByDouble(-_bleed, 0, 0, 1);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final c = child;
    if (c == null) return false;
    return result.addWithPaintOffset(
      offset: Offset(-_bleed, 0),
      position: position,
      hitTest: (result, p) => c.hitTest(result, position: p),
    );
  }

  @override
  Rect get paintBounds =>
      Rect.fromLTWH(-_bleed, 0, size.width + 2 * _bleed, size.height);
}
