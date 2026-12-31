import 'package:flutter/material.dart';

import '../icons/hj_icons.dart';

/// App-wide icon tokens whose glyph is drawn by the app rather than taken
/// from the Material font.
abstract final class HjIcons {
  /// Chat / message («رسالة», «أرسل رسالة», «الشكاوى والملاحظات»). The
  /// value is the closest Material glyph so a renderer that does not go
  /// through [HjIcon] still shows a sensible fallback; [HjIcon] swaps it for
  /// the mockup's round bubble ([ChatBubbleIcon]).
  static const IconData chat = Icons.chat_bubble_outline_rounded;
}

/// Drop-in for [Icon] that renders the app-drawn glyph for the [HjIcons]
/// tokens and a plain [Icon] for everything else.
final class HjIcon extends StatelessWidget {
  const HjIcon(this.icon, {super.key, this.size, this.color});

  /// An [IconData], an [HjGlyph] (Tabler line glyph) or an [HjIcons]
  /// token.
  final Object? icon;
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) => icon == HjIcons.chat
      ? ChatBubbleIcon(size: size, color: color)
      : icon is HjGlyph
      ? HjGlyphIcon(icon! as HjGlyph, size: size, color: color)
      : Icon(icon as IconData?, size: size, color: color);
}

/// The mockup's round chat bubble (Lucide «message-circle», 24×24, stroke
/// 1.8): `M21 12a8 8 0 0 1-12 7l-5 1 1-4a8 8 0 1 1 16-4z`. Material only
/// ships square / rounded-rect message glyphs.
final class ChatBubbleIcon extends StatelessWidget {
  const ChatBubbleIcon({super.key, this.size, this.color});

  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final s = size ?? theme.size ?? 24;
    final c = color ?? theme.color ?? Theme.of(context).colorScheme.onSurface;
    // Like [Icon]: keeps its size and centres itself in a larger slot.
    return ExcludeSemantics(
      child: Align(
        widthFactor: 1,
        heightFactor: 1,
        child: SizedBox.square(
          dimension: s,
          child: CustomPaint(painter: ChatBubblePainter(c)),
        ),
      ),
    );
  }
}

/// Paints [ChatBubbleIcon]; public so tests can check the outline.
final class ChatBubblePainter extends CustomPainter {
  const ChatBubblePainter(this.color);

  final Color color;

  /// The bubble outline in the 24×24 design box.
  static Path outline() => Path()
    ..moveTo(21, 12)
    // a8 8 0 0 1 -12 7
    ..arcToPoint(const Offset(9, 19), radius: const Radius.circular(8))
    // l-5 1 1-4
    ..lineTo(4, 20)
    ..lineTo(5, 16)
    // a8 8 0 1 1 16-4
    ..arcToPoint(
      const Offset(21, 12),
      radius: const Radius.circular(8),
      largeArc: true,
    )
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    canvas.drawPath(
      outline(),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant ChatBubblePainter old) => old.color != color;
}
