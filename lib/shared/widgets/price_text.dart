import 'package:flutter/material.dart';

import '../../core/format/app_numbers.dart';

export '../../core/format/app_numbers.dart' show formatPrice;

/// THE price formatter's widgets: the riyal glyph, server copy that may
/// carry «﷼», and [PriceText]. The consistency gate allows riyal literals
/// («﷼», «ر.س», U+FDFC) only here and in `core/format/app_numbers.dart`;
/// every price on screen goes through [PriceText] / [formatPrice] — never an
/// ad-hoc NumberFormat or a hand-built «X ر.س» string. Prices never
/// truncate (no maxLines / ellipsis) and are laid out LTR.

/// The Saudi Riyal symbol from the website's icomoon font (U+E900) — the
/// exact glyph the website CurrencyCode component renders before prices.
const String kRiyalGlyph = '\uE900';

/// The app language the riyal glyph is spoken in (`ar` / `en`); kept in
/// step with the app's LocaleCubit. The glyph is an icomoon private-use
/// character a screen reader reads as nothing, so every price would be
/// read without a currency; each glyph span carries this word instead.
String riyalSpeechLang = 'ar';

/// «ريال» / «SAR»: what VoiceOver / TalkBack say for the riyal glyph.
String get riyalSpokenWord => riyalSpeechLang == 'en' ? 'SAR' : 'ريال';

TextSpan riyalSpan({required double fontSize, Color? color}) => TextSpan(
  text: '$kRiyalGlyph ',
  semanticsLabel: '$riyalSpokenWord ',
  style: TextStyle(
    fontFamily: 'icomoon',
    fontStyle: FontStyle.normal,
    fontSize: fontSize * 0.82,
    color: color,
    height: 1,
  ),
);

/// «⃀ 12,000» inline: the riyal glyph, a narrow no-break space and the
/// grouped [amount] (from [formatPrice] / formatNumber) as one LTR run —
/// for a price inside a sentence. Inherits the surrounding text style.
TextSpan riyalAmountSpan(String amount) => TextSpan(
  children: [
    TextSpan(
      text: kRiyalGlyph,
      semanticsLabel: riyalSpokenWord,
      style: const TextStyle(fontFamily: 'icomoon'),
    ),
    TextSpan(text: '\u202F$amount'),
  ],
);

/// The Unicode riyal sign (U+FDFC «﷼»). System fonts often lack it and
/// draw a tofu box, so text that may carry it goes through [RiyalText].
const String kRiyalUnicode = '\uFDFC';

/// [text] as spans with every «﷼» swapped for the icomoon riyal glyph
/// ([kRiyalGlyph]), so a riyal sign in server copy («150 ﷼ خصم») never
/// depends on the system fonts.
TextSpan riyalAwareSpan(
  String text, {
  TextStyle? style,
  required double fontSize,
  Color? glyphColor,
}) {
  if (!text.contains(kRiyalUnicode)) return TextSpan(text: text, style: style);
  final parts = text.split(kRiyalUnicode);
  return TextSpan(
    style: style,
    children: [
      for (var i = 0; i < parts.length; i++) ...[
        if (parts[i].isNotEmpty) TextSpan(text: parts[i]),
        if (i < parts.length - 1)
          TextSpan(
            text: kRiyalGlyph,
            semanticsLabel: riyalSpokenWord,
            style: TextStyle(
              fontFamily: 'icomoon',
              fontStyle: FontStyle.normal,
              fontWeight: FontWeight.w400,
              fontSize: fontSize * 0.82,
              color: glyphColor,
              height: 1,
            ),
          ),
      ],
    ],
  );
}

/// A price as plain text, for copy that has to stay a String (a card
/// subtitle, a joined status line): «﷼ 1,234» LTR-isolated, so the sign
/// stays with its number in Arabic. Show it with [RiyalText], which draws
/// the sign in the riyal glyph. Never «1,234 ر.س».
String priceLabel(double v) => '\u2066$kRiyalUnicode ${formatPrice(v)}\u2069';

/// Drop-in for `Text(serverCopy)` where the copy may contain «﷼».
/// Screen readers still get the original text.
final class RiyalText extends StatelessWidget {
  const RiyalText(
    this.text, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
    this.textAlign,
  });

  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    if (!text.contains(kRiyalUnicode)) {
      return Text(
        text,
        style: style,
        maxLines: maxLines,
        overflow: overflow,
        textAlign: textAlign,
      );
    }
    final size =
        style?.fontSize ?? DefaultTextStyle.of(context).style.fontSize ?? 14;
    return Text.rich(
      riyalAwareSpan(text, fontSize: size),
      style: style,
      maxLines: maxLines,
      overflow: overflow,
      textAlign: textAlign,
      semanticsLabel: text,
    );
  }
}

/// "⃀ 128,280" price text (riyal glyph + number) with graceful fallback.
final class PriceText extends StatelessWidget {
  const PriceText({
    super.key,
    required this.price,
    required this.currency,
    required this.contactForPrice,
    this.fontSize,
    this.color,
  });

  final double? price;
  final String currency; // kept for call-site compatibility; glyph is used
  final String contactForPrice;
  final double? fontSize;

  /// Overrides both glyph and number color (else ink, like the mockup).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (price == null || price! <= 0) {
      return Text(
        contactForPrice,
        style: TextStyle(
          fontSize: (fontSize ?? 14) - 1,
          fontWeight: FontWeight.w700,
          color: color ?? scheme.onSurfaceVariant,
        ),
      );
    }
    final size = fontSize ?? 14;
    // A price never splits across lines («132,76/5» at 2× in a narrow
    // column): one line, scaled down only when the column is narrower
    // than the figure.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text.rich(
        softWrap: false,
        maxLines: 1,
        TextSpan(
          children: [
            riyalSpan(fontSize: size, color: color ?? scheme.onSurface),
            TextSpan(
              text: formatPrice(price!),
              style: TextStyle(
                fontSize: size,
                fontWeight: FontWeight.w700,
                fontStyle: FontStyle.normal,
                color: color,
              ),
            ),
          ],
        ),
        textDirection: TextDirection.ltr,
      ),
    );
  }
}
