import 'package:flutter/material.dart';

import '../../../core/design/tokens.dart';
import '../../../core/format/app_numbers.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/price_text.dart' show RiyalText, priceLabel;
import '../../account/domain/account_models.dart';
import 'workshop_bits.dart';

/// «عن هذه الزيارة»: what the reception recorded for this job order and
/// the customer may want to check — the odometer at check-in and the
/// concern they reported (App_User_ActiveWorkOrders.MeterReading /
/// DefectIn). Each row hides when absent; the card hides when both are.
final class VisitFactsCard extends StatelessWidget {
  const VisitFactsCard({super.key, required this.order});

  final WorkOrder order;

  static bool hasAny(WorkOrder o) =>
      (o.meterReading ?? 0) > 0 || o.reportedConcern.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    if (!hasAny(order)) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    final km = order.meterReading ?? 0;
    final concern = order.reportedConcern;
    return WsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: WsText(
              t.trlVisitAbout,
              style: WsType.body(context, bold: true),
            ),
          ),
          if (km > 0) ...[
            const SizedBox(height: Space.s),
            Row(
              children: [
                Expanded(
                  child: WsText(t.trlOdometerIn, style: WsType.cap(context)),
                ),
                const SizedBox(width: Space.s),
                // «45,120 كم» stays one LTR run inside Arabic.
                Text(
                  '${formatNumber(km)} ${t.acKm}',
                  textDirection: TextDirection.ltr,
                  style: WsType.label(context, bold: true),
                ),
              ],
            ),
          ],
          if (concern.isNotEmpty) ...[
            const SizedBox(height: Space.s),
            WsText(t.trlYouReported, style: WsType.cap(context)),
            const SizedBox(height: Space.xxs),
            WsText(concern, style: WsType.label(context)),
          ],
        ],
      ),
    );
  }
}

/// «المدفوع حتى الآن ⃀ 300» under the amount due, when the job order
/// already carries a payment (PaidAmount); nothing otherwise.
final class PaidSoFarText extends StatelessWidget {
  const PaidSoFarText({super.key, required this.order});

  final WorkOrder order;

  static bool has(WorkOrder o) => (o.paidAmount ?? 0) > 0;

  @override
  Widget build(BuildContext context) {
    if (!has(order)) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    return RiyalText(
      t.trlPaidSoFar(priceLabel(order.paidAmount!)),
      style: WsType.cap(context),
    );
  }
}
