import '../../../shared/data/car_signals.dart' show onlineUnitPrice;
import '../../../shared/layout/text_lines.dart';
import '../../../core/theme/app_palette.dart' show MediaInk;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../shared/motion/stagger_in.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import '../../../core/utils/media_url.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/navigation/sheet_routes.dart' show SheetHandle, showAppModalSheet;
import '../../../shared/widgets/app_header.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/keep_alive_section.dart';
import '../../../shared/widgets/pressable.dart';
import '../../coupons/presentation/coupon_banner_carousel.dart';
import '../../finance/presentation/finance_calc_sheet.dart';
import '../../home/domain/home_models.dart' show OnlineVehicle;
import '../../home/presentation/widgets/home_bits.dart';
import '../../offers/presentation/offer_detail_sheet.dart';
import '../../online_store/data/online_store_repository.dart';
import '../../store/presentation/store_screen.dart'
    show StoreProtectionPackages;
import '../../online_store/presentation/car_sheet.dart' show openCarSheet;
import '../../settings/bloc/locale_cubit.dart';
import '../../settings/bloc/theme_cubit.dart';
import '../bloc/guest_home_cubit.dart';
import '../domain/guest_home_models.dart';
import '../../../shared/icons/hj_icons.dart';
import '../../../shared/widgets/hj_car_icon.dart';
import '../../../shared/navigation/shell_nav.dart';

import '../../../shared/widgets/brand_logo.dart';
import '../../../shared/widgets/app_media.dart';
import '../../../core/design/tokens.dart';
import '../../../shared/widgets/action_pair.dart';
/// The guest home: hero → quick actions → browse-by-type cards →
/// finance-offers carousel → services → benefit login prompt.
/// Everything browsable without an account; account-only actions surface a
/// benefit prompt instead of a hard wall.
final class GuestHomeView extends StatelessWidget {
  const GuestHomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final brandKey = context.select((ThemeCubit c) => c.state.brandKey);
    return BlocProvider(
      key: ValueKey('guest-home-$brandKey'),
      create: (_) => GuestHomeCubit(sl(), brandKey: brandKey),
      // The home route may be 1100 wide on iPad (the signed-in home has two
      // columns); the guest home keeps the readable single column.
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: const _GuestHomeBody(),
        ),
      ),
    );
  }
}

/// Benefit prompt for account-only actions (booking, finance, tracking).
///
/// [returnTo]: the in-app location a successful sign-in lands on (e.g.
/// the offer that asked for it); default = the screen the prompt was on.
void showLoginPrompt(BuildContext context, {String? returnTo}) {
  final t = AppLocalizations.of(context);
  final scheme = Theme.of(context).colorScheme;
  showAppModalSheet<void>(
    context,
    backgroundColor: scheme.surface,
    builder: (sheetContext) => Padding(
      // Mockup LoginPrompt: 56px brand icon, 17px bold title, 15px muted
      // body, 52px «تسجيل الدخول» and a quiet «إنشاء حساب».
      // Board: the grab, then the icon 33px from the sheet top.
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 34),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetHandle(),
          const SizedBox(height: 12),
          Icon(Icons.person_outline_rounded, size: 56, color: scheme.primary),
          const SizedBox(height: 14),
          Text(t.loginPromptTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: TypeScale.title, height: 1.45, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(t.loginPromptBody,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: TypeScale.bodyLarge,
                  height: 1.65,
                  color: scheme.onSurfaceVariant)),
          const SizedBox(height: 22),
          FilledButton(
            style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                textStyle: const TextStyle(fontFamily: kAppFontFamily,
                    fontSize: TypeScale.title, fontWeight: FontWeight.w700)),
            onPressed: () =>
                openAuthFromPrompt(sheetContext, Routes.signIn, returnTo),
            child: Text(t.authSignIn),
          ),
          const SizedBox(height: 4),
          TextButton(
            style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                foregroundColor: scheme.onSurface,
                textStyle: const TextStyle(fontFamily: kAppFontFamily, fontSize: TypeScale.title)),
            onPressed: () =>
                openAuthFromPrompt(sheetContext, Routes.signUp, returnTo),
            child: Text(t.loginPromptSignUp),
          ),
        ],
      ),
    ),
  );
}

/// Owner W11 fix: the prompt is often raised from a page / sheet pushed
/// imperatively on the root navigator (offer detail on phones, hero sheets
/// on iPad / Fold / Duo). go() only swaps the shell's pages, so the sign-in
/// screen opened UNDER that page and the button looked dead. Close the
/// prompt and every page-less route above the router's pages first, then
/// go to the auth screen.
@visibleForTesting
void openAuthFromPrompt(BuildContext sheetContext, String location,
    [String? returnTo]) {
  final router = GoRouter.of(sheetContext);
  final root = Navigator.of(sheetContext, rootNavigator: true);
  if (returnTo != null) NavHistory.returnAfterAuth(returnTo);
  root.popUntil((r) => r.settings is Page || r.isFirst);
  router.go(location);
}

final class _GuestHomeBody extends StatelessWidget {
  const _GuestHomeBody();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final state = context.watch<GuestHomeCubit>().state;
    final cubit = context.read<GuestHomeCubit>();
    final lang = context.watch<LocaleCubit>().state.languageCode;

    return Column(
      children: [
        const AppHeader(showMenu: false),
        Expanded(
          // MOTION_V49 #5: content fades in over 250 ms with a 4 px rise.
            child: SkeletonSwap(stateKey: state.status, child: switch (state.status) {
            GuestHomeStatus.loading => Shimmer(
                child: SingleChildScrollView(
                  physics: const NeverScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(context.rs(20),
                            context.rs(16), context.rs(20), context.rs(20)),
                        child: SkeletonBox(
                            width: double.infinity,
                            height: context.rs(190),
                            radius: 22),
                      ),
                      Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: context.rs(20)),
                        child: Row(
                          children: [
                            for (var i = 0; i < 4; i++)
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsetsDirectional.only(
                                      end: i == 3 ? 0 : context.rs(10)),
                                  child: SkeletonBox(
                                      height: context.rs(74), radius: 16),
                                ),
                              ),
                          ],
                        ),
                      ),
                      SizedBox(height: context.rs(26)),
                      Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: context.rs(20)),
                        child: const SkeletonLine(
                            widthFactor: 0.45, height: 16),
                      ),
                      SizedBox(height: context.rs(14)),
                      SkeletonRail(
                          height: context.rs(210),
                          itemWidth: context.rs(220)),
                    ],
                  ),
                ),
              ),
            GuestHomeStatus.error => AppErrorState(
                title: t.stateErrorTitle,
                message: t.stateErrorBody,
                retryLabel: t.stateRetry,
                onRetry: cubit.load,
              ),
            GuestHomeStatus.ready => RefreshIndicator(
                onRefresh: cubit.load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.only(
                    bottom: ShellNav.barClearance(context),
                  ),
                  children: [
                    // Stateful sections pinned so scroll-away never resets
                    // their carousels/fetches.
                    _Hero(data: state.data, lang: lang),
                    const KeepAliveSection(child: CouponBannerCarousel()),
                    _QuickActions(lang: lang),
                    // Mockup: «جاهزة للشراء أونلاين» right under the tiles.
                    const KeepAliveSection(child: _OnlineRail()),
                    // Owner: protection & tint for guests too — the brand's
                    // catalogue; the car is asked for at booking.
                    SectionHeader(
                      title: t.homeProtection,
                      actionLabel: t.homeViewAll,
                      onAction: () => context.push(Routes.protection),
                    ),
                    const KeepAliveSection(child: StoreProtectionPackages()),
                    if (state.data.categories.isNotEmpty) ...[
                      SectionHeader(
                        title: t.ghBrowseByType,
                        actionLabel: t.homeViewAll,
                        onAction: () => context.push(Routes.models),
                      ),
                      _CategoryRail(
                          categories: state.data.categories, lang: lang),
                    ],
                    if (state.data.vehicleOffers.isNotEmpty) ...[
                      SectionHeader(title: t.ghFinanceOffers),
                      KeepAliveSection(
                        child: _OffersCarousel(
                            offers: state.data.vehicleOffers, lang: lang),
                      ),
                    ],
                    if (state.data.maintenanceOffers.isNotEmpty) ...[
                      SectionHeader(title: t.ghMaintOffers),
                      KeepAliveSection(
                        child: _OffersCarousel(
                            offers: state.data.maintenanceOffers,
                            lang: lang),
                      ),
                    ],
                    SectionHeader(title: t.ghServices),
                    _ServicesGrid(lang: lang),
                    _LoginPrompt(lang: lang),
                  ],
                ),
              ),
          }),
        ),
      ],
    );
  }
}

/* ───────────────────────────── Hero ───────────────────────────── */

final class _Hero extends StatelessWidget {
  const _Hero({required this.data, required this.lang});

  final GuestHome data;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final slide = data.hero.isEmpty ? null : data.hero.first;
    final title = slide?.title(lang) ?? '';
    final subtitle = slide?.subtitle(lang) ?? '';
    // The raw slide URL: AppMedia sanitises / optimises it once.
    final image = cleanMediaUrl(
      slide?.mediaType == 'image' ? slide?.mediaUrl : null,
    );

    // Mockup: a white offer card — the car on a light stage on top, the
    // headline under it, then a primary + an outlined action side by side.
    final btnText =
        TextStyle(
            fontFamily: kAppFontFamily,
            fontSize: context.rf(TypeScale.body),
            fontWeight: FontWeight.w700);
    final btnShape =
        RoundedRectangleBorder(borderRadius: Corners.media);
    return Padding(
      padding: EdgeInsets.fromLTRB(
          context.rs(16), context.rs(12), context.rs(16), 0),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: softCardDecoration(context, radius: 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: context.rs(170),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: photoStageGradient(context),
                ),
                child: image == null
                    ? (data.categories.isEmpty
                        ? const SizedBox.shrink()
                        : Padding(
                            padding: EdgeInsets.all(context.rs(16)),
                            child: AppMedia(kind: MediaKind.carCard, url: data.categories.first.image(lang), decodeWidth: 320),
                          ))
                    : AppMedia(kind: MediaKind.backdrop, url: image),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                  context.rs(16), context.rs(14), context.rs(16), context.rs(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title.isEmpty ? t.ghHeroTitle : title,
                    style: TextStyle(
                        fontSize: context.rf(18),
                        fontWeight: FontWeight.w800,
                        height: 1.25),
                  ),
                  SizedBox(height: context.rs(4)),
                  Text(
                    subtitle.isEmpty
                        ? t.ghHeroSubtitle(
                            // The active brand only (owner #13).
                            context.select(
                                      (ThemeCubit c) => c.state.brandKey,
                                    ) ==
                                    'lexus'
                                ? t.brandLexus
                                : t.brandToyota,
                          )
                        : subtitle,
                    style: TextStyle(
                        fontSize: context.rf(12.5),
                        color: scheme.onSurfaceVariant),
                  ),
                  SizedBox(height: context.rs(14)),
                  // Owner 11-02: side by side while both labels fit one
                  // line, else stacked (the shared ActionPair rule).
                  ActionPair(
                    primaryLabel: t.ghBrowseCars,
                    secondaryLabel: t.ghCalcFinance,
                    labelStyle: btnText,
                    hPadding: 24,
                    gap: context.rs(10),
                    primaryStart: true,
                    primary: FilledButton(
                      style: FilledButton.styleFrom(
                          minimumSize: Size.fromHeight(context.rs(50)),
                          shape: btnShape,
                          textStyle: btnText),
                      onPressed: () => context.push(Routes.models),
                      child: Text(t.ghBrowseCars, textAlign: TextAlign.center),
                    ),
                    secondary: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          minimumSize: Size.fromHeight(context.rs(50)),
                          shape: btnShape,
                          foregroundColor: scheme.onSurface,
                          side: BorderSide(color: scheme.outlineVariant),
                          textStyle: btnText),
                      onPressed: () => showFinanceCalcSheet(context),
                      child: Text(t.ghCalcFinance, textAlign: TextAlign.center),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 300.ms);
  }
}

/* ─────────────────────────── Quick actions ─────────────────────────── */

final class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.lang});

  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;

    final actions = <(Object, String, VoidCallback)>[
      // Booking needs an account — benefit prompt, not a hard wall.
      // Mockup order: cars · offers · book service · parts.
      (const BrandMarkIcon(), t.storeSvcCars,
          () => context.push(Routes.models)),
      (HjGlyph.offer, t.offersTitle,
          () => context.push(Routes.offers)),
      (HjGlyph.calendar, t.ghBookMaintenance,
          () => showLoginPrompt(context)),
      (HjGlyph.parts, t.storeSvcParts,
          () => context.push(Routes.parts)),
    ];

    return Padding(
      padding: EdgeInsets.fromLTRB(context.rs(16), context.rs(16), context.rs(16), 0),
      child: Row(
        children: [
          for (final (icon, label, onTap) in actions)
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: context.rs(4)),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: Corners.tile,
                  child: InkWell(
                    onTap: onTap,
                    borderRadius: Corners.tile,
                    // Mockup `.qa`: white tile, ≥84 tall, ink (not brand)
                    // icon over a bold 13pt label.
                    child: Container(
                      constraints: BoxConstraints(minHeight: context.rs(84)),
                      padding: EdgeInsets.symmetric(
                          vertical: context.rs(12), horizontal: context.rs(4)),
                      decoration: softCardDecoration(context, radius: 16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          iconGlyph(icon, size: 26, color: scheme.onSurface),
                          SizedBox(height: context.rs(6)),
                          Text(
                            label,
                            textAlign: TextAlign.center,
                            maxLines: context.lines(1),
                            overflow: context.clip,
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.label),
                              fontWeight: FontWeight.w700,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/* ─────────────────────── Ready to buy online ─────────────────────── */

/// Mockup «جاهزة للشراء أونلاين»: white cards (car on a light stage, name,
/// "from" price) in a horizontal rail + "عرض الكل" to the online store.
/// Same source as the store's "اشترِ أونلاين" rail (OnlineStoreRepository);
/// hidden when the catalog is empty or fails.
final class _OnlineRail extends StatefulWidget {
  const _OnlineRail();

  @override
  State<_OnlineRail> createState() => _OnlineRailState();
}

final class _OnlineRailState extends State<_OnlineRail> {
  late final Future<List<OnlineVehicle>> _future =
      OnlineStoreRepository(sl<ApiClient>()).vehicles();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final brandKey = context.select((ThemeCubit c) => c.state.brandKey);

    return FutureBuilder<List<OnlineVehicle>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return Padding(
            padding: EdgeInsets.only(top: context.rs(20)),
            child: SkeletonRail(
                height: context.rs(158), itemWidth: context.rs(170)),
          );
        }
        final all = snap.data ?? const <OnlineVehicle>[];
        final needle = brandKey == 'lexus' ? 'lexus' : 'toyota';
        var items = all
            .where((v) => (v.brandEn ?? '').toLowerCase().contains(needle))
            .toList();
        if (items.isEmpty) items = all;
        if (items.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(
              title: t.ghReadyOnline,
              actionLabel: t.homeViewAll,
              onAction: () => context.push(Routes.onlineStore),
            ),
            CardRail(
              height: context.rs(158),
              itemWidth: context.rs(170),
              itemCount: items.length,
              itemBuilder: (context, i) {
                final v = items[i];
                return RepaintBoundary(
                  child: Pressable(
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: Corners.card,
                      child: InkWell(
                        borderRadius: Corners.card,
                        onTap: () => openCarSheet(context, v),
                        child: Ink(
                          decoration: softCardDecoration(context, radius: 20),
                          padding: EdgeInsets.all(context.rs(10)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Container(
                                  width: double.infinity,
                                  padding: EdgeInsets.all(context.rs(8)),
                                  decoration: BoxDecoration(
                                    borderRadius: Corners.media,
                                    gradient: photoStageGradient(context),
                                  ),
                                  child: AppMedia(kind: MediaKind.carCard, url: v.image, decodeWidth: 170),
                                ),
                              ),
                              SizedBox(height: context.rs(6)),
                              Text(
                                '${v.name(lang)} ${v.year ?? ''}'.trim(),
                                maxLines: context.lines(1),
                                overflow: context.clip,
                                style: TextStyle(
                                    fontSize: context.rf(TypeScale.label),
                                    fontWeight: FontWeight.w700),
                              ),
                              SizedBox(height: context.rs(2)),
                              PriceText(
                                price: onlineUnitPrice(v),
                                currency: t.currency,
                                contactForPrice: t.homeContactForPrice,
                                fontSize: context.rf(11.5),
                                color: scheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                )
                    // Staggered entrance (fadeIn + slideY .2, 80 ms apart).
                    .staggerIn(i);
              },
            ),
          ],
        );
      },
    );
  }
}

/* ───────────────────────── Category cards ───────────────────────── */

final class _CategoryRail extends StatelessWidget {
  const _CategoryRail({required this.categories, required this.lang});

  final List<VehicleCategory> categories;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return CardRail(
      height: context.rs(150),
      itemWidth: context.rs(170),
      itemCount: categories.length,
      itemBuilder: (context, i) {
        final c = categories[i];
        // Flat tinted panel — no shadow, no border. RepaintBoundary +
        // press-scale feedback keep the rail cheap and lively.
        return RepaintBoundary(
          child: Pressable(
            child: Material(
              color: Colors.transparent,
              borderRadius: Corners.card,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () =>
                    context.push('${Routes.models}?category=${c.descEn ?? ''}'),
                child: Ink(
                  // White washed with the brand color (brand-tinted dark
                  // panel in dark mode) — flat, no shadow.
                  decoration: BoxDecoration(
                    borderRadius: Corners.card,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: stageColors(context),
                    ),
                  ),
                  padding: EdgeInsets.all(context.rs(12)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Center(
                          child: AppMedia(kind: MediaKind.carCard, url: c.image(lang), decodeWidth: 170),
                        ),
                      ),
                      SizedBox(height: context.rs(6)),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  c.name(lang),
                                  maxLines: context.lines(1),
                                  overflow: context.clip,
                                  style: TextStyle(
                                      fontSize: context.rf(13.5),
                                      fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  t.ghCarsCount(c.carsCount),
                                  style: TextStyle(
                                    fontSize: context.rf(10.5),
                                    color: scheme.onSurface
                                        .withValues(alpha: 0.55),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Brand arrow roundel, like the models cards.
                          Container(
                            width: context.rs(28),
                            height: context.rs(28),
                            decoration: BoxDecoration(
                              color: scheme.primary.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Directionality.of(context) == TextDirection.rtl
                                  ? Icons.north_west_rounded
                                  : Icons.north_east_rounded,
                              size: 13,
                              color: scheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        )
            // Staggered entrance (fadeIn + slideY .2, 80 ms apart).
            .staggerIn(i);
      },
    );
  }
}

/* ─────────────────────── Offers carousel ─────────────────────── */

final class _OffersCarousel extends StatelessWidget {
  const _OffersCarousel({required this.offers, required this.lang});

  final List<AppOffer> offers;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return CardRail(
      // MediaKind.offerCover is 16:9 (the CMS artwork's shape) — the rail
      // grows by the image's extra height, the text block keeps its room.
      height: context.rs(226),
      itemWidth: context.rs(260),
      itemCount: offers.length,
      itemBuilder: (context, i) {
        final o = offers[i];
        final days = o.daysLeft;
        // Flat panel, inset rounded image, no border/shadow — one cheap
        // paint layer per card, isolated behind a RepaintBoundary.
        return RepaintBoundary(
          child: Pressable(
            child: Material(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: Corners.card,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => showOfferDetailSheet(context, o.slug),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.all(context.rs(8)),
                      child: ClipRRect(
                        borderRadius: Corners.media,
                        child: Stack(
                          children: [
                            AppMedia(kind: MediaKind.offerCover, url: o.image(lang), decodeWidth: 260),
                            if (days != null)
                              PositionedDirectional(
                                top: 8,
                                end: 8,
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: context.rs(8),
                                      vertical: context.rs(4)),
                                  decoration: BoxDecoration(
                                    color:
                                        MediaInk.scrim.withValues(alpha: 0.5),
                                    borderRadius: Corners.pill,
                                  ),
                                  child: Text(
                                    t.homeDaysLeft(days),
                                    style: TextStyle(
                                        color: MediaInk.onMedia,
                                        fontSize: context.rf(9.5),
                                        fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(context.rs(12), 0,
                            context.rs(12), context.rs(12)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              o.title(lang),
                              maxLines: context.lines(2),
                              overflow: context.clip,
                              style: TextStyle(
                                  fontSize: context.rf(TypeScale.label),
                                  fontWeight: FontWeight.w700,
                                  height: 1.25),
                            ),
                            const Spacer(),
                            Text(
                              o.typeName(lang),
                              style: TextStyle(
                                fontSize: context.rf(10.5),
                                fontWeight: FontWeight.w700,
                                color: scheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        )
            // Staggered entrance (fadeIn + slideY .2, 80 ms apart).
            .staggerIn(i);
      },
    );
  }
}

/* ───────────────────────── Services grid ───────────────────────── */

final class _ServicesGrid extends StatelessWidget {
  const _ServicesGrid({required this.lang});

  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;

    final services = <(HjGlyph, String, VoidCallback)>[
      (HjGlyph.tool, t.ghSvcMaintenance, () => showLoginPrompt(context)),
      (HjGlyph.shieldCheck, t.ghSvcProtection,
          () => context.push(Routes.protection)),
      (HjGlyph.parts, t.ghSvcParts,
          () => context.push(Routes.parts)),
      (HjGlyph.bank, t.ghSvcFinance,
          () => context.push(Routes.finance)),
    ];

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.rs(16)),
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: context.rs(10),
        crossAxisSpacing: context.rs(10),
        childAspectRatio: 2.6,
        children: [
          for (final (icon, label, onTap) in services)
            Material(
              color: Colors.transparent,
              borderRadius: Corners.tile,
              child: InkWell(
                onTap: onTap,
                borderRadius: Corners.tile,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: context.rs(14)),
                  decoration: softCardDecoration(context, radius: 16),
                  child: Row(
                    children: [
                      Container(
                        width: context.rs(34),
                        height: context.rs(34),
                        decoration: BoxDecoration(
                          color: scheme.primary.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: HjGlyphIcon(
                            icon,
                            size: IconSizes.s,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                      SizedBox(width: context.rs(10)),
                      Expanded(
                        child: Text(
                          label,
                          maxLines: context.lines(2),
                          overflow: context.clip,
                          style: TextStyle(
                              fontSize: context.rf(TypeScale.small),
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/* ─────────────────────── Benefit login prompt ─────────────────────── */

final class _LoginPrompt extends StatelessWidget {
  const _LoginPrompt({required this.lang});

  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    // Mockup: one tappable white card — "sign up & add your car" title,
    // the benefits caption and a chevron — leading to sign-in.
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
          context.rs(16), context.rs(24), context.rs(16), 0),
      child: Semantics(
        button: true,
        child: Material(
          color: Colors.transparent,
          borderRadius: Corners.card,
          child: InkWell(
            borderRadius: Corners.card,
            onTap: () => context.go(Routes.signIn),
            child: Ink(
              padding: EdgeInsets.all(context.rs(16)),
              decoration: softCardDecoration(context, radius: 20),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.ghRegisterAddCar,
                          style: TextStyle(
                              fontSize: context.rf(TypeScale.subtitle),
                              fontWeight: FontWeight.w800),
                        ),
                        SizedBox(height: context.rs(4)),
                        Text(
                          t.ghRegisterAddCarSub,
                          style: TextStyle(
                              fontSize: context.rf(12.5),
                              height: 1.45,
                              color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: context.rs(12)),
                  // chevron_right mirrors automatically in RTL.
                  Icon(Icons.chevron_right_rounded,
                      size: IconSizes.l, color: scheme.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
