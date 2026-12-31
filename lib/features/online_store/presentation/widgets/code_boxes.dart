import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/utils/digits.dart';

/// Mockup BuyContract «وقّع عبر أبشر»: the code as [length] separate digit
/// boxes (48 tall, 12 radius, a 1px line; the box being typed into wears the
/// 2px ink focus ring, never brand red). One real, invisible text field
/// sits over the boxes, so typing, pasting, SMS autofill and the screen
/// reader all work on a single input; the boxes only draw its text.
/// Digits always run left to right, in Arabic too.
///
/// The Absher contract-signing code is [kAbsherCodeLength] digits (owner
/// decision; boards BuyContract / Duo_*_BuyContract show four boxes).
/// Pasting or SMS autofill fills every box at once: non-digits are dropped
/// and the rest is cut at [length].
final class CodeBoxes extends StatefulWidget {
  const CodeBoxes({
    super.key,
    required this.controller,
    this.length = kAbsherCodeLength,
    this.onChanged,
    this.semanticLabel,
    this.lineColor,
  });

  final TextEditingController controller;
  final int length;
  final ValueChanged<String>? onChanged;

  /// Read by screen readers for the field (e.g. «رمز التحقق»).
  final String? semanticLabel;

  /// Idle box border (defaults to the theme outline).
  final Color? lineColor;

  @override
  State<CodeBoxes> createState() => _CodeBoxesState();
}

final class _CodeBoxesState extends State<CodeBoxes> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_redraw);
    widget.controller.addListener(_redraw);
  }

  @override
  void didUpdateWidget(CodeBoxes old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_redraw);
      widget.controller.addListener(_redraw);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_redraw);
    _focus
      ..removeListener(_redraw)
      ..dispose();
    super.dispose();
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final code = widget.controller.text;
    final active = code.length.clamp(0, widget.length - 1);
    final line = widget.lineColor ?? scheme.outline;
    return LayoutBuilder(builder: (context, box) {
      // Boxes up to 64 wide, centred (Duo_Inner: 64 × 58; phone / cover:
      // the row fills the width, 48 tall).
      final w = codeBoxWidth(box.maxWidth, widget.length);
      final h = (w * 0.9).clamp(48.0, 58.0);
      return Center(
        child: Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(
        height: h,
        width: w * widget.length + 9 * (widget.length - 1),
        child: Stack(
          children: [
            ExcludeSemantics(
              child: Row(
                children: [
                  for (var i = 0; i < widget.length; i++) ...[
                    if (i > 0) const SizedBox(width: 9),
                    SizedBox(
                      width: w,
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: scheme.surface,
                          borderRadius: Corners.control,
                          border: _focus.hasFocus && i == active
                              ? Border.all(color: scheme.onSurface, width: 2)
                              : Border.all(color: line),
                        ),
                        child: Text(
                          i < code.length ? code[i] : '',
                          style: TextStyle(
                            fontSize: TypeScale.display,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            // The one real input, invisible, over the whole row.
            // Not wrapped in Opacity(0): iOS skips QuickType suggestions
            // for an input it treats as hidden, so the field stays painted
            // with transparent text and caret instead.
            Positioned.fill(
              child: AutofillGroup(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  // iOS offers the «From Messages» code only with the
                  // oneTimeCode type AND suggestions on (Android: SMS OTP).
                  autofillHints: const [AutofillHints.oneTimeCode],
                  enableSuggestions: true,
                  // Autocorrection off hides the iOS QuickType bar; digits
                  // only, so it can never alter the code.
                  autocorrect: true,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  maxLength: widget.length,
                  inputFormatters: [
                    const LatinDigitsFormatter(),
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(widget.length),
                  ],
                  showCursor: false,
                  cursorColor: Colors.transparent,
                  style: const TextStyle(
                    color: Colors.transparent,
                    fontSize: TypeScale.subtitle,
                  ),
                  enableInteractiveSelection: false,
                  onChanged: widget.onChanged,
                  decoration: InputDecoration(
                    counterText: '',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    filled: false,
                    isCollapsed: true,
                    // Read by screen readers only; never painted.
                    hintText: widget.semanticLabel,
                    hintStyle: const TextStyle(color: Colors.transparent),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
        ),
      );
    });
  }
}

/// Digits in the Absher contract-signing code (BuyContract «وقّع عبر أبشر»).
const int kAbsherCodeLength = 4;

/// One digit box's width for [length] boxes 9 apart in [maxWidth]: the
/// row fills narrow widths, and a box never grows past 64.
double codeBoxWidth(double maxWidth, int length) {
  if (!maxWidth.isFinite || length <= 0) return 48;
  final fit = (maxWidth - 9 * (length - 1)) / length;
  return fit.clamp(32.0, 64.0);
}
