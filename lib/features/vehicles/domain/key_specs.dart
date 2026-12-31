import 'specs_matrix.dart';
import 'vehicle_models.dart';

/// The headline specs a car page leads with. Every value comes from the
/// data as sent — the trim's / model's fields (hp, cylinders, seats, fuel,
/// hybrid) or a spec line of the equipments / model note («Max Torque: 203
/// N.m»); a spec the data lacks is left out, never shown as «—».
enum KeySpecKind {
  engine,
  power,
  torque,
  transmission,
  drive,
  economy,
  seats,
  fuel,
}

typedef KeySpec = ({KeySpecKind kind, String value});

/// One spec line: «label: value», or a colon-less feature line (value '').
typedef SpecLine = ({String label, String value});

/// One spec line split into label / value: «label: value» (website
/// buildSpecsMatrix rule); a colon-less line whose words are followed by a
/// figure («العزم الأقصى 203 ن.م / 4400 د.د») is that label and the figure
/// as written by the server; anything else is a feature (value '').
SpecLine splitSpecLine(String line) {
  final ci = line.indexOf(':');
  if (ci > 0 && ci < line.length - 1) {
    return (
      label: line.substring(0, ci).trim(),
      value: line.substring(ci + 1).trim(),
    );
  }
  final plain = line.replaceAll(':', '').trim();
  final m = RegExp(r'^(\D*[\p{L}]\D*?)\s+(\d.*)$', unicode: true)
      .firstMatch(plain);
  if (m != null) {
    final label = m.group(1)!.trim();
    // Words before the figure (not «5 ركاب», not a code like «2GR»).
    if (label.length >= 3 && !RegExp(r'[()]$').hasMatch(label)) {
      return (label: label, value: m.group(2)!.trim());
    }
  }
  return (label: plain, value: '');
}

/// Splits free spec text into lines.
List<SpecLine> specLinesOf(String text) => [
  for (var line in text.split('\n'))
    if ((line = line.trim()).isNotEmpty) splitSpecLine(line),
];

/// The spec lines of one trim in the equipments payload, in data order.
List<SpecLine> trimSpecLines(
  List<EquipmentRow> rows,
  String? trimSlug,
  String lang,
) {
  final s = (trimSlug ?? '').trim().toLowerCase();
  return [
    for (final r in rows)
      if (s.isEmpty || (r.trimSlug ?? '').trim().toLowerCase() == s)
        ...specLinesOf(
          [
            r.description(lang),
            r.note(lang),
          ].where((x) => x.trim().isNotEmpty).join('\n'),
        ),
  ];
}

final Map<KeySpecKind, RegExp> _labelRe = {
  KeySpecKind.engine: RegExp(
    r'^(?:engine|displacement|المحرك|محرك|سعة المحرك)',
    caseSensitive: false,
  ),
  KeySpecKind.power: RegExp(
    r'(?:max(?:imum)? output|horse ?power|\bpower\b|القوة|قدرة|حصان)',
    caseSensitive: false,
  ),
  KeySpecKind.torque: RegExp(r'(?:torque|العزم|عزم)', caseSensitive: false),
  KeySpecKind.transmission: RegExp(
    r'(?:transmission|gear ?box|ناقل)',
    caseSensitive: false,
  ),
  KeySpecKind.drive: RegExp(
    r'(?:wheel drive|\b[24]wd\b|\bawd\b|\b4x[24]\b|^دفع|نظام الدفع)',
    caseSensitive: false,
  ),
  KeySpecKind.economy: RegExp(
    r'(?:fuel (?:consumption|economy)|km/l|استهلاك|كفاءة)',
    caseSensitive: false,
  ),
  KeySpecKind.seats: RegExp(
    r'(?:passengers|seats|seating|ركاب|مقاعد)',
    caseSensitive: false,
  ),
};

/// «170 HP / 6600 RPM» → «170 HP»; «Continuous Variable Transmission
/// (CVT)» → «CVT»; otherwise the text as sent.
String _short(String v) {
  final paren = RegExp(r'\(([A-Z0-9-]{2,6})\)').firstMatch(v);
  if (paren != null) return paren.group(1)!;
  // Only a spaced slash separates two figures («170 HP / 6600 RPM»);
  // «Km/L» stays whole.
  final i = v.indexOf(' / ');
  return (i > 0 ? v.substring(0, i) : v).trim();
}

String _num(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

/// The headline specs of a trim, in the fixed order of [KeySpecKind].
/// [lines] are the trim's spec lines (else the model note's); the fields
/// win where both exist. [fuelLabel] names a hybrid / the fuel field.
List<KeySpec> keySpecsOf({
  required List<SpecLine> lines,
  double? hp,
  int? cylinders,
  int? seats,
  String? fuel,
  bool hybrid = false,
  required String hybridLabel,
  required String Function(int) cylindersLabel,
}) {
  String? fromLines(KeySpecKind k) {
    final re = _labelRe[k]!;
    for (final l in lines) {
      if (l.value.isNotEmpty && re.hasMatch(l.label)) return _short(l.value);
      // Colon-less feature lines («Front Wheel Drive (FWD)»).
      if (l.value.isEmpty &&
          (k == KeySpecKind.transmission ||
              k == KeySpecKind.drive ||
              k == KeySpecKind.seats) &&
          re.hasMatch(l.label)) {
        return _short(l.label);
      }
    }
    return null;
  }

  final out = <KeySpec>[];
  void add(KeySpecKind k, String? v) {
    final s = tidySpecText((v ?? '').trim(), isolate: false);
    if (s.isNotEmpty) out.add((kind: k, value: s));
  }

  add(
    KeySpecKind.engine,
    fromLines(KeySpecKind.engine) ??
        (cylinders == null ? null : cylindersLabel(cylinders)),
  );
  add(
    KeySpecKind.power,
    hp != null && hp > 0 ? _num(hp) : fromLines(KeySpecKind.power),
  );
  add(KeySpecKind.torque, fromLines(KeySpecKind.torque));
  add(KeySpecKind.transmission, fromLines(KeySpecKind.transmission));
  add(KeySpecKind.drive, fromLines(KeySpecKind.drive));
  add(KeySpecKind.economy, fromLines(KeySpecKind.economy));
  final seatLine = fromLines(KeySpecKind.seats);
  add(
    KeySpecKind.seats,
    seats != null && seats > 0
        ? '$seats'
        : RegExp(r'\d+').firstMatch(seatLine ?? '')?.group(0),
  );
  add(
    KeySpecKind.fuel,
    hybrid ? hybridLabel : ((fuel ?? '').trim().isEmpty ? null : fuel!.trim()),
  );
  return out.take(6).toList();
}

/// Rows whose value differs between [trimSlugs] (or every row when
/// [all]), per section — the «قارن الفئات» table.
List<SpecSection> compareSections(
  List<SpecSection> sections,
  List<String> trimSlugs, {
  bool all = false,
}) => [
  for (final s in sections)
    if (s.rows.where((r) => r.inAny(trimSlugs)).isNotEmpty)
      SpecSection(
        title: s.title,
        rows: [
          for (final r in s.rows)
            if (r.inAny(trimSlugs) && (all || r.differsAcross(trimSlugs))) r,
        ],
      ),
].where((s) => s.rows.isNotEmpty).toList();
