import '../../../../shared/layout/text_lines.dart';
import '../../../../core/utils/motion.dart';
import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/car_benefits.dart';
import '../../../home/domain/home_models.dart';
import '../../../home/presentation/widgets/home_bits.dart';
import '../../../../shared/widgets/app_media.dart';
import '../../../../core/design/tokens.dart';

/// The website's "Order details" panel (OrderSummary.tsx) as a compact
/// COLLAPSIBLE card for the mobile form pages: car name + cash price
/// ("Including VAT"), exterior + inner colour lines at 0, total, down
/// payment, amount required — plus the "How you pay" platforms strip for
/// the quick-reservation flow. Flat, hairline border, no shadows.
final class OrderSummaryCard extends StatefulWidget {
  const OrderSummaryCard({
    super.key,
    required this.vehicle,
    required this.downPayment,
    this.color,
    this.showPlatforms = false,
    this.initiallyExpanded = false,
  });

  final OnlineVehicle vehicle;
  final double downPayment;
  final CarColor? color;
  final bool showPlatforms;
  final bool initiallyExpanded;

  @override
  State<OrderSummaryCard> createState() => _OrderSummaryCardState();
}

final class _OrderSummaryCardState extends State<OrderSummaryCard> {
  late bool _open = widget.initiallyExpanded;

  /// Website splitColorName: "Purplish Silver / Black" → exterior + interior.
  (String?, String?) _splitColor(String name) {
    final parts = name
        .split('/')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return (null, null);
    if (parts.length == 1) return (parts.first, null);
    return (parts[0], parts[1]);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final v = widget.vehicle;

    final cash = v.minPrice ?? 0;
    final (exterior, interior) = _splitColor(widget.color?.name(lang) ?? '');
    final title = '${v.name(lang)} ${v.year ?? ''}'.trim();

    Widget priceOf(double value, {Color? color, double? size, bool bold = false}) =>
        Text.rich(
          TextSpan(children: [
            riyalSpan(fontSize: size ?? context.rf(12.5), color: color),
            TextSpan(text: formatPrice(value)),
          ]),
          textDirection: TextDirection.ltr,
          style: TextStyle(
            fontSize: size ?? context.rf(12.5),
            fontWeight: bold ? FontWeight.w700 : FontWeight.w700,
            fontStyle: FontStyle.normal,
            color: color,
          ),
        );

    Widget row(String label, double value,
        {String? hint, bool bold = false, bool subtle = false, bool accent = false}) {
      return Padding(
        padding: EdgeInsets.only(bottom: context.rs(8)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: context.rf(subtle ? 11 : 12),
                      fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                      color: subtle
                          ? scheme.onSurfaceVariant
                          : scheme.onSurface,
                    ),
                  ),
                  if (hint != null)
                    Text(
                      hint,
                      style: TextStyle(
                        fontSize: context.rf(9.5),
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            priceOf(value,
                color: accent
                    ? scheme.primary
                    : subtle
                        ? scheme.onSurfaceVariant
                        : scheme.onSurface,
                size: context.rf(bold || accent ? 13.5 : 12),
                bold: bold || accent),
          ],
        ),
      );
    }

    // Mockup: a white car card — name + colour · year on the start side,
    // the car on a grey tile at the end; tap for the price breakdown.
    return Container(
      margin: EdgeInsets.only(top: context.rs(4), bottom: context.rs(10)),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: Corners.card,
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: Corners.card,
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: EdgeInsets.all(context.rs(12)),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            maxLines: context.lines(1),
                            overflow: context.clip,
                            style: TextStyle(
                                fontSize: context.rf(TypeScale.subtitle),
                                fontWeight: FontWeight.w800)),
                        SizedBox(height: context.rs(2)),
                        Text(
                          [
                            ?exterior,
                            if ((v.year ?? '').isNotEmpty) v.year!,
                          ].join(' · '),
                          style: TextStyle(
                              fontSize: context.rf(TypeScale.small),
                              color: scheme.onSurfaceVariant),
                        ),
                        // The benefits that come with this car (read-only).
                        CarBenefitChips(
                          type: v.type,
                          groupId: v.carGroupId,
                          brandId: v.brandId,
                          slug: v.slug,
                          lang: lang,
                          padding: EdgeInsets.only(top: context.rs(6)),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: context.rs(10)),
                  Container(
                    width: context.rs(96),
                    height: context.rs(60),
                    padding: EdgeInsets.all(context.rs(6)),
                    decoration: BoxDecoration(
                      borderRadius: Corners.media,
                      gradient: photoStageGradient(context),
                    ),
                    child: AppMedia(kind: MediaKind.carThumb, url: v.image, decodeWidth: 96),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: context.motion(const Duration(milliseconds: 220)),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: !_open
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: EdgeInsets.fromLTRB(context.rs(14), 0,
                        context.rs(14), context.rs(12)),
                    child: Column(
                      children: [
                        Divider(height: 1, color: scheme.outlineVariant),
                        SizedBox(height: context.rs(10)),
                        row(t.osTotal, cash, hint: t.osInclVat, bold: true),
                        if (interior != null)
                          row('${t.osInnerColor} : $interior', 0, subtle: true),
                        row(t.sheetDownPayment, widget.downPayment,
                            subtle: true),
                        row(t.osAmountRequired, widget.downPayment, bold: true),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
