import '../../../../shared/widgets/segment_style.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../shared/layout/text_lines.dart' show TextLines, WordSafeText, widestWordWidth;

import '../../../../core/design/tokens.dart' hide Motion;
import '../../../../core/utils/motion.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/icons/hj_icons.dart';
import '../../../../shared/widgets/hj_car_icon.dart' show iconGlyph;
import '../../../../shared/widgets/price_text.dart';
import '../../domain/key_specs.dart';
import '../../domain/specs_matrix.dart';

/// Test keys.
const carKeySpecsKey = ValueKey('car-key-specs');
ValueKey<String> carKeySpecKey(KeySpecKind k) =>
    ValueKey('car-key-spec-${k.name}');
const carFullSpecsKey = ValueKey('car-full-specs');
ValueKey<String> carSpecGroupKey(int i) => ValueKey('car-spec-group-$i');
const carSpecsSearchKey = ValueKey('car-specs-search');
const carSpecsCompareKey = ValueKey('car-specs-compare');
const trimCompareSheetKey = ValueKey('trim-compare-sheet');

/// Route names of the car's specs page and its trim compare (the sticky
/// bar's CTA returns to the car page past them).
const carSpecsRouteName = 'car-specs';
const carTrimCompareRouteName = 'car-trim-compare';
const carSpecsRoutes = {carSpecsRouteName, carTrimCompareRouteName};

HjGlyph _glyph(KeySpecKind k) => switch (k) {
  KeySpecKind.engine => HjGlyph.engine,
  KeySpecKind.power => HjGlyph.bolt,
  KeySpecKind.torque => HjGlyph.gauge,
  KeySpecKind.transmission => HjGlyph.gearbox,
  KeySpecKind.drive => HjGlyph.steering,
  KeySpecKind.economy => HjGlyph.droplet,
  KeySpecKind.seats => HjGlyph.armchair,
  KeySpecKind.fuel => HjGlyph.gasStation,
};

String keySpecLabel(AppLocalizations t, KeySpecKind k) => switch (k) {
  KeySpecKind.engine => t.ksEngine,
  KeySpecKind.power => t.ksPower,
  KeySpecKind.torque => t.ksTorque,
  KeySpecKind.transmission => t.ksTransmission,
  KeySpecKind.drive => t.ksDrive,
  KeySpecKind.economy => t.ksEconomy,
  KeySpecKind.seats => t.ksSeats,
  KeySpecKind.fuel => t.ksFuel,
};

/* ─────────────────────────── key specs strip ─────────────────────────── */

/// The headline specs right under the price — board OnlineCar
/// `.cfg-specs`: ONE compact row of four cells between hairlines (engine,
/// power, economy, seats; another spec the data carries fills a missing
/// one), each the glyph + the figure (17 bold) over its unit (12). Every
/// figure is the live spec as sent; a unit the value lacks is the spec's
/// own («حصانًا», «مقاعد», «كم/لتر»). When the trim changes, a value that
/// differs glows briefly (none under reduced motion).
final class CarKeySpecs extends StatefulWidget {
  const CarKeySpecs({
    super.key = carKeySpecsKey,
    required this.specs,
    this.grid = true,
  });

  final List<KeySpec> specs;

  /// The tile grid of the car boards (`.cfg-keys`: OnlineCar, _Full,
  /// ModelDetail_Stock, Specs … — 48 boards): glyph, the value, its label;
  /// two columns on a phone, one row of four from 520 pt. False: the
  /// compact `.cfg-specs` row (figure over unit).
  final bool grid;

  @override
  State<CarKeySpecs> createState() => _CarKeySpecsState();
}

const _boardOrder = [
  KeySpecKind.engine,
  KeySpecKind.power,
  KeySpecKind.economy,
  KeySpecKind.seats,
  KeySpecKind.torque,
  KeySpecKind.transmission,
  KeySpecKind.drive,
  KeySpecKind.fuel,
];

/// «2.5 لتر، 4 أسطوانات» → («2.5», «لتر»); «226» → («226», null); «E-CVT»
/// → («E-CVT», null).
(String, String?) _splitSpec(String v) {
  final m = RegExp(r'^\s*(\d+(?:[.,]\d+)?)\s*(.*)$').firstMatch(v);
  if (m == null) return (v.trim(), null);
  final rest = m.group(2)!.split(RegExp(r'[،,;(]')).first.trim();
  return (m.group(1)!, rest.isEmpty ? null : rest);
}

final class _CarKeySpecsState extends State<CarKeySpecs> {
  Set<KeySpecKind> _changed = {};
  Timer? _timer;

  @override
  void didUpdateWidget(CarKeySpecs old) {
    super.didUpdateWidget(old);
    final before = {for (final s in old.specs) s.kind: s.value};
    final changed = {
      for (final s in widget.specs)
        if (before.containsKey(s.kind) && before[s.kind] != s.value) s.kind,
    };
    if (changed.isEmpty) return;
    _timer?.cancel();
    setState(() => _changed = changed);
    _timer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _changed = {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    if (widget.grid) return _grid(context, t, scheme);
    final byKind = {for (final s in widget.specs) s.kind: s.value};
    if (byKind.isEmpty) return const SizedBox.shrink();
    // A cell holds a short figure (a number, a code like «CVT»); a spec
    // sent as a sentence stays in the full specs.
    final kinds = [
      for (final k in _boardOrder)
        if (byKind[k] case final v? when _splitSpec(v).$1.length <= 8) k,
    ].take(4).toList();
    if (kinds.isEmpty) return const SizedBox.shrink();
    final fuel = byKind[KeySpecKind.fuel];
    String? unitOf(KeySpecKind k, String? rest) => switch (k) {
      // Board «لتر هايبرد»: the engine's unit, «هايبرد» for a hybrid.
      KeySpecKind.engine when rest != null =>
        fuel == t.catHybrid && !kinds.contains(KeySpecKind.fuel)
            ? '$rest $fuel'
            : rest,
      KeySpecKind.power => rest ?? t.ksUnitHp,
      KeySpecKind.seats => rest ?? t.ksUnitSeats,
      KeySpecKind.economy => rest ?? t.ksUnitKmL,
      _ => rest ?? keySpecLabel(t, k),
    };
    final line = BorderSide(color: scheme.outlineVariant);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: line, bottom: line),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, k) in kinds.indexed)
              Expanded(
                child: () {
                  final (figure, rest) = _splitSpec(byKind[k]!);
                  final unit = unitOf(k, rest);
                  return Semantics(
                    container: true,
                    label: '${keySpecLabel(t, k)}: ${byKind[k]}',
                    child: ExcludeSemantics(
                      child: AnimatedContainer(
                        key: carKeySpecKey(k),
                        duration: context.motion(
                          const Duration(milliseconds: 400),
                        ),
                        padding: EdgeInsets.symmetric(
                          vertical: context.rs(9),
                          horizontal: context.rs(2),
                        ),
                        decoration: BoxDecoration(
                          color: _changed.contains(k)
                              ? scheme.primary.withValues(alpha: 0.12)
                              : null,
                          border: i > 0 ? BorderDirectional(start: line) : null,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                iconGlyph(
                                  _glyph(k),
                                  size: IconSizes.s,
                                  color: scheme.onSurfaceVariant,
                                ),
                                SizedBox(width: context.rs(5)),
                                Flexible(
                                  child: WordSafeText(
                                    figure,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: context.rf(TypeScale.title),
                                      fontWeight: FontWeight.w700,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (unit != null)
                              Text(
                                unit,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: context.rf(TypeScale.small),
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _grid(BuildContext context, AppLocalizations t, ColorScheme scheme) {
    // Board `.cfg-keys`: four tiles — engine, power, economy, seats (another
    // spec the data carries fills a missing one); a spec sent as a
    // sentence stays in the full specs.
    final byKind = {for (final s in widget.specs) s.kind: s.value};
    final specs = [
      for (final k in _boardOrder)
        if (byKind[k] case final v? when _splitSpec(v).$1.length <= 8)
          (kind: k, value: v),
    ].take(4).toList();
    if (specs.isEmpty) return const SizedBox.shrink();
    final gap = context.rs(Space.s);
    return LayoutBuilder(
      builder: (context, box) {
        // A value's widest word («4\u00A0أسطوانات» at 2×) that would not
        // keep the reader's size in a tile takes fewer, wider tiles.
        final chrome = context.rs(Space.m) * 2 +
            IconSizes.m + context.rs(Space.s) + 2;
        var need = 0.0;
        for (final s in specs) {
          need = math.max(need, widestWordWidth(context, s.value, TextStyle(
            fontSize: context.rf(s.value.length > 12
                ? TypeScale.label : TypeScale.bodyLarge),
            fontWeight: FontWeight.w800,
          )));
        }
        var cols = box.maxWidth >= 520 ? 4 : 2;
        while (cols > 1 &&
            (box.maxWidth - gap * (cols - 1)) / cols < need + chrome) {
          cols--;
        }
        final w = (box.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final s in specs)
              SizedBox(
                // Large text: a several-word value (the engine line) takes
                // the full row instead of a column of one word per line.
                width: context.largeText &&
                        s.value.trim().split(RegExp(r'\s+')).length > 2
                    ? box.maxWidth
                    : w,
                child: Semantics(
                  container: true,
                  label: '${keySpecLabel(t, s.kind)}: ${s.value}',
                  child: ExcludeSemantics(
                    child: AnimatedContainer(
                      key: carKeySpecKey(s.kind),
                      duration: context.motion(
                        const Duration(milliseconds: 400),
                      ),
                      padding: EdgeInsets.all(context.rs(Space.m)),
                      decoration: BoxDecoration(
                        color: _changed.contains(s.kind)
                            ? scheme.primary.withValues(alpha: 0.12)
                            : scheme.surfaceContainerHighest.withValues(
                                alpha: 0.6,
                              ),
                        borderRadius: Corners.tile,
                        border: Border.all(
                          color: _changed.contains(s.kind)
                              ? scheme.primary.withValues(alpha: 0.5)
                              : scheme.outlineVariant,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: EdgeInsets.only(top: context.rs(2)),
                            child: iconGlyph(
                              _glyph(s.kind),
                              size: IconSizes.m,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          SizedBox(width: context.rs(Space.s)),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Owner b35: «2.4L Turbo 4-Cylinder» broke
                                // and clipped — a long value steps down one
                                // size and wraps inside the tile.
                                // Wraps at spaces only («4 أسطوانا/ت»).
                                WordSafeText(
                                  s.value,
                                  style: TextStyle(
                                    fontSize: context.rf(
                                      s.value.length > 12
                                          ? TypeScale.label
                                          : TypeScale.bodyLarge,
                                    ),
                                    fontWeight: FontWeight.w800,
                                    height: 1.25,
                                  ),
                                ),
                                WordSafeText(
                                  keySpecLabel(t, s.kind),
                                  style: TextStyle(
                                    fontSize: context.rf(TypeScale.small),
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/* ─────────────────────────── full specs ─────────────────────────── */

/// One group of the full specs (an ERP equipment section as sent).
typedef SpecGroup = ({String title, List<SpecLine> rows});

/// The groups of [sections] for one trim ([trimSlug]; null → the first
/// value of each row). A '✓' row is a feature line (value '').
List<SpecGroup> specGroupsFor(List<SpecSection> sections, String? trimSlug) => [
  for (final s in sections)
    (
      title: s.title,
      rows: [
        for (final r in s.rows)
          if (_valueOf(r, trimSlug) case final v?)
            (label: r.label, value: v == '✓' ? '' : v),
      ],
    ),
].where((g) => g.rows.isNotEmpty).toList();

String? _valueOf(SpecRow r, String? slug) {
  if (slug != null) {
    final v = r.values[slug]?.trim();
    return v == null || v.isEmpty || v == '—' ? null : v;
  }
  for (final v in r.values.values) {
    final s = v.trim();
    if (s.isNotEmpty && s != '—') return s;
  }
  return null;
}

/// «المواصفات الكاملة»: every group as a card of readable rows (label at
/// the start, value at the end, body size, hairlines). The first open
/// (board OnlineCar `#allspecs`), the rest expand with their count; a
/// search field from 20 rows; two columns from 640 pt; «قارن الفئات» when
/// [onCompare] is given.
final class CarFullSpecs extends StatefulWidget {
  const CarFullSpecs({
    super.key = carFullSpecsKey,
    required this.groups,
    this.onCompare,
    this.trailing,
    this.search,
  });

  /// The search field: null → from 20 rows (the car page); the specs page
  /// always has it (board Specs).
  final bool? search;

  final List<SpecGroup> groups;
  final VoidCallback? onCompare;
  final Widget? trailing;

  @override
  State<CarFullSpecs> createState() => _CarFullSpecsState();
}

final class _CarFullSpecsState extends State<CarFullSpecs> {
  final _query = TextEditingController();
  final Set<int> _toggled = {};

  /// The car page keeps the field behind a search icon in the header (no
  /// long pages); it opens on a tap.
  bool _searching = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  // Owner 11-09 (no long pages): every group starts as its header row
  // (title + item count); a search opens the matches.
  bool _open(int i) => _toggled.contains(i);

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final groups = widget.groups;
    final total = groups.fold<int>(0, (n, g) => n + g.rows.length);
    final q = _query.text.trim().toLowerCase();
    final shown = [
      for (final (i, g) in groups.indexed)
        (
          i,
          q.isEmpty
              ? g
              : (
                  title: g.title,
                  rows: [
                    for (final r in g.rows)
                      if (r.label.toLowerCase().contains(q) ||
                          r.value.toLowerCase().contains(q))
                        r,
                  ],
                ),
        ),
    ].where((e) => e.$2.rows.isNotEmpty).toList();

    Widget card(int i, SpecGroup g) {
      final open = q.isNotEmpty || _open(i);
      return Container(
        key: carSpecGroupKey(i),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: Corners.tile,
          border: Border.all(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              button: true,
              expanded: open,
              child: InkWell(
                onTap: q.isNotEmpty
                    ? null
                    : () => setState(
                        () => _toggled.contains(i)
                            ? _toggled.remove(i)
                            : _toggled.add(i),
                      ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: TapTarget.min),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.rs(Space.l),
                      vertical: context.rs(Space.s),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            g.title,
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.bodyLarge),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        SizedBox(width: context.rs(Space.s)),
                        Text(
                          t.specsRowCount(g.rows.length),
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        AnimatedRotation(
                          turns: open ? 0.5 : 0,
                          duration: context.motion(
                            const Duration(milliseconds: 200),
                          ),
                          child: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: IconSizes.l,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            AnimatedSize(
              duration: context.motion(const Duration(milliseconds: 220)),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: !open
                  ? const SizedBox(width: double.infinity)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final r in g.rows) ...[
                          Divider(
                            height: 1,
                            thickness: 1,
                            color: scheme.outlineVariant,
                          ),
                          _SpecRowTile(row: r),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      );
    }

    final gap = context.rs(Space.s);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          spacing: gap,
          runSpacing: context.rs(Space.xs),
          children: [
            Text(
              t.csFullSpecs,
              style: TextStyle(
                fontSize: context.rf(TypeScale.title),
                fontWeight: FontWeight.w800,
              ),
            ),
            if (widget.search == null && total > 20 && !_searching)
              IconButton(
                key: const ValueKey('car-specs-search-open'),
                tooltip: t.specsSearchHint,
                onPressed: () => setState(() => _searching = true),
                icon: Icon(Icons.search_rounded, size: IconSizes.m),
              ),
            if (widget.onCompare != null)
              TextButton.icon(
                key: carSpecsCompareKey,
                onPressed: widget.onCompare,
                style: TextButton.styleFrom(
                  minimumSize: const Size(TapTarget.min, TapTarget.min),
                ),
                icon: Icon(Icons.compare_arrows_rounded, size: IconSizes.m),
                label: Text(
                  t.specsCompareTrims,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.label),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        if (widget.search ?? (total > 20 && _searching)) ...[
          SizedBox(height: gap),
          TextField(
            key: carSpecsSearchKey,
            controller: _query,
            onChanged: (_) => setState(() {}),
            style: TextStyle(fontSize: context.rf(TypeScale.body)),
            decoration: InputDecoration(
              isDense: true,
              hintText: t.specsSearchHint,
              prefixIcon: const Icon(Icons.search_rounded),
              border: const OutlineInputBorder(borderRadius: Corners.control),
            ),
          ),
        ],
        SizedBox(height: gap),
        if (shown.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: context.rs(Space.m)),
            child: Text(
              t.specsNoMatch,
              style: TextStyle(
                fontSize: context.rf(TypeScale.body),
                color: scheme.onSurfaceVariant,
              ),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, box) {
              if (box.maxWidth < 640) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, g) in shown) ...[
                      card(i, g),
                      SizedBox(height: context.rs(Space.xs)),
                    ],
                  ],
                );
              }
              // Two columns: groups alternate so both run about level.
              Widget col(int side) => Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (n, (i, g)) in shown.indexed)
                      if (n % 2 == side) ...[card(i, g), SizedBox(height: gap)],
                  ],
                ),
              );
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  col(0),
                  SizedBox(width: gap),
                  col(1),
                ],
              );
            },
          ),
        ?widget.trailing,
      ],
    );
  }
}

final class _SpecRowTile extends StatelessWidget {
  const _SpecRowTile({required this.row});

  final SpecLine row;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = AppLocalizations.of(context);
    final feature = row.value.isEmpty;
    return Semantics(
      container: true,
      label: feature ? '${row.label}: ${t.specsIncluded}' : null,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: context.rs(Space.l),
          vertical: context.rs(Space.s + 2),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: WordSafeText(
                row.label,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.body),
                  color: scheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
            ),
            SizedBox(width: context.rs(Space.m)),
            Flexible(
              flex: 2,
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: feature
                    ? ExcludeSemantics(
                        child: iconGlyph(
                          HjGlyph.check,
                          size: IconSizes.m,
                          color: scheme.primary,
                        ),
                      )
                    : WordSafeText(
                        row.value,
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.body),
                          fontWeight: FontWeight.w700,
                          height: 1.35,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/* ─────────────────────────── compare trims ─────────────────────────── */

/// «قارن الفئات» (board TrimCompare): a page — «قارن الفئات · السيارة», the
/// «الاختلافات فقط | كل المواصفات» segment, the trims as columns with
/// their prices, the rows that differ (or every row), and the car's sticky
/// bar when given. Model-to-model compare is not offered (owner rule).
Future<void> showTrimCompareSheet(
  BuildContext context, {
  required List<SpecSection> sections,
  required List<({String slug, String name})> trims,
  String carName = '',
  Map<String, double?> prices = const {},
  Widget? bottom,
}) => Navigator.of(context, rootNavigator: true).push<void>(
  MaterialPageRoute(
    settings: const RouteSettings(name: carTrimCompareRouteName),
    builder: (page) {
      final t = AppLocalizations.of(page);
      final title = carName.trim().isEmpty
          ? t.specsCompareTrims
          : '${t.specsCompareTrims} · ${carName.trim()}';
      return Scaffold(
        appBar: AppBar(
          title: Text(
            title,
            style: TextStyle(
              fontSize: page.rf(TypeScale.title),
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        body: TrimCompareView(sections: sections, trims: trims, prices: prices),
        bottomNavigationBar: bottom,
      );
    },
  ),
);

final class TrimCompareView extends StatefulWidget {
  const TrimCompareView({
    super.key = trimCompareSheetKey,
    required this.sections,
    required this.trims,
    this.prices = const {},
  });

  final List<SpecSection> sections;
  final List<({String slug, String name})> trims;

  /// Each trim's price (slug → price); empty → no price line / row.
  final Map<String, double?> prices;

  @override
  State<TrimCompareView> createState() => _TrimCompareViewState();
}

final class _TrimCompareViewState extends State<TrimCompareView> {
  bool _all = false;

  /// Owner 11-09 («pages are too long»): a long table opens on its first
  /// section; the other sections are one tap away (header + row count).
  static const int collapseFrom = 12;
  final Set<String> _open = {};

  /// The trims table: as is, or (more than three trims) at its full width
  /// in a sideways scroll.
  Widget _table(bool scrolls, double width, List<Widget> children) {
    final col = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
    if (!scrolls) return col;
    return SingleChildScrollView(
      key: const ValueKey('compare-scroll'),
      scrollDirection: Axis.horizontal,
      child: SizedBox(width: width, child: col),
    );
  }

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, box) => _build(context, box.maxWidth));

  Widget _sectionHeader(BuildContext context, SpecSection s, bool open) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      expanded: open,
      child: InkWell(
        key: ValueKey('compare-section|${s.title}'),
        onTap: () => setState(() {
          if (!_open.remove(s.title)) _open.add(s.title);
        }),
        child: Container(
          constraints: const BoxConstraints(minHeight: TapTarget.min),
          padding: EdgeInsets.symmetric(vertical: context.rs(Space.s)),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: scheme.outlineVariant)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  s.title,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.body),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (!open)
                Text(
                  t.specsRowCount(s.rows.length),
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              SizedBox(width: context.rs(Space.xs)),
              AnimatedRotation(
                turns: open ? 0.5 : 0,
                duration: context.motion(const Duration(milliseconds: 180)),
                child: Icon(
                  Icons.expand_more_rounded,
                  size: IconSizes.m,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _build(BuildContext context, double width) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final slugs = [for (final x in widget.trims) x.slug];
    final rows = compareSections(widget.sections, slugs, all: _all);
    final collapsing =
        rows.length > 1 &&
        rows.fold<int>(0, (n, s) => n + s.rows.length) > collapseFrom;
    final gutter = context.rs(Space.l);
    // Up to three trims share the width (board TrimCompare); more trims
    // keep that column width and the table scrolls sideways — a long trim
    // name or value never breaks into letters.
    final inner = (width.isFinite ? width : 390) - gutter * 2;
    // Fewer columns share the width when a name or value's widest word
    // («أسطوانات», «4\u00A0أسطوانات» at 2×) would not keep the reader's
    // size in a third: the rest scroll sideways at that column width.
    final valueStyle = TextStyle(
      fontSize: context.rf(TypeScale.body),
      fontWeight: FontWeight.w800,
    );
    var need = 0.0;
    for (final x in widget.trims) {
      need = math.max(need, widestWordWidth(context, x.name, valueStyle));
    }
    for (final sec in rows) {
      for (final r in sec.rows) {
        for (final v in r.values.values) {
          need = math.max(need, widestWordWidth(context, v.trim(), valueStyle));
        }
      }
    }
    need += context.rs(Space.xs) * 2 + 2;
    final fit = !context.largeText || need <= 0
        ? 3
        : (inner / need).floor().clamp(1, 3);
    final visible = slugs.isEmpty ? 1 : math.min(slugs.length, fit);
    final colW = inner / visible;
    final scrolls = slugs.length > visible;
    final priced = widget.prices.isNotEmpty;
    Widget price(String slug, double size) => PriceText(
      price: widget.prices[slug],
      currency: '',
      contactForPrice: t.modelPriceOnRequest,
      fontSize: context.rf(size),
    );
    Widget cell(Widget child) => SizedBox(
      width: colW,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: context.rs(Space.xs)),
        // Top-aligned: names and values that wrap to different heights
        // keep one top line across the columns (no uneven baselines).
        child: Align(alignment: AlignmentDirectional.topStart, child: child),
      ),
    );
    Widget value(String v) => v == '✓'
        ? iconGlyph(HjGlyph.check, size: IconSizes.m, color: scheme.primary)
        // Wraps at spaces only (no «أسطوا/نات» at 2× on 320).
        : WordSafeText(
            v,
            style: TextStyle(
              fontSize: context.rf(TypeScale.body),
              fontWeight: FontWeight.w700,
            ),
          );
    Widget row(Key? key, String label, List<Widget> cells) => Container(
      key: key,
      padding: EdgeInsets.symmetric(vertical: context.rs(Space.m)),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WordSafeText(
            label,
            style: TextStyle(
              fontSize: context.rf(TypeScale.small),
              color: scheme.onSurfaceVariant,
            ),
          ),
          SizedBox(height: context.rs(Space.xs)),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [for (final c in cells) cell(c)],
          ),
        ],
      ),
    );
    return ListView(
      padding: EdgeInsets.fromLTRB(
        gutter,
        context.rs(Space.s),
        gutter,
        context.rs(Space.xxl),
      ),
      children: [
        // The shared segmented control (raised thumb + check + bold,
        // `selected`).
        SegmentTrack(
          labels: [t.specsDiffOnly, t.specsShowAll],
          optionKeys: const [ValueKey('compare-diff'), ValueKey('compare-all')],
          selected: _all ? 1 : 0,
          radius: Corners.pill,
          optionRadius: Corners.pill,
          onSelected: (i) => setState(() => _all = i == 1),
        ),
        SizedBox(height: context.rs(Space.m)),
        _table(scrolls, colW * slugs.length, [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final x in widget.trims)
                cell(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WordSafeText(
                        x.name,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.body),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (priced) price(x.slug, TypeScale.small),
                    ],
                  ),
                ),
            ],
          ),
          SizedBox(height: context.rs(Space.s)),
          if (priced &&
              (_all || {for (final x in slugs) widget.prices[x]}.length > 1))
            row(null, t.modelsPrice, [
              for (final x in slugs) price(x, TypeScale.body),
            ]),
          for (final (si, s) in rows.indexed) ...[
            if (collapsing && s.title.trim().isNotEmpty)
              _sectionHeader(context, s, si == 0 || _open.contains(s.title)),
            if (!collapsing || si == 0 || _open.contains(s.title))
              for (final r in s.rows)
                row(ValueKey('compare-row|${s.title}|${r.label}'), r.label, [
                  for (final x in slugs)
                    value(
                      (r.values[x] ?? '').trim().isEmpty
                          ? '—'
                          : r.values[x]!.trim(),
                    ),
                ]),
          ],
        ]),
        if (rows.isEmpty && !priced)
          Padding(
            padding: EdgeInsets.symmetric(vertical: context.rs(Space.l)),
            child: Text(
              t.specsNoDifference,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: context.rf(TypeScale.body),
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        SizedBox(height: context.rs(Space.s)),
        Text(
          t.specsCompareNote,
          style: TextStyle(
            fontSize: context.rf(TypeScale.small),
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
