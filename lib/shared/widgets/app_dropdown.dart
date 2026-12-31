import 'field_focus.dart';
import '../layout/text_lines.dart';
import '../../core/theme/app_palette.dart';
import '../../core/utils/motion.dart';
import 'package:flutter/material.dart';
import 'search_outline_icon.dart';

import '../../core/theme/theme_factory.dart' show hairlineOf;
import '../../core/utils/responsive.dart';
import '../navigation/sheet_routes.dart';
import '../../l10n/app_localizations.dart';
import 'hj_car_icon.dart';
import '../../core/design/tokens.dart';

/// One selectable option for [AppDropdown].
final class AppDropdownItem<T> {
  const AppDropdownItem({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
    this.iconWidget,
    this.leading,
  });

  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;

  /// Glyph widget (e.g. [HjCarIcon]) drawn in the [icon] slot; wins over it.
  final Widget? iconWidget;

  /// Custom leading widget (e.g. a bank logo); wins over [icon].
  final Widget? leading;
}

/// The app's professional replacement for Material's default dropdown:
/// a soft-card field that opens a branded bottom-sheet picker (drag
/// handle, title, auto search for long lists, 48pt rows, selected row
/// tinted in the brand color with a check).
///
/// Drop-in shape: `AppDropdown<T>(label:, value:, items:, onChanged:)`.
/// Wrap in a [FormField] externally only if validation display is needed —
/// [errorText] renders the same way as InputDecoration errors.
final class AppDropdown<T> extends StatelessWidget {
  const AppDropdown({
    super.key,
    required this.label,
    required this.items,
    required this.onChanged,
    this.value,
    this.hint,
    this.sheetTitle,
    this.enabled = true,
    this.errorText,
    this.dense = false,
    this.semanticLabel,
    this.fillColor,
    this.pendingItems,
  });

  /// Items still loading: when [items] is empty and this is set, a tap
  /// opens the sheet AT ONCE with skeleton rows that fill in when the
  /// future completes (never a dead tap while a catalogue downloads).
  final Future<List<AppDropdownItem<T>>>? pendingItems;

  /// Field fill; null keeps the default (surface, or #181B21 in dark).
  /// Pass `surfaceContainerHighest` (board `--surface2`) on a card.
  final Color? fillColor;

  final String label;

  /// Screen-reader name of the field; defaults to [label]. The field is
  /// announced as one button: name + the picked value.
  final String? semanticLabel;
  final List<AppDropdownItem<T>> items;
  final ValueChanged<T> onChanged;
  final T? value;
  final String? hint;

  /// Title shown at the top of the picker sheet; defaults to [label].
  final String? sheetTitle;
  final bool enabled;
  final String? errorText;

  /// Tighter vertical padding for use inside crowded sheets.
  final bool dense;

  AppDropdownItem<T>? get _selected {
    for (final it in items) {
      if (it.value == value) return it;
    }
    return null;
  }

  bool get _tappable => enabled && (items.isNotEmpty || pendingItems != null);

  Future<void> _open(BuildContext context) async {
    final picked = await showAppPicker<T>(
      context,
      title: sheetTitle ?? label,
      items: items,
      selected: value,
      pendingItems: items.isEmpty ? pendingItems : null,
    );
    if (picked != null) onChanged(picked as T);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final sel = _selected;
    final hasError = (errorText ?? '').isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.only(start: 4, bottom: context.rs(6)),
          // Spoken by the field's own Semantics below (no double read).
          child: ExcludeSemantics(
            child: Text(
              label,
              style: TextStyle(
                fontSize: context.rf(TypeScale.small),
                fontWeight: FontWeight.w700,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        // Tapped / its sheet open: the text fields' 2 pt focus ring.
        FieldFocus(
          builder: (context, active, activate) => Semantics(
          container: true,
          button: true,
          enabled: _tappable,
          label: semanticLabel ?? label,
          value: sel?.label ?? hint,
          excludeSemantics: true,
          onTap: _tappable ? () => activate(() => _open(context)) : null,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _tappable ? () => activate(() => _open(context)) : null,
              borderRadius: Corners.media,
              child: Ink(
                decoration: BoxDecoration(
                  color:
                      fillColor ??
                      scheme.surface,
                  borderRadius: Corners.media,
                  border: Border.all(
                    color: hasError
                        ? scheme.error
                        : active
                        ? scheme.onSurface
                        : scheme.outline.withValues(alpha: 0.55),
                    width: hasError ? 1.4 : active ? 2 : 1,
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.rs(14),
                    vertical: context.rs(dense ? 11 : 14),
                  ),
                  child: Row(
                    children: [
                      if (sel?.leading != null) ...[
                        SizedBox(width: 26, height: 26, child: sel!.leading),
                        SizedBox(width: context.rs(9)),
                      ] else if (sel?.icon != null ||
                          sel?.iconWidget != null) ...[
                        iconGlyph(
                          sel!.iconWidget ?? sel.icon!,
                          size: 18,
                          color: scheme.primary,
                        ),
                        SizedBox(width: context.rs(9)),
                      ],
                      Expanded(
                        child: Opacity(
                          opacity: enabled ? 1 : 0.45,
                          child: Text(
                            sel?.label ?? hint ?? '—',
                            maxLines: context.lines(1),
                            overflow: context.clip,
                            style: TextStyle(
                              fontSize: context.rf(13.5),
                              fontWeight: sel == null
                                  ? FontWeight.w400
                                  : FontWeight.w700,
                              color: sel == null
                                  ? scheme.onSurfaceVariant
                                  : scheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                      AnimatedRotation(
                        turns: 0,
                        duration: context.motion(
                          const Duration(milliseconds: 200),
                        ),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: IconSizes.m,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        ),
        if (hasError)
          Padding(
            padding: EdgeInsetsDirectional.only(start: 6, top: context.rs(5)),
            child: Text(
              errorText!,
              style: TextStyle(fontSize: context.rf(TypeScale.caption), color: scheme.error),
            ),
          ),
      ],
    );
  }
}

/// The branded picker sheet behind [AppDropdown]; usable directly for
/// one-off pickers. Returns the chosen value or null on dismiss.
Future<T?> showAppPicker<T>(
  BuildContext context, {
  required String title,
  required List<AppDropdownItem<T>> items,
  T? selected,
  bool? searchable,
  String? subtitle,
  Future<List<AppDropdownItem<T>>>? pendingItems,
}) {
  return showAppModalSheet<T>(
    context,
    backgroundColor: Colors.transparent,
    builder: (_) => pendingItems == null
        ? _PickerSheet<T>(
            title: title,
            items: items,
            selected: selected,
            subtitle: subtitle,
            searchable: pickerSearchable(items.length, searchable),
          )
        // Opens immediately; skeleton rows until the items arrive.
        : FutureBuilder<List<AppDropdownItem<T>>>(
            future: pendingItems,
            builder: (context, snap) => _PickerSheet<T>(
              title: title,
              items: snap.data ?? const [],
              selected: selected,
              subtitle: subtitle,
              searchable: pickerSearchable(snap.data?.length ?? 0, searchable),
              loading: !snap.hasData && !snap.hasError,
            ),
          ),
  );
}

/// Boards PickerSheet / PickerSheet_Search: a search pill only for long
/// lists (8+ items, e.g. the model list); short lists such as time slots
/// never get one. An explicit [forced] value wins.
bool pickerSearchable(int count, [bool? forced]) => forced ?? count >= 8;

final class _PickerSheet<T> extends StatefulWidget {
  const _PickerSheet({
    required this.title,
    required this.items,
    required this.selected,
    required this.searchable,
    this.subtitle,
    this.loading = false,
  });

  final String title;

  /// Board PickerSheet: a context line under the title (date · branch).
  final String? subtitle;
  final List<AppDropdownItem<T>> items;
  final T? selected;
  final bool searchable;

  /// Skeleton rows while the items load.
  final bool loading;

  @override
  State<_PickerSheet<T>> createState() => _PickerSheetState<T>();
}

final class _PickerSheetState<T> extends State<_PickerSheet<T>> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final light = Theme.of(context).brightness == Brightness.light;
    // Mockup --brand-ink for the picked label (≥ 4.5:1 on white).
    final pickedInk = light
        ? Color.alphaBlend(MediaInk.scrim.withValues(alpha: 0.17), scheme.primary)
        : scheme.primary;
    final filtered = _query.isEmpty
        ? widget.items
        : widget.items
              .where(
                (i) =>
                    i.label.toLowerCase().contains(_query.toLowerCase()) ||
                    (i.subtitle ?? '').toLowerCase().contains(
                      _query.toLowerCase(),
                    ),
              )
              .toList();
    final screenH = MediaQuery.sizeOf(context).height;
    final maxH = screenH * 0.72;

    // Mockup PickerSheet: page-coloured sheet, title + round close, an
    // optional search pill, then ONE white group of 52px rows with
    // hairlines; the picked row = brand-ink bold label + a check (shape,
    // not colour alone).
    return Container(
      // PickerSheet_Search board: a searchable list opens at a fixed
      // height (top at 150 of 844), so filtering never makes it jump.
      constraints: widget.searchable
          ? BoxConstraints.tightFor(height: screenH * 0.82)
          : BoxConstraints(maxHeight: maxH),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 8),
            width: 36,
            height: 5,
            decoration: BoxDecoration(
              color: scheme.outlineVariant,
              borderRadius: Corners.pill,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          widget.title,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.display),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if ((widget.subtitle ?? '').isNotEmpty)
                        Text(
                          widget.subtitle!,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.label),
                            height: 1.4,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  style: IconButton.styleFrom(
                    backgroundColor: scheme.surface,
                    minimumSize: const Size(44, 44),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, size: IconSizes.m),
                ),
              ],
            ),
          ),
          if (widget.searchable)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                style: TextStyle(fontSize: context.rf(TypeScale.bodyLarge)),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: t.pickerSearchHint,
                  prefixIcon: const SearchOutlineIcon(size: 20),
                  filled: true,
                  fillColor: scheme.surface,
                  border: OutlineInputBorder(
                    borderRadius: Corners.pill,
                    borderSide: BorderSide(color: scheme.outlineVariant),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: Corners.pill,
                    borderSide: BorderSide(color: scheme.outlineVariant),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: Corners.pill,
                    borderSide: BorderSide(color: scheme.onSurface, width: 2),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 14),
          Flexible(
            child: widget.loading
                ? Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      0,
                      16,
                      16 + MediaQuery.paddingOf(context).bottom,
                    ),
                    child: Semantics(
                      label: MaterialLocalizations.of(
                        context,
                      ).refreshIndicatorSemanticLabel,
                      child: Material(
                        color: scheme.surface,
                        borderRadius: Corners.card,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < 6; i++)
                              Container(
                                height: 52,
                                alignment: AlignmentDirectional.centerStart,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Container(
                                  width: 90.0 + (i % 3) * 40,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: scheme.onSurface.withValues(
                                      alpha: 0.08,
                                    ),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  )
                : filtered.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      t.pickerNoMatch,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  )
                : Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      0,
                      16,
                      16 + MediaQuery.paddingOf(context).bottom,
                    ),
                    child: Material(
                      color: scheme.surface,
                      borderRadius: Corners.card,
                      clipBehavior: Clip.antiAlias,
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: hairlineOf(scheme),
                        ),
                        itemBuilder: (context, i) {
                          final it = filtered[i];
                          final isSel = it.value == widget.selected;
                          return Semantics(
                            selected: isSel,
                            button: true,
                            child: InkWell(
                              onTap: () => Navigator.of(context).pop(it.value),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: 52,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    children: [
                                      if (it.leading != null) ...[
                                        SizedBox(
                                          width: 30,
                                          height: 30,
                                          child: it.leading,
                                        ),
                                        const SizedBox(width: 12),
                                      ] else if (it.icon != null ||
                                          it.iconWidget != null) ...[
                                        iconGlyph(
                                          it.iconWidget ?? it.icon!,
                                          size: 22,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                        const SizedBox(width: 12),
                                      ],
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              it.label,
                                              style: TextStyle(
                                                fontSize: context.rf(TypeScale.bodyLarge),
                                                fontWeight: isSel
                                                    ? FontWeight.w700
                                                    : FontWeight.w400,
                                                color: isSel
                                                    ? pickedInk
                                                    : scheme.onSurface,
                                              ),
                                            ),
                                            if ((it.subtitle ?? '').isNotEmpty)
                                              Text(
                                                it.subtitle!,
                                                style: TextStyle(
                                                  fontSize: context.rf(TypeScale.small),
                                                  color:
                                                      scheme.onSurfaceVariant,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      if (isSel)
                                        Icon(
                                          Icons.check_rounded,
                                          size: 22,
                                          color: pickedInk,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// A picker as one row of a grouped list (mockup AddCar_Form «frow»): the
/// caption label over the bold value (or a muted hint), a chevron at the
/// end. Opens the same [showAppPicker] sheet. Place several inside one
/// white rounded group with hairlines between them.
final class AppDropdownRow<T> extends StatelessWidget {
  const AppDropdownRow({
    super.key,
    required this.label,
    required this.items,
    required this.onChanged,
    this.value,
    this.hint,
    this.enabled = true,
    this.errorText,
    this.inline = false,
    this.captionVisible = true,
    this.sheetTitle,
  });

  /// False when a visible field label above already names it (inline only);
  /// the label still names the control and the picker.
  final bool captionVisible;

  /// Caption and value on one line in a 52px row (the `.input` style of
  /// Booking2's «الفرع  فرع الخبر»); default is caption over value.
  final bool inline;

  final String label;

  /// Picker sheet title when it differs from the row label (e.g. row
  /// «السيارة», sheet «اختر السيارة»); defaults to [label].
  final String? sheetTitle;
  final List<AppDropdownItem<T>> items;
  final ValueChanged<T> onChanged;
  final T? value;
  final String? hint;
  final bool enabled;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    AppDropdownItem<T>? sel;
    for (final it in items) {
      if (it.value == value) sel = it;
    }
    final hasError = (errorText ?? '').isNotEmpty;
    final on = enabled && items.isNotEmpty;
    Future<void> open() async {
      final picked = await showAppPicker<T>(
        context,
        title: sheetTitle ?? label,
        items: items,
        selected: value,
      );
      if (picked != null) onChanged(picked as T);
    }

    // Tapped / its sheet open: the text fields' focus ring (GarageField's
    // 2 pt ring on the row, the error ring when invalid).
    return FieldFocus(
      builder: (context, active, activate) => Semantics(
      button: true,
      enabled: on,
      label: label,
      value: sel?.label ?? hint,
      excludeSemantics: true,
      onTap: on ? () => activate(open) : null,
      child: InkWell(
        onTap: on ? () => activate(open) : null,
        child: Container(
          constraints: BoxConstraints(minHeight: inline ? 52 : 60),
          padding: EdgeInsets.symmetric(
            horizontal: inline ? 14 : 16,
            vertical: inline ? 6 : 8,
          ),
          foregroundDecoration: fieldRingDecoration(
            context,
            active: active,
            error: hasError,
            radius: Corners.card,
          ),
          child: Row(
            children: [
              if (inline && !hasError)
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        if (captionVisible)
                          TextSpan(
                            text: '$label  ',
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.small),
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        // Boards Booking / Duo_*_Booking: a chosen value
                        // reads in bold ink, even when it is the only
                        // option (a locked single branch).
                        TextSpan(
                          text: sel?.label ?? hint ?? '—',
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.title),
                            fontWeight: sel == null
                                ? FontWeight.w400
                                : FontWeight.w700,
                            color: sel == null
                                ? scheme.onSurfaceVariant
                                : scheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        sel?.label ?? hint ?? '—',
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.bodyLarge),
                          fontWeight: sel == null
                              ? FontWeight.w400
                              : FontWeight.w700,
                          color: sel == null
                              ? scheme.onSurfaceVariant
                              : on
                              ? scheme.onSurface
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                      if (hasError)
                        Text(
                          errorText!,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            color: scheme.error,
                          ),
                        ),
                    ],
                  ),
                ),
              // Fixed glyph + LTR so it never depends on mirroring: «‹» in
              // Arabic (points to the end), «›» in English.
              Icon(
                Localizations.localeOf(context).languageCode == 'ar'
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                textDirection: TextDirection.ltr,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}
