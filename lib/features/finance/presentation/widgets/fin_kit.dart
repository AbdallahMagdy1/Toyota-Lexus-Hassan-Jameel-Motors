import '../../../../shared/layout/text_lines.dart';
import '../../../../core/theme/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/theme_factory.dart' show kAppFontFamily, lineStrongOf;
import '../../../../core/utils/motion.dart';
import '../../../../shared/widgets/ltr_input.dart' show GroupedDigitsController;
import '../../../home/presentation/widgets/home_bits.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/utils/digits.dart';

/// Small building blocks shared by the finance hub, the installment
/// calculator and the callback form, sized to the board system
/// (hj.css: .t-label 13, .t-cap 12, .seg, .field, .btn 52/12).

/// Board `.t-cap`: 12px, secondary ink.
TextStyle finCap(BuildContext context) => TextStyle(
  fontSize: TypeScale.small,
  height: 1.5,
  color: Theme.of(context).colorScheme.onSurfaceVariant,
);

/// Board `.field label`: 13px bold secondary ink.
TextStyle finFieldLabel(BuildContext context) => TextStyle(
  fontSize: TypeScale.label,
  // Board `.field label` renders a 25px line box at 13px.
  height: 1.9,
  fontWeight: FontWeight.w700,
  color: Theme.of(context).colorScheme.onSurfaceVariant,
);

/// A riyal amount: glyph + grouped number, bold (board `<bdi class=num>`).
final class FinAmount extends StatelessWidget {
  const FinAmount(
    this.value, {
    super.key,
    this.fontSize = 13,
    this.color,
    this.height,
  });

  final double value;
  final double fontSize;
  final Color? color;

  /// Line height (board `.t-display` is 1.25).
  final double? height;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.onSurface;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Text.rich(
        TextSpan(
          children: [
            riyalSpan(fontSize: fontSize, color: c),
            TextSpan(
              text: formatPrice(value.roundToDouble()),
              style: TextStyle(
                fontSize: fontSize,
                height: height,
                fontWeight: FontWeight.w700,
                color: c,
              ),
            ),
          ],
        ),
        maxLines: context.lines(1),
      ),
    );
  }
}

/// Board `.seg`: grey track (3px), 44px buttons, white selected thumb.
final class FinSeg<T> extends StatelessWidget {
  const FinSeg({
    super.key,
    required this.label,
    required this.values,
    required this.labelOf,
    required this.selected,
    required this.onChanged,
  });

  final String label;
  final List<T> values;
  final String Function(T) labelOf;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // The visible label (a FinFieldLabel or the question text beside it)
    // names the group; repeating it here made screen readers say it twice.
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: AppPalette.of(context).systemFill,
          borderRadius: Corners.thumb,
        ),
        child: Row(
          children: [
            for (final v in values)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: v == selected,
                  inMutuallyExclusiveGroup: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onChanged(v),
                    child: AnimatedContainer(
                      duration: context.motion(
                        const Duration(milliseconds: 180),
                      ),
                      constraints: const BoxConstraints(minHeight: 44),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: v == selected
                            ? scheme.surface
                            : Colors.transparent,
                        borderRadius: Corners.badge,
                        boxShadow: v == selected
                            ? [
                                BoxShadow(
                                  color: AppPalette.of(context).shadow,
                                  blurRadius: 2,
                                  offset: Offset(0, 1),
                                ),
                              ]
                            : null,
                      ),
                      child: Text(
                        labelOf(v),
                        style: TextStyle(
                          fontSize: TypeScale.body,
                          fontWeight: v == selected
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: scheme.onSurface,
                        ),
                      ),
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

/// Board `.btn.btn-p`: 52px, radius 12, 17px bold on brand.
final class FinPrimaryButton extends StatelessWidget {
  const FinPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: Corners.control),
        textStyle: const TextStyle(
          fontFamily: kAppFontFamily,
          fontSize: TypeScale.title,
          fontWeight: FontWeight.w700,
        ),
      ),
      onPressed: busy ? null : onPressed,
      child: busy
          ? const SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4),
            )
          : ButtonText(label, textAlign: TextAlign.center),
    );
  }
}

/// Board `.card`: surface, radius 20, the soft shadow (hairline in dark).
BoxDecoration finCard(BuildContext context, {double radius = 20}) =>
    softCardDecoration(context, radius: radius);

/// Board `.input`: 52px, radius 12, line-strong border (#7D8390 light,
/// 42% white dark), 2px ink focus — never brand red (owner decision:
/// a red focus ring read as an error).
InputDecoration finInputDecoration(BuildContext context, {String? hint}) {
  final scheme = Theme.of(context).colorScheme;
  final lineStrong = lineStrongOf(scheme);
  OutlineInputBorder b(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: Corners.control,
    borderSide: BorderSide(color: c, width: w),
  );
  return InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: scheme.surface,
    hintMaxLines: 2,
    errorMaxLines: 3,
    // A 52pt floor, never a fixed height: large text grows the field.
    constraints: const BoxConstraints(minHeight: 52),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    border: b(lineStrong),
    enabledBorder: b(lineStrong),
    focusedBorder: b(scheme.onSurface, 2),
    errorBorder: b(scheme.error),
    focusedErrorBorder: b(scheme.error, 2),
  );
}

/// Board `.field label` above a control.
final class FinFieldLabel extends StatelessWidget {
  const FinFieldLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    // Board `.field`: 6pt between the label and its control.
    padding: const EdgeInsets.only(bottom: 6),
    child: Semantics(
      container: true,
      child: Text(text, style: finFieldLabel(context)),
    ),
  );
}

/// Board `.input` used as a picker: 52px, line-strong border, the value
/// and a chevron; opens a bottom sheet of [options].
final class FinSelectField<T> extends StatelessWidget {
  const FinSelectField({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.labelOf,
    required this.onChanged,
    this.navChevron = false,
  });

  final String label;
  final T? value;
  final List<T> options;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;

  /// A nav row's forward chevron («‹» in RTL) instead of the dropdown
  /// arrow (FinanceCalc board: the bank opens a picker page).
  final bool navChevron;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final v = value;
    Future<void> pick() async {
      final picked = await showModalBottomSheet<T>(
        context: context,
        useRootNavigator: true,
        backgroundColor: scheme.surface,
        builder: (sheet) => SafeArea(
          top: false,
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final o in options)
                ListTile(
                  minTileHeight: 52,
                  title: Text(labelOf(o)),
                  trailing: o == v
                      ? Icon(Icons.check_rounded, color: scheme.onSurface)
                      : null,
                  onTap: () => Navigator.of(sheet).pop(o),
                ),
            ],
          ),
        ),
      );
      if (picked != null) onChanged(picked);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FinFieldLabel(label),
        Semantics(
          button: true,
          label: label,
          value: v == null ? null : labelOf(v),
          excludeSemantics: true,
          child: InkWell(
            borderRadius: Corners.control,
            onTap: options.isEmpty ? null : pick,
            child: InputDecorator(
              decoration: finInputDecoration(context).copyWith(
                suffixIcon: Icon(
                  navChevron
                      ? Icons.chevron_right_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              child: Text(
                v == null ? '' : labelOf(v),
                maxLines: context.lines(1),
                overflow: context.clip,
                style: const TextStyle(fontSize: TypeScale.title),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Board phone input (FinPersonal / FinanceLead): «+966 | 50 987 6543» as
/// one left-to-right group pinned to the field's start edge (right in
/// Arabic), the muted «+966» behind a hairline, the number grouped 2-3-4.
/// The controller holds only the national digits (and the spaces a
/// [GroupedDigitsController] adds); readers strip spaces as before.
final class FinPhoneInput extends StatefulWidget {
  const FinPhoneInput({
    super.key,
    required this.controller,
    this.errorText,
    this.validator,
    this.maxDigits = 9,
  });

  final TextEditingController controller;

  /// An error shown under the field (page-level validation).
  final String? errorText;

  /// Form validation of the controller's text (inside a [Form]).
  final String? Function(String value)? validator;

  /// The most digits the field accepts.
  final int maxDigits;

  @override
  State<FinPhoneInput> createState() => _FinPhoneInputState();
}

final class _FinPhoneInputState extends State<FinPhoneInput> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  void _onFocus() => setState(() {});

  @override
  void dispose() {
    _focus
      ..removeListener(_onFocus)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    const style = TextStyle(fontSize: TypeScale.title);
    final validator = widget.validator;
    return FormField<String>(
      validator: validator == null
          ? null
          : (_) => validator(widget.controller.text),
      builder: (field) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _focus.requestFocus,
        child: InputDecorator(
          isFocused: _focus.hasFocus,
          decoration: finInputDecoration(
            context,
          ).copyWith(errorText: widget.errorText ?? field.errorText),
          child: Directionality(
            textDirection: TextDirection.ltr,
            // «+966» and the number on one baseline (board FinWizard
            // «+966 | 55 123 4567»).
            // Large text: «+966» small over the number, so the whole
            // number shows («50 000 0(» was cut beside the prefix at 2×).
            child: Flex(
              direction:
                  context.largeText ? Axis.vertical : Axis.horizontal,
              mainAxisSize: context.largeText
                  ? MainAxisSize.min
                  : MainAxisSize.max,
              mainAxisAlignment: rtl && !context.largeText
                  ? MainAxisAlignment.end
                  : MainAxisAlignment.start,
              crossAxisAlignment: context.largeText
                  ? (rtl ? CrossAxisAlignment.end : CrossAxisAlignment.start)
                  : CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Container(
                  padding: EdgeInsets.only(right: context.largeText ? 0 : 10),
                  decoration: context.largeText
                      ? null
                      : BoxDecoration(
                          border: Border(
                            right: BorderSide(color: scheme.outlineVariant),
                          ),
                        ),
                  child: Text(
                    '+966',
                    maxLines: context.lines(1),
                    softWrap: false,
                    style: context.largeText
                        ? TextStyle(
                            fontSize: TypeScale.label,
                            color: scheme.onSurfaceVariant)
                        : style.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
                const SizedBox(width: 10, height: 2),
                _flexibleUnless(
                  context.largeText,
                  IntrinsicWidth(
                    child: TextField(
                      controller: widget.controller,
                      focusNode: _focus,
                      keyboardType: TextInputType.phone,
                      autofillHints: const [
                        AutofillHints.telephoneNumberNational,
                      ],
                      inputFormatters: [
                        const LatinDigitsFormatter(),
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(widget.maxDigits),
                      ],
                      onChanged: field.didChange,
                      style: style,
                      // Bare text: the theme's field borders / fill belong
                      // to the outer decorator only.
                      decoration: const InputDecoration(
                        isCollapsed: true,
                        filled: false,
                        contentPadding: EdgeInsets.zero,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


Widget _flexibleUnless(bool stacked, Widget child) =>
    stacked ? child : Flexible(child: child);

/// Board slider thumb (`.cfg-slider b`, FinanceCalc): a FILLED disc in the
/// theme's thumb colour with a soft shadow (0 1px 4px) — the same at every
/// value (Material's elevation shadow read as an outlined ring at 0%).
final class FinThumbShape extends SliderComponentShape {
  const FinThumbShape({this.radius = 12});

  final double radius;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      Size.fromRadius(radius);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    canvas.drawCircle(
      center.translate(0, 1),
      radius,
      Paint()
        ..color = MediaInk.scrim.withValues(alpha: .25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.drawCircle(center, radius, Paint()..color = sliderTheme.thumbColor!);
  }
}
