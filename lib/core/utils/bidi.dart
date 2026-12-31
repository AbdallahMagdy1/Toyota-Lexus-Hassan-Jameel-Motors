import 'package:flutter/widgets.dart';

import '../format/app_numbers.dart' show groupDigits;

/// Bidi helpers for numbers, phones and IDs shown inside RTL (Arabic) UI.
///
/// A bare «+966 55 123 4567» or «1098••••32» laid out in an RTL paragraph
/// is reordered by the Unicode bidi algorithm («4567 123 55 966+»,
/// «32••••1098»). Wrapping the Latin / digit run in a first-strong-LTR
/// isolate (U+2066 … U+2069) keeps it in its written order while the
/// Arabic around it still flows right to left.

/// Left-to-right isolate (LRI).
const String kLri = '\u2066';

/// Pop directional isolate (PDI).
const String kPdi = '\u2069';

/// First-strong isolate (FSI): the run takes the direction of its first
/// letter («44,700 كم» RTL, «44,700 km» LTR).
const String kFsi = '\u2068';

final RegExp _arabic = RegExp(
  '[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF]',
);

// A run that starts and ends on a Latin letter or digit (an optional
// leading '+'), with the separators phones, IDs, plates, dates and e-mails
// use in between.
final RegExp _ltrRun = RegExp(
  r'\+?[A-Za-z0-9](?:[A-Za-z0-9 .,:/\-_@+•*#()]*[A-Za-z0-9)])?',
);

/// [s] as one unbreakable left-to-right run that does not rely on isolate
/// support: a left-to-right mark before every segment, non-breaking
/// spaces between them. Masked numbers («+966 50 ••• 4567») need it — the
/// bullets are neutral, and without strong marks around them the run read
/// «4567 ••• 50 966+» in an Arabic line even inside LRI…PDI.
String ltrRun(String s) {
  final t = s.replaceAll(RegExp('[\u2066-\u2069\u200E]'), '').trim();
  if (t.isEmpty) return t;
  return '\u200E${t.replaceAll(RegExp('[ \u00A0]+'), '\u00A0\u200E')}\u200E';
}

/// [s] wrapped in an LTR isolate — for a value that is entirely Latin
/// (a phone, VIN, plate, e-mail, masked ID). Idempotent; empty stays empty.
String ltrIsolate(String s) {
  if (s.isEmpty || s.startsWith(kLri)) return s;
  return '$kLri$s$kPdi';
}

/// Isolates every Latin / number run inside [s] so it keeps its written
/// order in an RTL paragraph. A value with no Arabic letters is isolated
/// whole. Text that has no Latin or digits is returned unchanged.
String isolateLtrRuns(String s) {
  if (s.isEmpty || s.contains(kLri)) return s;
  if (!_arabic.hasMatch(s)) {
    return RegExp(r'[A-Za-z0-9]').hasMatch(s) ? ltrIsolate(s) : s;
  }
  return s.replaceAllMapped(_ltrRun, (m) {
    final run = m.group(0)!;
    // A lone short number between Arabic words reads fine as is.
    if (RegExp(r'^\d{1,3}$').hasMatch(run)) return run;
    return ltrIsolate(run);
  });
}

/// A Saudi number split into the «+966» country code and the grouped
/// national part («55 123 4567»), as the ContactData / Sell boards show it.
/// Null when [raw] is not a recognisable Saudi mobile / landline.
({String code, String national})? splitSaudiPhone(String? raw) {
  var d = (raw ?? '').replaceAll(RegExp(r'[^0-9]'), '');
  if (d.isEmpty) return null;
  if (d.startsWith('00966')) {
    d = d.substring(5);
  } else if (d.startsWith('966')) {
    d = d.substring(3);
  }
  if (d.startsWith('0')) d = d.substring(1);
  if (d.length != 9) return null;
  // Mobile 5X XXX XXXX; landline 1X XXX XXXX share the 2-3-4 grouping.
  final national =
      '${d.substring(0, 2)} ${d.substring(2, 5)} ${d.substring(5)}';
  return (code: '+966', national: national);
}

/// «+966 55 123 4567» for a Saudi number (anything else as given), always
/// LTR-isolated so the plus sign never jumps to the end in RTL.
String formatSaudiPhone(String? raw) {
  final s = (raw ?? '').trim();
  if (s.isEmpty) return '';
  final p = splitSaudiPhone(s);
  return ltrIsolate(p == null ? s : '${p.code} ${p.national}');
}

/// A value cell's text: a bare phone number becomes «+966 55 123 4567»,
/// and every Latin / number run is LTR-isolated (IDs, VINs, plates,
/// e-mails, dates), so nothing reorders inside RTL rows.
String bidiValue(String v) {
  final s = v.trim();
  if (RegExp(r'^\+?[0-9][0-9 \-]{7,16}$').hasMatch(s) &&
      splitSaudiPhone(s) != null &&
      (s.startsWith('+') || s.startsWith('0') || s.startsWith('966'))) {
    return formatSaudiPhone(s);
  }
  return isolateLtrRuns(v);
}

/// «45,120» — thousands separators for an integer reading (odometer, km).
String groupThousands(String digits) {
  final d = digits.replaceAll(RegExp(r'[^0-9]'), '');
  if (d.isEmpty) return '';
  final trimmed = d.replaceFirst(RegExp(r'^0+(?=\d)'), '');
  return groupDigits(trimmed);
}

/// True when [s] has no Arabic letters (a phone, VIN, e-mail, date…).
bool isLatinValue(String s) => !_arabic.hasMatch(s);

/// [align] given in the ambient direction (start / end), as an absolute
/// side, for a Text laid out LTR inside an RTL page.
TextAlign absoluteAlign(TextAlign? align, TextDirection ambient) {
  final rtl = ambient == TextDirection.rtl;
  return switch (align ?? TextAlign.start) {
    TextAlign.start => rtl ? TextAlign.right : TextAlign.left,
    TextAlign.end => rtl ? TextAlign.left : TextAlign.right,
    final a => a,
  };
}

/// Text that keeps Latin / number runs in written order inside RTL.
/// A value with no Arabic (phone, ID, VIN, plate, e-mail, date) is laid out
/// as an LTR paragraph — the engine-independent fix (Flutter web's bidi
/// ignores isolate marks) — keeping its start / end side of the row.
/// Mixed text gets its Latin runs LTR-isolated. Drop-in for `Text(value)`.
final class BidiText extends StatelessWidget {
  const BidiText(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
  });

  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;

  @override
  Widget build(BuildContext context) {
    final latin = isLatinValue(data);
    return Text(
      latin ? data : isolateLtrRuns(data),
      textDirection: latin ? TextDirection.ltr : null,
      style: style,
      textAlign: latin
          ? absoluteAlign(textAlign, Directionality.of(context))
          : textAlign,
      maxLines: maxLines,
      overflow: overflow,
      softWrap: softWrap,
    );
  }
}

/// [parts] joined by [separator] with each part in its own isolate, so a
/// meta line such as «44,700 كم · ABC 12••» never reorders across the
/// separators (iPad_Home: the km unit drifted after the plate). Latin parts
/// are LTR-isolated; parts with Arabic are first-strong isolated with
/// their own Latin runs kept in written order. Blank parts are dropped.
String bidiJoin(Iterable<String> parts, {String separator = ' · '}) => parts
    .map((p) => p.trim())
    .where((p) => p.isNotEmpty)
    .map(
      (p) => p.contains(kLri) || p.startsWith(kFsi)
          ? p
          : isLatinValue(p)
          ? ltrIsolate(p)
          : '$kFsi${isolateLtrRuns(p)}$kPdi',
    )
    .join(separator);

/// «3.49%»: a percentage kept in written order inside RTL text (number,
/// then the sign — OfferFinForm board), LTR-isolated.
String ltrPercent(String value) => ltrIsolate('$value%');

/// A «·»-joined meta line: each all-Latin part (trim code, year) is one
/// left-to-right run so the dots stay between the parts in Arabic
/// («سيدان · ES350h · 2026», not «سيدان · · ES350h»).
String metaLine(Iterable<String> parts) => bidiJoin(parts);
