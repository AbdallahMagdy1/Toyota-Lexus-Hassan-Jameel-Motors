/// Models for the maintenance hub — the mobile mirror of the website's
/// /maintenance page + /maintenance/periodic dataset.
library;

import '../../maintenance_packages/domain/package_models.dart'
    show ItemAction, kmOfLabel;

/// One row of the periodic payload (`DataType` "Detail" = a km tab,
/// "Note" = one of the four footnote blocks). Mirrors the website's
/// MaintenancePeriodicRowDto verbatim.
final class PeriodicRow {
  const PeriodicRow({
    required this.dataType,
    required this.id,
    this.maintenanceAr,
    this.maintenanceEn,
    this.titleAr,
    this.titleEn,
    this.contentAr,
    this.contentEn,
    this.subTitleAr,
    this.subTitleEn,
  });

  factory PeriodicRow.fromJson(Map<String, dynamic> j) => PeriodicRow(
        dataType: '${j['dataType'] ?? ''}',
        id: (j['id'] as num?)?.toInt() ?? 0,
        maintenanceAr: j['maintenanceAr'] as String?,
        maintenanceEn: j['maintenanceEn'] as String?,
        titleAr: j['titleAr'] as String?,
        titleEn: j['titleEn'] as String?,
        contentAr: j['contentAr'] as String?,
        contentEn: j['contentEn'] as String?,
        subTitleAr: j['subTitleAr'] as String?,
        subTitleEn: j['subTitleEn'] as String?,
      );

  final String dataType;
  final int id;
  final String? maintenanceAr;
  final String? maintenanceEn;
  final String? titleAr;
  final String? titleEn;
  final String? contentAr;
  final String? contentEn;
  final String? subTitleAr;
  final String? subTitleEn;

  String tab(String lang) =>
      (lang == 'ar' ? maintenanceAr : maintenanceEn) ?? maintenanceEn ?? '';
  String title(String lang) =>
      (lang == 'ar' ? titleAr : titleEn) ?? titleEn ?? '';
  String subTitle(String lang) =>
      (lang == 'ar' ? subTitleAr : subTitleEn) ?? subTitleEn ?? '';
  String content(String lang) =>
      (lang == 'ar' ? contentAr : contentEn) ?? contentEn ?? '';

  /// SUPRA / URBAN CRUISER / GR86 tabs group tasks by mileage sub-blocks —
  /// the same special-case the legacy site and the new website apply.
  bool get mileageGrouped =>
      maintenanceEn == 'SUPRA' ||
      maintenanceEn == 'URBAN CRUISER' ||
      maintenanceEn == 'GR86';
}

/// The `/maintenance/periodic` payload: tab details + footnote blocks.
final class PeriodicData {
  const PeriodicData({required this.details, required this.notes});

  factory PeriodicData.fromJson(Map<String, dynamic> j) => PeriodicData(
        details: [
          for (final d in (j['details'] as List? ?? const []))
            PeriodicRow.fromJson(d as Map<String, dynamic>)
        ],
        notes: [
          for (final n in (j['notes'] as List? ?? const []))
            PeriodicRow.fromJson(n as Map<String, dynamic>)
        ],
      );

  final List<PeriodicRow> details;
  final List<PeriodicRow> notes;
}

/// Guest testimonial — the website maintenance page's "Guest feedback" rows.
final class Testimonial {
  const Testimonial({
    required this.id,
    this.nameAr,
    this.nameEn,
    this.contentAr,
    this.contentEn,
    this.image,
  });

  factory Testimonial.fromJson(Map<String, dynamic> j) => Testimonial(
        id: (j['id'] as num?)?.toInt() ?? 0,
        nameAr: j['nameAr'] as String?,
        nameEn: j['nameEn'] as String?,
        contentAr: j['contentAr'] as String?,
        contentEn: j['contentEn'] as String?,
        image: j['image'] as String?,
      );

  final int id;
  final String? nameAr;
  final String? nameEn;
  final String? contentAr;
  final String? contentEn;
  final String? image;

  String name(String lang) => (lang == 'ar' ? nameAr : nameEn) ?? nameEn ?? '';
  String content(String lang) =>
      (lang == 'ar' ? contentAr : contentEn) ?? contentEn ?? '';
}

/// A subgroup inside a mileage-grouped section (e.g. "10,000 km:" bullets).
final class PeriodicSubgroup {
  const PeriodicSubgroup({required this.title, required this.items});

  final String title;
  final List<String> items;
}

/// One expandable panel of a tab: `\d-` header + its bullet lines.
final class PeriodicSection {
  const PeriodicSection({
    required this.title,
    required this.items,
    this.subgroups = const [],
  });

  final String title;
  final List<String> items;
  final List<PeriodicSubgroup> subgroups;
}

final _headerRe = RegExp(r'^\d-');
final _headerStripRe = RegExp(r'^\d-\s*');
final _bulletStripRe = RegExp(r'^[-•]\s*');
final _splitBlocksRe = RegExp(r'(?=\d-)');

/// Faithful port of the website's parseSections heuristic: `\d-` lines are
/// section headers, bullets join the current section; mileage-grouped tabs
/// (SUPRA / URBAN CRUISER / GR86) nest mileage sub-blocks instead.
List<PeriodicSection> parsePeriodicSections(
    String content, bool mileageGrouped) {
  if (content.isEmpty) return const [];

  if (mileageGrouped) {
    final blocks =
        content.split(_splitBlocksRe).where((b) => b.trim().isNotEmpty);
    final out = <PeriodicSection>[];
    for (final block in blocks) {
      final lines = block
          .split(RegExp(r'\r?\n'))
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();
      if (lines.isEmpty) continue;
      final title = lines.first.replaceFirst(_headerStripRe, '').trim();
      final subgroups = <PeriodicSubgroup>[];
      String? currentTitle;
      var currentItems = <String>[];
      void flush() {
        if (currentTitle != null || currentItems.isNotEmpty) {
          subgroups.add(PeriodicSubgroup(
              title: currentTitle ?? '', items: currentItems));
        }
      }

      for (final line in lines.skip(1)) {
        final isBullet = line.startsWith('-') || line.startsWith('•');
        if (!isBullet) {
          flush();
          currentTitle =
              line.endsWith(':') ? line.substring(0, line.length - 1) : line;
          currentItems = <String>[];
        } else {
          currentTitle ??= '';
          currentItems.add(line.replaceFirst(_bulletStripRe, ''));
        }
      }
      flush();
      out.add(PeriodicSection(title: title, items: const [], subgroups: subgroups));
    }
    return out;
  }

  final lines = content
      .split(RegExp(r'\r?\n'))
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty);
  final out = <PeriodicSection>[];
  String? currentTitle;
  var currentItems = <String>[];
  void flush() {
    final title = currentTitle;
    if (title != null) {
      out.add(PeriodicSection(title: title, items: currentItems));
    }
  }

  for (final line in lines) {
    if (_headerRe.hasMatch(line)) {
      flush();
      currentTitle = line.replaceFirst(_headerStripRe, '');
      currentItems = <String>[];
    } else if (currentTitle != null) {
      currentItems.add(line.replaceFirst(_bulletStripRe, ''));
    }
  }
  flush();
  return out;
}

/// Port of the website's parseNoteTable: blank-line-separated blocks, first
/// line = row title, rest = its detail bullets.
List<(String, List<String>)> parsePeriodicNoteTable(String content) {
  if (content.isEmpty) return const [];
  final out = <(String, List<String>)>[];
  for (final block in content.split(RegExp(r'\r?\n\r?\n'))) {
    final lines = block
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    if (lines.isEmpty) continue;
    final title = lines.first.endsWith(':')
        ? lines.first.substring(0, lines.first.length - 1)
        : lines.first;
    out.add((
      title,
      [for (final l in lines.skip(1)) l.replaceFirst(_bulletStripRe, '')],
    ));
  }
  return out;
}

/// Lexus model families («LX 600», «RX», «ES 350» …) — how a model-named
/// periodic tab is told apart from a Toyota one (the payload has no brand).
const _lexusFamilies = {
  'LBX', 'UX', 'NX', 'RX', 'RZ', 'GX', 'LX', 'TX', 'ES', 'IS', 'LS', 'LC',
  'RC', 'LM', 'CT', 'GS', 'HS', 'SC', 'LFA',
};

/// True when [label] (the tab's English name) names a Lexus model.
bool isLexusModelLabel(String label) {
  final first = label.trim().toUpperCase().split(RegExp(r'[\s\-]+')).first;
  final family = RegExp('^[A-Z]+').stringMatch(first) ?? '';
  return _lexusFamilies.contains(family);
}

/// The periodic tabs for the app brand: mileage tabs («10,000 KM») are
/// shared; a model-named tab (SUPRA, GR86, URBAN CRUISER, LX …) shows only
/// in its own brand's app, so Toyota and Lexus never mix.
///
/// OEM owner-manual order: mileage intervals ascending (5,000 → 100,000+),
/// one tab per mileage, then the model-named tabs. With [model] (the active
/// car's model name, either language) a model tab shows only when it names
/// that car's model.
List<PeriodicRow> periodicForBrand(
  List<PeriodicRow> rows,
  String brandKey, {
  String? model,
}) {
  final lexus = brandKey == 'lexus';
  final kept = rows.where((r) {
    if (periodicKm(r) != null) return true;
    final label = r.maintenanceEn ?? r.maintenanceAr ?? '';
    if (isLexusModelLabel(label) != lexus) return false;
    return model == null || model.trim().isEmpty || modelTabMatches(label, model);
  }).toList();
  return orderPeriodic(kept);
}

/// The mileage of a periodic tab («10,000 KM» → 10000); null for a
/// model-named tab (SUPRA, GR86, LX 600 …).
int? periodicKm(PeriodicRow r) {
  final en = (r.maintenanceEn ?? '').toUpperCase().replaceAll('KM', '');
  if (RegExp('[A-Z]').hasMatch(en)) return null;
  return kmOfLabel(r.maintenanceEn ?? r.maintenanceAr ?? '');
}

String _norm(String s) => s.toUpperCase().replaceAll(RegExp(r'[\s\-_]+'), '');

/// Whether a model tab («URBAN CRUISER», «LX 600») names [model]
/// («Urban Cruiser 2024», «LX600»).
bool modelTabMatches(String tabLabel, String model) {
  final a = _norm(tabLabel), b = _norm(model);
  if (a.isEmpty || b.isEmpty) return false;
  return b.contains(a) || a.contains(b);
}

/// Ascending mileage with duplicates dropped (first row of a mileage wins),
/// then model tabs in payload order, de-duplicated by label.
List<PeriodicRow> orderPeriodic(List<PeriodicRow> rows) {
  final byKm = <int, PeriodicRow>{};
  final models = <String, PeriodicRow>{};
  for (final r in rows) {
    final km = periodicKm(r);
    if (km != null) {
      byKm.putIfAbsent(km, () => r);
    } else {
      models.putIfAbsent(_norm(r.maintenanceEn ?? r.maintenanceAr ?? ''), () => r);
    }
  }
  final kms = byKm.keys.toList()..sort();
  return [for (final k in kms) byKm[k]!, ...models.values];
}

/// Where a mileage interval stands for the car.
enum IntervalStatus { passed, due, upcoming }

/// The car's NEXT due interval in [rows] (ordered by [orderPeriodic]):
/// the tab whose mileage is the server's next-PM mileage (NextPM
/// `nextPmkm`). Owner rule (AS_Hub_NoPM «لا نخمّن»): the app never derives
/// the due service from the odometer or the last visit — the branch system
/// decides it. Null when the server sent no next-PM mileage or it is not
/// one of the schedule's tabs.
int? dueIntervalIndex(List<PeriodicRow> rows, {int? nextPmKm}) {
  if (nextPmKm == null || nextPmKm <= 0) return null;
  final i = [for (final r in rows) periodicKm(r)].indexOf(nextPmKm);
  return i >= 0 ? i : null;
}

/// [i]'s status against the due interval; model tabs and unknown mileage
/// are always [IntervalStatus.upcoming] (normal).
IntervalStatus intervalStatus(List<PeriodicRow> rows, int i, int? due) {
  if (due == null || i < 0 || i >= rows.length) return IntervalStatus.upcoming;
  if (periodicKm(rows[i]) == null) return IntervalStatus.upcoming;
  if (i == due) return IntervalStatus.due;
  return i < due ? IntervalStatus.passed : IntervalStatus.upcoming;
}

final _replaceRe = RegExp(r'(تغيير|استبدال|تبديل|replace|change|renew)',
    caseSensitive: false);
final _inspectRe = RegExp(
    r'(فحص|تفقد|تفقّد|اختبار|معايرة|تدوير|تنظيف|inspect|check|test|rotate|clean)',
    caseSensitive: false);

/// Owner-manual tag of one schedule line: «تغيير/استبدال …» = replace,
/// «فحص/تفقد …» = inspect (whichever verb comes first); untagged otherwise.
ItemAction actionOfItem(String text) {
  final r = _replaceRe.firstMatch(text)?.start;
  final i = _inspectRe.firstMatch(text)?.start;
  if (r == null && i == null) return ItemAction.none;
  if (i == null || (r != null && r <= i)) return ItemAction.replace;
  return ItemAction.inspect;
}

/// Every line of a parsed tab, flat, in schedule order.
List<String> periodicItems(List<PeriodicSection> sections) => [
      for (final s in sections) ...[
        if (s.items.isEmpty && s.subgroups.isEmpty) s.title,
        ...s.items,
        for (final g in s.subgroups) ...g.items,
      ],
    ];
