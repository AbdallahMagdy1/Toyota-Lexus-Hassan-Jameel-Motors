import 'package:flutter/material.dart';

import '../../../../shared/widgets/hj_car_icon.dart' show iconGlyph;
import '../../../../core/design/tokens.dart';
import '../../../../shared/widgets/segment_style.dart';
import '../../../../core/format/app_numbers.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/navigation/sheet_routes.dart';
import '../../domain/car_sort.dart';

/// The cars list controls shared by «أونلاين» and «كل الموديلات»
/// (StoreOnline / StoreModels / SortSheet boards): the monthly-budget
/// chips, the type chips, the result line with the sort button, and the
/// sort sheet. Both lists filter and sort with the same words and rules.

/// One pill chip of a [CarChoiceChips] row.
/// [icon]: an [IconData] or an [HjGlyph] (drawn through `iconGlyph`).
typedef CarChip = ({String label, Object? icon, int? count});

/// A horizontal row of single-choice pill chips ([SegmentOption]: the
/// raised pill, a check and a bold label when selected); 44-pt targets; the row grows with the text size.
/// [selected] −1 = none. Tapping the selected chip calls [onSelected] with
/// its index again (callers treat that as «clear»).
final class CarChoiceChips extends StatelessWidget {
  const CarChoiceChips({
    super.key,
    required this.chips,
    required this.selected,
    required this.onSelected,
  });

  final List<CarChip> chips;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    // The shared choice chip: raised pill + check + bold when picked,
    // `selected` semantics, one line (the row scrolls sideways).
    Widget chip(int i) {
      final c = chips[i];
      return Padding(
        padding: EdgeInsetsDirectional.only(end: context.rs(Space.s)),
        child: SegmentOption(
          label: c.label,
          selected: i == selected,
          onTrack: false,
          radius: Corners.pill,
          hPadding: context.rs(Space.l - 2),
          leading: c.icon == null
              ? null
              : (ink) => iconGlyph(c.icon!, size: IconSizes.s, color: ink),
          trailing: c.count == null ? null : formatNumber(c.count!),
          onTap: () => onSelected(i),
        ),
      );
    }

    // Full width so a short row starts at the reading-start gutter.
    return SizedBox(
      width: double.infinity,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsetsDirectional.symmetric(
          horizontal: context.rs(Space.page),
        ),
        child: Row(children: [for (var i = 0; i < chips.length; i++) chip(i)]),
      ),
    );
  }
}

/// «ميزانيتك الشهرية»: «حتى 1,500 · N» chips (LowestMonthly caps). One
/// cap at a time; tapping the selected cap clears it ([onSelect] null).
final class CarBudgetChips extends StatelessWidget {
  const CarBudgetChips({
    super.key,
    required this.countOf,
    required this.selected,
    required this.onSelect,
  });

  /// Cars under a cap with the other filters applied.
  final int Function(double cap) countOf;
  final double? selected;
  final ValueChanged<double?> onSelect;

  /// The caps worth offering: a cap no car fits is left out (a «0» chip
  /// only empties the list) unless it is the selected one.
  static List<double> shownCaps(
    int Function(double cap) countOf,
    double? selected,
  ) => [
    for (final cap in kCarBudgetCaps)
      if (cap == selected || countOf(cap) > 0) cap,
  ];

  /// No cap any car fits (e.g. no car has a price or a monthly): the whole
  /// «ميزانيتك الشهرية» row is hidden.
  static bool visible(int Function(double cap) countOf, double? selected) =>
      shownCaps(countOf, selected).isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final caps = shownCaps(countOf, selected);
    if (caps.isEmpty) return const SizedBox.shrink();
    return Column(
      key: const ValueKey('car-budget-chips'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            context.rs(Space.page),
            0,
            context.rs(Space.page),
            context.rs(Space.s),
          ),
          child: Semantics(
            header: true,
            child: Text(
              t.clBudgetTitle,
              style: TextStyle(
                fontSize: context.rf(TypeScale.label),
                fontWeight: FontWeight.w700,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        CarChoiceChips(
          chips: [
            for (final cap in caps)
              (
                label: t.clUpTo(formatPrice(cap)),
                icon: cap == caps.first
                    ? Icons.account_balance_wallet_outlined
                    : null,
                count: countOf(cap),
              ),
          ],
          selected: selected == null ? -1 : caps.indexOf(selected!),
          onSelected: (i) => onSelect(caps[i] == selected ? null : caps[i]),
        ),
      ],
    );
  }
}

/// The sort's short label on the result line and its row in the sheet.
String carSortLabel(AppLocalizations t, CarSort s) => switch (s) {
  CarSort.best => t.clSortBest,
  CarSort.priceAsc => t.clSortPriceAsc,
  CarSort.priceDesc => t.clSortPriceDesc,
  CarSort.monthlyAsc => t.lmSortLowestMonthly,
  CarSort.newest => t.clSortNewest,
};

String _sortRowLabel(AppLocalizations t, CarSort s) =>
    s == CarSort.monthlyAsc ? t.clSortMonthly : carSortLabel(t, s);

/// «4 سيارات · حتى 2,000 شهريًا» + the sort button (opens the sort sheet).
final class CarResultLine extends StatelessWidget {
  const CarResultLine({
    super.key,
    required this.count,
    required this.cap,
    required this.sort,
    required this.onSort,
  });

  final int count;
  final double? cap;
  final CarSort sort;
  final ValueChanged<CarSort> onSort;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      key: const ValueKey('car-result-line'),
      padding: EdgeInsetsDirectional.fromSTEB(
        context.rs(Space.page),
        context.rs(Space.s),
        context.rs(Space.page),
        context.rs(Space.m),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: t.clCars(count),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                      ),
                    ),
                    TextSpan(
                      text:
                          ' · ${cap == null ? t.clAllBudgets : t.clUpToMonthly(formatPrice(cap!))}',
                    ),
                  ],
                ),
                // The meta role (12).
                style: TextStyle(
                  fontSize: context.rf(TypeScale.small),
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          SizedBox(width: context.rs(Space.s)),
          Semantics(
            button: true,
            label: '${t.clSortTitle}: ${carSortLabel(t, sort)}',
            excludeSemantics: true,
            child: OutlinedButton.icon(
              key: const ValueKey('car-sort-button'),
              onPressed: () async {
                final next = await showCarSortSheet(context, sort);
                if (next != null) onSort(next);
              },
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(TapTarget.min, TapTarget.min),
                shape: const StadiumBorder(),
                foregroundColor: scheme.onSurface,
                side: BorderSide(color: scheme.outlineVariant),
                padding: EdgeInsets.symmetric(horizontal: context.rs(Space.m)),
              ),
              icon: const Icon(Icons.swap_vert_rounded, size: IconSizes.m),
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    carSortLabel(t, sort),
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.small),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: IconSizes.s,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// SortSheet board: «ترتيب حسب» — one radio row per order; picking one
/// closes the sheet and applies at once. Null = dismissed.
Future<CarSort?> showCarSortSheet(BuildContext context, CarSort current) =>
    showAppModalSheet<CarSort>(
      context,
      builder: (sheet) => CarSortSheet(current: current),
    );

/// The sort sheet's body (public for tests).
final class CarSortSheet extends StatelessWidget {
  const CarSortSheet({super.key, required this.current});

  final CarSort current;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          context.rs(Space.xl),
          0,
          context.rs(Space.xl),
          context.rs(Space.l),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetHandle(),
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      t.clSortTitle,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.title),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: () => Navigator.of(context).maybePop(),
                  style: IconButton.styleFrom(
                    fixedSize: const Size(TapTarget.min, TapTarget.min),
                  ),
                  icon: const Icon(Icons.close_rounded, size: IconSizes.l),
                ),
              ],
            ),
            for (final s in CarSort.values) ...[
              _SortRow(
                label: _sortRowLabel(t, s),
                selected: s == current,
                onTap: () => Navigator.of(context).pop(s),
              ),
              if (s != CarSort.values.last)
                Divider(height: 1, color: scheme.outlineVariant),
            ],
            SizedBox(height: context.rs(Space.m)),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: IconSizes.s,
                  color: scheme.onSurfaceVariant,
                ),
                SizedBox(width: context.rs(Space.s)),
                Expanded(
                  child: Text(
                    t.clSortNote,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.small),
                      height: 1.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

final class _SortRow extends StatelessWidget {
  const _SortRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: ControlHeights.listRow),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.bodyLarge),
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  ),
                ),
              ),
              // Shape, not only colour: a filled disc with a check.
              Container(
                width: IconSizes.l,
                height: IconSizes.l,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? scheme.primary : null,
                  border: selected
                      ? null
                      : Border.all(color: scheme.outline, width: 1.5),
                ),
                child: selected
                    ? Icon(
                        Icons.check_rounded,
                        size: IconSizes.s,
                        color: scheme.onPrimary,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
