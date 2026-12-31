import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/utils/responsive.dart';
import '../../domain/national_id_mask.dart';
import 'method_forms.dart' show boardInputDecoration;
import '../../../../core/design/tokens.dart';
import '../../../../core/utils/digits.dart';

/// BuyReserveUser: the national ID / iqama filled from the account shows
/// masked («10•• ••• •42», board) until the user taps it to edit; then it
/// is a normal digits field, and it masks again when focus leaves with a
/// complete number. The masked box never exposes the full number to
/// screen readers either.
final class MaskedIdInput extends StatefulWidget {
  const MaskedIdInput({
    super.key,
    required this.controller,
    required this.label,
    this.error,
  });

  final TextEditingController controller;

  /// Field name read out with the masked value («رقم الهوية …»).
  final String label;
  final String? error;

  @override
  State<MaskedIdInput> createState() => _MaskedIdInputState();
}

final class _MaskedIdInputState extends State<MaskedIdInput> {
  final _focus = FocusNode();
  bool _editing = false;

  bool get _complete =>
      maskNationalId(widget.controller.text) != widget.controller.text;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus && _editing && _complete && mounted) {
        setState(() => _editing = false);
      }
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _edit() {
    setState(() => _editing = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_editing || !_complete || widget.error != null) {
      return TextField(
        controller: widget.controller,
        focusNode: _focus,
        keyboardType: TextInputType.number,
        textDirection: TextDirection.ltr,
        inputFormatters: [
          const LatinDigitsFormatter(),
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(10),
        ],
        decoration: boardInputDecoration(context, error: widget.error),
      );
    }
    final masked = maskNationalId(widget.controller.text);
    return Semantics(
      button: true,
      label: widget.label,
      value: masked,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: Corners.media,
        onTap: _edit,
        child: InputDecorator(
          decoration: boardInputDecoration(context),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              masked,
              textDirection: TextDirection.ltr,
              style: TextStyle(fontSize: context.rf(TypeScale.subtitle), letterSpacing: 0.5),
            ),
          ),
        ),
      ),
    );
  }
}
