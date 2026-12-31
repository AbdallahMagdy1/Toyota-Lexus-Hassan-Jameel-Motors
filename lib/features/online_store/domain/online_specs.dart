import '../../vehicles/domain/vehicle_models.dart';

/// One spec line: "label: value" pair, or a plain feature bullet (value null).
final class OnlineSpecLine {
  const OnlineSpecLine(this.label, [this.value]);

  final String label;
  final String? value;
}

/// One tab of the "مواصفات السيارة" section (عام / الاضافات الخارجية / …).
final class OnlineSpecSection {
  const OnlineSpecSection(this.title, this.lines);

  final String title;
  final List<OnlineSpecLine> lines;
}

/// This stock car's own trim rows — the website's OnlineDetail filter
/// (`trimSlug === slug || trimProductId === productId`); the endpoint returns
/// every trim of the model group + year.
List<EquipmentRow> equipmentsForTrim(
    List<EquipmentRow> rows, String? slug, String? productId) {
  final s = (slug ?? '').toLowerCase();
  final p = (productId ?? '').trim();
  return rows
      .where((r) =>
          (s.isNotEmpty && (r.trimSlug ?? '').toLowerCase() == s) ||
          (p.isNotEmpty && (r.trimProductId ?? '').trim() == p))
      .toList();
}

/// Port of the website's buildSpecSections (OnlineDetail.tsx): rows sorted by
/// sectionId and grouped by section title; each description/note line is
/// trimmed of a leading "-"/"•"; "Label: value" (label ≤ 60 chars) becomes a
/// pair, anything else a feature bullet; duplicates dropped.
List<OnlineSpecSection> buildOnlineSpecSections(
    List<EquipmentRow> rows, String lang) {
  final sorted = [...rows]
    ..sort((a, b) => (a.sectionId ?? 0).compareTo(b.sectionId ?? 0));
  final order = <String>[];
  final sections = <String, List<OnlineSpecLine>>{};
  final bullet = RegExp(r'^[-•]\s*');

  for (final r in sorted) {
    final title = r.section(lang).trim();
    if (title.isEmpty) continue;
    final lines = [r.description(lang), r.note(lang)]
        .where((s) => s.trim().isNotEmpty)
        .join('\n')
        .split(RegExp(r'\r?\n'))
        .map((s) => s.trim().replaceFirst(bullet, ''))
        .where((s) => s.isNotEmpty)
        .toList();
    if (lines.isEmpty) continue;

    final list = sections.putIfAbsent(title, () {
      order.add(title);
      return <OnlineSpecLine>[];
    });
    for (final line in lines) {
      final c = line.indexOf(':');
      final label = c > 0 ? line.substring(0, c).trim() : line;
      final value = c > 0 ? line.substring(c + 1).trim() : '';
      final next = value.isNotEmpty && label.length <= 60
          ? OnlineSpecLine(label, value)
          : OnlineSpecLine(line);
      if (!list.any((l) => l.label == next.label && l.value == next.value)) {
        list.add(next);
      }
    }
  }
  return [for (final t in order) OnlineSpecSection(t, sections[t]!)];
}

/// Approximate interior swatch from the English interior name when the
/// palette has no interior image — the website's INTERIOR_HEX (trim colour
/// names are a small fixed vocabulary; unknown names get no dot).
int? interiorSwatchArgb(String? nameEn) {
  final interior = splitColorName(nameEn ?? '').$2;
  if (interior == null) return null;
  const table = <(String, int)>[
    (r'black', 0xFF1F1F1F),
    (r'b(ei|ie)e?ge|ivory', 0xFFD9C6A3),
    (r'fawn|tan|camel', 0xFFC39A6B),
    (r'hazel|saddle|brown|cognac', 0xFF7B5636),
    (r'bordeaux|burgundy|red|maroon|crim', 0xFF6E1F2B),
    (r'gr[ae]y|silver', 0xFF8D8F93),
    (r'white', 0xFFF2F2F0),
    (r'blue|navy', 0xFF24334F),
  ];
  for (final (re, argb) in table) {
    if (RegExp(re, caseSensitive: false).hasMatch(interior)) return argb;
  }
  return null;
}

/// "GRAY METALLIC /BEIGE" → ("GRAY METALLIC", "BEIGE") — exterior / interior.
(String?, String?) splitColorName(String name) {
  if (name.trim().isEmpty) return (null, null);
  final i = name.indexOf('/');
  if (i < 0) return (name.trim(), null);
  final ext = name.substring(0, i).trim();
  final inner = name.substring(i + 1).trim();
  return (ext.isEmpty ? null : ext, inner.isEmpty ? null : inner);
}

/// One trim's rows in the equipments payload (Specs board segment).
final class SpecTrim {
  const SpecTrim(this.key, this.name, this.rows);

  final String key;
  final String name;
  final List<EquipmentRow> rows;
}

/// Groups the equipments payload by trim (productId, else slug), keeping
/// the payload order. Rows without a trim key form one unnamed group.
List<SpecTrim> groupSpecTrims(List<EquipmentRow> rows) {
  final order = <String>[];
  final byKey = <String, List<EquipmentRow>>{};
  final names = <String, String>{};
  for (final r in rows) {
    final p = (r.trimProductId ?? '').trim();
    final key = p.isNotEmpty ? p : (r.trimSlug ?? '').trim();
    if (!byKey.containsKey(key)) {
      order.add(key);
      byKey[key] = [];
    }
    byKey[key]!.add(r);
    final n = (r.trimName ?? '').trim();
    if (n.isNotEmpty) names.putIfAbsent(key, () => n);
  }
  return [
    for (final k in order) SpecTrim(k, names[k] ?? k, byKey[k]!),
  ];
}

/// Approximate exterior paint from the English colour name — the swatch
/// fill shown under (and instead of a failed) palette swatch image, so a
/// colour always reads as a colour circle (OnlineCar board). Unknown names
/// → null (the caller draws a neutral outlined dot).
int? exteriorSwatchArgb(String? nameEn) {
  final exterior = splitColorName(nameEn ?? '').$1;
  if (exterior == null) return null;
  const table = <(String, int)>[
    (r'black|ebony|onyx', 0xFF1C1C1E),
    (r'white|pearl|quartz|ivory|snow', 0xFFF4F4F2),
    (r'silver|celestial|platinum', 0xFFC3C6CA),
    (r'gr[ae]y|graphite|gunmetal|grey|mercury|metal', 0xFF6E7176),
    (r'red|crimson|maroon|ruby|scarlet', 0xFFB0141F),
    (r'blue|navy|sapphire|azure|blueprint|indigo', 0xFF1F3A68),
    (r'green|olive|khaki', 0xFF3C5A40),
    (r'brown|bronze|copper|mocha', 0xFF6B4A2E),
    (r'beige|champagne|sand|tan', 0xFFD9C6A3),
    (r'gold|yellow', 0xFFC9A13B),
    (r'orange', 0xFFD9662B),
  ];
  for (final (re, argb) in table) {
    if (RegExp(re, caseSensitive: false).hasMatch(exterior)) return argb;
  }
  return null;
}
