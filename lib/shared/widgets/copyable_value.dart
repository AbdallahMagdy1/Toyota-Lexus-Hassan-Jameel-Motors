import 'dart:async';
import '../../core/design/tokens.dart';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../../core/utils/bidi.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';

/// How a [CopyableValue] spaces its value on screen. The clipboard always
/// gets the exact value as given.
enum CopyGrouping {
  /// As written (VIN, plate, order / ticket / reference numbers).
  none,

  /// Blocks of four («SA03 8000 0000 6080 1016 7519», «1029 4471 8836»):
  /// IBANs and SADAD bill numbers.
  fours,
}

/// [value] spaced for reading per [grouping] (whitespace in the source is
/// normalised first). The copied value is never this — it is [value].
String groupCopyValue(String value, CopyGrouping grouping) {
  final v = value.trim();
  if (grouping == CopyGrouping.none) return v;
  final d = v.replaceAll(RegExp(r'\s'), '');
  final b = StringBuffer();
  for (var i = 0; i < d.length; i++) {
    if (i > 0 && i % 4 == 0) b.write(' ');
    b.write(d[i]);
  }
  return b.toString();
}

/// Copies [value] exactly: clipboard, a light selection haptic, a short
/// toast and a screen-reader announcement («تم نسخ رقم الهيكل» when a
/// [label] is given, else «تم النسخ»; [copiedMessage] overrides both).
/// The one copy path every identifier in the app goes through.
Future<void> copyToClipboard(
  BuildContext context, {
  required String value,
  String? label,
  String? copiedMessage,
}) async {
  final v = value.trim();
  if (v.isEmpty) return;
  final t = AppLocalizations.of(context);
  final message =
      copiedMessage ??
      ((label ?? '').trim().isEmpty ? t.copiedGeneric : t.copiedLabel(label!));
  // Captured before the gap: the toast still shows if the row rebuilt.
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  final dir = Directionality.of(context);
  final view = View.maybeOf(context);
  unawaited(HapticFeedback.selectionClick());
  await Clipboard.setData(ClipboardData(text: v));
  if (view != null) {
    unawaited(SemanticsService.sendAnnouncement(view, message, dir));
  }
  if (overlay != null && overlay.mounted) {
    _showToast(overlay, message, dir);
  }
}

/// A short dark toast in the root overlay (above dialogs, sheets and their
/// scrim), announced to screen readers; gone after a few seconds.
void showCopiedToast(BuildContext context, String text) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  final dir = Directionality.of(context);
  final view = View.maybeOf(context);
  if (view != null) {
    unawaited(SemanticsService.sendAnnouncement(view, text, dir));
  }
  _showToast(overlay, text, dir);
}

/// How long the «تم النسخ» toast stays up.
const Duration kCopiedToastDuration = Duration(milliseconds: 2500);

OverlayEntry? _toast;
Timer? _toastTimer;

void _showToast(OverlayState overlay, String text, TextDirection dir) {
  // One toast at a time: a second copy replaces the first.
  _toastTimer?.cancel();
  if (_toast?.mounted ?? false) _toast!.remove();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) {
      final scheme = Theme.of(context).colorScheme;
      final mq = MediaQuery.of(context);
      return Positioned(
        left: 16,
        right: 16,
        // Above the floating tab bar and the keyboard.
        bottom: mq.padding.bottom + mq.viewInsets.bottom + 96,
        child: IgnorePointer(
          // Already announced; the overlay text is not read twice.
          child: ExcludeSemantics(
            child: Directionality(
              textDirection: dir,
              child: Center(
                child: Material(
                  color: scheme.inverseSurface,
                  borderRadius: BorderRadius.circular(Radii.media),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_rounded,
                          size: IconSizes.m,
                          color: scheme.onInverseSurface,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            text,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: scheme.onInverseSurface,
                              fontSize: context.rf(TypeScale.body),
                              fontWeight: FontWeight.w600,
                            ),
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
      );
    },
  );
  _toast = entry;
  overlay.insert(entry);
  _toastTimer = Timer(kCopiedToastDuration, () {
    if (entry.mounted) entry.remove();
    if (identical(_toast, entry)) _toast = null;
  });
}

/// An identifier the customer may need to paste elsewhere — VIN, plate,
/// order / job card / booking / ticket number, SADAD bill, invoice,
/// payment reference, coupon code, IBAN.
///
/// The value is always laid out left to right (it never reorders inside
/// Arabic), with tabular digits and optional [grouping] for reading. A
/// visible copy button (44 pt, «نسخ رقم الهيكل») and a long-press on the
/// value both copy the exact [value] through [copyToClipboard].
///
/// [label] names the value for the tooltip, toast and screen reader; it is
/// drawn above the value only when [showLabel] is true (rows that already
/// print their own label pass false).
final class CopyableValue extends StatelessWidget {
  const CopyableValue({
    super.key,
    required this.label,
    required this.value,
    this.copiedMessage,
    this.grouping = CopyGrouping.none,
    this.showLabel = true,
    this.style,
    this.labelStyle,
    this.textAlign = TextAlign.start,
    this.display,
    this.leading,
    this.leadingStyle,
  });

  /// What the value is («رقم الهيكل»).
  final String label;

  /// The exact text put on the clipboard.
  final String value;

  /// Toast text; defaults to «تم نسخ {label}».
  final String? copiedMessage;

  final CopyGrouping grouping;
  final bool showLabel;
  final TextStyle? style;
  final TextStyle? labelStyle;

  /// Where the value sits in its row, in the page direction: start, end
  /// or center.
  final TextAlign textAlign;

  /// Shown instead of the grouped [value] (e.g. «#1042»); the copy is
  /// still [value].
  final String? display;

  /// Drawn before the value on the same line («رقم سداد:»), in the page
  /// direction; it wraps above the value when the line is too narrow.
  final String? leading;
  final TextStyle? leadingStyle;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final ambient = Directionality.of(context);
    final shown = display ?? groupCopyValue(value, grouping);
    final action = t.copyLabel(label);
    void copy() => copyToClipboard(
      context,
      value: value,
      label: label,
      copiedMessage: copiedMessage,
    );

    final base = DefaultTextStyle.of(context).style;
    final valueStyle = base
        .merge(
          TextStyle(
            fontSize: context.rf(TypeScale.body),
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
          ),
        )
        .merge(style)
        .copyWith(
          // Monospace-ish: every digit the same width, a hair of tracking.
          fontFeatures: const [FontFeature.tabularFigures()],
          letterSpacing: style?.letterSpacing ?? 0.3,
        );
    final align = absoluteAlign(textAlign, ambient);
    final cross = switch (textAlign) {
      TextAlign.center => CrossAxisAlignment.center,
      TextAlign.end => CrossAxisAlignment.end,
      _ => CrossAxisAlignment.start,
    };

    // LTR paragraph (not only isolate marks): the engine-independent fix,
    // so «2T1BURHE0JC123456» never reverses inside RTL.
    // A [display] sentence with Arabic keeps the page direction and its
    // text as the caller wrote it.
    final latin = isLatinValue(shown);
    // A Latin ID with no spaces (a VIN, an order number) is one word: when
    // even alone it is wider than its line (17 chars at 2x on 320) it
    // scales down to that line instead of splitting a digit off.
    final oneWord = latin && !RegExp(r'\s').hasMatch(shown.trim());
    final Widget valueText = oneWord
        ? FittedBox(
            fit: BoxFit.scaleDown,
            alignment: switch (align) {
              TextAlign.right => Alignment.centerRight,
              TextAlign.center => Alignment.center,
              _ => Alignment.centerLeft,
            },
            child: Text(
              shown,
              textDirection: TextDirection.ltr,
              textAlign: align,
              softWrap: false,
              maxLines: 1,
              style: valueStyle,
            ),
          )
        : Text(
            shown,
            textDirection: latin ? TextDirection.ltr : null,
            textAlign: latin ? align : textAlign,
            softWrap: true,
            style: valueStyle,
          );
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: cross,
      children: [
        if (showLabel)
          Text(
            label,
            textAlign: textAlign,
            style: TextStyle(
              fontSize: context.rf(TypeScale.small),
              color: scheme.onSurfaceVariant,
            ).merge(labelStyle),
          ),
        if (leading == null)
          valueText
        else
          Wrap(
            alignment: switch (textAlign) {
              TextAlign.center => WrapAlignment.center,
              TextAlign.end => WrapAlignment.end,
              _ => WrapAlignment.start,
            },
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            children: [
              Text(leading!, style: valueStyle.merge(leadingStyle)),
              valueText,
            ],
          ),
      ],
    );

    final Widget valueBlock = Semantics(
      container: true,
      label: label,
      // A [display] sentence is read whole; a bare value isolated.
      value: display ?? ltrIsolate(value.trim()),
      onLongPressHint: action,
      onLongPress: copy,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onLongPress: copy,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: text,
        ),
      ),
    );
    final Widget copyButton = Semantics(
      button: true,
      label: action,
      excludeSemantics: true,
      onTap: copy,
      child: IconButton(
        tooltip: action,
        onPressed: copy,
        iconSize: 20,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        color: scheme.primary,
        icon: const Icon(Icons.content_copy_rounded),
      ),
    );
    // The value keeps one line when it fits the row (a Latin ID never
    // breaks mid-value, «JTDB… / 001»): when value + copy button don't fit
    // side by side, the button wraps under the value. A Wrap, not a
    // LayoutBuilder, so the row still works inside IntrinsicHeight.
    return Wrap(
      alignment: switch (textAlign) {
        TextAlign.center => WrapAlignment.center,
        TextAlign.end => WrapAlignment.end,
        _ => WrapAlignment.start,
      },
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [valueBlock, copyButton],
    );
  }
}

/// Long-press on [child] copies [value] through [copyToClipboard] — for
/// compact identifiers (reference chips) and rows whose tap already does
/// something else (a branch phone that calls). Screen readers get the
/// long-press action with «نسخ {label}» as its hint.
final class LongPressCopy extends StatelessWidget {
  const LongPressCopy({
    super.key,
    required this.label,
    required this.value,
    required this.child,
    this.copiedMessage,
  });

  final String label;
  final String value;
  final String? copiedMessage;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    void copy() => copyToClipboard(
      context,
      value: value,
      label: label,
      copiedMessage: copiedMessage,
    );
    return Semantics(
      onLongPressHint: AppLocalizations.of(context).copyLabel(label),
      onLongPress: copy,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onLongPress: copy,
        child: child,
      ),
    );
  }
}
