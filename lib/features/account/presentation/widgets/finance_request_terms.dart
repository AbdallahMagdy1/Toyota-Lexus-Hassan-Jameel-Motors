import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/price_text.dart';
import '../finance_requests_screen.dart' show FinanceRequest;

/// The terms the customer asked for on a finance request (MyFinanceRequestDto
/// firstPayment / period), under the monthly payment, and the finance
/// team's note once the request is approved (approveNote — the
/// customer-facing counterpart of rejectReason). Each row hides when
/// absent; nothing at all when none is there.
final class FinanceRequestTerms extends StatelessWidget {
  const FinanceRequestTerms({super.key, required this.request});

  final FinanceRequest request;

  static String _note(FinanceRequest r) =>
      r.approved ? (r.approveNote ?? '').trim() : '';

  static bool hasAny(FinanceRequest r) =>
      (r.firstPayment ?? 0) > 0 || (r.period ?? 0) > 0 || _note(r).isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final r = request;
    if (!hasAny(r)) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final note = _note(r);
    final cap = TextStyle(
      fontSize: context.rf(TypeScale.small),
      color: scheme.onSurfaceVariant,
    );
    final value = TextStyle(
      fontSize: context.rf(TypeScale.label),
      fontWeight: FontWeight.w700,
    );
    Widget row(String label, Widget v) => Padding(
      padding: EdgeInsets.only(top: context.rs(Space.s)),
      child: Row(
        children: [
          Expanded(child: Text(label, style: cap)),
          const SizedBox(width: Space.s),
          v,
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if ((r.firstPayment ?? 0) > 0)
          row(
            t.finReqDownPayment,
            PriceText(
              price: r.firstPayment,
              currency: '',
              contactForPrice: '',
              fontSize: context.rf(TypeScale.label),
            ),
          ),
        if ((r.period ?? 0) > 0)
          row(t.finReqTerm, Text(t.lmTermMonths(r.period!), style: value)),
        if (note.isNotEmpty)
          Container(
            width: double.infinity,
            margin: EdgeInsets.only(top: context.rs(Space.m)),
            padding: EdgeInsets.all(context.rs(Space.m)),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: Corners.control,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.finReqTeamNote, style: cap),
                const SizedBox(height: Space.xxs),
                Text(
                  note,
                  style: TextStyle(fontSize: context.rf(TypeScale.label)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
