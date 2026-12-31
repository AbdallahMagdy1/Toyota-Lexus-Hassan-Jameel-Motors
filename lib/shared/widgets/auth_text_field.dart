import '../../core/theme/theme_factory.dart' show lineStrongOf;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show TextInputFormatter;

import '../../core/utils/responsive.dart';
import 'ltr_input.dart' show ltrValueAlign;
import '../../core/design/tokens.dart';

/// Labeled input matching the reference design: small uppercase label above
/// a filled rounded field. Stateless — controller lives in a form cubit.
final class AuthTextField extends StatelessWidget {
  const AuthTextField({
    super.key,
    required this.label,
    required this.controller,
    this.autofillHints,
    this.hint,
    this.errorText,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.prefixIcon,
    this.suffix,
    this.trailingLabel,
    this.textDirection,
    this.inputFormatters,
    this.invalid = false,
    this.autofocus = false,
  });

  /// Boards SignInPassword: the step's one field opens focused.
  final bool autofocus;

  /// Red error ring without a message under the field (the page shows the
  /// message elsewhere, e.g. SignInPasswordError's banner).
  final bool invalid;

  final List<TextInputFormatter>? inputFormatters;

  final String label;
  final TextEditingController controller;
  /// Platform autofill / password-manager hints (WCAG 1.3.5).
  final Iterable<String>? autofillHints;
  final String? hint;
  final String? errorText;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final IconData? prefixIcon;
  final Widget? suffix;

  /// Optional widget on the label row's far side (e.g. "Forgot Password?").
  final Widget? trailingLabel;
  final TextDirection? textDirection;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Flexible + a gap so a long label (or 200% text) wraps instead
            // of overflowing into the trailing link.
            Flexible(
              child: Text(
                label.toUpperCase(),
                // Mockup `.field label`: 13px bold on a 25px line.
                style: TextStyle(
                  fontSize: context.rf(TypeScale.label),
                  height: 1.9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                  color: muted,
                ),
              ),
            ),
            if (trailingLabel != null) ...[
              const SizedBox(width: 8),
              Flexible(child: trailingLabel!),
            ],
          ],
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          autofocus: autofocus,
      autofillHints: autofillHints,
          obscureText: obscure,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          textDirection: textDirection,
          // A Latin value (phone, e-mail, ID) stays LTR on the start edge
          // (right-aligned in Arabic), as on the boards.
          textAlign: textDirection == TextDirection.ltr
              ? ltrValueAlign(context)
              : TextAlign.start,
          inputFormatters: inputFormatters,
          autocorrect: false,
          decoration: InputDecoration(
            hintText: hint,
            // Large text: wrap a long hint instead of clipping it.
            hintMaxLines: 2,
            errorMaxLines: 3,
            // The message is drawn under the field (board `.err-msg`);
            // this only switches the border to the error ring.
            error: errorText == null && !invalid
                ? null
                : const SizedBox.shrink(),
            // Mockup `.input`: 52px tall, idle border --line-strong (3:1).
            constraints: const BoxConstraints(minHeight: 52),
            enabledBorder: authLineStrongBorder(context),
            prefixIcon: prefixIcon == null ? null : Icon(prefixIcon, size: IconSizes.m),
            suffixIcon: suffix,
          ),
        ),
        if (errorText != null)
          // Board `.err-msg`: 16px alert icon, 6px gap, 13px bold, flush
          // with the field, 6px under it (icon + text, never colour alone).
          Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.error_outline_rounded,
                      size: IconSizes.s,
                      color: authErrInk(context),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      errorText!,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.label),
                        height: 1.45,
                        fontWeight: FontWeight.w700,
                        color: authErrInk(context),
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

/// Board `--err`: #D7263D light / #FF6B78 dark.
Color authErrInk(BuildContext context) =>
    Theme.of(context).colorScheme.error;

/// Mockup `--line-strong` idle border for auth fields (#7D8390 light,
/// white 42% dark) — meets 3:1 non-text contrast.
OutlineInputBorder authLineStrongBorder(BuildContext context) =>
    OutlineInputBorder(
      borderRadius: Corners.control,
      borderSide: BorderSide(color: authLineStrong(context)),
    );

Color authLineStrong(BuildContext context) =>
    lineStrongOf(Theme.of(context).colorScheme);
