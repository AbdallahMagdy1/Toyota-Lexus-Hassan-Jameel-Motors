import '../../../../shared/widgets/segment_style.dart';
import '../../../../shared/layout/text_lines.dart';
import '../../../../core/utils/motion.dart';
import '../../../../core/analytics/funnel_events.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/theme/theme_factory.dart' show kAppFontFamily;

import '../../../../core/utils/responsive.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/app_states.dart';
import '../../../home/domain/home_models.dart';
import '../../../home/presentation/widgets/home_bits.dart';
import '../../../vehicles/domain/vehicle_models.dart' show EquipmentRow;
import '../../domain/online_specs.dart';
import '../../../../shared/widgets/app_media.dart';
import '../../../../core/design/tokens.dart';

/// "تفاصيل السيارة" — the website OnlineDetail VehicleDetailsCard: key stats
/// (hp / cylinders / fuel / seats) + grade, model year and the selected
/// colour split into exterior / interior.
final class OnlineVehicleDetailsCard extends StatelessWidget {
  const OnlineVehicleDetailsCard({
    super.key,
    required this.detail,
    required this.vehicle,
    required this.color,
    required this.grade,
    required this.lang,
    this.interiorImage,
    this.showRows = true,
  });

  /// False: the stat strip alone (Fold_OnlineCar, under the price).
  final bool showRows;

  final SliderVehicle? detail;
  final OnlineVehicle vehicle;
  final CarColor? color;
  /// Interior trim swatch from the model palette (null → approximated dot).
  final String? interiorImage;
  final String? grade;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final d = detail;

    final stats = <(String, String)>[
      if (d?.hp != null) ('${d!.hp!.round()}', t.specHp),
      if (d?.cylinders != null) ('${d!.cylinders}', t.specCylinders),
      if ((d?.petrol ?? '').trim().isNotEmpty) (d!.petrol!.trim(), t.specFuel),
      if (d?.seatsNumber != null) ('${d!.seatsNumber}', t.specSeats),
    ];

    final (exterior, interior) = splitColorName(color?.name(lang) ?? '');
    final year = (d?.year ?? vehicle.year ?? '').trim();
    final allRows = <(String, Widget)>[
      if ((grade ?? '').trim().isNotEmpty) (t.osGrade, _value(context, grade!.trim())),
      if (year.isNotEmpty) (t.osModelYear, _value(context, year)),
      if (exterior != null)
        (t.osExteriorColor, _colorValue(context, exterior, color?.image)),
      if (interior != null)
        (
          t.osInnerColor,
          _colorValue(context, interior, interiorImage,
              // No palette image → the website's name-based colour dot.
              hex: (interiorImage ?? '').isEmpty
                  ? interiorSwatchArgb(color?.nameEn)
                  : null),
        ),
    ];

    final rows = showRows ? allRows : const <(String, Widget)>[];
    if (stats.isEmpty && rows.isEmpty) return const SizedBox.shrink();

    // Mockup: the stat strip is its own white card, then the details
    // rows in a second card 18pt below.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (stats.isNotEmpty) SpecStatsRow(stats: stats),
        if (stats.isNotEmpty && rows.isNotEmpty)
          SizedBox(height: context.rs(18)),
        if (rows.isNotEmpty)
          Container(
            padding: EdgeInsetsDirectional.fromSTEB(
                context.rs(16), context.rs(14), context.rs(16), context.rs(4)),
            decoration: softCardDecoration(context, radius: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.acCarDetails,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: context.rs(4)),
                for (final (i, r) in rows.indexed)
                  Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: EdgeInsets.symmetric(vertical: context.rs(10)),
                    decoration: BoxDecoration(
                      border: i == rows.length - 1
                          ? null
                          : Border(
                              bottom:
                                  BorderSide(color: scheme.outlineVariant)),
                    ),
                    child: Row(children: [
                      Text(r.$1,
                          style: TextStyle(
                              fontSize: context.rf(TypeScale.label),
                              color: scheme.onSurfaceVariant)),
                      SizedBox(width: context.rs(14)),
                      Expanded(
                        child: Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: r.$2),
                      ),
                    ]),
                  ),
              ],
            ),
          ),
      ],
    ).animate().fadeIn(duration: context.motion(300.ms));
  }

  Widget _value(BuildContext context, String v) => Text(
        v,
        maxLines: context.lines(2),
        overflow: context.clip,
        textAlign: TextAlign.end,
        style: TextStyle(fontSize: context.rf(12.5), fontWeight: FontWeight.w700),
      );

  Widget _colorValue(BuildContext context, String name, String? image,
      {int? hex}) {
    final scheme = Theme.of(context).colorScheme;
    final hasImage = (image ?? '').isNotEmpty;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      if (hasImage || hex != null) ...[
        Container(
          width: context.rs(20),
          height: context.rs(20),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: hex == null ? null : Color(hex),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: hasImage ? AppMedia(kind: MediaKind.swatch, url: image) : null,
        ),
        SizedBox(width: context.rs(8)),
      ],
      Flexible(child: _value(context, name)),
    ]);
  }
}

/// Mockup stat strip — bold value over a small muted caption, the stats
/// split by thin vertical hairlines, on one white 18pt-radius card. Shared
/// by the online car sheet and the model page. Only real values are passed
/// in; an empty list renders nothing.
final class SpecStatsRow extends StatelessWidget {
  const SpecStatsRow({super.key, required this.stats});

  /// (value, label) pairs, in display order.
  final List<(String, String)> stats;

  @override
  Widget build(BuildContext context) {
    if (stats.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: context.rs(4), vertical: context.rs(14)),
      decoration: softCardDecoration(context, radius: 18),
      child: IntrinsicHeight(
        child: Row(children: [
          for (final (i, s) in stats.indexed) ...[
            if (i > 0)
              VerticalDivider(
                  width: 1, thickness: 1, color: scheme.outlineVariant),
            Expanded(child: _StatTile(value: s.$1, label: s.$2)),
          ],
        ]),
      ),
    );
  }
}

final class _StatTile extends StatelessWidget {
  const _StatTile({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return MergeSemantics(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: context.rs(4)),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(value,
              maxLines: context.lines(1),
              overflow: context.clip,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: context.rf(TypeScale.title), fontWeight: FontWeight.w800)),
          SizedBox(height: context.rs(2)),
          Text(label,
              maxLines: context.lines(1),
              overflow: context.clip,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: context.rf(TypeScale.small), color: scheme.onSurfaceVariant)),
        ]),
      ),
    );
  }
}

/// "مواصفات السيارة" — the website OnlineDetail SpecsSection: this trim's
/// equipment grouped into tabs (عام / الاضافات الخارجية / مزايا الراحة
/// والسلامة / …) with a count badge; "label: value" rows and ✓ feature rows.
final class OnlineSpecsSection extends StatefulWidget {
  const OnlineSpecsSection({
    super.key,
    required this.rows,
    required this.loading,
    required this.subtitle,
    required this.lang,
  });

  final List<EquipmentRow> rows;
  final bool loading;
  final String subtitle; // "LX · 2026 · Elite BB"
  final String lang;

  @override
  State<OnlineSpecsSection> createState() => _OnlineSpecsSectionState();
}

final class _OnlineSpecsSectionState extends State<OnlineSpecsSection> {
  int _active = 0;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;

    if (widget.loading) {
      return Padding(
        padding: EdgeInsets.only(top: context.rs(8)),
        child: SkeletonList(itemCount: 4, itemHeight: context.rs(44)),
      );
    }

    final sections = buildOnlineSpecSections(widget.rows, widget.lang);
    if (sections.isEmpty) return const SizedBox.shrink();
    final idx = _active.clamp(0, sections.length - 1);
    final sec = sections[idx];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t.tabSpecs,
          style: TextStyle(
            fontSize: context.rf(10.5),
            fontWeight: FontWeight.w700,
            letterSpacing: 0,
            color: scheme.primary,
          ),
        ),
        SizedBox(height: context.rs(4)),
        Text(
          t.osVehicleSpecs,
          style: TextStyle(
              fontSize: context.rf(21),
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4),
        ),
        if (widget.subtitle.isNotEmpty) ...[
          SizedBox(height: context.rs(3)),
          Text(
            widget.subtitle,
            textDirection: TextDirection.ltr,
            style: TextStyle(
                fontSize: context.rf(11.5),
                color: scheme.onSurfaceVariant),
          ),
        ],
        SizedBox(height: context.rs(14)),

        // Section tabs — one sliding row with count badges.
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final (i, s) in sections.indexed)
              Padding(
                padding: EdgeInsetsDirectional.only(end: context.rs(8)),
                child: _SpecTab(
                  title: s.title,
                  count: s.lines.length,
                  selected: i == idx,
                  onTap: () => setState(() => _active = i),
                ),
              ),
          ]),
        ),
        SizedBox(height: context.rs(12)),

        // Mockup: the active section's rows sit on one white 20pt card
        // with hairline separators between rows.
        AnimatedSwitcher(
          duration: context.motion(const Duration(milliseconds: 220)),
          child: Container(
            key: ValueKey(idx),
            padding: EdgeInsets.symmetric(horizontal: context.rs(16)),
            decoration: softCardDecoration(context, radius: 20),
            child: Column(
              children: [
                for (final (i, l) in sec.lines.indexed)
                  _SpecLineRow(line: l, last: i == sec.lines.length - 1),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

final class _SpecTab extends StatelessWidget {
  const _SpecTab({
    required this.title,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Mockup selection language: white chip, ink ring when selected,
    // hairline ring otherwise — no brand fills.
    return Semantics(
      selected: selected,
      child: Material(
        color: scheme.surface,
        shape: StadiumBorder(
          side: BorderSide(
              color: selected ? scheme.onSurface : scheme.outlineVariant,
              width: selected ? 2 : 1),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: context.rs(14)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(title,
                    style: TextStyle(
                        fontFamily: kAppFontFamily,
                        fontSize: context.rf(TypeScale.label),
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? scheme.onSurface
                            : scheme.onSurfaceVariant)),
                SizedBox(width: context.rs(6)),
                Container(
                  padding: EdgeInsets.symmetric(
                      horizontal: context.rs(6), vertical: context.rs(1)),
                  decoration: BoxDecoration(
                    color: selected
                        ? scheme.onSurface
                        : scheme.surfaceContainerHighest,
                    borderRadius: Corners.pill,
                  ),
                  child: Text('$count',
                      style: TextStyle(
                          fontFamily: kAppFontFamily,
                          fontSize: context.rf(TypeScale.micro),
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? scheme.surface
                              : scheme.onSurfaceVariant)),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

final class _SpecLineRow extends StatelessWidget {
  const _SpecLineRow({required this.line, this.last = false});

  final OnlineSpecLine line;

  /// The card's last row drops its bottom hairline.
  final bool last;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final border = last
        ? null
        : Border(bottom: BorderSide(color: scheme.outlineVariant));
    final value = line.value;

    if (value != null) {
      return Container(
        padding: EdgeInsets.symmetric(vertical: context.rs(12)),
        decoration: BoxDecoration(border: border),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Text(line.label,
                style: TextStyle(
                    fontSize: context.rf(TypeScale.label),
                    color: scheme.onSurfaceVariant)),
          ),
          SizedBox(width: context.rs(14)),
          // Value pinned to the end edge (Specs board).
          Expanded(
            child: Text(value,
                textAlign: TextAlign.end,
                style: TextStyle(
                    fontSize: context.rf(TypeScale.label), fontWeight: FontWeight.w700)),
          ),
        ]),
      );
    }

    return Container(
      padding: EdgeInsets.symmetric(vertical: context.rs(12)),
      decoration: BoxDecoration(border: border),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: context.rs(20),
          height: context.rs(20),
          margin: EdgeInsets.only(top: context.rs(1)),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.check_rounded, size: 13, color: scheme.primary),
        ),
        SizedBox(width: context.rs(10)),
        Expanded(
          child: Text(line.label,
              style: TextStyle(fontSize: context.rf(12.5), height: 1.4)),
        ),
      ]),
    );
  }
}

/// Specs board: a full page — back + «المواصفات», a trim segment (each
/// trim of the payload, then «قارن») when the payload has several trims,
/// one white card per section (title row, then label / value rows), and
/// «احجز السيارة» pinned at the bottom when the car can be reserved online.
final class OnlineSpecsPage extends StatefulWidget {
  const OnlineSpecsPage({
    super.key,
    required this.rows,
    required this.lang,
    this.onReserve,
    this.allRows = const [],
  });

  /// This car's own trim rows.
  final List<EquipmentRow> rows;
  final String lang;

  /// The whole equipments payload (every trim of the model). With two or
  /// more trims the page shows the trim segment and the compare view.
  final List<EquipmentRow> allRows;

  /// Null hides the reserve CTA (car not buyable online).
  final VoidCallback? onReserve;

  static Future<void> open(BuildContext context,
          {required List<EquipmentRow> rows,
          required String lang,
          List<EquipmentRow> allRows = const [],
          VoidCallback? onReserve}) =>
      Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
        builder: (_) => OnlineSpecsPage(
            rows: rows, lang: lang, allRows: allRows, onReserve: onReserve),
      ));

  @override
  State<OnlineSpecsPage> createState() => _OnlineSpecsPageState();
}

final class _OnlineSpecsPageState extends State<OnlineSpecsPage> {
  late final List<SpecTrim> _trims = groupSpecTrims(widget.allRows);

  /// Selected trim index; `_trims.length` = the compare view.
  late int _sel = () {
    final own = widget.rows.isEmpty ? null : widget.rows.first;
    final i = _trims.indexWhere((g) => g.rows.contains(own));
    return i < 0 ? 0 : i;
  }();

  bool get _multi => _trims.length > 1;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = widget.lang;
    final compare = _multi && _sel >= _trims.length;
    final rows = _multi && !compare ? _trims[_sel].rows : widget.rows;
    final sections = buildOnlineSpecSections(rows, lang);
    Widget card(String title, List<Widget> children) => Container(
          margin: EdgeInsets.only(bottom: context.rs(14)),
          padding: EdgeInsets.symmetric(horizontal: context.rs(16)),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: Corners.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: EdgeInsets.symmetric(vertical: context.rs(14)),
                decoration: BoxDecoration(
                  border:
                      Border(bottom: BorderSide(color: scheme.outlineVariant)),
                ),
                child: Semantics(
                  container: true,
                  header: true,
                  child: Text(title,
                      style: TextStyle(
                          fontSize: context.rf(TypeScale.body),
                          fontWeight: FontWeight.w700)),
                ),
              ),
              ...children,
            ],
          ),
        );
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
                context.rs(8), context.rs(6), context.rs(8), context.rs(6)),
            child: Row(children: [
              IconButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () => Navigator.of(context).maybePop(),
                style: IconButton.styleFrom(
                    backgroundColor: scheme.surface,
                    minimumSize: const Size(44, 44)),
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
              ),
              Expanded(
                child: Semantics(
                  container: true,
                  header: true,
                  child: Text(t.tabSpecs,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: context.rf(TypeScale.title),
                          fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 44),
            ]),
          ),
          if (_multi)
            Padding(
              padding: EdgeInsets.fromLTRB(
                  context.rs(16), 0, context.rs(16), context.rs(6)),
              child: _TrimSegment(
                labels: [for (final g in _trims) g.name, t.specsCompare],
                selected: _sel,
                onSelect: (i) {
                  if (i == _trims.length && _sel != i) {
                    FunnelEvents.carCompare(
                      kind: 'online',
                      trims: _trims.length,
                    );
                  }
                  setState(() => _sel = i);
                },
              ),
            ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                  context.rs(16), context.rs(8), context.rs(16), context.rs(24)),
              children: compare
                  ? _compareCards(context, card)
                  : [
                      for (final sec in sections)
                        card(sec.title, [
                          for (final (i, l) in sec.lines.indexed)
                            _SpecLineRow(
                                line: l, last: i == sec.lines.length - 1),
                        ]),
                    ],
            ),
          ),
          if (widget.onReserve != null)
            DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.surface,
                border:
                    Border(top: BorderSide(color: scheme.outlineVariant)),
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(context.rs(16), context.rs(12),
                    context.rs(16),
                    context.rs(12) + MediaQuery.paddingOf(context).bottom),
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(context).maybePop();
                    widget.onReserve!();
                  },
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52)),
                  child: Text(t.csReserveCar),
                ),
              ),
            ),
        ]),
      ),
    );
  }

  /// Compare view: per section, each spec label with every trim's value
  /// side by side (a feature bullet reads ✓ / —).
  List<Widget> _compareCards(
      BuildContext context, Widget Function(String, List<Widget>) card) {
    final scheme = Theme.of(context).colorScheme;
    final per = [
      for (final g in _trims) buildOnlineSpecSections(g.rows, widget.lang)
    ];
    final titles = <String>[];
    for (final secs in per) {
      for (final s in secs) {
        if (!titles.contains(s.title)) titles.add(s.title);
      }
    }
    String? valueOf(int trim, String title, String label) {
      for (final s in per[trim]) {
        if (s.title != title) continue;
        for (final l in s.lines) {
          if (l.label == label) return l.value ?? '✓';
        }
      }
      return null;
    }

    final out = <Widget>[
      // Trim names over the value columns.
      Padding(
        padding: EdgeInsets.fromLTRB(
            context.rs(16), 0, context.rs(16), context.rs(10)),
        child: ExcludeSemantics(
          child: Row(children: [
            for (final g in _trims)
              Expanded(
                child: Text(g.name,
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.label),
                        fontWeight: FontWeight.w800)),
              ),
          ]),
        ),
      ),
    ];
    for (final title in titles) {
      final labels = <String>[];
      for (final secs in per) {
        for (final s in secs.where((s) => s.title == title)) {
          for (final l in s.lines) {
            if (!labels.contains(l.label)) labels.add(l.label);
          }
        }
      }
      out.add(card(title, [
        for (final (i, label) in labels.indexed)
          Semantics(
            container: true,
            label: [
              label,
              for (final (k, g) in _trims.indexed)
                '${g.name}: ${valueOf(k, title, label) ?? '—'}',
            ].join('، '),
            child: ExcludeSemantics(
              child: Container(
                padding: EdgeInsets.symmetric(vertical: context.rs(12)),
                decoration: BoxDecoration(
                  border: i == labels.length - 1
                      ? null
                      : Border(
                          bottom: BorderSide(color: scheme.outlineVariant)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(label,
                        style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            color: scheme.onSurfaceVariant)),
                    SizedBox(height: context.rs(4)),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var k = 0; k < _trims.length; k++)
                          Expanded(
                            child: Text(valueOf(k, title, label) ?? '—',
                                style: TextStyle(
                                    fontSize: context.rf(TypeScale.label),
                                    fontWeight: FontWeight.w700)),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ]));
    }
    return out;
  }
}

/// Specs board trim segment: grey track, white thumb on the selected
/// item; every item a 44pt+ button that reports its selected state.
final class _TrimSegment extends StatelessWidget {
  const _TrimSegment({
    required this.labels,
    required this.selected,
    required this.onSelect,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;

  /// The shared segmented control (raised thumb + check + bold,
  /// `selected`); stacks when a label would wrap in its share.
  @override
  Widget build(BuildContext context) => SegmentTrack(
    labels: labels,
    selected: selected,
    radius: Corners.media,
    optionRadius: Corners.control,
    hPadding: context.rs(6),
    onSelected: onSelect,
  );
}
