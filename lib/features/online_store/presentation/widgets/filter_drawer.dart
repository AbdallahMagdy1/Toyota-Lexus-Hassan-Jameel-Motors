import '../../../../core/design/data_colors.dart';
import '../../../../core/theme/app_palette.dart';
import 'package:flutter/material.dart';
import '../../../../shared/widgets/search_outline_icon.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/theme_factory.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/navigation/sheet_routes.dart' show CloseGlyph;
import '../../../../shared/widgets/app_dropdown.dart';
import '../../../home/presentation/widgets/home_bits.dart';
import '../../../vehicles/domain/car_category.dart';
import '../../bloc/online_store_cubit.dart';
import 'online_store_states.dart';
import '../../../../core/design/tokens.dart';
import '../../../../shared/layout/text_lines.dart' show ButtonText;

/// The website /online sidebar (search, price up to, categories, color) as a
/// trailing drawer (board OnlineFilter).
final class StoreFilterDrawer extends StatelessWidget {
  const StoreFilterDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final state = context.watch<OnlineStoreCubit>().state;
    final cubit = context.read<OnlineStoreCubit>();
    final scheme = Theme.of(context).colorScheme;
    final strong = scheme.onSurfaceVariant.withValues(alpha: 0.45);

    Widget sec(String s, {double top = 14, double bottom = 8}) => Padding(
      padding: EdgeInsets.only(top: top, bottom: bottom),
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

    OutlineInputBorder pill(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: Corners.pill,
      borderSide: BorderSide(color: c, width: w),
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 12, 4),
          child: Row(
            children: [
              Expanded(
                child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Semantics(
                  container: true,
                  child: Text(
                  t.storeFilters,
                  style: const TextStyle(
                    fontSize: TypeScale.display,
                    height: 1.35,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                ),
              )),
              IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                style: IconButton.styleFrom(
                  backgroundColor: scheme.surfaceContainerHighest,
                  fixedSize: const Size(44, 44),
                ),
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const CloseGlyph(),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              sec(t.storeFilterSearchLabel, top: 18, bottom: 10),
              TextFormField(
                initialValue: state.query,
                onChanged: cubit.setQuery,
                style: const TextStyle(fontSize: TypeScale.bodyLarge),
                decoration: InputDecoration(
                  hintText: t.storeFilterSearchHint,
                  prefixIcon: SearchOutlineIcon(
                    size: 20,
                    color: scheme.onSurfaceVariant,
                  ),
                  filled: true,
                  fillColor: scheme.surface,
                  // OnlineFilter board: white with a 1px line — no grey
                  // hover fill from the pointer that opened the panel.
                  hoverColor: scheme.surface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 15,
                  ),
                  border: pill(strong),
                  enabledBorder: pill(strong),
                  // Focus = 2px ink (never brand red).
                  focusedBorder: pill(scheme.onSurface, 2),
                ),
              ),
              if (state.priceCeiling > 0) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 25, bottom: 4),
                  child: Row(
                    children: [
                      Expanded(child: sec(t.storePriceUpTo, top: 0, bottom: 0)),
                      PriceText(
                        price: state.maxPrice,
                        currency: t.currency,
                        contactForPrice: '',
                        fontSize: TypeScale.label,
                        color: scheme.primary,
                      ),
                    ],
                  ),
                ),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 6,
                    activeTrackColor: scheme.primary,
                    inactiveTrackColor: scheme.outline,
                    thumbColor: AppPalette.of(context).sliderThumb,
                    overlayShape: SliderComponentShape.noOverlay,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 16,
                    ),
                  ),
                  child: SizedBox(
                    height: 44,
                    child: Slider(
                      label: t.storePriceUpTo,
                      value: state.maxPrice.clamp(0, state.priceCeiling),
                      min: 0,
                      max: state.priceCeiling,
                      onChanged: cubit.setMaxPrice,
                    ),
                  ),
                ),
              ],
              sec(t.storeCategories, top: 24, bottom: 0),
              for (final c in state.availableCategories)
                FilterCheckRow(
                  label: carCategoryLabel(t, c),
                  value: state.categories.contains(c),
                  onChanged: () => cubit.toggleCategory(c),
                ),
              sec(t.storeColor, top: 26, bottom: 11),
              _ColorField(state: state, border: strong),
              const SizedBox(height: 16),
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
              const SizedBox(height: 24),
            ],
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: scheme.outline)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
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
              onPressed: () => Navigator.of(context).maybePop(),
              child: ButtonText('${t.storeApplyFilters} (${state.filtered.length})'),
            ),
          ),
        ),
      ],
    );
  }
}

/// Board "اللون" field: a 52px outlined box with the colour swatch, the
/// selected colour and a chevron; opens the shared picker sheet.
final class _ColorField extends StatelessWidget {
  const _ColorField({required this.state, required this.border});

  final OnlineStoreState state;
  final Color border;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final cubit = context.read<OnlineStoreCubit>();
    final current = state.colorName ?? t.storeAllColors;
    return Semantics(
      button: true,
      label: '${t.storeColor}: $current',
      child: Material(
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: Corners.control,
          side: BorderSide(color: border),
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(
            borderRadius: Corners.control,
          ),
          onTap: () async {
            final picked = await showAppPicker<String>(
              context,
              title: t.storeColor,
              selected: state.colorName ?? '',
              items: [
                AppDropdownItem(value: '', label: t.storeAllColors),
                for (final name in state.availableColors)
                  AppDropdownItem(value: name, label: name),
              ],
            );
            if (picked != null) cubit.setColor(picked.isEmpty ? null : picked);
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: ExcludeSemantics(
                child: Row(
                  children: [
                    Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: scheme.outline),
                        gradient: const SweepGradient(
                          colors: DataColors.paintSweep,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        current,
                        style: const TextStyle(fontSize: TypeScale.title),
                      ),
                    ),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
