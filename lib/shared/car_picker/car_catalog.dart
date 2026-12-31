import '../../core/brand/brand_scope.dart';
import '../../features/protection/domain/protection_models.dart';

/// The ONE model-picker catalogue every car picker reads (protection & tint,
/// parts «سيارات أخرى», booking/add-car, garage). Built from the existing
/// /maintenance/settings rows (one group row per id × year, trims keyed by
/// groupId), optionally completed by the /parts/filters groups (which name
/// and brand the trim groups settings forgets) and the home-feed lineup
/// (photos, category, «current» flag). Pure Dart — unit tested.
///
/// Rules:
/// * app brand only (numeric brandId, else brand text); «test» rows dropped;
/// * one line per model NAME (Lexus ships «ES»/«RX»/«LX»… under two ids);
/// * trims whose group is missing from settings still surface (completed
///   from the extra groups, years from the trims themselves);
/// * years newest → oldest, no duplicates;
/// * current lines first (in the lineup, or sold this/last model year),
///   grouped by category; discontinued lines after, newest first.
enum CarCategory { sedan, suv, coupe, mpv, commercial, other }

/// Lineup hint from the home feed (photo / category / still on sale).
final class LineupHint {
  const LineupHint({
    this.groupId,
    this.nameEn,
    this.nameAr,
    this.category,
    this.image,
  });

  final String? groupId;
  final String? nameEn;
  final String? nameAr;
  final String? category;
  final String? image;
}

/// One model line («كامري») across its years.
final class CarLine {
  CarLine._({
    required this.key,
    required this.nameAr,
    required this.nameEn,
    required this.groupIdsByYear,
    required this.groupIds,
    required this.years,
    required this.active,
    required this.category,
    this.image,
  });

  /// Normalized name key (stable across ids / spacing).
  final String key;
  final String nameAr;
  final String nameEn;

  /// Raw group ids (as sent by the API) per year, preferred id first.
  final Map<String, List<String>> groupIdsByYear;

  /// Every raw group id of the line.
  final Set<String> groupIds;

  /// Newest → oldest, unique.
  final List<String> years;
  final bool active;
  final CarCategory category;
  final String? image;

  String name(String lang) {
    final s = lang == 'ar' ? nameAr : nameEn;
    return s.isNotEmpty ? s : (nameEn.isNotEmpty ? nameEn : nameAr);
  }

  int get maxYear => years.isEmpty ? 0 : int.tryParse(years.first) ?? 0;

  /// «2013 – 2026», or one year.
  String get yearRange {
    if (years.isEmpty) return '';
    if (years.length == 1 || years.first == years.last) return years.first;
    return '${years.last} – ${years.first}';
  }

  /// The group id to send for [year] (the one carrying trims that year).
  String? groupIdFor(String? year) {
    if (year != null) return groupIdsByYear[year]?.firstOrNull;
    return years.isEmpty ? groupIds.firstOrNull : groupIdFor(years.first);
  }
}

/// Name key: case, spacing, punctuation, Arabic diacritics/tatweel and the
/// common letter variants (أ/إ/آ → ا, ة → ه, ى → ي) never split a line —
/// «Land Cruiser», «LANDCRUISER» and «لاند كروزر» / «لاندكروزر» each match
/// themselves across ids.
String catalogKey(String s) => s
    .toUpperCase()
    .replaceAll(RegExp('[\u064B-\u065F\u0670\u0640]'), '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي')
    .replaceAll(RegExp(r'[^A-Z0-9؀-ۿ]'), '');

String _clean(String? s) => (s ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();

int _y(String? y) => int.tryParse((y ?? '').trim()) ?? 0;

CarCategory categoryOf(String? raw) {
  final s = (raw ?? '').toUpperCase();
  if (s.isEmpty) return CarCategory.other;
  if (s.contains('SUV')) return CarCategory.suv;
  if (s.contains('SEDAN') || s.contains('PASSENGER')) return CarCategory.sedan;
  if (s.contains('COUPE')) return CarCategory.coupe;
  if (s.contains('MVP') || s.contains('MPV')) return CarCategory.mpv;
  if (s.contains('COMMERCIAL') ||
      s.contains('PICKUP') ||
      s.contains('BUS') ||
      s.contains('LARGE')) {
    return CarCategory.commercial;
  }
  return CarCategory.other;
}

/// Brand key ('toyota'/'lexus') of a numeric brand id.
String brandKeyOfDbId(String brandDbId) =>
    brandDbId.trim() == '2' ? 'lexus' : 'toyota';

bool _groupFits(MaintGroup g, String brandDbId) {
  final id = (g.brandId ?? '').trim();
  if (id.isNotEmpty) {
    // «2», « 2», «2.0» or a brand name («Lexus») — all the same brand.
    final n = num.tryParse(id);
    final want = num.tryParse(brandDbId.trim());
    if (n != null) return want != null && n == want;
    final b = brandOfText(id);
    if (b != null) return b == brandKeyOfDbId(brandDbId);
  }
  final b = brandOfText('${g.nameEn ?? ''} ${g.nameAr ?? ''}');
  // Unnamed brand → Toyota-only (Lexus strict), same as the parts rule.
  return b == null
      ? brandKeyOfDbId(brandDbId) == 'toyota'
      : b == brandKeyOfDbId(brandDbId);
}

final class CarCatalog {
  CarCatalog._(this.lines, this._models);

  /// Empty catalogue (nothing loaded yet).
  static final empty = CarCatalog._(const [], const []);

  /// Picker order: active (by category, then name), then old (newest first).
  final List<CarLine> lines;
  final List<MaintModel> _models;

  List<CarLine> get active => lines.where((l) => l.active).toList();
  List<CarLine> get old => lines.where((l) => !l.active).toList();

  /// Active lines per category — only non-empty categories, enum order.
  List<(CarCategory, List<CarLine>)> get activeByCategory => [
    for (final c in CarCategory.values)
      if (active.any((l) => l.category == c))
        (c, active.where((l) => l.category == c).toList()),
  ];

  CarLine? byKey(String? key) =>
      key == null ? null : lines.where((l) => l.key == key).firstOrNull;

  CarLine? lineOfGroup(String? groupId) {
    final g = (groupId ?? '').trim();
    if (g.isEmpty) return null;
    return lines.where((l) => l.groupIds.any((x) => x.trim() == g)).firstOrNull;
  }

  /// The line of a garage car: by its group id, else by its group / model
  /// name in either language (case, spacing and Arabic variants ignored —
  /// the garage says «LAND CRUISER» where settings says «Land Cruiser»).
  CarLine? lineFor({String? groupId, List<String?> names = const []}) {
    final byId = lineOfGroup(groupId);
    if (byId != null) return byId;
    final keys = {
      for (final n in names)
        if (catalogKey(_clean(n)).isNotEmpty) catalogKey(_clean(n)),
    };
    if (keys.isEmpty) return null;
    for (final l in lines) {
      if (keys.contains(l.key) ||
          keys.contains(catalogKey(l.nameEn)) ||
          keys.contains(catalogKey(l.nameAr))) {
        return l;
      }
    }
    // «LEXUS ES» / «تويوتا كامري 2024»: a name that contains the line name.
    final sorted = [...lines]..sort((a, b) => b.key.length - a.key.length);
    for (final l in sorted) {
      final en = catalogKey(l.nameEn), ar = catalogKey(l.nameAr);
      if (keys.any(
        (k) => (en.length >= 2 && k.contains(en)) ||
            (ar.length >= 2 && k.contains(ar)),
      )) {
        return l;
      }
    }
    return null;
  }

  /// Lines whose name (either language) or a year matches [query].
  List<CarLine> search(String query) {
    final q = catalogKey(query);
    if (q.isEmpty) return lines;
    return lines
        .where(
          (l) =>
              catalogKey(l.nameEn).contains(q) ||
              catalogKey(l.nameAr).contains(q) ||
              l.years.any((y) => y.contains(q)),
        )
        .toList();
  }

  /// Trims of [line] (optionally one [year]): one per product type,
  /// preferring rows with a category then the newest year; newest first.
  List<MaintModel> trims(CarLine? line, {String? year}) {
    if (line == null) return const [];
    final ids = line.groupIds.map((x) => x.trim()).toSet();
    final byId = <String, MaintModel>{};
    for (final m in _models) {
      final id = (m.id ?? '').trim();
      if (id.isEmpty || !ids.contains((m.groupId ?? '').trim())) continue;
      if (year != null && (m.year ?? '').trim() != year) continue;
      final prev = byId[id];
      if (prev == null) {
        byId[id] = m;
        continue;
      }
      final mc = (m.carCategory ?? '').isNotEmpty;
      final pc = (prev.carCategory ?? '').isNotEmpty;
      if ((mc && !pc) || (mc == pc && _y(m.year) > _y(prev.year))) {
        byId[id] = m;
      }
    }
    return byId.values.toList()..sort((a, b) {
      final y = _y(b.year).compareTo(_y(a.year));
      return y != 0 ? y : _clean(a.nameEn).compareTo(_clean(b.nameEn));
    });
  }

  /// The catalogue as group rows (one per line × year, catalogue order,
  /// years newest first) for the pickers that work on name + year.
  List<MaintGroup> asGroups(String brandDbId) => [
    for (final l in lines)
      for (final y in l.years)
        MaintGroup(
          id: l.groupIdFor(y),
          brandId: brandDbId,
          year: y,
          nameAr: l.nameAr,
          nameEn: l.nameEn,
        ),
  ];

  factory CarCatalog.build({
    required List<MaintGroup> groups,
    required List<MaintModel> models,
    required String brandDbId,
    List<MaintGroup> extraGroups = const [],
    List<LineupHint> lineup = const [],
    int? currentYear,
  }) {
    final now = currentYear ?? DateTime.now().year;
    bool bad(String n) => n.isEmpty || n.toLowerCase().contains('test');

    // Models per trimmed group id.
    final modelsByGroup = <String, List<MaintModel>>{};
    for (final m in models) {
      final gid = (m.groupId ?? '').trim();
      if (gid.isEmpty || bad(gid)) continue;
      (modelsByGroup[gid] ??= []).add(m);
    }

    final names = <String, (String ar, String en)>{};
    final idsByYear = <String, Map<String, List<String>>>{};
    final catVotes = <String, Map<CarCategory, int>>{};
    final known = <String>{};

    // One line per model whatever language a row is named in: a row named
    // only «كامري» joins the «Camry» line another row names in both.
    final arToEn = <String, String>{};
    for (final g in [...groups, ...extraGroups]) {
      final en = _clean(g.nameEn), ar = _clean(g.nameAr);
      if (en.isNotEmpty && ar.isNotEmpty) {
        arToEn.putIfAbsent(catalogKey(ar), () => catalogKey(en));
      }
    }
    String keyOf(String en, String ar) =>
        en.isNotEmpty ? catalogKey(en) : (arToEn[catalogKey(ar)] ?? catalogKey(ar));

    void add(String key, String rawId, String year, String ar, String en) {
      final prev = names[key];
      names[key] = prev == null
          ? (ar, en)
          : (prev.$1.isEmpty ? ar : prev.$1, prev.$2.isEmpty ? en : prev.$2);
      final y = (idsByYear[key] ??= {})[year] ??= [];
      if (!y.contains(rawId)) y.add(rawId);
    }

    void voteModels(String key, String gid) {
      for (final m in modelsByGroup[gid] ?? const <MaintModel>[]) {
        final c = categoryOf(m.carCategory ?? m.vehicleType);
        if (c == CarCategory.other) continue;
        final v = catVotes[key] ??= {};
        v[c] = (v[c] ?? 0) + ((m.carCategory ?? '').isNotEmpty ? 3 : 1);
      }
    }

    for (final g in groups) {
      final raw = g.id ?? '';
      known.add(raw.trim());
      final en = _clean(g.nameEn), ar = _clean(g.nameAr);
      if (raw.trim().isEmpty || bad(en.isEmpty ? ar : en)) continue;
      if (!_groupFits(g, brandDbId)) continue;
      final key = keyOf(en, ar);
      if (key.isEmpty) continue;
      final year = (g.year ?? '').trim();
      if (year.isNotEmpty) add(key, raw, year, ar, en);
      // Trim years the group rows miss.
      for (final m in modelsByGroup[raw.trim()] ?? const <MaintModel>[]) {
        final my = (m.year ?? '').trim();
        if (my.isNotEmpty) add(key, raw, my, ar, en);
      }
      voteModels(key, raw.trim());
    }

    // Trim groups missing from settings: complete them from the extra
    // groups (parts filters), years from the trims.
    final extra = {for (final g in extraGroups) (g.id ?? '').trim(): g};
    for (final gid in modelsByGroup.keys) {
      if (known.contains(gid)) continue;
      final g = extra[gid];
      if (g == null || !_groupFits(g, brandDbId)) continue;
      final en = _clean(g.nameEn), ar = _clean(g.nameAr);
      final key = keyOf(en, ar);
      if (key.isEmpty || bad(en)) continue;
      for (final m in modelsByGroup[gid]!) {
        final my = (m.year ?? '').trim();
        if (my.isNotEmpty) add(key, m.groupId!, my, ar, en);
      }
      voteModels(key, gid);
    }

    // Prefer, per year, the id that carries trims that year.
    for (final byYear in idsByYear.values) {
      byYear.forEach((year, ids) {
        int score(String id) => (modelsByGroup[id.trim()] ?? const [])
            .where((m) => (m.year ?? '').trim() == year)
            .length;
        ids.sort((a, b) => score(b).compareTo(score(a)));
      });
    }

    LineupHint? hintFor(String key, Set<String> ids) {
      for (final h in lineup) {
        final hk = catalogKey(
          _clean(h.nameEn).isEmpty ? _clean(h.nameAr) : _clean(h.nameEn),
        );
        if (hk == key) return h;
      }
      for (final h in lineup) {
        if (ids.contains((h.groupId ?? '').trim())) return h;
      }
      return null;
    }

    final out = <CarLine>[];
    idsByYear.forEach((key, byYear) {
      final years = byYear.keys.toList()
        ..sort((a, b) => _y(b).compareTo(_y(a)));
      final ids = {for (final l in byYear.values) ...l};
      final hint = hintFor(key, ids.map((x) => x.trim()).toSet());
      final votes = catVotes[key] ?? const {};
      var cat = categoryOf(hint?.category);
      if (cat == CarCategory.other && votes.isNotEmpty) {
        cat =
            (votes.entries.toList()..sort((a, b) => b.value.compareTo(a.value)))
                .first
                .key;
      }
      final maxY = years.isEmpty ? 0 : _y(years.first);
      final (ar, en) = names[key]!;
      out.add(
        CarLine._(
          key: key,
          nameAr: ar,
          nameEn: en,
          groupIdsByYear: byYear,
          groupIds: ids,
          years: years,
          active: hint != null || maxY >= now - 1,
          category: cat,
          image: (hint?.image ?? '').trim().isEmpty ? null : hint!.image,
        ),
      );
    });

    out.sort((a, b) {
      if (a.active != b.active) return a.active ? -1 : 1;
      if (a.active) {
        final c = a.category.index.compareTo(b.category.index);
        if (c != 0) return c;
      } else {
        final y = b.maxYear.compareTo(a.maxYear);
        if (y != 0) return y;
      }
      return a.nameEn.toUpperCase().compareTo(b.nameEn.toUpperCase());
    });
    return CarCatalog._(out, models);
  }
}
