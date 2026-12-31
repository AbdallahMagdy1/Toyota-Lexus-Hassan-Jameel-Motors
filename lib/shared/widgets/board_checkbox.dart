import 'package:flutter/material.dart';

import 'auth_text_field.dart' show authLineStrong;
import '../../core/design/tokens.dart';

/// The boards' checkbox: a 24px box with 7px corners — a 1.5px
/// --line-strong ring when off, filled with the brand colour and a white
/// check when on — inside a 44px tap target. Material's [Checkbox] is an
/// 18px square with 2px corners, so the terms / consent rows use this.
final class BoardCheckbox extends StatelessWidget {
  const BoardCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;

  /// Null disables the box (dimmed, not focusable).
  final ValueChanged<bool?>? onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onChanged != null;
    final box = AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: value ? scheme.primary : scheme.surface,
        borderRadius: BorderRadius.circular(7),
        border: value
            ? null
            : Border.all(color: authLineStrong(context), width: 1.5),
      ),
      alignment: Alignment.center,
      child: value
          ? Icon(Icons.check_rounded, size: IconSizes.s, color: scheme.onPrimary)
          : null,
    );
    return Semantics(
      checked: value,
      enabled: enabled,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: InkResponse(
          onTap: enabled ? () => onChanged!(!value) : null,
          radius: 22,
          child: SizedBox.square(dimension: 44, child: Center(child: box)),
        ),
      ),
    );
  }
}
