import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/responsive.dart';
import '../../../../core/theme/theme_factory.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/app_states.dart';
import '../../../../shared/widgets/hj_car_icon.dart';
import '../../../home/presentation/widgets/home_bits.dart';
import '../../../vehicles/domain/car_category.dart';
import '../../bloc/online_store_cubit.dart';
import '../../../../core/design/tokens.dart';
import '../../../../shared/layout/text_lines.dart' show ButtonText;

/// Board `empty()` (StoreOnlineError / StoreOnlineEmpty / StoreSearchEmpty):
/// 76px neutral circle with an ink icon, 17px title, 13px muted line and an
/// optional full-width primary action.
final class StoreStateMessage extends StatelessWidget {
  const StoreStateMessage({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.actionWidth = double.infinity,
  });

  /// The action button's width (default: the full message width).
  final double actionWidth;

  /// An [IconData] or a glyph widget such as [HjCarIcon].
  final Object icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              // Centred: a glyph widget (HjCarIcon) would otherwise be
              // stretched to the disc's tight 76 pt (State_NoCar).
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: scheme.surfaceContainerHighest,
              ),
              child: iconGlyph(icon, size: 34, color: scheme.onSurface),
            ),
            const SizedBox(height: 16),
            Semantics(
              container: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: TypeScale.title,
                  height: 1.45,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: Semantics(
                  container: true,
                  child: Text(
                    message!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: TypeScale.label,
                      height: 1.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              SizedBox(
                width: actionWidth,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: Corners.control,
                    ),
                    textStyle: const TextStyle(
                      fontFamily: kAppFontFamily,
                      fontSize: TypeScale.title,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// StoreOnlineLoading: two columns of car-tile skeletons (104px stage, a
/// 70% and a 50% line), shaped like the grid that replaces them.
final class OnlineStoreLoadingGrid extends StatelessWidget {
  const OnlineStoreLoadingGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    Widget tile() => const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SkeletonBox(height: 104, radius: 20),
        SizedBox(height: 8),
        SkeletonLine(widthFactor: 0.7, height: 12),
        SizedBox(height: 8),
        SkeletonLine(widthFactor: 0.5, height: 14),
      ],
    );
    // Board: a visually hidden status line above the skeletons.
    return Stack(
      children: [
        Positioned.fill(
          child: ExcludeSemantics(
            child: ListView(
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                context.rs(16),
                0,
                context.rs(16),
                MediaQuery.paddingOf(context).bottom + 24,
              ),
              children: [
                for (var r = 0; r < 2; r++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: tile()),
                        const SizedBox(width: 10),
                        Expanded(child: tile()),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        PositionedDirectional(
          top: 0,
          start: 16,
          child: Semantics(
            container: true,
            liveRegion: true,
            label: t.storeOnlineLoading,
            child: const SizedBox(width: 1, height: 1),
          ),
        ),
      ],
    );
  }
}

/// StoreOnlineEmpty: the active filters as ink pills (tap removes one).
final class ActiveFilterChips extends StatelessWidget {
  const ActiveFilterChips({super.key, required this.state});

  final OnlineStoreState state;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final cubit = context.read<OnlineStoreCubit>();
    Widget chip(Widget label, String semantics, VoidCallback onTap) => Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: Semantics(
        button: true,
        selected: true,
        label: semantics,
        child: Material(
          color: scheme.onSurface,
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Center(
                  widthFactor: 1,
                  child: ExcludeSemantics(
                    child: DefaultTextStyle.merge(
                      style: TextStyle(fontSize: TypeScale.body, color: scheme.surface),
                      child: label,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final priceOn =
        state.priceCeiling > 0 && state.maxPrice < state.priceCeiling;
    // Full width so the chips start at the reading edge (the parent
    // column centres narrower children).
    return SizedBox(
      width: double.infinity,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsetsDirectional.fromSTEB(
          context.rs(16),
          0,
          context.rs(8),
          context.rs(12),
        ),
        child: Row(
          children: [
            for (final c in state.categories)
              chip(
                Text(carCategoryLabel(t, c)),
                carCategoryLabel(t, c),
                () => cubit.toggleCategory(c),
              ),
            if (state.monthlyCap != null)
              chip(
                Text('${t.fhUnderMonthly} ${priceLabel(state.monthlyCap!)}'),
                '${t.fhUnderMonthly} ${formatPrice(state.monthlyCap!)}',
                () => cubit.toggleMonthlyCap(),
              ),
            if (priceOn)
              chip(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(t.storeUpTo),
                    const SizedBox(width: 6),
                    PriceText(
                      price: state.maxPrice,
                      currency: t.currency,
                      contactForPrice: '',
                      fontSize: TypeScale.body,
                      color: scheme.surface,
                    ),
                  ],
                ),
                '${t.storeUpTo} ${formatPrice(state.maxPrice)}',
                () => cubit.setMaxPrice(state.priceCeiling),
              ),
            if (state.colorName != null)
              chip(
                Text(state.colorName!),
                state.colorName!,
                () => cubit.setColor(null),
              ),
          ],
        ),
      ),
    );
  }
}

/// Board checkbox row (24px, radius 7, brand fill when on) with a hairline
/// under it — used by the filter drawer and the wide filter cards.
final class FilterCheckRow extends StatelessWidget {
  const FilterCheckRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      checked: value,
      label: label,
      child: InkWell(
        onTap: onChanged,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: scheme.outline)),
          ),
          child: ExcludeSemantics(
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: value ? scheme.primary : null,
                    borderRadius: BorderRadius.circular(7),
                    border: value
                        ? null
                        : Border.all(
                            color: scheme.onSurfaceVariant.withValues(
                              alpha: 0.6,
                            ),
                            width: 2,
                          ),
                  ),
                  child: value
                      ? Icon(
                          Icons.check_rounded,
                          size: IconSizes.s,
                          color: scheme.onPrimary,
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(label, style: const TextStyle(fontSize: TypeScale.bodyLarge)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Fold_StoreOnlineEmpty: the start pane's "active filters" card.
final class ActiveFiltersCard extends StatelessWidget {
  const ActiveFiltersCard({super.key, required this.state});

  final OnlineStoreState state;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<OnlineStoreCubit>();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: softCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            t.storeActiveFilters,
            style: const TextStyle(fontSize: TypeScale.title, fontWeight: FontWeight.w700),
          ),
          for (final c in state.categories)
            FilterCheckRow(
              label: carCategoryLabel(t, c),
              value: true,
              onChanged: () => cubit.toggleCategory(c),
            ),
          if (state.priceCeiling > 0 && state.maxPrice < state.priceCeiling)
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Semantics(
                        container: true,
                        child: Text(
                          t.storePriceUpTo,
                          style: const TextStyle(fontSize: TypeScale.bodyLarge),
                        ),
                      ),
                    ),
                  ),
                  PriceText(
                    price: state.maxPrice,
                    currency: t.currency,
                    contactForPrice: '',
                    fontSize: TypeScale.bodyLarge,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// iPad_StoreOnlineEmpty: the filters as a side card (price, categories,
/// clear) beside the empty result.
final class OnlineFilterCard extends StatelessWidget {
  const OnlineFilterCard({super.key, required this.state});

  final OnlineStoreState state;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final cubit = context.read<OnlineStoreCubit>();
    Widget sec(String s, double top) => Padding(
      padding: EdgeInsets.only(top: top, bottom: 4),
      // Tight text box (start-aligned), like the board's section label.
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Semantics(
          container: true,
          child: Text(
            s,
            style: TextStyle(fontSize: TypeScale.label, color: scheme.onSurfaceVariant),
          ),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: softCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                Text(
                  t.storeFilters,
                  style: const TextStyle(
                    fontSize: TypeScale.title,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                sec(t.storePriceUpTo, 16),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: PriceText(
                    price: state.maxPrice,
                    currency: t.currency,
                    contactForPrice: '',
                    fontSize: TypeScale.bodyLarge,
                  ),
                ),
                sec(t.storeCategories, 20),
                for (final c in state.availableCategories)
                  FilterCheckRow(
                    label: carCategoryLabel(t, c),
                    value: state.categories.contains(c),
                    onChanged: () => cubit.toggleCategory(c),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              foregroundColor: scheme.onSurface,
              side: BorderSide(color: scheme.outline),
              shape: RoundedRectangleBorder(
                borderRadius: Corners.control,
              ),
              textStyle: const TextStyle(
                fontFamily: kAppFontFamily,
                fontSize: TypeScale.bodyLarge,
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: cubit.clearFilters,
            icon: const Icon(Icons.restart_alt_rounded, size: 18),
            label: ButtonText(t.storeClearFilters),
          ),
        ],
      ),
    );
  }
}

/// Top-anchored, scrollable holder for a [StoreStateMessage] (the boards
/// place it a fixed distance under the search row, not centred).
final class StoreStateScroll extends StatelessWidget {
  const StoreStateScroll({super.key, required this.top, required this.child});

  final double top;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListView(
    padding: EdgeInsets.fromLTRB(
      16,
      top,
      16,
      MediaQuery.paddingOf(context).bottom + 24,
    ),
    children: [child],
  );
}

/// Fold_ / iPad_StoreOnlineEmpty. Fold (< 1000): header + active filters in
/// the start pane, the empty result in the end pane. iPad: header across,
/// then the filter card (340) beside the empty result card.
final class OnlineStoreEmptyWide extends StatelessWidget {
  const OnlineStoreEmptyWide({
    super.key,
    required this.top,
    required this.state,
  });

  final List<Widget> top;
  final OnlineStoreState state;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<OnlineStoreCubit>();
    final wideCard = MediaQuery.sizeOf(context).width >= 1000;
    final message = StoreStateMessage(
      icon: Icons.search_off_rounded,
      title: t.storeOnlineNoResults,
      message: t.storeOnlineNoResultsBody,
      actionLabel: t.storeClearFilters,
      onAction: cubit.clearFilters,
      // iPad_StoreOnlineEmpty: a ~225px button, not the 320 text width.
      actionWidth: wideCard ? 225 : double.infinity,
    );
    if (!wideCard) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.only(
                bottom: MediaQuery.paddingOf(context).bottom + 24,
              ),
              children: [
                ...top.where((w) => w is! ActiveFilterChips),
                if (state.hasActiveFilters)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: ActiveFiltersCard(state: state),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                28,
                250,
                28,
                MediaQuery.paddingOf(context).bottom + 24,
              ),
              children: [message],
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...top.where((w) => w is! ActiveFilterChips),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: 340, child: OnlineFilterCard(state: state)),
                const SizedBox(width: 20),
                Expanded(
                  child: Container(
                    decoration: softCardDecoration(context),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.all(24),
                    child: SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 320),
                        child: message,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
