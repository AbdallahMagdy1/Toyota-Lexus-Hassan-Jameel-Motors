import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/utils/bidi.dart';
import '../../core/utils/digits.dart';

/// Inputs whose value is Latin / digits (phone, e-mail, VIN, plate,
/// odometer, sign-in identity). The boards lay these out left-to-right but
/// pinned to the field's start edge — right-aligned in Arabic, left in
/// English — so the value never reverses and never jumps to the far side.

/// Text direction for a Latin value field: always LTR.
const TextDirection kLtrValueDirection = TextDirection.ltr;

/// Alignment for a Latin value field: the page's start edge.
TextAlign ltrValueAlign(BuildContext context) =>
    Directionality.of(context) == TextDirection.rtl
    ? TextAlign.right
    : TextAlign.left;

/// Phone input controller for Saudi numbers. Shows «+966 55 123 4567» with
/// a muted «+966» (ContactData / Sell1 boards) and hands the API back the
/// number in the same shape it came in ([payload]), so requests are
/// unchanged.
final class SaudiPhoneController extends TextEditingController {
  SaudiPhoneController([String? raw]) {
    setRaw(raw);
  }

  static const String prefix = '+966 ';

  // How the stored number was written: '+966', '966', '00966', '0' or ''.
  String _style = '0';

  /// Replaces the value with [raw] (as the API returns it).
  void setRaw(String? raw) {
    final s = (raw ?? '').trim();
    final d = s.replaceAll(RegExp(r'[^0-9+]'), '');
    if (d.startsWith('+966')) {
      _style = '+966';
    } else if (d.startsWith('00966')) {
      _style = '00966';
    } else if (d.startsWith('966')) {
      _style = '966';
    } else if (d.startsWith('0')) {
      _style = '0';
    } else if (d.isNotEmpty) {
      _style = '';
    }
    final p = splitSaudiPhone(s);
    text = s.isEmpty
        ? ''
        : p == null
        ? s
        : '$prefix${p.national}';
  }

  /// The national digits typed after «+966» (no spaces).
  String get nationalDigits {
    var d = text.replaceAll(RegExp(r'[^0-9]'), '');
    if (text.trimLeft().startsWith('+966')) d = d.substring(3);
    return d;
  }

  /// The number in the shape the API gave us (e.g. «+966500000000» or
  /// «0500000000»); what the field sent before it was formatted.
  String get payload {
    if (!text.trimLeft().startsWith('+966')) return text.trim();
    final n = nationalDigits;
    if (n.isEmpty) return '';
    return '$_style$n';
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    if (!text.startsWith('+966')) {
      return super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
    }
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return TextSpan(
      style: style,
      children: [
        TextSpan(
          text: '+966',
          style: TextStyle(color: muted),
        ),
        TextSpan(text: text.substring(4)),
      ],
    );
  }
}

/// Keeps a [SaudiPhoneController] value as «+966 5X XXX XXXX» while typing:
/// the prefix stays, at most nine national digits, grouped 2-3-4.
final class SaudiPhoneFormatter extends TextInputFormatter {
  const SaudiPhoneFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final t = latinDigits(newValue.text);
    if (t.isEmpty) return newValue;
    // A backspace into «+966» itself: keep the prefix.
    if (t.startsWith('+') && !t.startsWith('+966')) return oldValue;
    var d = t.replaceAll(RegExp(r'[^0-9]'), '');
    if (t.trimLeft().startsWith('+966')) {
      d = d.substring(3);
    } else if (d.startsWith('00966')) {
      d = d.substring(5);
    } else if (d.startsWith('966') && d.length > 9) {
      d = d.substring(3);
    }
    if (d.startsWith('0')) d = d.substring(1);
    if (d.length > 9) d = d.substring(0, 9);
    final b = StringBuffer(SaudiPhoneController.prefix);
    for (var i = 0; i < d.length; i++) {
      if (i == 2 || i == 5) b.write(' ');
      b.write(d[i]);
    }
    final out = d.isEmpty ? '' : b.toString();
    // Already formatted: keep the platform's selection (see
    // ThousandsFormatter — forcing the caret fights the keyboard).
    if (out == newValue.text) return newValue;
    return TextEditingValue(
      text: out,
      selection: TextSelection.collapsed(offset: out.length),
    );
  }
}

/// Groups an integer reading as «45,120» while typing (odometer, km).
final class ThousandsFormatter extends TextInputFormatter {
  const ThousandsFormatter({this.maxDigits = 7});

  final int maxDigits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var d = latinDigits(newValue.text).replaceAll(RegExp(r'[^0-9]'), '');
    if (d.length > maxDigits) d = d.substring(0, maxDigits);
    final out = groupThousands(d);
    // Already formatted (focus, a selection move, select-all, the iOS
    // edit menu): hand the platform's value back untouched. Forcing the
    // caret to the end on every update fought the keyboard — it put the
    // selection back, the formatter moved it again — and froze the
    // odometer sheet on a phone.
    if (out == newValue.text) return newValue;
    // Keep the caret after the same digit it followed.
    final caret = newValue.selection.isValid
        ? newValue.selection.extentOffset.clamp(0, newValue.text.length)
        : newValue.text.length;
    final digitsBefore = latinDigits(newValue.text.substring(0, caret))
        .replaceAll(RegExp(r'[^0-9]'), '')
        .length
        .clamp(0, d.length);
    var offset = out.length;
    for (var i = 0, seen = 0; i < out.length; i++) {
      if (seen == digitsBefore) {
        offset = i;
        break;
      }
      if (RegExp(r'[0-9]').hasMatch(out[i])) seen++;
    }
    return TextEditingValue(
      text: out,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}

/// The plain digits of a [ThousandsFormatter] value («45,120» → «45120»).
String ungroupDigits(String s) => latinDigits(s).replaceAll(RegExp(r'[^0-9]'), '');

/// «50 987 6543»: a Saudi mobile without its country code, grouped 2-3-4
/// (with the trunk 0, «050 987 6543»: 3-3-4) as the boards show it
/// (FinPersonal, AbsherFilled, FinanceLead). Anything that is not plain
/// digits and spaces, or longer than a national number, stays as given.
String groupSaudiNational(String s) {
  if (!RegExp(r'^[0-9 ]*$').hasMatch(s)) return s;
  final d = s.replaceAll(' ', '');
  final List<int> cuts;
  if (d.startsWith('0') && d.length <= 10) {
    cuts = const [3, 6];
  } else if (d.length <= 9) {
    cuts = const [2, 5];
  } else {
    return d;
  }
  final b = StringBuffer();
  for (var i = 0; i < d.length; i++) {
    if (cuts.contains(i)) b.write(' ');
    b.write(d[i]);
  }
  return b.toString();
}

/// «14,500»: [groupThousands] for a field that holds plain digits (and the
/// commas it put there); anything else stays as given.
String groupThousandsField(String s) =>
    RegExp(r'^[0-9,]*$').hasMatch(s) ? groupThousands(s) : s;

/// A controller whose value is always shown grouped by [group] — typed
/// input (after the field's formatters) and values set in code alike, so a
/// prefilled «14500» or «509876543» reads «14,500» / «50 987 6543». The
/// caret stays after the same digit. Readers strip the separators
/// ([ungroupDigits], or removing spaces) exactly as before.
final class GroupedDigitsController extends TextEditingController {
  GroupedDigitsController(this.group, {String? text})
    : super(text: text == null ? null : group(text));

  /// A Saudi mobile without its country code ([groupSaudiNational]).
  GroupedDigitsController.saudiNational({String? text})
    : this(groupSaudiNational, text: text);

  /// A whole amount or reading ([groupThousandsField]).
  GroupedDigitsController.thousands({String? text})
    : this(groupThousandsField, text: text);

  final String Function(String) group;

  @override
  set value(TextEditingValue newValue) {
    final out = group(newValue.text);
    if (out == newValue.text) {
      super.value = newValue;
      return;
    }
    super.value = TextEditingValue(
      text: out,
      selection: TextSelection.collapsed(
        offset: caretAfterSameDigits(newValue, out),
      ),
    );
  }

  /// Where the caret of [before] lands in [out]: after as many digits as
  /// it followed in [before] (the end when [before] had no selection).
  static int caretAfterSameDigits(TextEditingValue before, String out) {
    final text = before.text;
    final sel = before.selection;
    final caret = sel.isValid
        ? sel.extentOffset.clamp(0, text.length)
        : text.length;
    final digits = RegExp(r'[0-9]');
    final want = digits.allMatches(text.substring(0, caret)).length;
    if (caret == text.length) return out.length;
    var seen = 0;
    var i = 0;
    while (i < out.length && seen < want) {
      if (digits.hasMatch(out[i])) seen++;
      i++;
    }
    return i;
  }
}
