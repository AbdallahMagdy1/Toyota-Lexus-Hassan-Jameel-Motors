import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../home/presentation/widgets/home_bits.dart' show formatPrice;
import '../../domain/account_models.dart';
import '../../../../core/design/tokens.dart';
import '../../../../shared/icons/hj_icons.dart';

/// BookingCar (FeatureFlags.guestDueService): under the odometer field,
/// the due service the typed reading points to — «الصيانة المستحقة لسيارتك
/// · صيانة 45,000 كم · مستحقة الآن / باقي 300 كم». The periodic row on the
/// service step is named after it too.
final class GuestDueServiceHint extends StatelessWidget {
  const GuestDueServiceHint({super.key, required this.pm});

  final NextPm pm;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final next = pm.nextPmkm;
    if (next == null) return const SizedBox.shrink();
    final left = pm.remainingKM;
    final sub = left == null
        ? null
        : left <= 1000
        ? t.mbDueNow
        : t.acKmLeft(formatPrice(left.toDouble()));
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: Corners.media,
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            HjGlyphIcon(HjGlyph.tool, size: 22, color: scheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.mbGuestDueTitle,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.small),
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    [
                      t.mhDueService(formatPrice(next.toDouble())),
                      ?sub,
                    ].join(' · '),
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.bodyLarge),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
