import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import '../../core/theme/theme_factory.dart' show kAppFontFamily;
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';

/// Condensing building blocks for long pages (owner 11-09: «pages are too
/// long»): short item lists become chips, long ones collapse behind a
/// «+N» chip or a «Show all (N)» link. Nothing is dropped: every item is one
/// tap away, and screen readers get the whole list in the collapsed state's
/// toggle label.

/// Items as one-line chips in a [Wrap], collapsed to [limit] + «+N».
///
/// Chips never wrap their text: when any item would not fit the row on one
/// line (long sentences, 2× text at 320 pt), the list falls back to
/// [CondensedRows] instead.
final class FitChips extends StatefulWidget {
  const FitChips({super.key, required this.items, this.limit = 6});

  final List<String> items;
  final int limit;

  @override
  State<FitChips> createState() => _FitChipsState();
}

final class _FitChipsState extends State<FitChips> {
  var _open = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = TextStyle(
      fontSize: context.rf(TypeScale.small),
      fontWeight: FontWeight.w600,
      color: scheme.onSurface,
    );
    final pad = context.rs(Space.m);
    return LayoutBuilder(
      builder: (context, c) {
        final scaler = MediaQuery.textScalerOf(context);
        final dir = Directionality.of(context);
        double w(String s) {
          final tp = TextPainter(
            // The inherited family (the app font), as the chip draws it.
            text: TextSpan(
              text: s,
              style: DefaultTextStyle.of(context).style.merge(style),
            ),
            textDirection: dir,
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          final v = tp.width + pad * 2 + 2;
          tp.dispose();
          return v;
        }

        if (!c.maxWidth.isFinite ||
            widget.items.any((s) => w(s) > c.maxWidth)) {
          return CondensedRows(items: widget.items, limit: widget.limit ~/ 2);
        }
        final hidden = widget.items.length - widget.limit;
        final collapse = hidden > 1 && !_open;
        final shown = collapse
            ? widget.items.take(widget.limit).toList()
            : widget.items;
        final t = AppLocalizations.of(context);
        Widget chip(String s, {bool toggle = false}) => Container(
          constraints: BoxConstraints(minHeight: context.rs(32)),
          padding: EdgeInsets.symmetric(
            horizontal: pad,
            vertical: context.rs(Space.xs),
          ),
          decoration: BoxDecoration(
            color: toggle
                ? scheme.surfaceContainerHighest
                : scheme.surfaceContainerLow,
            borderRadius: Corners.pill,
            border: Border.all(color: scheme.outlineVariant),
          ),
          // Align with factors 1: the chip hugs its label (a bare
          // `alignment` would stretch every chip to the row width).
          child: Align(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(s, style: style, maxLines: 1, softWrap: false),
          ),
        );
        Widget toggle(String label, String a11y) => Semantics(
          button: true,
          label: a11y,
          excludeSemantics: true,
          child: InkWell(
            borderRadius: Corners.pill,
            onTap: () => setState(() => _open = !_open),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: TapTarget.min),
              child: Align(
                widthFactor: 1,
                heightFactor: 1,
                child: chip(label, toggle: true),
              ),
            ),
          ),
        );
        return Wrap(
          spacing: context.rs(Space.xs + 2),
          runSpacing: context.rs(Space.xs + 2),
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final s in shown) chip(s),
            if (collapse)
              toggle(
                '+${hidden.toString()}',
                t.listShowMoreA11y(
                  hidden,
                  widget.items.skip(widget.limit).join('، '),
                ),
              )
            else if (hidden > 1)
              toggle(t.listShowLess, t.listShowLess),
          ],
        );
      },
    );
  }
}

/// Check rows collapsed to [limit] with an ink «Show all (N)» link.
final class CondensedRows extends StatefulWidget {
  const CondensedRows({super.key, required this.items, this.limit = 3});

  final List<String> items;
  final int limit;

  @override
  State<CondensedRows> createState() => _CondensedRowsState();
}

final class _CondensedRowsState extends State<CondensedRows> {
  var _open = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final limit = widget.limit < 1 ? 1 : widget.limit;
    // Collapsing one row saves nothing: only collapse 2+.
    final collapse = widget.items.length - limit > 1 && !_open;
    final shown = collapse ? widget.items.take(limit).toList() : widget.items;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final s in shown)
          Padding(
            padding: EdgeInsets.only(bottom: context.rs(Space.xs + 1)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: context.rs(2)),
                  child: Icon(
                    Icons.check_rounded,
                    size: IconSizes.s,
                    color: scheme.primary,
                  ),
                ),
                SizedBox(width: context.rs(Space.s)),
                Expanded(
                  child: Text(
                    s,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.small),
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (widget.items.length - limit > 1)
          ShowAllLink(
            open: _open,
            count: widget.items.length,
            onTap: () => setState(() => _open = !_open),
          ),
      ],
    );
  }
}

/// The ink «Show all (N)» / «Show less» link (links are ink, not brand red).
final class ShowAllLink extends StatelessWidget {
  const ShowAllLink({
    super.key,
    required this.open,
    required this.count,
    required this.onTap,
  });

  final bool open;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return TextButton.icon(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: scheme.onSurface,
        minimumSize: const Size(TapTarget.min, TapTarget.min),
        padding: EdgeInsets.zero,
        textStyle: TextStyle(
          fontFamily: kAppFontFamily,
          fontSize: context.rf(TypeScale.small),
          fontWeight: FontWeight.w700,
        ),
      ),
      icon: AnimatedRotation(
        turns: open ? 0.5 : 0,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : Motion.fast,
        child: const Icon(Icons.expand_more_rounded, size: IconSizes.m),
      ),
      label: Text(
        open ? t.listShowLess : t.listShowAllCount(count),
        maxLines: 1,
        softWrap: false,
      ),
    );
  }
}

/// A secondary section as one row (title, item count, chevron) that opens
/// in place — the header stays a heading for screen readers.
final class CollapsibleSection extends StatefulWidget {
  const CollapsibleSection({
    super.key,
    required this.title,
    required this.child,
    this.meta,
    this.titleStyle,
    this.initiallyOpen = false,
  });

  final String title;
  final String? meta;
  final TextStyle? titleStyle;
  final Widget child;
  final bool initiallyOpen;

  @override
  State<CollapsibleSection> createState() => _CollapsibleSectionState();
}

final class _CollapsibleSectionState extends State<CollapsibleSection> {
  late bool _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dur = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Motion.base;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          button: true,
          expanded: _open,
          child: InkWell(
            borderRadius: Corners.control,
            onTap: () => setState(() => _open = !_open),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: TapTarget.min),
              child: Row(
                children: [
                  Expanded(child: Text(widget.title, style: widget.titleStyle)),
                  if (widget.meta != null && !_open)
                    Text(
                      widget.meta!,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  SizedBox(width: context.rs(Space.xs)),
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: dur,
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
        ),
        AnimatedSize(
          duration: dur,
          alignment: AlignmentDirectional.topStart,
          child: _open
              ? Padding(
                  padding: EdgeInsets.only(top: context.rs(Space.s)),
                  child: widget.child,
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}
