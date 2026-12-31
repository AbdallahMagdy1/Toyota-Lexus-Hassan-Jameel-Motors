import '../layout/text_lines.dart';
import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/utils/responsive.dart';
import '../../features/home/presentation/widgets/home_bits.dart' show PriceText;
import '../../features/offers/domain/offer_models.dart';
import '../../features/offers/presentation/offer_detail_sheet.dart';
import '../../features/offers/presentation/offer_thumb.dart';
import '../../features/settings/bloc/theme_cubit.dart';
import '../data/car_benefits.dart';
import '../data/car_signals.dart';
import '../../l10n/app_localizations.dart';
import '../../core/format/app_dates.dart';
import '../../core/design/tokens.dart';

/// Offer ids from the supported-map rows (App_Offers_GetSupportedCars) that
/// cover a vehicle — same rule as the registered home's "لسيارتك" tab:
/// product type match, else car group match, else a brand-wide offer.
Set<int> offersCovering(
  List<Map<String, dynamic>> rows, {
  String? type,
  String? groupId,
  String? brandId,
}) {
  final out = <int>{};
  for (final row in rows) {
    final id = int.tryParse('${row['offerId'] ?? row['OfferId']}');
    if (id == null) continue;
    final t = '${row['productTypeId'] ?? row['ProductTypeId'] ?? ''}';
    final g = '${row['groupId'] ?? row['GroupId'] ?? ''}';
    final b = '${row['brandId'] ?? row['BrandId'] ?? ''}';
    final hit =
        (t.isNotEmpty && t == type) ||
        (g.isNotEmpty && g == groupId) ||
        (t.isEmpty && g.isEmpty && b.isNotEmpty && b == brandId);
    if (hit) out.add(id);
  }
  return out;
}

/// «العروض على هذه السيارة» for a vehicle page (online car and model
/// pages alike): active, brand-scoped offers covering this model + year
/// (offersForCar), each with the offer banner thumb, the saving when the
/// API sends both prices, and the validity → the offer detail. Renders
/// nothing when none apply.
final class CoveringOffers extends StatefulWidget {
  const CoveringOffers({
    super.key,
    this.type,
    this.groupId,
    this.brandId,
    required this.lang,
    this.heading,
    this.max = 3,
    this.skipBenefitOffers = false,
  });

  final String? type;
  final String? groupId;
  final String? brandId;
  final String lang;

  /// Section heading; null → «العروض على هذه السيارة».
  final String? heading;
  final int max;

  /// The page shows CarBenefitsSection above: leave out the offers listed
  /// there as benefit rows (heading → «عروض أخرى على هذه السيارة»).
  final bool skipBenefitOffers;

  @override
  State<CoveringOffers> createState() => _CoveringOffersState();
}

final class _CoveringOffersState extends State<CoveringOffers> {
  Future<(List<SiteOffer>, bool)>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= _load(brandDbIdOf(context.read<ThemeCubit>().state.brandKey));
  }

  Future<(List<SiteOffer>, bool)> _load(String brand) async {
    final (rows, offers) = await carOffersData();
    final all = offersForCar(
      rows: rows,
      offers: offers,
      brandDbId: brand,
      now: DateTime.now(),
      type: widget.type,
      groupId: widget.groupId,
      carBrandId: widget.brandId,
    );
    final rest = widget.skipBenefitOffers
        ? all.where((o) => !offerIsCarBenefit(o)).toList()
        : all;
    return (rest.take(widget.max).toList(), rest.length < all.length);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    String fmt(DateTime d) => formatDate(d, DatePatterns.yMMMd, widget.lang);
    return FutureBuilder<(List<SiteOffer>, bool)>(
      future: _future,
      builder: (context, snap) {
        final offers = snap.data?.$1 ?? const <SiteOffer>[];
        final skipped = snap.data?.$2 ?? false;
        if (offers.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: EdgeInsets.only(bottom: context.rs(16)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.only(bottom: context.rs(10)),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        container: true,
                        header: true,
                        child: Text(
                          widget.heading ??
                              (skipped
                                  ? t.carBenefitsOtherOffers
                                  : t.carOffersHeading),
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.title),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      t.modelOffersCount(offers.length),
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              for (final o in offers)
                Padding(
                  padding: EdgeInsets.only(bottom: context.rs(8)),
                  child: Material(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => showOfferDetailSheet(context, o.slug),
                      child: Padding(
                        padding: EdgeInsets.all(context.rs(10)),
                        child: Row(
                          children: [
                            OfferThumb(
                              offer: o,
                              lang: widget.lang,
                              size: context.rs(64),
                            ),
                            SizedBox(width: context.rs(12)),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    o.title(widget.lang),
                                    maxLines: context.lines(2),
                                    overflow: context.clip,
                                    style: TextStyle(
                                      fontSize: context.rf(TypeScale.body),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (offerSaving(o) case final save?) ...[
                                    SizedBox(height: context.rs(3)),
                                    MergeSemantics(
                                      child: Wrap(
                                        spacing: 4,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            t.carOfferSave,
                                            style: TextStyle(
                                              fontSize: context.rf(TypeScale.small),
                                              fontWeight: FontWeight.w700,
                                              color: scheme.primary,
                                            ),
                                          ),
                                          PriceText(
                                            price: save,
                                            currency: t.currency,
                                            contactForPrice: '',
                                            fontSize: context.rf(TypeScale.small),
                                            color: scheme.primary,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  if (o.endDate != null) ...[
                                    SizedBox(height: context.rs(3)),
                                    Text(
                                      t.offersValidUntil(
                                        fmt(o.endDate!),
                                      ),
                                      style: TextStyle(
                                        fontSize: context.rf(11.5),
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: scheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
