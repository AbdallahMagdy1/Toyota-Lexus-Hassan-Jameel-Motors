import '../../../shared/layout/text_lines.dart';
import '../../../core/theme/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../home/presentation/widgets/home_bits.dart'
    show formatPrice, riyalSpan;
import '../../offers/presentation/offer_detail_sheet.dart'
    show showOfferDetailSheet;
import '../bloc/parts_cart_cubit.dart';
import '../domain/parts_cart_models.dart';
import '../domain/parts_kit.dart';
import '../../../core/design/tokens.dart';

/// Board Parts: below the category grid, the due maintenance kit
/// (FeatureFlags.partsMaintenanceKit) and the offer on the car's parts
/// (FeatureFlags.partOffers), both from the planned home-extras endpoint.
/// Neither flag on → nothing is built and nothing is requested.
final class PartsHomeExtrasSection extends StatefulWidget {
  const PartsHomeExtrasSection({
    super.key,
    required this.showKit,
    required this.showOffer,
    required this.load,
    required this.lang,
  });

  final bool showKit;
  final bool showOffer;

  /// The request (PartsRepository.homeExtras in the app; fake in tests).
  final Future<PartsHomeExtras?> Function() load;
  final String lang;

  @override
  State<PartsHomeExtrasSection> createState() => _PartsHomeExtrasState();
}

final class _PartsHomeExtrasState extends State<PartsHomeExtrasSection> {
  PartsHomeExtras? _extras;

  bool get _on => widget.showKit || widget.showOffer;

  @override
  void initState() {
    super.initState();
    if (_on) _fetch();
  }

  Future<void> _fetch() async {
    final x = await widget.load();
    if (mounted && x != null) setState(() => _extras = x);
  }

  @override
  Widget build(BuildContext context) {
    final kit = widget.showKit ? _extras?.kit : null;
    final offer = widget.showOffer ? _extras?.carOffer : null;
    if (kit == null && offer == null) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.rs(16),
        context.rs(16),
        context.rs(16),
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (kit != null) PartsKitCard(kit: kit, lang: widget.lang),
          if (kit != null && offer != null) SizedBox(height: context.rs(12)),
          if (offer != null) PartsCarOfferCard(offer: offer, lang: widget.lang),
        ],
      ),
    );
  }
}

/// Board Parts kit card: an ink card — «مستحق لصيانة 45,000 كم», «طقم
/// الصيانة الأصلي», the contents line, ⃀ 520 with the struck 612, and a
/// light «أضف إلى السلة» pill that adds every kit line to the parts cart.
final class PartsKitCard extends StatefulWidget {
  const PartsKitCard({super.key, required this.kit, required this.lang});

  final PartsMaintenanceKit kit;
  final String lang;

  @override
  State<PartsKitCard> createState() => _PartsKitCardState();
}

final class _PartsKitCardState extends State<PartsKitCard> {
  bool _added = false;

  void _add() {
    if (_added) return;
    final t = AppLocalizations.of(context);
    final cart = context.read<PartsCartCubit>();
    for (final i in widget.kit.items) {
      cart.add(
        PartsCartItem(
          guid: i.productId,
          productId: i.productId,
          productNo: i.productNo,
          nameAr: i.descriptionAr,
          nameEn: i.descriptionEn,
          image: i.image,
          price: i.price,
          inStock: i.isStock,
          qty: i.qty,
        ),
      );
    }
    setState(() => _added = true);
    SemanticsService.sendAnnouncement(
      View.of(context),
      t.partsKitAdded,
      Directionality.of(context),
    );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t.partsKitAdded)));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final kit = widget.kit;
    final lang = widget.lang;
    // Board: background --ink, text --bg (inverts in dark mode).
    final bg = scheme.onSurface;
    final fg = scheme.surface;
    final title = kit.title(lang).isNotEmpty
        ? kit.title(lang)
        : t.partsKitTitle;
    final summary = kit.summary(lang);
    final price = formatPrice(kit.price);
    final before = kit.priceBefore == null
        ? null
        : formatPrice(kit.priceBefore!);
    return Semantics(
      container: true,
      label: before == null
          ? '${t.partsKitDue(formatPrice(kit.km.toDouble()))}، $title، $price'
          : '${t.partsKitDue(formatPrice(kit.km.toDouble()))}، '
                '${t.partsKitA11y(title, price, before)}',
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.partsKitDue(formatPrice(kit.km.toDouble())),
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        fontWeight: FontWeight.w700,
                        color: fg.withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.title),
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                    if (summary.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        summary,
                        style: TextStyle(
                          fontSize: context.rf(12.5),
                          color: fg.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      children: [
                        Text.rich(
                          TextSpan(
                            children: [
                              riyalSpan(fontSize: context.rf(18), color: fg),
                              TextSpan(text: price),
                            ],
                          ),
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            fontSize: context.rf(18),
                            fontWeight: FontWeight.w700,
                            color: fg,
                          ),
                        ),
                        if (before != null)
                          Text(
                            before,
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.small),
                              color: fg.withValues(alpha: 0.75),
                              decoration: TextDecoration.lineThrough,
                              decorationColor: fg.withValues(alpha: 0.75),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 14),
            Semantics(
              button: true,
              label: _added ? t.partsKitInCart : t.pcAddToCart,
              excludeSemantics: true,
              onTap: _added ? null : _add,
              child: Material(
                color: fg,
                shape: const StadiumBorder(),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: _added ? null : _add,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Center(
                        widthFactor: 1,
                        child: Text(
                          _added ? t.partsKitInCart : t.pcAddToCart,
                          maxLines: context.lines(1),
                          softWrap: false,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.body),
                            fontWeight: FontWeight.w700,
                            color: bg,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Board Parts «عرض على قطع سيارتك»: a white card — brand-ink caption, the
/// offer title, «يشمل كامري 2024 · التركيب مجاني · متبقٍ 5 أيام», chevron;
/// opens the offer.
final class PartsCarOfferCard extends StatelessWidget {
  const PartsCarOfferCard({
    super.key,
    required this.offer,
    required this.lang,
    this.now,
  });

  final PartsCarOffer offer;
  final String lang;

  /// Test seam for the countdown.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final light = Theme.of(context).brightness == Brightness.light;
    // Mockup --brand-ink (≥ 4.5:1 on light surfaces).
    final brandInk = light
        ? Color.alphaBlend(MediaInk.scrim.withValues(alpha: 0.17), scheme.primary)
        : scheme.primary;
    final days = offer.daysLeft(now ?? DateTime.now());
    final car = offer.carName(lang);
    final line = [
      if (car.isNotEmpty) t.partsCarOfferFits(car),
      if (offer.freeInstall) t.partsCarOfferFreeInstall,
      if (days != null) t.pdOfferDaysLeft(days),
    ].join(' · ');
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showOfferDetailSheet(context, offer.slug),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 12, 14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.partsCarOfferCaption,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          fontWeight: FontWeight.w700,
                          color: brandInk,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        offer.title(lang),
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.bodyLarge),
                          height: 1.45,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (line.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          line,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            height: 1.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right_rounded,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
