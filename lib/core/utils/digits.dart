import 'package:flutter/services.dart';

/// Arabic-locale `intl` formatting returns Arabic-Indic digits (٠١٢…); the
/// approved design uses Western digits everywhere (prices, km, dates), so
/// formatted strings pass through this before they are shown.
String latinDigits(String s) {
  const arabicIndic = '٠١٢٣٤٥٦٧٨٩';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  final out = StringBuffer();
  for (final r in s.runes) {
    final ch = String.fromCharCode(r);
    var i = arabicIndic.indexOf(ch);
    if (i < 0) i = persian.indexOf(ch);
    if (i >= 0) {
      out.write(i);
    } else if (ch == '٬') {
      out.write(',');
    } else if (ch == '٫') {
      out.write('.');
    } else {
      out.write(ch);
    }
  }
  return out.toString();
}

/// Turns Arabic-Indic (٠-٩) and Persian (۰-۹) digits into 0-9 as they are
/// typed. Arabic-locale number pads type ٠١٢…; a bare
/// digits-only input filter silently drops them, so every
/// numeric field puts this formatter FIRST, before any filter or limit.
final class LatinDigitsFormatter extends TextInputFormatter {
  const LatinDigitsFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final t = newValue.text;
    final out = latinDigits(t);
    if (out == t) return newValue;
    // One code unit in, one out: the selection and composing ranges stay
    // valid as they are.
    return newValue.copyWith(text: out);
  }
}
