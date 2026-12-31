import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/price_text.dart';
import '../../domain/pending_car_order.dart';

/// Orders_PendingPay: «طلب بانتظار الدفع» — this car already has an order
/// whose deposit was never paid. «أكمل الدفع» resumes that order (same
/// payment link / Sadad bill) instead of creating a second one.
final class PendingPayBanner extends StatelessWidget {
  const PendingPayBanner({
    super.key,
    required this.order,
    required this.carName,
    required this.onResume,
    this.busy = false,
  });

  final PendingCarOrder order;
  final String carName;
  final VoidCallback onResume;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onErrorContainer;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        margin: EdgeInsets.only(bottom: context.rs(Space.m)),
        padding: EdgeInsets.all(context.rs(Space.l)),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: Corners.tile,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    Icons.schedule_rounded,
                    size: IconSizes.m,
                    color: scheme.error,
                  ),
                ),
                SizedBox(width: context.rs(Space.s)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.hPendingPayTitle,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.bodyLarge),
                          fontWeight: FontWeight.w700,
                          color: ink,
                        ),
                      ),
                      SizedBox(height: context.rs(Space.xs)),
                      Text(
                        [
                          order.reference,
                          carName,
                        ].where((s) => s.trim().isNotEmpty).join(' · '),
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.label),
                          color: ink,
                        ),
                      ),
                      if ((order.total ?? 0) > 0) ...[
                        SizedBox(height: context.rs(Space.xxs)),
                        PriceText(
                          price: order.total,
                          currency: '',
                          contactForPrice: '',
                          fontSize: context.rf(TypeScale.label),
                          color: ink,
                        ),
                      ],
                      SizedBox(height: context.rs(Space.xs)),
                      Text(
                        t.hPendingPayBody,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          height: 1.5,
                          color: ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: context.rs(Space.m)),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton(
                key: const ValueKey('pending-pay-resume'),
                onPressed: busy ? null : onResume,
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.error,
                  foregroundColor: scheme.onError,
                  minimumSize: const Size(0, ControlHeights.buttonSmall),
                ),
                child: Text(t.hPendingPayCta),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
