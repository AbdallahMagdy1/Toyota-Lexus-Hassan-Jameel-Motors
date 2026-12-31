import 'package:flutter/material.dart';

import '../../../core/utils/bidi.dart' show ltrPercent;
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../home/presentation/widgets/home_bits.dart'
    show formatPrice, riyalSpan;

/// Offer / package / kit price display rules (Saudi Ministry of Commerce +
/// e-commerce practice), shared by every offers surface:
///
/// * one formatter — [formatPrice] (whole riyals without decimals, else two
///   decimals) for the price, the struck old price and the saving, so the
///   price shown is the price charged;
/// * a struck old price only when it belongs to the SAME item and is higher
///   ([offerSaving] returns null otherwise — never an offer-level price
///   against a package price);
/// * the saving «وفّر ⃀ X · Y%» derived from exactly the two shown prices,
///   the percentage rounded DOWN so it never overstates;
/// * «شامل ضريبة القيمة المضافة» next to every price / total ([VatNote]).

/// (amount, whole percent) saved going from [before] to [now]; null when
/// the struck price would not be truthful.
({double amount, int pct})? offerSaving(double? before, double? now) {
  if (before == null || now == null || now <= 0 || before <= now) return null;
  final amount = before - now;
  final pct = (amount / before * 100).floor();
  return (amount: amount, pct: pct);
}

/// Struck-through old price: riyal glyph + the shared formatter, read by
/// screen readers as «السعر قبل العرض X ريال».
final class StruckPrice extends StatelessWidget {
  const StruckPrice({super.key, required this.price, this.fontSize});

  final double price;
  final double? fontSize;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    final size = fontSize ?? context.rf(12);
    return Semantics(
      label: t.offersOldPriceA11y(formatPrice(price)),
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          children: [
            riyalSpan(fontSize: size, color: color),
            TextSpan(text: formatPrice(price)),
          ],
        ),
        textDirection: TextDirection.ltr,
        style: TextStyle(
          fontSize: size,
          color: color,
          decoration: TextDecoration.lineThrough,
          decorationColor: color,
        ),
      ),
    );
  }
}

/// «وفّر ⃀ X · Y%» — only for a truthful [offerSaving].
final class OfferSavingLabel extends StatelessWidget {
  const OfferSavingLabel({
    super.key,
    required this.before,
    required this.now,
    this.fontSize,
  });

  final double? before;
  final double? now;
  final double? fontSize;

  @override
  Widget build(BuildContext context) {
    final s = offerSaving(before, now);
    if (s == null) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    final color = Theme.of(context).colorScheme.primary;
    final size = fontSize ?? context.rf(12);
    final amount = formatPrice(s.amount);
    return Semantics(
      label: t.offersSavingA11y(amount, s.pct),
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: '${t.offersSaveWord} '),
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: Text.rich(
                TextSpan(
                  children: [
                    riyalSpan(fontSize: size, color: color),
                    TextSpan(text: amount),
                  ],
                ),
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  fontSize: size,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
            TextSpan(text: ' · ${ltrPercent('${s.pct}')}'),
          ],
        ),
        style: TextStyle(
          fontSize: size,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

/// «شامل ضريبة القيمة المضافة» under a price or total.
final class VatNote extends StatelessWidget {
  const VatNote({super.key, this.fontSize});

  final double? fontSize;

  @override
  Widget build(BuildContext context) => Text(
    AppLocalizations.of(context).osInclVat,
    style: TextStyle(
      fontSize: fontSize ?? context.rf(11),
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  );
}
