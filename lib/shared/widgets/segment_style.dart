import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import '../../core/theme/app_palette.dart';
import '../../core/utils/motion.dart';
import '../../core/utils/responsive.dart';

/// The selected pill of every segmented control (owner, build 35: in dark
/// mode the `surface` pill was almost the colour of its track, so the
/// selection could not be seen).
///
/// Light: the white `surface` pill on the grey track (board), raised by a
/// hairline and a 1px shadow. Dark: the `inverseSurface` pill with
/// `onInverseSurface` text — well over the 3:1 non-text contrast against
/// the dark track, and the label is bold too, so the selection never rests
/// on colour alone.
abstract final class SegmentStyle {
  static bool _dark(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark;

  /// The selected segment's fill.
  static Color pill(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return _dark(context) ? s.inverseSurface : s.surface;
  }

  /// The selected segment's label / icon colour.
  static Color onPill(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return _dark(context) ? s.onInverseSurface : s.onSurface;
  }

  /// The selected segment's whole box (owner, «الاختيار ماهو باين»: a bare
  /// white pill on the light grey track of a white form read as nothing
  /// chosen): [pill] fill, a hairline edge and, in light mode, a 1px drop.
  static BoxDecoration thumb(
    BuildContext context, {
    BorderRadius radius = Corners.badge,
  }) {
    final s = Theme.of(context).colorScheme;
    final dark = _dark(context);
    return BoxDecoration(
      color: pill(context),
      borderRadius: radius,
      border: Border.all(color: dark ? s.inverseSurface : s.outlineVariant),
      boxShadow: dark
          ? null
          : [
              BoxShadow(
                color: AppPalette.of(context).shadow,
                blurRadius: 3,
                offset: const Offset(0, 1),
              ),
            ],
    );
  }

  /// An unselected segment's box: the same (invisible) edge, so selecting
  /// never shifts the label by the border's width.
  static BoxDecoration off({BorderRadius radius = Corners.badge}) =>
      BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: Colors.transparent),
      );

  /// An unselected free-standing chip (no track under it): the track's
  /// own [AppPalette.systemFill] as its fill, with the same invisible
  /// edge as [off] — so the pair reads like a segmented control's.
  static BoxDecoration chipOff(
    BuildContext context, {
    BorderRadius radius = Corners.pill,
  }) => BoxDecoration(
    color: AppPalette.of(context).systemFill,
    borderRadius: radius,
    border: Border.all(color: Colors.transparent),
  );
}

/// The check that marks the chosen option of a choice control — with the
/// bold label, the cue that does not rest on colour.
final class SegmentCheck extends StatelessWidget {
  const SegmentCheck({super.key, this.color});

  /// Defaults to [SegmentStyle.onPill].
  final Color? color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Icon(
      Icons.check_rounded,
      key: const ValueKey('segment-check'),
      size: IconSizes.s,
      color: color ?? SegmentStyle.onPill(context),
    ),
  );
}

/// The width one option needs to keep its label on one line in its
/// selected state (check + bold label + padding + edge) at the reader's
/// text size — what a grid / segmented row gives each cell before it
/// drops a column or stacks, so an option never wraps («كورولا / كروس»)
/// and never clips.
double segmentOptionWidth(
  BuildContext context,
  String label, {
  double? fontSize,
  double hPadding = SegmentOption.defaultHPadding,
  double extra = 0,
}) {
  final base = DefaultTextStyle.of(context).style;
  final tp = TextPainter(
    text: TextSpan(
      text: label,
      style: base.copyWith(
        fontSize: fontSize ?? context.rf(TypeScale.body),
        fontWeight: FontWeight.w700,
      ),
    ),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final w = tp.width;
  tp.dispose();
  // check + its gap, both side paddings, the 1pt edge on each side.
  const check = IconSizes.s + 6;
  return (w + check + hPadding * 2 + 2 + extra).ceilToDouble();
}

/// Whether [labels] as equal segments of a [width]-wide track (3pt track
/// padding) would squeeze a label onto two lines — the control then
/// stacks one option per row instead.
bool segmentsStack(
  BuildContext context,
  List<String> labels,
  double width, {
  double? fontSize,
  double hPadding = SegmentOption.defaultHPadding,
}) {
  if (labels.isEmpty || !width.isFinite) return false;
  final share = (width - 6) / labels.length;
  return labels.any(
    (l) =>
        segmentOptionWidth(
          context,
          l,
          fontSize: fontSize,
          hPadding: hPadding,
        ) >
        share,
  );
}

/// One option of every choice control — a segment on a track
/// ([onTrack]) or a free-standing chip (`onTrack: false`). Selected, it is
/// the same everywhere: the raised [SegmentStyle.thumb] pill, a
/// [SegmentCheck] before a bold label in [SegmentStyle.onPill], and
/// `selected` for VoiceOver / TalkBack. Unselected: a transparent segment
/// on its track, or a chip on the [AppPalette.systemFill] fill — the same
/// pair of looks a segmented control shows. The label never wraps: the
/// layouts that place options measure them with [segmentOptionWidth]
/// (a scrolling row gives every chip its full width).
final class SegmentOption extends StatelessWidget {
  const SegmentOption({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.onTrack = true,
    this.radius = Corners.thumb,
    this.fontSize,
    this.leading,
    this.trailing,
    this.hPadding = defaultHPadding,
    this.semanticsLabel,
    this.labelDirection,
    this.enabled = true,
  });

  /// Side padding inside an option.
  static const double defaultHPadding = 12;

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  /// A segment of a track (transparent when off) or a chip (filled).
  final bool onTrack;
  final BorderRadius radius;

  /// Defaults to `context.rf(TypeScale.body)`.
  final double? fontSize;

  /// An icon before the label, drawn in the label's colour.
  final Widget Function(Color color)? leading;

  /// A small count / note after the label, in the label's colour.
  final String? trailing;
  final double hPadding;
  final String? semanticsLabel;

  /// The label's own direction (a Latin grade «A+» in an Arabic row).
  final TextDirection? labelDirection;

  /// An option that cannot be chosen now: muted label, no tap.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = selected
        ? SegmentStyle.onPill(context)
        : !enabled
        ? scheme.onSurfaceVariant.withValues(alpha: 0.5)
        : onTrack
        ? scheme.onSurfaceVariant
        : scheme.onSurface;
    final size = fontSize ?? context.rf(TypeScale.body);
    final labelStyle = TextStyle(
      fontSize: size,
      height: 1.3,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      color: ink,
    );
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      inMutuallyExclusiveGroup: true,
      label: semanticsLabel,
      excludeSemantics: semanticsLabel != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: context.motion(const Duration(milliseconds: 180)),
          // No `alignment`: an Align would stretch a free-standing chip to
          // the whole row of a Wrap. The chip hugs its label; a cell that
          // gives it a tight width (grid, segment) centres the Row.
          constraints: const BoxConstraints(minHeight: TapTarget.min),
          padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 6),
          decoration: selected
              ? SegmentStyle.thumb(context, radius: radius)
              : onTrack
              ? SegmentStyle.off(radius: radius)
              : SegmentStyle.chipOff(context, radius: radius),
          // The check / icon, the label (its own Text) and the count in a
          // Row. The label is Flexible only under a bounded width: in a
          // sideways-scrolling row it takes its natural one-line width;
          // in a grid / wrap it may break between words only when wider
          // than the whole row (grids measure with [segmentOptionWidth]).
          child: LayoutBuilder(
            builder: (context, c) {
              final label = Text(
                this.label,
                textAlign: TextAlign.center,
                textDirection: labelDirection,
                style: labelStyle,
              );
              return Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (selected) ...[
                    SegmentCheck(color: ink),
                    const SizedBox(width: 6),
                  ],
                  if (leading != null) ...[
                    leading!(ink),
                    const SizedBox(width: 6),
                  ],
                  if (c.hasBoundedWidth) Flexible(child: label) else label,
                  if ((trailing ?? '').isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Text(
                      trailing!,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        fontWeight: FontWeight.w600,
                        color: ink,
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Free-standing [SegmentOption] chips in equal columns (board BookingCar
/// model / year grids): up to [maxColumns], fewer when the widest label
/// would not keep one line in its cell at the reader's text size.
final class SegmentChipGrid extends StatelessWidget {
  const SegmentChipGrid({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
    this.maxColumns = 3,
    this.gap = 8,
    this.hPadding = 8,
  });

  /// Side padding inside each chip (tighter than a free chip's, so four
  /// years fit a 390 row with their check).
  final double hPadding;

  final List<String> labels;

  /// The chosen index, −1 for none.
  final int selected;
  final ValueChanged<int> onSelected;
  final int maxColumns;
  final double gap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final widest = labels.fold<double>(
        0,
        (m, l) => math.max(
          m,
          segmentOptionWidth(context, l, hPadding: hPadding),
        ),
      );
      final cols = ((c.maxWidth + gap) / (widest + gap)).floor().clamp(
        1,
        maxColumns,
      );
      final w = ((c.maxWidth - gap * (cols - 1)) / cols).floorToDouble();
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final (i, l) in labels.indexed)
            SizedBox(
              width: w,
              child: SegmentOption(
                label: l,
                selected: i == selected,
                onTrack: false,
                radius: Corners.pill,
                hPadding: hPadding,
                onTap: () => onSelected(i),
              ),
            ),
        ],
      );
    },
  );
}

/// A segmented control: [SegmentOption]s on the [AppPalette.systemFill]
/// track, side by side while every label keeps one line in its share
/// ([segmentsStack]), else one option per row (2× text on 320).
final class SegmentTrack extends StatelessWidget {
  const SegmentTrack({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
    this.radius = Corners.thumb,
    this.optionRadius = Corners.badge,
    this.enabled,
    this.fontSize,
    this.hPadding = SegmentOption.defaultHPadding,
    this.optionKeys,
    this.semanticsLabels,
  });

  /// Spoken labels per option (a bare «60» announced «60 شهر»).
  final List<String>? semanticsLabels;

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  /// Keys for the options (tests / captures tap them by key).
  final List<Key>? optionKeys;
  final BorderRadius radius;
  final BorderRadius optionRadius;

  /// Per option; null → all enabled.
  final List<bool>? enabled;
  final double? fontSize;
  final double hPadding;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final stacked = segmentsStack(
        context,
        labels,
        c.maxWidth,
        fontSize: fontSize,
        hPadding: hPadding,
      );
      return Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: AppPalette.of(context).systemFill,
          borderRadius: radius,
        ),
        child: Flex(
          direction: stacked ? Axis.vertical : Axis.horizontal,
          crossAxisAlignment: stacked
              ? CrossAxisAlignment.stretch
              : CrossAxisAlignment.center,
          children: [
            for (final (i, label) in labels.indexed)
              _expandedUnless(
                stacked,
                SegmentOption(
                  key: optionKeys?[i],
                  label: label,
                  semanticsLabel: semanticsLabels?[i],
                  selected: i == selected,
                  enabled: enabled?[i] ?? true,
                  radius: optionRadius,
                  fontSize: fontSize,
                  hPadding: hPadding,
                  onTap: i == selected ? null : () => onSelected(i),
                ),
              ),
          ],
        ),
      );
    },
  );
}

Widget _expandedUnless(bool stacked, Widget child) =>
    stacked ? child : Expanded(child: child);
