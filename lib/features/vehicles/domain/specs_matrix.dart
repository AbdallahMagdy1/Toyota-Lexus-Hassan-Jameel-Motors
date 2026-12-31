import 'key_specs.dart' show splitSpecLine;
import 'vehicle_models.dart';

/// Display tidy-up of a spec text as the server sends it (no figure is
/// changed): «اسطوانات» → «أسطوانات», «4-اسطوانات» / «3 -اسطوانات» →
/// «4 أسطوانات», the RPM abbreviation «د.د» → «دورة/دقيقة», and with
/// [isolate] a numeric range («6500 - 6600») kept left-to-right so it
/// never reads reversed in an Arabic line.
String tidySpecText(String v, {bool isolate = true}) {
  var s = v.replaceAll('اسطوان', 'أسطوان');
  s = s.replaceAllMapped(
    RegExp(r'(\d)\s*-\s*(أسطوان)'),
    (m) => '${m[1]}\u00A0${m[2]}',
  );
  s = s.replaceAll(RegExp(r'(?<!\S)د\.د(?!\S)'), 'دورة/دقيقة');
  // «2.5لتر» → «2.5 لتر»: a figure glued to its Arabic unit gets a space.
  s = s.replaceAllMapped(
    RegExp(r'(\d)([\u0621-\u064A])'),
    (m) => '${m[1]} ${m[2]}',
  );
  if (isolate) {
    s = s.replaceAllMapped(
      RegExp(r'\d[\d,.]*\s*[-–]\s*\d[\d,.]*'),
      (m) => '\u2066${m[0]}\u2069',
    );
  }
  return s;
}

/// One spec line: label + value per trim slug ('✓' = plain checkmark row).
final class SpecRow {
  const SpecRow({required this.label, required this.values});

  final String label;
  final Map<String, String> values; // trimSlug -> value

  /// True when at least one of [trimSlugs] has this spec.
  bool inAny(Iterable<String> trimSlugs) => trimSlugs.any((s) {
    final v = values[s]?.trim();
    return v != null && v.isNotEmpty && v != '—';
  });

  /// True when the selected trims don't all share the same value.
  bool differsAcross(Iterable<String> trimSlugs) {
    final vals = trimSlugs.map((s) => (values[s] ?? '—').trim()).toSet();
    return vals.length > 1;
  }
}

final class SpecSection {
  const SpecSection({required this.title, required this.rows});

  final String title;
  final List<SpecRow> rows;
}

/// The website's buildSpecsMatrix (VehicleDetail.tsx): each equipment
/// description+note line becomes a spec row — "label: value" splits on the
/// first colon, a colon-less line becomes a '✓' checkmark row, labels
/// longer than 80 chars are dropped. Row/section order = first-seen order.
List<SpecSection> buildSpecsMatrix(List<EquipmentRow> equipments, String lang) {
  final sectionOrder = <String>[];
  // section -> (label order, label -> trimSlug -> value)
  final sections = <String, (List<String>, Map<String, Map<String, String>>)>{};

  for (final e in equipments) {
    final sec = e.section(lang).trim();
    final slug = e.trimSlug ?? '';
    if (sec.isEmpty || slug.isEmpty) continue;

    final text = [e.description(lang), e.note(lang)]
        .where((s) => s.trim().isNotEmpty)
        .join('\n');

    for (var line in text.split('\n')) {
      line = line.trim();
      if (line.isEmpty) continue;

      // «label: value», «label figure» (torque, power — the server's own
      // figure, shown as written) or a feature line (✓).
      final split = splitSpecLine(line);
      final label = split.value.isEmpty
          ? split.label
          : tidySpecText(split.label);
      final value = split.value.isEmpty ? '✓' : tidySpecText(split.value);
      if (label.isEmpty || label.length > 80) continue;

      final bucket = sections.putIfAbsent(sec, () {
        sectionOrder.add(sec);
        return (<String>[], <String, Map<String, String>>{});
      });
      final byLabel = bucket.$2.putIfAbsent(label, () {
        bucket.$1.add(label);
        return <String, String>{};
      });
      byLabel.putIfAbsent(slug, () => value);
    }
  }

  return [
    for (final sec in sectionOrder)
      SpecSection(
        title: sec,
        rows: [
          for (final label in sections[sec]!.$1)
            SpecRow(label: label, values: sections[sec]!.$2[label]!),
        ],
      ),
  ];
}

/// Trims that actually appear in the equipment matrix, in trims-list order.
List<VehicleTrim> trimsInMatrix(
    List<VehicleTrim> trims, List<EquipmentRow> equipments) {
  final present = equipments.map((e) => e.trimSlug).whereType<String>().toSet();
  final filtered = trims.where((t) => present.contains(t.slug)).toList();
  return filtered.isEmpty ? trims : filtered;
}
