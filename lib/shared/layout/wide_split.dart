import 'package:flutter/material.dart';

import 'fold_layout.dart' show wideLayoutAt;

/// Hub / form pages on wide windows (the account / cart / protection
/// two-pane pattern): from the wide-layout width ([wideLayoutAt]: 680, or
/// 600 in a book window) the page's sections sit in two scrolling panes
/// side by side, capped at [maxWidth] and centred — never one phone column
/// stretched across 700–1100 px. Narrower (phones, a fold pane, the shell's
/// iPad-portrait column) it is one list capped at [narrowMaxWidth].
///
/// Decided from the width the page actually lays out in (LayoutBuilder),
/// never the device, so Toyota / Lexus, iOS / Android and every posture
/// get the same layout for the same pane.
final class WideSplit extends StatelessWidget {
  const WideSplit({
    super.key,
    required this.start,
    required this.end,
    this.padding = EdgeInsets.zero,
    this.maxWidth = 1100,
    this.narrowMaxWidth = 640,
    this.startFlex = 1,
    this.endFlex = 1,
    this.single,
  });

  /// Sections of the start pane (right in Arabic), then [end]'s; one list
  /// in this order when narrow.
  final List<Widget> start, end;

  /// Each list's padding (both panes, and the single list).
  final EdgeInsetsGeometry padding;

  /// Cap of the two panes together.
  final double maxWidth;

  /// Cap of the single list.
  final double narrowMaxWidth;

  final int startFlex, endFlex;

  /// The single list's sections when its order differs from [start] then
  /// [end] (defaults to both, in that order).
  final List<Widget>? single;

  /// Whether a page laying out in [width] shows two panes.
  static bool splits(BuildContext context, double width) =>
      width.isFinite && wideLayoutAt(context, width);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        if (!splits(context, box.maxWidth)) {
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: narrowMaxWidth),
              child: ListView(
                padding: padding,
                children: single ?? [...start, ...end],
              ),
            ),
          );
        }
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: startFlex,
                  // Each pane clips its own sideways overflow (a bank
                  // carousel with Clip.none painted over the other pane:
                  // a vertical list only clips along its scroll axis).
                  child: ClipRect(
                    child: ListView(
                    key: const ValueKey('wide-split-start'),
                    padding: padding,
                    children: start,
                  ),
                  ),
                ),
                Expanded(
                  flex: endFlex,
                  // Each pane clips its own sideways overflow (a bank
                  // carousel with Clip.none painted over the other pane:
                  // a vertical list only clips along its scroll axis).
                  child: ClipRect(
                    child: ListView(
                    key: const ValueKey('wide-split-end'),
                    padding: padding,
                    children: end,
                  ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
