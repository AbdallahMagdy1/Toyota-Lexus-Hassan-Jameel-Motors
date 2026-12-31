import '../../../../shared/layout/text_lines.dart';
import '../../../../core/theme/app_palette.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/theme_factory.dart' show kAppFontFamily;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/app_dropdown.dart';
import '../../../offers/presentation/offer_detail_sheet.dart';
import '../../../online_store/presentation/car_sheet.dart';
import '../../../used_cars/used_cars_screen.dart' show showSellCarWizard;
import '../../../vehicles/presentation/model_sheet.dart';
import '../../../vehicles/presentation/widgets/car_card.dart';
import '../../../settings/bloc/locale_cubit.dart';
import '../../bloc/home_cubit.dart';
import '../../domain/home_models.dart';
import 'home_bits.dart';
import '../../../../shared/widgets/app_media.dart';
import '../../../../core/design/tokens.dart';

/// A used car on the legacy home rail opens its sheet on the used-cars
/// page (the same `?guid=` deep link pushes use).
void _openUsedCar(BuildContext context, String guid) => context.push(
    '${Routes.usedCars}?guid=${Uri.encodeQueryComponent(guid)}');

/* ------------------------- 2 — Online store ------------------------- */

/// Tesla-app-style editorial cards: alternating dark/light panels, car image
/// on top, bold model name + price, "Learn more" + brand arrow block.
final class OnlineStoreRail extends StatelessWidget {
  const OnlineStoreRail({super.key, required this.vehicles, required this.lang});

  final List<OnlineVehicle> vehicles;
  final String lang;

  @override
  Widget build(BuildContext context) => CardRail(
        // The one car card (CarCard), same size as the store rails.
        height: carCardRailHeight(context),
        itemWidth: context.rs(196),
        itemCount: vehicles.length,
        itemBuilder: (context, i) {
          final v = vehicles[i];
          return CarCard(
            data: CarCardData.online(v, lang),
            heroTag: 'car-${v.slug}',
            fillHeight: true,
            onTap: () => openCarSheet(context, v),
          );
        },
      );
}

/* --------------------- 3 — Vehicles (Meet the models) --------------------- */

final class VehiclesRail extends StatelessWidget {
  const VehiclesRail({super.key, required this.vehicles, required this.lang});

  final List<SliderVehicle> vehicles;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return CardRail(
      height: carCardRailHeight(context),
      itemWidth: context.rs(196),
      itemCount: vehicles.length,
      itemBuilder: (context, i) {
        final v = vehicles[i];
        return CarCard(
          data: CarCardData.model(v, lang, t),
          heroTag: 'model-${v.slug}',
          fillHeight: true,
          onTap: () => openModelSheet(context, v),
        );
      },
    );
  }
}

/* --------------------- 4 — Protection & shading --------------------- */

final class ProtectionCard extends StatelessWidget {
  const ProtectionCard({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final state = context.watch<HomeCubit>().state;
    final cubit = context.read<HomeCubit>();
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;

    final groups = state.feed.protectionGroupOptions;
    final models = state.protectionModels;

    return Padding(
      padding: EdgeInsets.fromLTRB(context.rs(20), context.rs(26), context.rs(20), 0),
      child: HomeCard(
        padding: EdgeInsets.all(context.rs(18)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t.homeProtection,
                style:
                    TextStyle(fontSize: context.rf(19), fontWeight: FontWeight.w700)),
            SizedBox(height: context.rs(6)),
            Text(
              t.homeProtectionDesc,
              style: TextStyle(
                fontSize: context.rf(12.5),
                height: 1.4,
                color: scheme.onSurfaceVariant,
              ),
            ),
            SizedBox(height: context.rs(16)),
            // Step 1 — car group (Camry 2026, LS 2025…), same as the website.
            AppDropdown<ProtectionGroup>(
              label: t.homeSelectCar,
              value: state.protectionGroup,
              hint: t.homeSelectCar,
              items: [
                for (final g in groups)
                  AppDropdownItem(value: g, label: g.label(lang)),
              ],
              onChanged: cubit.selectProtectionGroup,
            ),
            SizedBox(height: context.rs(14)),
            // Step 2 — trim/model inside the group (productTypeID).
            AppDropdown<ProtectionModel>(
              label: t.homeSelectModel,
              value: state.protectionModel,
              hint: t.homeSelectModel,
              enabled: state.protectionGroup != null,
              items: [
                for (final m in models)
                  AppDropdownItem(value: m, label: m.name(lang)),
              ],
              onChanged: cubit.selectProtectionModel,
            ),
            SizedBox(height: context.rs(14)),
            if (state.protectionLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
              )
            else
              AppDropdown<String>(
                label: t.homeServiceType,
                value: state.protectionService?.id,
                hint: t.homeServiceType,
                items: [
                  for (final s in state.protectionServices)
                    AppDropdownItem(
                      value: s.id ?? '',
                      label: s.name(lang),
                      subtitle:
                          s.price == null ? null : formatPrice(s.price!),
                    ),
                ],
                onChanged: (id) {
                  final s = state.protectionServices.where((x) => x.id == id);
                  if (s.isNotEmpty) cubit.selectProtectionService(s.first);
                },
              ),
            SizedBox(height: context.rs(16)),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                // The full catalog lives on the Protection & shading screen.
                onPressed: () => context.push(Routes.protection),
                icon: const Icon(Icons.search_rounded, size: 18),
                label: Text(t.homeCheckAvailability.toUpperCase(),
                    style: TextStyle(
                        fontSize: context.rf(12.5),
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/* --------------------------- 5 — Spare parts --------------------------- */

final class PartsRail extends StatelessWidget {
  const PartsRail({super.key, required this.parts, required this.lang});

  final List<SparePart> parts;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return CardRail(
      // MediaKind.partTile is a 1:1 whole part on its plate (as on the
      // parts screen); was a 1.35 cover crop.
      height: context.rs(266),
      itemWidth: context.rs(164),
      itemCount: parts.length,
      itemBuilder: (context, i) {
        final p = parts[i];
        return HomeCard(
          onTap: () => context.push(Routes.parts),
          child: Padding(
            padding: EdgeInsets.all(context.rs(10)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: Corners.control,
                  child: AppMedia(kind: MediaKind.partTile, url: p.image, decodeWidth: 164, paintStage: true),
                ),
                SizedBox(height: context.rs(8)),
                PriceText(
                  price: p.salesPrice,
                  currency: t.currency,
                  contactForPrice: t.homeContactForPrice,
                  fontSize: context.rf(TypeScale.label),
                ),
                SizedBox(height: context.rs(3)),
                Expanded(
                  child: Text(
                    p.name(lang),
                    maxLines: context.lines(2),
                    overflow: context.clip,
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.small), fontWeight: FontWeight.w600),
                  ),
                ),
                Semantics(button: true, child: GestureDetector(
                  onTap: () => context.push(Routes.parts),
                  child: Row(
                    children: [
                      Text(
                        t.homeAddToCart,
                        style: TextStyle(
                          fontSize: context.rf(10.5),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0,
                          color: scheme.primary,
                        ),
                      ),
                      SizedBox(width: context.rs(4)),
                      Icon(Icons.add_shopping_cart_rounded,
                          size: context.rs(13), color: scheme.primary),
                    ],
                  ),
                )),
              ],
            ),
          ),
        );
      },
    );
  }
}

/* ---------------------------- 6 — Used cars ---------------------------- */

final class UsedCarsRail extends StatelessWidget {
  const UsedCarsRail({super.key, required this.cars});

  final List<UsedCar> cars;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return CardRail(
      height: context.rs(240),
      itemWidth: context.rs(220),
      itemCount: cars.length,
      itemBuilder: (context, i) {
        final c = cars[i];
        return HomeCard(
          onTap: () => _openUsedCar(context, c.guid),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  AppMedia(kind: MediaKind.carPhoto, url: c.coverImage, decodeWidth: 220),
                  if (c.inspectionBadge != null && c.inspectionBadge!.isNotEmpty)
                    PositionedDirectional(
                      top: 8,
                      start: 8,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: context.rs(8), vertical: context.rs(4)),
                        decoration: BoxDecoration(
                          color: AppPalette.of(context).success,
                          borderRadius: Corners.pill,
                        ),
                        child: Text(
                          t.homeInspected,
                          style: TextStyle(
                            color: MediaInk.onMedia,
                            fontSize: context.rf(9.5),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  if (c.carYear != null)
                    PositionedDirectional(
                      top: 8,
                      end: 8,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: context.rs(8), vertical: context.rs(4)),
                        decoration: BoxDecoration(
                          color: MediaInk.scrim.withValues(alpha: 0.55),
                          borderRadius: Corners.badge,
                        ),
                        child: Text(
                          '${c.carYear}',
                          style: TextStyle(
                            color: MediaInk.onMedia,
                            fontSize: context.rf(10.5),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                      context.rs(12), context.rs(10), context.rs(12), context.rs(12)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.displayName,
                        maxLines: context.lines(1),
                        overflow: context.clip,
                        style: TextStyle(
                            fontSize: context.rf(14.5), fontWeight: FontWeight.w700),
                      ),
                      const Spacer(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          PriceText(
                            price: c.price,
                            currency: t.currency,
                            contactForPrice: t.homeContactForPrice,
                            fontSize: context.rf(TypeScale.body),
                          ),
                          if (c.mileage != null)
                            Text(
                              '${c.mileage} km',
                              style: TextStyle(
                                fontSize: context.rf(TypeScale.caption),
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ],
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

/// Empty-state for the used-cars section (no approved listings yet) with the
/// website's "List your car" CTA.
final class UsedCarsEmptyCard extends StatelessWidget {
  const UsedCarsEmptyCard({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.rs(20)),
      child: HomeCard(
        padding: EdgeInsets.all(context.rs(20)),
        child: Row(
          children: [
            Icon(Icons.sell_outlined,
                size: context.rs(34), color: scheme.primary),
            SizedBox(width: context.rs(14)),
            Expanded(
              child: Text(
                t.homeUsedCarsEmpty,
                style: TextStyle(
                  fontSize: context.rf(12.5),
                  height: 1.4,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            SizedBox(width: context.rs(10)),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(TapTarget.min, TapTarget.min),
                padding: EdgeInsets.symmetric(
                    horizontal: context.rs(14), vertical: context.rs(10)),
                textStyle: TextStyle(fontFamily: kAppFontFamily, 
                    fontSize: context.rf(TypeScale.small), fontWeight: FontWeight.w700),
              ),
              onPressed: () => showSellCarWizard(context),
              child: Text(t.homeListYourCar),
            ),
          ],
        ),
      ),
    );
  }
}

/* ------------------- 7 & 8 — Offer rails (maint + vehicles) ------------------- */

final class OffersRail extends StatelessWidget {
  const OffersRail({
    super.key,
    required this.offers,
    required this.lang,
    required this.ctaLabel,
  });

  final List<HomeOffer> offers;
  final String lang;
  final String ctaLabel;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return CardRail(
      // 16:9 offer artwork (MediaKind.offerCover); was a 16:8.4 crop.
      height: context.rs(248),
      itemWidth: context.rs(258),
      itemCount: offers.length,
      itemBuilder: (context, i) {
        final o = offers[i];
        final days = o.daysLeft;
        return HomeCard(
          onTap: () => showOfferDetailSheet(context, o.slugEn),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppMedia(kind: MediaKind.offerCover, url: o.image(lang), decodeWidth: 258),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                      context.rs(12), context.rs(10), context.rs(12), context.rs(12)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        o.title(lang),
                        maxLines: context.lines(2),
                        overflow: context.clip,
                        style: TextStyle(
                            fontSize: context.rf(13.5),
                            fontWeight: FontWeight.w700,
                            height: 1.25),
                      ),
                      const Spacer(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (days != null)
                            Text(
                              t.homeDaysLeft(days),
                              style: TextStyle(
                                fontSize: context.rf(10.5),
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurfaceVariant,
                              ),
                            )
                          else
                            const SizedBox.shrink(),
                          // At least 32 pt, taller with the label (owner
                          // 11-02: a button grows, never clips).
                          ConstrainedBox(
                            constraints: BoxConstraints(minHeight: context.rs(32)),
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                minimumSize: Size.zero,
                                padding: EdgeInsets.symmetric(horizontal: context.rs(14)),
                                textStyle: TextStyle(fontFamily: kAppFontFamily, 
                                    fontSize: context.rf(11.5),
                                    fontWeight: FontWeight.w700),
                              ),
                              onPressed: () =>
                                  showOfferDetailSheet(context, o.slugEn),
                              child: Text(ctaLabel),
                            ),
                          ),
                        ],
                      ),
                    ],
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
