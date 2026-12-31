import 'package:intl/intl.dart' as intl;

/// THE number / price formatter (the consistency gate allows `NumberFormat`
/// and digit-grouping regexes only here).
///
/// Every number the app shows is grouped with Western digits and «,»
/// («128,280», «45,120 كم») in both languages — never the device locale's
/// digits — and is LTR-isolated where it sits inside Arabic text (see
/// `bidi.dart` [ltrIsolate] / [bidiValue]).

final RegExp _thousands = RegExp(r'\B(?=(\d{3})+(?!\d))');

/// «45000» → «45,000»: thousands separators in a run of digits (any other
/// characters are kept as they are).
String groupDigits(String digits) =>
    digits.replaceAllMapped(_thousands, (_) => ',');

/// A price: «128,280» for whole riyals, «1,195.50» with halalas.
String formatPrice(double v) =>
    groupDigits(v.toStringAsFixed(v % 1 == 0 ? 0 : 2));

/// A grouped number (odometer km, counts, monthly amounts): «45,120»,
/// «1,234.5». Always `en` digits, whatever the device locale.
String formatNumber(num v) => intl.NumberFormat.decimalPattern('en').format(v);

/// A grouped amount with exactly [decimals] decimals: «1,000.00».
String formatFixed(num v, {int decimals = 2}) => intl.NumberFormat(
  decimals <= 0 ? '#,##0' : '#,##0.${'0' * decimals}',
  'en',
).format(v);

/// A gateway / receipt amount: «SAR 1,000.00».
String formatSar(num v) => 'SAR ${formatFixed(v)}';
