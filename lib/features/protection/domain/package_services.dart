/// Parser for the server's protection-package description text.
///
/// The backend sends one plain-text block per language, shaped like:
///
/// ```text
/// 1-\tFull-body heat-insulating tint for the car.
/// 2-\tProtection for the front …, including 9 Parts:
/// -\tHeadlight\t      -\tFront Bumper
/// …
/// Free services:            (Arabic: «>الخدمات المجانية:»)
/// -\tDoor seals from cracking protection
/// Features:
/// -\tExpert installers
/// ```
///
/// Rules (display only; the text itself is never changed beyond spacing):
/// * «N-» at the start of a line starts a numbered service; the rest of the
///   line is ONE sentence (hyphens inside words — «Full-body» — never split).
/// * a «-» item list (several per line, column-aligned with tabs or runs of
///   spaces) belongs to the service or section above it.
/// * «Free services» / «Features» (and the Arabic headers) start a section.
/// * the service title is its first clause: the text before «وتشمل» /
///   «, including» / a trailing bracket; the rest is kept as [detail], so
///   every word of the server text stays reachable.
library;

enum ServiceKind { service, free, features }

final class PackageService {
  const PackageService({
    required this.kind,
    required this.title,
    this.number,
    this.detail,
    this.items = const [],
  });

  final ServiceKind kind;

  /// The server's own number («1» of «1-…»), or null for a keyword section.
  final int? number;

  /// First clause of the service sentence, or the section header
  /// («Free services»). Never a bare number.
  final String title;

  /// The rest of the sentence after [title] («including 9 Parts»,
  /// «protects the interior seats …»), or null.
  final String? detail;

  /// Parts / sub-items listed under it.
  final List<String> items;

  @override
  String toString() =>
      'PackageService($kind, $number, "$title", '
      '"${detail ?? ''}", $items)';
}

const _freeHeaders = ['الخدمات المجانية', 'الخدمات المجانيه', 'free services'];
const _featureHeaders = ['المميزات', 'features'];

final _numbered = RegExp(r'^\s*([0-9٠-٩]{1,2})\s*[-–]\s*(.*)$');

/// Item separators: a «-» at the line start, or after a tab or a run of
/// two or more spaces (the server's column layout). A hyphen inside a word
/// («heat-insulating») or a lone « - » inside a sentence is not one.
final _itemSep = RegExp(r'(?:^\s*|\t\s*|\s{2,})[-–](?=\s*\S)');

/// Spacing tidy-up: collapse whitespace, no spaces just inside brackets or
/// before punctuation, no trailing « .».
String tidyServiceText(String raw) {
  var s = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
  s = s
      .replaceAll(RegExp(r'\(\s+'), '(')
      .replaceAll(RegExp(r'\s+\)'), ')')
      .replaceAllMapped(RegExp(r'\s+([.،,:؛])'), (m) => m[1]!);
  s = s.replaceAll(RegExp(r'[\s.:：]+$'), '');
  s = s.replaceAll('تضليل', 'تظليل');
  return s;
}

/// Splits a service sentence into its first clause and the rest.
({String title, String? detail}) splitClause(String sentence) {
  final s = tidyServiceText(sentence);
  // «… ضد العج والترميل وتشمل ٦ أجزاء» / «…, including 9 Parts».
  final incl = RegExp(
    r'(\s+و?تشمل\s|\s*[,،]\s*(?:including|includes)\s)',
    caseSensitive: false,
  ).firstMatch(s);
  if (incl != null && incl.start > 0) {
    final rest = s.substring(incl.start).trim();
    return (
      title: s.substring(0, incl.start).trim(),
      detail: rest
          .replaceFirst(RegExp(r'^[,،]\s*'), '')
          .replaceFirst(RegExp(r'^و(?=تشمل)'), ''),
    );
  }
  // A closing bracket ends the sentence: «… للسيارة (حماية المقاعد …)».
  final br = RegExp(r'^(.+?)\s*\(([^()]+)\)$').firstMatch(s);
  if (br != null && br.group(1)!.trim().length >= 6) {
    return (title: br.group(1)!.trim(), detail: br.group(2)!.trim());
  }
  return (title: s, detail: null);
}

ServiceKind? _header(String line) {
  final l = line
      .replaceAll(RegExp(r'^[\s>]+'), '')
      .replaceAll(RegExp(r'[\s:：]+$'), '')
      .toLowerCase();
  if (_freeHeaders.contains(l)) return ServiceKind.free;
  if (_featureHeaders.contains(l)) return ServiceKind.features;
  return null;
}

String _headerTitle(String line) => line
    .replaceAll(RegExp(r'^[\s>]+'), '')
    .replaceAll(RegExp(r'[\s:：]+$'), '')
    .trim();

int _digits(String s) => int.parse(
  s.replaceAllMapped(RegExp('[٠-٩]'), (m) => '${m[0]!.codeUnitAt(0) - 0x0660}'),
);

/// Parses the server description into services and sections.
List<PackageService> parsePackageServices(String text) {
  // The English text sometimes carries a literal «\n» (backslash + n).
  final norm = text
      .replaceAll(r'\n', '\n')
      .replaceAll('\r', '\n')
      .replaceAll(' ', ' ');
  final out = <_Draft>[];
  for (final raw in norm.split('\n')) {
    if (raw.trim().isEmpty) continue;
    final m = _numbered.firstMatch(raw);
    if (m != null && m.group(2)!.trim().isNotEmpty) {
      out.add(_Draft(ServiceKind.service, _digits(m.group(1)!), m.group(2)!));
      continue;
    }
    final h = _header(raw);
    if (h != null) {
      out.add(_Draft(h, null, _headerTitle(raw)));
      continue;
    }
    if (_itemSep.matchAsPrefix(raw) != null) {
      final items = raw
          .split(_itemSep)
          .map(tidyServiceText)
          .where((s) => s.isNotEmpty)
          .toList();
      if (out.isEmpty) {
        // Items before any header: a section of their own (title from the
        // first item, the rest as items).
        out.add(_Draft(ServiceKind.service, null, items.first));
        out.last.items.addAll(items.skip(1));
      } else {
        out.last.items.addAll(items);
      }
      continue;
    }
    // A plain line: continues the sentence above, or starts a service.
    if (out.isNotEmpty &&
        out.last.items.isEmpty &&
        out.last.kind == ServiceKind.service) {
      out.last.text = '${out.last.text} ${raw.trim()}';
    } else {
      out.add(_Draft(ServiceKind.service, null, raw));
    }
  }
  return [
    for (final d in out)
      if (d.kind == ServiceKind.service)
        () {
          final c = splitClause(d.text);
          return PackageService(
            kind: d.kind,
            number: d.number,
            title: c.title,
            detail: (c.detail?.isEmpty ?? true) ? null : c.detail,
            items: List.unmodifiable(d.items),
          );
        }()
      else
        PackageService(
          kind: d.kind,
          title: d.text,
          items: List.unmodifiable(d.items),
        ),
  ].where((s) => s.title.isNotEmpty || s.items.isNotEmpty).toList();
}

final class _Draft {
  _Draft(this.kind, this.number, this.text);
  final ServiceKind kind;
  final int? number;
  String text;
  final List<String> items = [];
}
