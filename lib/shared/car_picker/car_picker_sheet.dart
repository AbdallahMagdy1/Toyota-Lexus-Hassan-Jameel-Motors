import 'package:flutter/material.dart';

import '../../core/di/injector.dart';
import '../../core/utils/responsive.dart';
import '../../features/home/data/home_repository.dart';
import '../../features/home/presentation/widgets/home_bits.dart';
import '../../l10n/app_localizations.dart';
import '../navigation/sheet_routes.dart' show SheetHandle;
import 'car_catalog.dart';
import '../widgets/app_media.dart';
import '../../core/design/tokens.dart';

/// Home-feed lineup as catalogue hints (photo, category, on sale). Uses the
/// SWR-cached home aggregate the app already loads; empty when unavailable.
Future<List<LineupHint>> loadLineupHints(String brandKey) async {
  try {
    if (!sl.isRegistered<HomeRepository>()) return const [];
    final feed = await sl<HomeRepository>().fetch(brandKey);
    if (feed == null) return const [];
    return [
      for (final v in feed.vehicles)
        LineupHint(
          groupId: v.carGroupId,
          nameEn: v.groupEn,
          nameAr: v.groupAr,
          category: v.category,
          image: v.image('en'),
        ),
      for (final o in feed.onlineVehicles)
        LineupHint(
          groupId: o.carGroupId,
          nameEn: o.groupEn,
          nameAr: o.groupAr,
          image: o.image,
        ),
    ];
  } catch (_) {
    return const [];
  }
}

String carCategoryLabel(AppLocalizations t, CarCategory c) => switch (c) {
  CarCategory.sedan => t.cpSedan,
  CarCategory.suv => t.cpSuv,
  CarCategory.coupe => t.cpCoupe,
  CarCategory.mpv => t.cpMpv,
  CarCategory.commercial => t.cpCommercial,
  CarCategory.other => t.cpOther,
};

/// One «my car» row offered on top of the catalogue.
final class CarPickerMine {
  const CarPickerMine({
    required this.title,
    this.subtitle,
    this.image,
    this.selected = false,
    required this.onTap,
  });

  final String title;
  final String? subtitle;
  final String? image;
  final bool selected;
  final VoidCallback onTap;
}

/// The shared model picker: «سياراتي» first, then current models grouped
/// by category (photo, name, year range), then «موديلات سابقة» collapsed;
/// a search box for long lists. Resolves the picked [CarLine] (null when
/// dismissed or a «my car» row was tapped — that row runs its own onTap).
Future<CarLine?> showCarPickerSheet(
  BuildContext context, {
  required CarCatalog catalog,
  required String title,
  String? selectedKey,
  List<CarPickerMine> mine = const [],
  String? mineTitle,
}) => showModalBottomSheet<CarLine>(
  useRootNavigator: true,
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: false,
  builder: (_) => _CarPickerSheet(
    catalog: catalog,
    title: title,
    selectedKey: selectedKey,
    mine: mine,
    mineTitle: mineTitle,
  ),
);

final class _CarPickerSheet extends StatefulWidget {
  const _CarPickerSheet({
    required this.catalog,
    required this.title,
    this.selectedKey,
    this.mine = const [],
    this.mineTitle,
  });

  final CarCatalog catalog;
  final String title;
  final String? selectedKey;
  final List<CarPickerMine> mine;
  final String? mineTitle;

  @override
  State<_CarPickerSheet> createState() => _CarPickerSheetState();
}

final class _CarPickerSheetState extends State<_CarPickerSheet> {
  final _q = TextEditingController();
  late bool _oldOpen = widget.catalog.old.any(
    (l) => l.key == widget.selectedKey,
  );

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final query = _q.text.trim();
    final hits = widget.catalog.search(query);
    final searching = query.isNotEmpty;
    final active = hits.where((l) => l.active).toList();
    final old = hits.where((l) => !l.active).toList();

    TextStyle head() => TextStyle(
      fontSize: context.rf(TypeScale.label),
      fontWeight: FontWeight.w600,
      color: scheme.onSurfaceVariant,
    );

    Widget section(String label) => Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(4, 16, 4, 8),
      child: Semantics(header: true, child: Text(label, style: head())),
    );

    Widget thumb(String? url) => ClipRRect(
      borderRadius: Corners.thumb,
      child: SizedBox(
        // The app's car-thumb minimum (72×48).
        width: 72,
        height: 48,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: photoStageGradient(context),
          ),
          child: AppMedia(kind: MediaKind.carThumb, url: url, decodeWidth: 144),
        ),
      ),
    );

    Widget row({
      required String name,
      String? sub,
      String? image,
      required bool on,
      required VoidCallback onTap,
    }) => Semantics(
      button: true,
      selected: on,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                thumb(image),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.bodyLarge),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if ((sub ?? '').isNotEmpty)
                        Text(
                          sub!,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                Icon(
                  on ? Icons.check_circle_rounded : Icons.chevron_right_rounded,
                  color: on ? scheme.primary : scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    Widget card(List<Widget> rows) => Container(
      clipBehavior: Clip.antiAlias,
      decoration: softCardDecoration(context, radius: 18),
      child: Column(
        children: [
          for (final (i, r) in rows.indexed) ...[
            if (i > 0)
              Divider(height: 1, indent: 90, color: scheme.outlineVariant),
            r,
          ],
        ],
      ),
    );

    Widget lineRow(CarLine l) => row(
      name: l.name(lang),
      sub: l.yearRange,
      image: l.image,
      on: l.key == widget.selectedKey,
      onTap: () => Navigator.of(context).pop(l),
    );

    final children = <Widget>[
      if (widget.mine.isNotEmpty && !searching) ...[
        section(widget.mineTitle ?? ''),
        card([
          for (final m in widget.mine)
            row(
              name: m.title,
              sub: m.subtitle,
              image: m.image,
              on: m.selected,
              onTap: () {
                Navigator.of(context).pop();
                m.onTap();
              },
            ),
        ]),
      ],
      if (searching) ...[
        if (active.isNotEmpty) ...[
          section(t.cpCurrent),
          card([for (final l in active) lineRow(l)]),
        ],
      ] else
        for (final c in CarCategory.values)
          if (active.any((l) => l.category == c)) ...[
            section(carCategoryLabel(t, c)),
            card([
              for (final l in active.where((l) => l.category == c)) lineRow(l),
            ]),
          ],
      if (old.isNotEmpty) ...[
        const SizedBox(height: 12),
        Semantics(
          button: true,
          expanded: _oldOpen || searching,
          child: InkWell(
            borderRadius: Corners.control,
            onTap: searching
                ? null
                : () => setState(() => _oldOpen = !_oldOpen),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('${t.cpOld} (${old.length})', style: head()),
                    ),
                    if (!searching)
                      Icon(
                        _oldOpen
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        color: scheme.onSurfaceVariant,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_oldOpen || searching) card([for (final l in old) lineRow(l)]),
      ],
      if (hits.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Center(
            child: Text(
              t.cpNoMatch,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ),
        ),
      const SizedBox(height: 24),
    ];

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scroll) => Column(
        children: [
          const SizedBox(height: 8),
          const Center(child: SheetHandle()),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      widget.title,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.headline),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          if (widget.catalog.lines.length > 8)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _q,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: t.cpSearch,
                  prefixIcon: const Icon(Icons.search_rounded),
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: Corners.media,
                  ),
                ),
              ),
            ),
          Expanded(
            child: ListView(
              controller: scroll,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}
