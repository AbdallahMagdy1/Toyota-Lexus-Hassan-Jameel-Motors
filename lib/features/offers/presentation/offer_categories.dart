import '../../../shared/layout/text_lines.dart';
import '../../../core/theme/app_palette.dart' show MediaInk;
import 'package:flutter/material.dart';

import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../home/presentation/widgets/home_bits.dart';
import '../domain/offer_models.dart';
import 'offer_detail_sheet.dart' show showOfferDetailSheet;
import '../../../core/utils/bidi.dart' show ltrPercent;
import '../../../shared/widgets/app_media.dart';
import '../../../core/design/tokens.dart';

/// Board Offers order: السيارات · الصيانة · التمويل · الحماية · قطع الغيار.
const kBoardOfferOrder = [
  OfferKind.cars,
  OfferKind.maintenance,
  OfferKind.finance,
  OfferKind.protection,
  OfferKind.parts,
  OfferKind.other,
];

/// [types] in board order (stable within a kind).
List<OfferType> boardOrderedTypes(List<OfferType> types) {
  final indexed = types.indexed.toList()
    ..sort((a, b) {
      final ka = kBoardOfferOrder.indexOf(a.$2.kind);
      final kb = kBoardOfferOrder.indexOf(b.$2.kind);
      return ka != kb ? ka.compareTo(kb) : a.$1.compareTo(b.$1);
    });
  return [for (final (_, t) in indexed) t];
}

/// The board's chip word for a type («التمويل», «الحماية» …).
String offerKindChip(AppLocalizations t, OfferType ty, String lang) =>
    switch (ty.kind) {
      OfferKind.cars => t.offTypeCarsChip,
      OfferKind.maintenance => t.offTypeMaintChip,
      OfferKind.finance => t.offTypeFinanceChip,
      OfferKind.protection => t.offTypeProtectionChip,
      OfferKind.parts => t.offTypePartsChip,
      OfferKind.other => ty.name(lang),
    };

String offerKindSection(AppLocalizations t, OfferType ty, String lang) =>
    switch (ty.kind) {
      OfferKind.cars => t.offTypeCarsSection,
      OfferKind.maintenance => t.offTypeMaintSection,
      OfferKind.finance => t.offTypeFinanceSection,
      OfferKind.protection => t.offTypeProtectionSection,
      OfferKind.parts => t.offTypePartsSection,
      OfferKind.other => ty.name(lang),
    };

typedef BoardOfferSection = ({
  String title,
  OfferKind kind,
  int typeId,
  List<SiteOffer> offers,
});

/// Board sections: board order; in «الكل» protection and parts share one
/// section «الحماية وقطع الغيار» (board Offers).
List<BoardOfferSection> boardSections(
  AppLocalizations t,
  List<(OfferType, List<SiteOffer>)> sections,
  String lang, {
  required bool allMode,
}) {
  final byType = {for (final (ty, o) in sections) ty.id: (ty, o)};
  final ordered = boardOrderedTypes([for (final (ty, _) in sections) ty]);
  final out = <BoardOfferSection>[];
  BoardOfferSection? merged;
  for (final ty in ordered) {
    final offers = byType[ty.id]!.$2;
    final shared = allMode &&
        (ty.kind == OfferKind.protection || ty.kind == OfferKind.parts);
    if (shared) {
      if (merged == null) {
        merged = (
          title: t.offTypeProtectionPartsSection,
          kind: ty.kind,
          typeId: ty.id,
          offers: [...offers],
        );
        out.add(merged);
      } else {
        merged.offers.addAll(offers);
      }
      continue;
    }
    out.add((
      title: offerKindSection(t, ty, lang),
      kind: ty.kind,
      typeId: ty.id,
      offers: offers,
    ));
  }
  // A lone protection or parts section keeps its own title.
  if (merged != null &&
      sections
              .where((s) =>
                  s.$1.kind == OfferKind.protection ||
                  s.$1.kind == OfferKind.parts)
              .length ==
          1) {
    final i = out.indexOf(merged);
    final ty = byType[merged.typeId]!.$1;
    out[i] = (
      title: offerKindSection(t, ty, lang),
      kind: merged.kind,
      typeId: merged.typeId,
      offers: merged.offers,
    );
  }
  return out;
}

/// Board Offers «عروض التمويل» rail.
final class FinanceOfferRail extends StatelessWidget {
  const FinanceOfferRail({super.key, required this.offers, required this.lang});

  final List<SiteOffer> offers;
  final String lang;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    clipBehavior: Clip.none,
    padding: EdgeInsetsDirectional.symmetric(horizontal: context.rs(16)),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, o) in offers.indexed) ...[
          if (i > 0) SizedBox(width: context.rs(10)),
          SizedBox(width: 250, child: FinanceOfferCard(offer: o, lang: lang)),
        ],
      ],
    ),
  );
}

/// One finance offer (board Offers): bank logo + «تمويل · الراجحي», «3.49%
/// نسبة سنوية» and «60 شهرًا حدًا أقصى», then «دفعة أولى من 10% · قسط كامري
/// من ⃀ 1,890». Rows whose field is missing are left out.
final class FinanceOfferCard extends StatelessWidget {
  const FinanceOfferCard({super.key, required this.offer, required this.lang});

  final SiteOffer offer;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final cap = TextStyle(
      fontSize: context.rf(TypeScale.small),
      height: 1.5,
      color: scheme.onSurfaceVariant,
    );
    final big = TextStyle(
      fontSize: context.rf(TypeScale.display),
      fontWeight: FontWeight.w700,
    );
    final bank = offer.bankName(lang);
    final rate = offer.financeRate;
    final months = offer.maxFinancePeriod;
    final down = offer.minDownPaymentPct;
    final monthly = offer.monthlyFrom;
    final car = offer.monthlyCar(lang);
    String pct(double v) =>
        ltrPercent(v % 1 == 0 ? '${v.toInt()}' : v.toStringAsFixed(2));
    return Material(
      color: scheme.surface,
      borderRadius: Corners.card,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showOfferDetailSheet(context, offer.slug),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 80,
                    height: 44,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: MediaInk.onMedia,
                      borderRadius: Corners.thumb,
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: AppMedia(kind: MediaKind.bankLogo, url: offer.bankLogo, decodeWidth: 80),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.offTypeFinanceLabel,
                          style: cap.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          bank.isEmpty ? offer.title(lang) : bank,
                          maxLines: context.lines(1),
                          overflow: context.clip,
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
              if (rate != null || months != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    // Flexible: the captions wrap on a narrow card / large
                    // text instead of overflowing.
                    if (rate != null)
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              pct(rate),
                              textDirection: TextDirection.ltr,
                              style: big,
                            ),
                            Text(t.offFinanceAnnualRate, style: cap),
                          ],
                        ),
                      ),
                    if (rate != null && months != null)
                      const SizedBox(width: 16),
                    if (months != null)
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('$months', style: big),
                            Text(t.offFinanceMaxMonths, style: cap),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
              if (down != null || monthly != null) ...[
                const SizedBox(height: 10),
                Text.rich(
                  TextSpan(
                    children: [
                      if (down != null)
                        TextSpan(text: t.offFinanceDownFrom(pct(down))),
                      if (down != null && monthly != null)
                        const TextSpan(text: ' · '),
                      if (monthly != null) ...[
                        TextSpan(
                          text: car.isEmpty
                              ? t.offFinanceMonthlyFrom
                              : t.offFinanceCarMonthlyFrom(car),
                        ),
                        const TextSpan(text: ' '),
                        riyalSpan(
                          fontSize: context.rf(TypeScale.small),
                          color: scheme.onSurfaceVariant,
                        ),
                        TextSpan(text: formatPrice(monthly)),
                      ],
                    ],
                  ),
                  style: cap,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
