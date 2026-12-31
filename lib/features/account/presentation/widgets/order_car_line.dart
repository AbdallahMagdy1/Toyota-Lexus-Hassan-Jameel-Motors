import '../../../../shared/layout/text_lines.dart';
import 'package:flutter/material.dart';
import '../../../../shared/widgets/hj_car_icon.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/utils/responsive.dart';
import '../../domain/order_presentation.dart';

/// «كامري 2024 · ABC 12••» under an order card's title: the order's own
/// garage car ([OrderPresentation.car]: its VIN, else its plate), with the
/// plate shown partially like the rest of the app. Nothing when no garage
/// car matches — never another car of the customer's.
final class OrderCarLine extends StatelessWidget {
  const OrderCarLine({
    super.key,
    required this.presentation,
    required this.lang,
  });

  final OrderPresentation presentation;
  final String lang;

  /// The line's text, or null when it hides.
  static String? textFor(OrderPresentation p, String lang) {
    final car = p.car;
    if (car == null) return null;
    final name = car.carLine(lang);
    final plate = p.plate(lang);
    final parts = [name, plate].where((s) => s.trim().isNotEmpty).toList();
    return parts.isEmpty ? null : parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final text = textFor(presentation, lang);
    if (text == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(top: context.rs(Space.xxs)),
      child: Row(
        children: [
          HjCarIcon(size: IconSizes.s, color: scheme.onSurfaceVariant),
          SizedBox(width: context.rs(Space.xs)),
          Flexible(
            child: Text(
              text,
              maxLines: context.lines(1),
              overflow: context.clip,
              style: TextStyle(
                fontSize: context.rf(TypeScale.small),
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
