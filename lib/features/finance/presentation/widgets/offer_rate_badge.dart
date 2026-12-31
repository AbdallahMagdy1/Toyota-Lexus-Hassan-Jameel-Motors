import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/bidi.dart' show ltrIsolate, ltrPercent;
import '../../../../core/utils/responsive.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/finance_models.dart';

/// Bank-offer rate badges (mig 376/380) — the app's twin of the website's
/// «عروض من 3.3% على سيارات مختارة حتى 30/11/2026» bank badge and «عرض 3.3%
/// · حتى 30/11/2026» car chip.

/// 3.30 → «3.3%», 2.95 → «2.95%» (no trailing zeros), LTR-isolated.
String offerRateText(double rate) {
  var s = rate.toStringAsFixed(2);
  if (s.contains('.')) s = s.replaceFirst(RegExp(r'\.?0+$'), '');
  return ltrPercent(s);
}

/// «2026-11-30» → «30/11/2026» (LTR-isolated); null / unparseable → null.
String? offerDateText(String? ymd) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch((ymd ?? '').trim());
  return m == null ? null : ltrIsolate('${m[3]}/${m[2]}/${m[1]}');
}

/// Bank card badge: the bank runs an offer on selected cars. Nothing when
/// the bank has no running offer.
final class BankOfferBadge extends StatelessWidget {
  const BankOfferBadge({super.key, required this.bank});

  final FinanceBank bank;

  @override
  Widget build(BuildContext context) {
    final min = bank.promoMinRate;
    if (!bank.hasActiveOffer || min == null || min <= 0) {
      return const SizedBox.shrink();
    }
    final t = AppLocalizations.of(context);
    final until = offerDateText(bank.promoEndAt);
    return _Pill(
      lines: [
        t.finBankOfferFrom(offerRateText(min)),
        if (until != null) t.finOfferUntil(until),
      ],
    );
  }
}

/// Chip for a car financed at a bank-offer rate by [bank] (a bank priced
/// for that car with `forCar`). Nothing when the car has no offer rate.
final class CarOfferChip extends StatelessWidget {
  const CarOfferChip({super.key, required this.bank});

  final FinanceBank bank;

  @override
  Widget build(BuildContext context) {
    final offer = bank.carOffer;
    if (offer == null) return const SizedBox.shrink();
    return OfferRateChip(rate: offer.rate, endAt: offer.endAt);
  }
}

/// «عرض [rate]% · حتى [endAt]» — a car's bank-offer rate (also the online
/// store's API-priced bank cards).
final class OfferRateChip extends StatelessWidget {
  const OfferRateChip({super.key, required this.rate, this.endAt});

  final double rate;

  /// yyyy-MM-dd, the offer's last day.
  final String? endAt;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final until = offerDateText(endAt);
    final text = t.finCarOfferRate(offerRateText(rate));
    return _Pill(
      lines: [until == null ? text : '$text · ${t.finOfferUntil(until)}'],
    );
  }
}

final class _Pill extends StatelessWidget {
  const _Pill({required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final green = AppPalette.of(context).success;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: green.withValues(alpha: 0.12),
        borderRadius: Corners.pill,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, l) in lines.indexed)
            Text(
              l,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: context.rf(TypeScale.small),
                height: 1.4,
                fontWeight: i == 0 ? FontWeight.w700 : FontWeight.w500,
                color: green,
              ),
            ),
        ],
      ),
    );
  }
}
