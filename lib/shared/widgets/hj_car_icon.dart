import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../icons/hj_icons.dart';
import 'chat_bubble_icon.dart';
import 'search_outline_icon.dart';

/// The app's car-related glyph: Tabler `steering-wheel` ([HjGlyph.steering])
/// — owner rule: no toy / drawn car art (a Tabler car reads as a toy too);
/// where a specific car is meant, show its real photo instead. Behaves like [Icon]: [size] and [color]
/// default from the ambient [IconTheme]; decorative unless [semanticLabel]
/// is set.
final class HjCarIcon extends StatelessWidget {
  const HjCarIcon({super.key, this.size, this.color, this.semanticLabel});

  final double? size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return HjGlyphIcon(
      HjGlyph.steering,
      size: size,
      color: color,
      semanticLabel: semanticLabel,
    );
  }
}

/// Draws an icon slot that holds either an [IconData] or a glyph widget
/// such as [HjCarIcon], at the slot's [size] and [color]. Lets IconData-typed
/// records and helpers carry the custom car without changing other entries.
///
/// The magnifiers map to the boards' stroked glyphs: «search» to the
/// outline lens, «search off» (no results) to the lens with an × inside.
Widget iconGlyph(Object icon, {double? size, Color? color}) {
  if (icon == Icons.search_off_rounded || icon == Icons.search_off) {
    return SearchOutlineIcon(size: size ?? 24, color: color, cross: true);
  }
  if (icon == Icons.search_rounded || icon == Icons.search) {
    return SearchOutlineIcon(size: size ?? 24, color: color);
  }
  // The mockup's round chat bubble (Account / Duo «الشكاوى» rows).
  if (icon == HjIcons.chat) return ChatBubbleIcon(size: size, color: color);
  if (icon is IconData) return Icon(icon, size: size, color: color);
  // The Tabler line glyphs (lib/shared/icons/hj_icons.dart).
  if (icon is HjGlyph) return HjGlyphIcon(icon, size: size, color: color);
  // Centred at its own size like an [Icon]: in a tight slot (a 60pt
  // category tile) the glyph would otherwise stretch to fill it.
  return Center(
    widthFactor: 1,
    heightFactor: 1,
    child: IconTheme.merge(
      data: IconThemeData(size: size, color: color),
      child: icon as Widget,
    ),
  );
}
