import 'package:flutter/material.dart';

/// The active state every form field shows (owner: «من توقف على اختيار فرد
/// ولا شركات نفس الحقل مايطلع عليه تحديد يبين انت ايش مختار»): the same
/// ring a text field draws while it has focus (GarageField / the theme's
/// focusedBorder — 2 pt `onSurface`), the error ring when invalid.
///
/// [FieldFocus] owns a [FocusNode] for a choice / picker field. A tap
/// [FieldActivate]s it: the field takes focus (so it rings like a focused
/// text field, and the previous text field lets go of its own ring) and,
/// for a picker, stays active while its sheet is open. A text field wrapped
/// in it is active while the text field (a descendant) has focus.
/// The field is announced as `focused` while active.
typedef FieldActivate = Future<void> Function([Future<void> Function()? open]);

final class FieldFocus extends StatefulWidget {
  const FieldFocus({
    super.key,
    required this.builder,
    this.canRequestFocus = true,
  });

  /// Builds the field from whether it is active and the [FieldActivate]
  /// its tap handler calls.
  final Widget Function(
    BuildContext context,
    bool active,
    FieldActivate activate,
  )
  builder;

  /// False for a wrapper around a text field (the text field's own node
  /// takes focus; this one only reports it).
  final bool canRequestFocus;

  @override
  State<FieldFocus> createState() => _FieldFocusState();
}

final class _FieldFocusState extends State<FieldFocus> {
  late final FocusNode _node = FocusNode(
    debugLabel: 'FieldFocus',
    canRequestFocus: widget.canRequestFocus,
    skipTraversal: !widget.canRequestFocus,
  );
  bool _open = false;

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  Future<void> _activate([Future<void> Function()? open]) async {
    if (widget.canRequestFocus) _node.requestFocus();
    if (open == null) return;
    setState(() => _open = true);
    try {
      await open();
    } finally {
      if (mounted) setState(() => _open = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _node,
      onFocusChange: (_) {
        if (mounted) setState(() {});
      },
      child: Builder(
        builder: (context) {
          final active = _open || _node.hasFocus;
          return Semantics(
            focused: active,
            child: widget.builder(context, active, _activate),
          );
        },
      ),
    );
  }
}

/// The ring of an active / invalid field, null at rest — the exact
/// GarageField ring: error 1.5 pt `error`, active 2 pt `onSurface`.
Border? fieldRing(
  BuildContext context, {
  required bool active,
  bool error = false,
}) {
  final scheme = Theme.of(context).colorScheme;
  if (error) return Border.all(color: scheme.error, width: 1.5);
  if (active) return Border.all(color: scheme.onSurface, width: 2);
  return null;
}

/// [fieldRing] as a foreground decoration (drawn over the field, so turning
/// it on never moves the content).
BoxDecoration? fieldRingDecoration(
  BuildContext context, {
  required bool active,
  bool error = false,
  required BorderRadius radius,
}) {
  final ring = fieldRing(context, active: active, error: error);
  return ring == null
      ? null
      : BoxDecoration(borderRadius: radius, border: ring);
}
