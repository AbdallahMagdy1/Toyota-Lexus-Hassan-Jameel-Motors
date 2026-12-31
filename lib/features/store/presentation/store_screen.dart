import '../../../shared/widgets/segment_style.dart';
import '../../guest_home/presentation/guest_home_view.dart'
    show showLoginPrompt;
import '../../usage/presentation/usage_more.dart' show GuestSeasonSlot;
import '../../../shared/widgets/sedan_illustration.dart' show ModelPhotoIcon;
import '../../../shared/layout/text_lines.dart';
import 'dart:async';
import 'dart:math' as math;
import '../../../core/utils/motion.dart';
import '../../../core/design/tokens.dart';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/connectivity_status.dart';
import '../../../core/theme/theme_factory.dart' show hairlineOf;
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import 'store_offline_gate.dart';
import 'store_search.dart';
import '../../../shared/layout/fold_layout.dart';
import '../../../shared/layout/fold_posture.dart';
import '../../../shared/navigation/shell_nav.dart';
import '../../../shared/widgets/app_header.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/card_text_scale.dart';
import '../../../shared/icons/hj_icons.dart';
import '../../../shared/widgets/hj_car_icon.dart';
import '../../../shared/widgets/keep_alive_section.dart';
import '../../../shared/motion/motion_tokens.dart';
import '../../../shared/motion/stagger_in.dart';
import '../../../shared/widgets/pressable.dart';
import '../../home/domain/home_models.dart';
import '../../home/data/home_repository.dart';
import '../../home/presentation/widgets/home_bits.dart';
import '../../offers/bloc/offers_cubit.dart';
import '../../offers/data/offers_repository.dart';
import 'store_offer_banner.dart';
import '../../online_store/data/online_store_repository.dart';
import '../../online_store/presentation/car_sheet.dart' show openCarSheet;
import '../../online_store/presentation/online_store_screen.dart'
    show StoreCarBadge;
import '../../../core/config/feature_switches.dart';
import '../../../shared/motion/car_hero.dart';
import '../../parts/data/parts_repository.dart';
import '../../parts/domain/parts_models.dart';
import '../../parts/presentation/parts_screen.dart' show showPartDetailSheet;
import '../../protection/bloc/protection_cubit.dart';
import '../../protection/presentation/protection_screen.dart'
    show protCarKey, protSelectCar;
import '../../protection/data/protection_repository.dart';
import '../../protection/domain/protection_models.dart' show ProtectionPackage;
import '../../protection/presentation/protection_detail_sheet.dart';
import '../../protection/presentation/protection_packages_view.dart'
    show
        PackageFacts,
        compareByPriceUnpricedLast,
        coverageLabel,
        hasCoverage,
        isTintService,
        protectionLevelsOf,
        protectsCar;
import '../../protection/presentation/tint_screen.dart' show TintScreen;
import '../../protection/presentation/widgets/top_down_car.dart'
    show CarShape, TopDownCar, shapesForZones;
import '../../settings/bloc/locale_cubit.dart';
import '../../settings/bloc/theme_cubit.dart';
import '../../used_cars/used_cars_models.dart';
import '../../used_cars/used_cars_repository.dart';
import '../../vehicles/presentation/model_sheet.dart' show openModelSheet;
import '../../vehicles/presentation/widgets/car_card.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../../core/utils/car_name_join.dart';
import '../../account/domain/account_models.dart';
import '../../account/data/account_repository.dart';
import '../../account/bloc/active_car_cubit.dart';
import '../../../core/brand/brand_scope.dart' show brandOfText, fitsBrand;
import '../../../shared/widgets/brand_logo.dart';
import '../../maintenance_hub/presentation/maintenance_hub_screen.dart'
    show openMaintenanceBooking;
import '../../../shared/widgets/app_media.dart';
import '../../../shared/remote/remote_slots.dart' show RemoteScreenTop;

/// المتجر — the storefront hub: online-store cars hero slider, then the
/// protection & shading packages, then the maintenance/vehicle offers.
/// Lives on the bottom navigation (replaces the favorites tab).
final class StoreScreen extends StatelessWidget {
  const StoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return BlocProvider(
      create: (_) => OffersCubit(OffersRepository(sl<ApiClient>())),
      // No fling-to-switch-tabs (owner decision): tabs switch from the
      // tab bar only.
      child: Column(
        children: [
          // Fold_Store: the header (logos, bell, cart) tops the end pane.
          // Book posture (Duo_Half_Book_Store): the header tops the start
          // pane instead (nothing crosses the crease).
          if (!isFoldOpen(context) && !FoldPosture.of(context).isBook)
            // iPad_Portrait_Store: logos, branches and bell on the page (no
            // bar fill, no cart); phones keep the cart in the bar.
            appLayoutOf(context) == AppLayout.tabletPortrait
                ? const AppHeader(showMenu: false, flat: true)
                // State_Error: offline, the bar keeps location + bell only
                // (the cart can't load).
                : ValueListenableBuilder<bool>(
                    valueListenable: ConnectivityStatus.instance.offline,
                    builder: (_, offline, _) =>
                        AppHeader(showMenu: false, showCart: !offline),
                  ),
          // Remote config: the notice line and the store's popups (a
          // zero-size box when none applies).
          const RemoteScreenTop(
            screen: 'store',
            seasonal: false,
            padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                // One layout per window (fold_layout.dart AppLayout):
                // iPad with a rail / sidebar → two columns (iPad_Store);
                // unfolded flat fold → two panes at the hinge (Fold_Store);
                // iPad portrait → one wide column; phones (portrait and
                // landscape, and a half-open fold's pane) → the phone store.
                final layout = appLayoutOf(context);
                // Half-folded book (Duo_Half_Book_Store): the Fold_Store
                // split, one pane each side of the crease.
                final book = FoldPosture.of(context);
                final twoCol =
                    layout.hasSideNav && box.maxWidth >= 860 && !book.isBook;
                final foldSplit =
                    !twoCol && (isFoldOpen(context) || book.isBook);
                final wideTop = box.maxWidth >= 700 && !foldSplit;
                // iPad_Portrait_Store (beside the rail): title + round cart on
                // one row, the search on its own full-width row.
                final portraitTop =
                    wideTop && layout == AppLayout.tabletPortrait;
                final scheme = Theme.of(context).colorScheme;
                // Phone (Store board): 30 pt title, 12 pt caption, 2 pt apart.
                final phone = !twoCol && !foldSplit && !wideTop;
                // Duo boards (cover / inner column) keep the phone sizes but
                // the iPad copy: «سيارات، قطع، حماية، صيانة، وتمويل».
                final duoNav =
                    ShellNav.kindOf(context) == ShellNavKind.column ||
                    (ShellNav.besideCompactNav(context) && box.maxWidth >= 520);
                final phoneCopy = phone && !duoNav;
                // Beside compact navigation (rail / Duo inner column) the
                // header bar is gone: the cart closes the title row
                // (Duo_Inner_Store).
                // Duo_Half_Book_Store: the same title row in the start pane
                // (no logos bar there).
                final cartInTitle =
                    (ShellNav.besideCompactNav(context) && !portraitTop) ||
                    book.isBook;
                final headingText = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.storeTitle,
                      style: TextStyle(
                        fontSize: context.rf(phone ? 30 : 28),
                        fontWeight: phone ? FontWeight.w700 : FontWeight.w800,
                        height: phone ? 1.15 : 1.1,
                      ),
                    ),
                    // The generic subtitle shows beside side navigation only
                    // (same rule as the section subtitles; phone ≤ 2 screens).
                    if (_storeSubs(context)) ...[
                      SizedBox(height: context.rs(phone ? 2 : 4)),
                      // iPad / fold boards use the longer line.
                      Text(
                        phoneCopy ? t.storeSub : t.storeSubWide,
                        style: TextStyle(
                          fontSize: context.rf(phone ? 12 : 13),
                          height: phone ? 1.5 : null,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                );
                final heading = cartInTitle
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: headingText),
                          const RoundCartButton(),
                        ],
                      )
                    : headingText;
                // Mockup: one search for cars, parts and packages (outlined
                // pill).
                final search = Material(
                  color: scheme.surface,
                  shape: StadiumBorder(
                    side: BorderSide(
                      // Every board: a visible 1px line.
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
                    ),
                  ),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () =>
                        openStoreSearch(context, services: storeServices(t)),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: phone ? 46 : 44),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: context.rs(16),
                          vertical: context.rs(phone ? 11 : 12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.search_rounded,
                              size: phone ? 18 : 20,
                              color: scheme.onSurfaceVariant,
                            ),
                            SizedBox(width: context.rs(phone ? 8 : 10)),
                            Flexible(
                              child: Text(
                                phoneCopy
                                    ? t.storeSearchHint
                                    : t.storeSearchHintWide,
                                maxLines: context.lines(1),
                                overflow: context.clip,
                                style: TextStyle(
                                  fontSize: context.rf(
                                    phone ? TypeScale.bodyLarge : 14,
                                  ),
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
                final title = Padding(
                  padding: phone
                      ? EdgeInsets.fromLTRB(
                          context.rs(16),
                          // Duo_Inner_Store: the page starts at the window
                          // top (the app column holds the status); the
                          // title row sits 22 + 3 down.
                          ShellNav.appColumnOf(context) ? context.rs(25) : 0,
                          context.rs(16),
                          context.rs(14),
                        )
                      : portraitTop
                      ? EdgeInsets.fromLTRB(
                          context.rs(16),
                          context.rs(14),
                          context.rs(16),
                          context.rs(20),
                        )
                      : EdgeInsets.fromLTRB(
                          context.rs(20),
                          context.rs(4),
                          context.rs(20),
                          context.rs(16),
                        ),
                  // iPad: title at the start, search at the end of one row.
                  child: portraitTop
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: heading),
                                const RoundCartButton(),
                              ],
                            ),
                            SizedBox(height: context.rs(20)),
                            search,
                          ],
                        )
                      : wideTop
                      ? Row(
                          children: [
                            Expanded(child: heading),
                            SizedBox(width: context.rs(16)),
                            SizedBox(width: 340, child: search),
                            // Duo_Land_Store: no rail brand mark — the cart and
                            // the logos close the title row.
                            if (ShellNav.kindOf(context) ==
                                ShellNavKind.column) ...[
                              const SizedBox(width: 12),
                              const RoundCartButton(),
                              const DuoLogosRow(
                                padding: EdgeInsetsDirectional.only(start: 12),
                              ),
                            ],
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            heading,
                            SizedBox(height: context.rs(phone ? 22 : 14)),
                            search,
                          ],
                        ),
                );
                // Owner (17:09): every size shows the phone's «السيارات»
                // section — the أونلاين · n / كل الموديلات / المستعملة
                // segment over the cards (iPad / Fold / Duo too). With no
                // online cars the segment stays, over an empty state.
                const online = [KeepAliveSection(child: StoreCarsSection())];
                final protection = [
                  SectionHeader(
                    title: t.ghSvcProtection,
                    // Duo boards (beside a rail): the short «تركيب في الفرع
                    // بموعد» too.
                    subtitle: !_storeSubs(context)
                        ? null
                        : wideTop ||
                              foldSplit ||
                              ShellNav.kindOf(context) != ShellNavKind.bottomBar
                        ? t.storeProtectionSub
                        : t.storeProtectionSubLong,
                    actionLabel: t.homeViewAll,
                    onAction: () => context.push(Routes.protection),
                  ),
                  // Every size (phone, Duo, Fold pane, iPad): one
                  // scrollable rail, the next card peeking; nothing dropped.
                  const KeepAliveSection(child: _StorePackages()),
                ];
                // iPad_Portrait_Store: «قطع الغيار لسيارتك · مطابقة لكامري
                // 2024» when the user has an active car.
                final lang = context.watch<LocaleCubit>().state.languageCode;
                final fitCar = layout == AppLayout.tabletPortrait || book.isBook
                    ? _activeStoreCar(context)
                    : null;
                final parts = [
                  SectionHeader(
                    title: fitCar != null ? t.storePartsForCar : t.ghSpareParts,
                    subtitle: fitCar != null
                        ? t.storePartsFitsCar(
                            joinableCarName(fitCar.carTitle(lang), lang),
                          )
                        : wideTop || foldSplit
                        ? t.storePartsSub
                        : _storeSubs(context)
                        ? t.storePartsSubFit
                        : null,
                    actionLabel: t.homeViewAll,
                    onAction: () => context.push(Routes.parts),
                  ),
                  KeepAliveSection(
                    child: _StoreParts(
                      wide: wideTop || foldSplit,
                      horizontal: !twoCol && !foldSplit,
                    ),
                  ),
                ];
                // The offers banner (Store_Window): under the search, or at
                // the top of the start pane / first column on wide layouts.
                const offers = KeepAliveSection(child: StoreOfferBanner());
                // iPad / unfolded (mockup): services in one row of eight, then
                // cars + protection beside a parts & offers column.
                if (twoCol) {
                  return ListView(
                    padding: EdgeInsets.only(bottom: context.rs(40)),
                    children: [
                      title,
                      const KeepAliveSection(child: _StoreServices()),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Boards iPad_Store / Duo_Land: 16 pt under
                                // the services card; the cars header's own
                                // 13 pt top is the gap under the dots (the
                                // board's 14), so no bottom padding here.
                                KeepAliveSection(
                                  child: StoreOfferBanner(
                                    padding: EdgeInsets.fromLTRB(
                                      context.rs(16),
                                      Space.l,
                                      context.rs(16),
                                      0,
                                    ),
                                  ),
                                ),
                                ...online,
                                ...protection,
                              ],
                            ),
                          ),
                          // iPad_Store: the parts column is 300 wide (+16
                          // padding each side) beside the cars & protection.
                          SizedBox(
                            width: 332,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              // Duo_Land_Store (side column): the parts
                              // column ends after the parts rows.
                              children: [...parts],
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                }
                if (foldSplit && book.isBook) {
                  final top = MediaQuery.paddingOf(context).top;
                  return BookPanes(
                    crease: book.crease!,
                    // Duo_Half_Book_Store: title row (cart at its end), the
                    // search, services, cars and the store offer; no logos.
                    start: ListView(
                      padding: EdgeInsets.only(
                        top: top + 8,
                        bottom: context.rs(24),
                      ),
                      children: [
                        title,
                        // Duo_Half_Book_Store: no offers banner (board).
                        const KeepAliveSection(
                          child: _StoreServices(pills: true),
                        ),
                        ...online,
                      ],
                    ),
                    end: ListView(
                      padding: EdgeInsets.only(
                        top: top + 8,
                        bottom: context.rs(24),
                      ),
                      children: [...protection, ...parts],
                    ),
                  );
                }
                if (foldSplit) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: ListView(
                          padding: EdgeInsets.only(
                            top: isFoldOpen(context)
                                ? MediaQuery.paddingOf(context).top + 16
                                : 0,
                            bottom: ShellNav.barClearance(context),
                          ),
                          children: [
                            title,
                            offers,
                            const KeepAliveSection(child: _StoreServices()),
                            ...online,
                          ],
                        ),
                      ),
                      // Fold_Store: two equal panes, no hinge line.
                      Expanded(
                        child: Column(
                          children: [
                            // Fold_Store: only the dealer logo tops the end pane
                            // (the rail carries the bell and branches).
                            if (isFoldOpen(context))
                              SafeArea(
                                bottom: false,
                                child: const DealerLogoHeader(),
                              ),
                            Expanded(
                              child: ListView(
                                padding: EdgeInsets.only(
                                  bottom: context.rs(40),
                                ),
                                children: [...protection, ...parts],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }
                // iPad portrait (iPad_Portrait_Store): one wide column —
                // services card, cars, protection, then parts three across.
                if (portraitTop) {
                  return ListView(
                    // Board content spans x 24–698 of the 720 page.
                    padding: EdgeInsetsDirectional.fromSTEB(
                      6,
                      0,
                      8,
                      context.rs(40),
                    ),
                    children: [
                      title,
                      offers,
                      const KeepAliveSection(child: _StoreServices()),
                      ...online,
                      ...protection,
                      ...parts,
                    ],
                  );
                }
                // iPhone Duo (Duo_Inner_Store beside the compact rail ≥ 520
                // wide, Duo_Cover_Store with the navigation in the side
                // column): one column — services, cars, protection, the
                // store offer; no jump chips.
                final nav = ShellNav.kindOf(context);
                final innerNav =
                    ShellNav.besideCompactNav(context) && box.maxWidth >= 520;
                final coverNav = nav == ShellNavKind.column && !innerNav;
                if (coverNav || innerNav) {
                  return ListView(
                    padding: EdgeInsets.only(
                      bottom:
                          MediaQuery.paddingOf(context).bottom + context.rs(24),
                    ),
                    children: [
                      title,
                      offers,
                      KeepAliveSection(child: _StoreServices(pills: coverNav)),
                      ...online,
                      ...protection,
                    ],
                  );
                }
                // Phone (v49): each destination once — jump chips under the
                // search scroll to the four sections in this page.
                // State_Error: offline banner / page over the phone store.
                return StoreOfflineGate(
                  child: _PhoneStore(
                    title: title,
                    protection: protection,
                    offers: offers,
                    parts: parts,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/* ───────────────────── Spare parts (featured rail) ───────────────────── */

final class _StoreParts extends StatefulWidget {
  const _StoreParts({this.wide = false, this.horizontal = false});

  /// iPad portrait / unfolded (mockup): the three part cards in one row.
  final bool horizontal;

  /// iPad layout (mockup): featured part rows instead of the phone's
  /// "my car / another car" links.
  final bool wide;

  @override
  State<_StoreParts> createState() => _StorePartsState();
}

final class _StorePartsState extends State<_StoreParts> {
  late final Future<PartsSearchResult> _future = PartsRepository(
    sl<ApiClient>(),
  ).search(pageSize: 3, inStockOnly: true);

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final stage = stageColors(context);

    Widget row({
      required Widget lead,
      required String title,
      required Widget sub,
      required VoidCallback onTap,
    }) {
      return Semantics(
        container: true,
        button: true,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: context.rs(14),
                vertical: context.rs(10),
              ),
              child: Row(
                children: [
                  lead,
                  SizedBox(width: context.rs(12)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.body),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        sub,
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
      );
    }

    Widget pill(Object icon) => Container(
      width: 56,
      height: 36,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.pill),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: stage,
        ),
      ),
      child: iconGlyph(icon, size: 20, color: scheme.onSurfaceVariant),
    );
    Widget flexItem(Widget w) => widget.horizontal ? Expanded(child: w) : w;
    TextStyle capStyle() => TextStyle(
      fontSize: context.rf(TypeScale.small),
      color: scheme.onSurfaceVariant,
    );

    return LayoutBuilder(
      builder: (context, box) {
        // Phone (mockup): a grouped card with "parts for my car" and
        // "another car?" — both open the parts catalogue.
        if (!widget.wide) {
          return Padding(
            padding: EdgeInsets.symmetric(horizontal: context.rs(16)),
            child: Material(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  row(
                    lead: pill(HjGlyph.parts),
                    title: t.storePartsMine,
                    sub: Text(t.storePartsMineSub, style: capStyle()),
                    onTap: () => context.push(Routes.parts),
                  ),
                  Divider(
                    height: 1,
                    indent: context.rs(14),
                    endIndent: context.rs(14),
                    color: scheme.outlineVariant,
                  ),
                  row(
                    lead: pill(HjGlyph.search),
                    title: t.storePartsOther,
                    sub: Text(t.storePartsOtherSub, style: capStyle()),
                    onTap: () => context.push(Routes.parts),
                  ),
                ],
              ),
            ),
          );
        }
        // iPad (mockup): three featured parts as separate white rows.
        return FutureBuilder<PartsSearchResult>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return Padding(
                padding: EdgeInsets.symmetric(horizontal: context.rs(16)),
                child: Shimmer(
                  child: Column(
                    children: [
                      for (var i = 0; i < 3; i++)
                        Padding(
                          padding: EdgeInsets.only(bottom: context.rs(14)),
                          child: SkeletonBox(
                            width: double.infinity,
                            height: context.rs(72),
                            radius: 18,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }
            final items = snap.data?.items ?? const <PartItem>[];
            if (items.isEmpty) {
              return AppEmptyState(
                icon: HjGlyph.parts,
                title: t.partsEmpty,
                compact: true,
              );
            }
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: context.rs(16)),
              child: Flex(
                direction: widget.horizontal ? Axis.horizontal : Axis.vertical,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Fold_Store shows two parts in its pane; iPad three.
                  for (final (k, p)
                      in items.take(isFoldOpen(context) ? 2 : 3).indexed)
                    flexItem(
                      Padding(
                        padding: widget.horizontal
                            ? EdgeInsetsDirectional.only(
                                start: k > 0 ? context.rs(12) : 0,
                              )
                            // Board: 14 between rows, none after the last.
                            : EdgeInsets.only(
                                bottom: k < (isFoldOpen(context) ? 2 : 3) - 1
                                    ? 14
                                    : 0,
                              ),
                        child: Material(
                          color: scheme.surface,
                          borderRadius: BorderRadius.circular(18),
                          clipBehavior: Clip.antiAlias,
                          child: Semantics(
                            container: true,
                            button: true,
                            child: InkWell(
                              onTap: () => showPartDetailSheet(
                                context,
                                part: p,
                                lang: lang,
                              ),
                              child: Padding(
                                // Board rows: 72 tall (48 icon + 12 + 12).
                                padding: EdgeInsets.symmetric(
                                  horizontal: context.rs(14),
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    // Board: the part's category as an icon on a
                                    // soft tile.
                                    Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: scheme.surfaceContainerHighest,
                                        borderRadius: BorderRadius.circular(
                                          Radii.media,
                                        ),
                                      ),
                                      child: Icon(
                                        storePartIcon(p.name('ar')),
                                        size: 22,
                                        color: scheme.onSurface,
                                      ),
                                    ),
                                    SizedBox(width: context.rs(12)),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            p.name(lang),
                                            maxLines: context.lines(2),
                                            overflow: context.clip,
                                            style: TextStyle(
                                              fontSize: context.rf(
                                                TypeScale.body,
                                              ),
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          PriceText(
                                            price:
                                                (p.salesPriceDiscount ?? 0) > 0
                                                ? p.salesPriceDiscount
                                                : p.salesPrice,
                                            currency: t.currency,
                                            contactForPrice:
                                                t.homeContactForPrice,
                                            fontSize: context.rf(
                                              TypeScale.label,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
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
      },
    );
  }
}

/* ─────────────── All HJ services (reference tile rail) ─────────────── */

final class _StoreServices extends StatelessWidget {
  const _StoreServices({this.pills = false});

  /// Duo_Cover_Store / Duo_Half_Book_Store: two per row, each a white
  /// pill card — icon box beside the label.
  final bool pills;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    // Every Hassan Jameel service, one tap away — the Quick Links panel
    // (first service = the filled brand tile, scroll bar under the row).
    // "Meet the models" leads the rail (both brands), ahead of maintenance.

    // Mockup: the eight main services as a 4×2 grid (first one filled in
    // the brand colour); "All" opens every service in a sheet.
    final scheme = Theme.of(context).colorScheme;
    // Mockup: phone = 4×2 (buy online first, filled); iPad = one row of
    // eight (cars first, "all models" last). Labels follow each board.
    // v49: the four store destinations, once each (iPad / unfolded card).
    final top = [
      // Boards: the Tabler line glyphs (lib/shared/icons/hj_icons.dart).
      (HjGlyph.store, t.storeSvcCars, Routes.onlineStore),
      (HjGlyph.tool, t.storeSvcMaintenance, Routes.maintenance),
      (HjGlyph.shieldCheck, t.ghSvcProtection, Routes.protection),
      (HjGlyph.parts, t.storeSvcParts, Routes.parts),
    ];
    Widget tile(Object icon, String label, VoidCallback onTap, bool primary) {
      return Pressable(
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: context.rs(60),
                height: context.rs(60),
                // Centre the glyph: without it the custom car glyph is
                // stretched to the whole 60pt tile (Icon glyphs centre
                // themselves; HjCarIcon paints its full box).
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: primary
                      ? scheme.primary
                      : scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(Radii.card),
                ),
                child: iconGlyph(
                  icon,
                  size: context.rs(26),
                  color: primary ? scheme.onPrimary : scheme.onSurface,
                ),
              ),
              SizedBox(height: context.rs(8)),
              // Fold_Store: a label wider than its cell wraps to 2 lines
              // inside it (bleeding into the gap made «الحماية والتظليل»
              // touch «قطع الغيار»).
              _BleedLabel(
                bleed: 0,
                child: Text(
                  label,
                  maxLines: context.lines(2),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.rs(16)),
      // First appearance staggers in; rebuilds don't replay it.
      child: StaggerScope(
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= 700;
            final tiles = [
              for (final (i, (icon, label, route)) in top.indexed)
                StaggerIn(
                  index: i,
                  child: tile(icon, label, () => context.push(route), i == 0),
                ),
            ];
            // Large text: two per row when a label's word would not keep
            // the reader's size in a quarter (2× in a fold pane overlapped
            // «السيارات» and «الصيانة»).
            final widest = top
                .map((e) => widestWordWidth(context, e.$2, TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    fontWeight: FontWeight.w700)))
                .reduce(math.max);
            final perRow =
                context.largeText && widest + 4 > box.maxWidth / 4 ? 2 : 4;
            final grid = Column(
              children: [
                for (var r = 0; r < tiles.length; r += perRow) ...[
                  if (r > 0) SizedBox(height: context.rs(16)),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final w in tiles.skip(r).take(perRow))
                        Expanded(child: w),
                    ],
                  ),
                ],
              ],
            );
            if (pills) {
              Widget pill(int i) {
                final (icon, label, route) = top[i];
                return Expanded(
                  child: StaggerIn(
                    index: i,
                    child: Pressable(
                      child: Material(
                        color: scheme.surface,
                        borderRadius: BorderRadius.circular(18),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => context.push(route),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 58),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 9,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: i == 0
                                          ? scheme.primary
                                          : scheme.surfaceContainerHighest,
                                      borderRadius: BorderRadius.circular(
                                        Radii.control,
                                      ),
                                    ),
                                    child: iconGlyph(
                                      icon,
                                      size: 20,
                                      color: i == 0
                                          ? scheme.onPrimary
                                          : scheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      label,
                                      style: TextStyle(
                                        fontSize: context.rf(TypeScale.label),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }

              return Column(
                children: [
                  for (var r = 0; r < top.length; r += 2) ...[
                    if (r > 0) const SizedBox(height: 8),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          pill(r),
                          const SizedBox(width: 8),
                          pill(r + 1),
                        ],
                      ),
                    ),
                  ],
                ],
              );
            }
            // iPad / iPad portrait / a Duo inner page (≥ 500): the four tiles
            // sit in a white card.
            if (!wide && box.maxWidth < 500) return grid;
            return Container(
              padding: EdgeInsets.symmetric(vertical: context.rs(18)),
              decoration: softCardDecoration(context, radius: 22),
              child: grid,
            );
          },
        ),
      ),
    );
  }
}

/// Lays [child] out [bleed] px wider than the cell (centred, half on each
/// side) while the cell keeps its own width: a tile label may use the gap
/// between tiles before it wraps (Fold_Store «الحماية والتظليل»).
final class _BleedLabel extends SingleChildRenderObjectWidget {
  const _BleedLabel({required this.bleed, super.child});

  final double bleed;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderBleedLabel(bleed);

  @override
  void updateRenderObject(BuildContext context, _RenderBleedLabel r) =>
      r.bleed = bleed;
}

final class _RenderBleedLabel extends RenderShiftedBox {
  _RenderBleedLabel(this._bleed) : super(null);

  double _bleed;
  set bleed(double v) {
    if (v == _bleed) return;
    _bleed = v;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final c = child;
    if (c == null || !constraints.hasBoundedWidth) {
      c?.layout(constraints, parentUsesSize: true);
      size = constraints.constrain(c?.size ?? Size.zero);
      return;
    }
    final w = constraints.maxWidth;
    c.layout(
      BoxConstraints(maxWidth: w + _bleed, maxHeight: constraints.maxHeight),
      parentUsesSize: true,
    );
    size = constraints.constrain(Size(w, c.size.height));
    (c.parentData! as BoxParentData).offset = Offset(
      (size.width - c.size.width) / 2,
      0,
    );
  }
}

/* ───────────────────── Cars section (every size) ───────────────────── */

/// The three tabs of the store's «السيارات» segment.
enum StoreCarsTab { online, models, used }

/// Owner rule (17:22): the cars segment opens on «كل الموديلات» while the
/// store shows fewer than three online cars (0, 1 or 2) and on «أونلاين»
/// from three. One rule for every size and both brands.
StoreCarsTab initialCarsTab(int onlineCount) =>
    onlineCount >= 3 ? StoreCarsTab.online : StoreCarsTab.models;

/// The online cars the store shows for [brandKey] — strict (owner: no
/// Toyota in Lexus): Lexus keeps Lexus rows only; Toyota keeps Toyota and
/// unbranded rows. None left → the section's empty state. Also the
/// «أونلاين · n» count.
List<OnlineVehicle> storeOnlineShown(List<OnlineVehicle> all, String brandKey) {
  final want = brandKey == 'lexus' ? 'lexus' : 'toyota';
  return all
      .where(
        (v) => fitsBrand(
          brandOfText(v.brandEn),
          want,
          keepUnknown: want == 'toyota',
        ),
      )
      .toList();
}

/// Cards across in the store cars row: 2 in a fold / Duo pane, 3 from
/// 520 wide, 4 from 900 (phones < 520 scroll a rail instead).
@visibleForTesting
int storeCarColumns(double width, {bool foldPane = false}) =>
    foldPane ? 2 : (width >= 900 ? 4 : 3);

/// Widest the store cars segment gets inside [width]: the full width up
/// to 720 (phones, Duo cover / inner pages, fold panes), then a readable
/// 520 anchored at the start.
@visibleForTesting
double storeSegmentMaxWidth(double width) =>
    width < 720 ? double.infinity : 520;

/// The muted line under a store car's name: «سيدان · 2025» (category
/// label and model year, each only when known).
String storeCarSubtitle(String? category, String? year) => [
  if ((category ?? '').trim().isNotEmpty) category!.trim(),
  if ((year ?? '').trim().isNotEmpty) year!.trim(),
].join(' · ');

/// السيارات: header + segmented control (أونلاين · n / كل الموديلات /
/// المستعملة) switching the cards under it in place. The same section on
/// every size (phone, Duo, Fold, iPad): wider windows keep the segment at a
/// readable width and lay the cards out in a row. It never vanishes: a tab
/// without cars shows an empty state under the segment.
final class StoreCarsSection extends StatefulWidget {
  const StoreCarsSection({
    super.key,
    this.future,
    this.modelsFuture,
    this.usedFuture,
  });

  /// Test seams (default: the online-store, home-feed and used-cars APIs
  /// the app already calls).
  final Future<List<OnlineVehicle>>? future;
  final Future<List<SliderVehicle>>? modelsFuture;
  final Future<List<UsedCarItem>>? usedFuture;

  @override
  State<StoreCarsSection> createState() => _StoreCarsState();
}

final class _StoreCarsState extends State<StoreCarsSection> {
  late final Future<List<OnlineVehicle>> _future =
      widget.future ?? OnlineStoreRepository(sl<ApiClient>()).vehicles();
  List<OnlineVehicle>? _online;

  /// The user's own pick; until then the tab follows [initialCarsTab].
  StoreCarsTab? _picked;

  // Loaded on first view of their tab, per brand.
  final _models = <String, Future<List<SliderVehicle>>>{};
  final _used = <String, Future<List<UsedCarItem>>>{};

  @override
  void initState() {
    super.initState();
    _future.then(
      (all) {
        if (mounted) setState(() => _online = all);
      },
      onError: (Object _) {
        if (mounted) setState(() => _online = const []);
      },
    );
  }

  Future<List<SliderVehicle>> _modelsFor(String brandKey) =>
      _models[brandKey] ??=
          widget.modelsFuture ??
          sl<HomeRepository>()
              .fetch(brandKey)
              .then((feed) => feed?.vehicles ?? const <SliderVehicle>[]);

  Future<List<UsedCarItem>> _usedFor(String brandKey) => _used[brandKey] ??=
      widget.usedFuture ??
      UsedCarsRepository(sl<ApiClient>())
          .list(brand: brandKey)
          // The store tab keeps its old "no used cars row" fallback; the
          // used-cars screen itself shows the error + retry.
          .catchError((Object _) => const <UsedCarItem>[]);

  void _pick(StoreCarsTab tab) => setState(() => _picked = tab);

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final brandKey = context.watch<ThemeCubit>().state.brandKey;
    final online = _online == null
        ? null
        : storeOnlineShown(_online!, brandKey);
    // Decided once the online list has loaded; a user pick always wins.
    final tab =
        _picked ?? (online == null ? null : initialCarsTab(online.length));

    final n = online?.length ?? 0;
    final Widget body = switch (tab) {
      null => const _StoreCarsSkeleton(),
      StoreCarsTab.online =>
        online!.isEmpty
            ? _NoStoreCars(
                title: t.storeNoOnlineCars,
                body: t.storeNoOnlineCarsBody,
                actionLabel: t.storeAllModels,
                onAction: () => _pick(StoreCarsTab.models),
              )
            : _OnlineCarsRow(items: online),
      StoreCarsTab.models => FutureBuilder<List<SliderVehicle>>(
        future: _modelsFor(brandKey),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const _StoreCarsSkeleton();
          }
          final list = snap.data ?? const <SliderVehicle>[];
          if (list.isEmpty) {
            return _NoStoreCars(
              title: t.storeNoModels,
              actionLabel: t.iaSegUsed,
              onAction: () => _pick(StoreCarsTab.used),
            );
          }
          return _ModelsRow(items: list);
        },
      ),
      StoreCarsTab.used => FutureBuilder<List<UsedCarItem>>(
        future: _usedFor(brandKey),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const _StoreCarsSkeleton();
          }
          final list = snap.data ?? const <UsedCarItem>[];
          if (list.isEmpty) {
            return _NoStoreCars(
              title: t.ucEmpty,
              actionLabel: t.storeAllModels,
              onAction: () => _pick(StoreCarsTab.models),
            );
          }
          return _UsedRow(items: list);
        },
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: t.storeSvcCars,
          subtitle: _storeSubs(context) ? t.iaStoreCarsSub : null,
          actionLabel: t.homeViewAll,
          // «عرض الكل» opens the catalogue of the tab in view.
          onAction: () => context.push(switch (tab) {
            StoreCarsTab.models => Routes.models,
            StoreCarsTab.used => Routes.usedCars,
            _ => Routes.onlineStore,
          }),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            context.rs(16),
            0,
            context.rs(16),
            context.rs(12),
          ),
          // Phone / Duo / fold pane: the segment spans the cards' width
          // (a 520 cap there left a dead strip at the end and read as
          // shifted in from the edge). Only wide windows keep a readable
          // ≤ 520 segment, anchored at the reading start.
          child: LayoutBuilder(
            builder: (context, box) => Align(
              alignment: AlignmentDirectional.centerStart,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: storeSegmentMaxWidth(box.maxWidth),
                ),
                // The shared segmented control (raised thumb + check +
                // bold, `selected`); one option per row when a label would
                // not keep one line in its third (2× text).
                child: SegmentTrack(
                  key: const ValueKey('store-cars-segment'),
                  labels: [
                    n > 0 ? t.iaSegOnlineCount(n) : t.iaSegOnline,
                    t.storeAllModels,
                    t.iaSegUsed,
                  ],
                  selected: switch (tab) {
                    StoreCarsTab.online => 0,
                    StoreCarsTab.models => 1,
                    StoreCarsTab.used => 2,
                    null => -1,
                  },
                  radius: BorderRadius.circular(Radii.thumb),
                  fontSize: context.rf(TypeScale.small),
                  hPadding: context.rs(6),
                  onSelected: (i) => _pick(StoreCarsTab.values[i]),
                ),
              ),
            ),
          ),
        ),
        AnimatedSwitcher(
          duration: context.reduceMotion
              ? Duration.zero
              : MotionTheme.of(context).base,
          child: KeyedSubtree(key: ValueKey(tab), child: body),
        ),
      ],
    );
  }
}

final class _StoreCarsSkeleton extends StatelessWidget {
  const _StoreCarsSkeleton();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // Phone: the rail's card shapes; wider windows one block.
      final rail = box.maxWidth < 520;
      return Shimmer(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: context.rs(16)),
          child: Row(
            children: [
              for (var i = 0; i < (rail ? 3 : 1); i++) ...[
                if (i > 0) SizedBox(width: context.rs(10)),
                SkeletonBox(
                  width: rail
                      ? storeCarCardWidth(context)
                      : box.maxWidth - context.rs(32),
                  height: context.rs(rail ? 186 : 170),
                  radius: 18,
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

/// Lays the cards of one tab out: a scrolling rail of 200-wide cards on a
/// phone; [storeCarColumns] equal cards (name and price on one row) in a
/// fold / Duo pane and on wider windows.
final class _StoreCarRail extends StatelessWidget {
  const _StoreCarRail({required this.count, required this.item});

  final int count;
  final Widget Function(BuildContext context, int i, bool inline) item;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // Fold_Store: two cards across the start pane, price inline.
      // Duo_* (beside a rail, < 520): the same two inline cards
      // (name and price on one row, no peeking third card).
      final foldPane =
          (isFoldOpen(context) ||
              ShellNav.kindOf(context) != ShellNavKind.bottomBar) &&
          box.maxWidth < 520;
      if (box.maxWidth >= 520 || foldPane) {
        // Large text: fewer, wider cards (≥ 200 each), so a car's name and
        // trim keep whole words instead of one word per line.
        final cols = storeCarColumns(box.maxWidth, foldPane: foldPane);
        final n = context.largeText
            ? ((box.maxWidth - context.rs(32)) / 200).floor().clamp(1, cols)
            : cols;
        // Owner R9: more cars than columns → a scrolling rail of the same
        // card width (every car reachable), never a clipped fixed set.
        if (count > n) {
          final gap = context.rs(12);
          final w = (box.maxWidth - context.rs(32) - gap * (n - 1)) / n;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: context.rs(16)),
            // CAR_CARD_SPEC: every card in the row has the tallest's height.
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < count; i++) ...[
                    if (i > 0) SizedBox(width: gap),
                    SizedBox(width: w, child: item(context, i, true)),
                  ],
                ],
              ),
            ),
          );
        }
        final shown = count < n ? count : n;
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: context.rs(16)),
          // CAR_CARD_SPEC: equal heights across the row.
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < n; i++) ...[
                  if (i > 0) SizedBox(width: context.rs(12)),
                  Expanded(
                    child: i < shown
                        ? item(context, i, true)
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        );
      }
      // Phone: a rail of compact cards, all one height (a car without a
      // price keeps the same card as its neighbours).
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: context.rs(16)),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < count; i++) ...[
                if (i > 0) SizedBox(width: context.rs(10)),
                SizedBox(
                  width: storeCarCardWidth(context),
                  child: item(context, i, false),
                ),
              ],
            ],
          ),
        ),
      );
    },
  ).animate().fadeIn(duration: MotionTheme.of(context).base);
}

/// The phone rail's car card width: about two cards across a phone (the
/// next one peeks, so the rail reads as scrollable) — big enough that the
/// car itself is the card.
double storeCarCardWidth(BuildContext context) => context.rs(196);

/// One light "stage" card: car on a soft grey stage, name + price under it
/// (phone: a compact surface card with a «يبدأ من» line; inline: price on
/// the name row).
final class _StoreCarTile extends StatelessWidget {
  const _StoreCarTile({
    required this.name,
    required this.image,
    required this.inline,
    required this.onTap,
    this.price,
    this.fromPrefix = true,
  });

  /// The used-cars rail tile (online cars and models use CarCard): no
  /// subtitle, badge or shared element.
  String get subtitle => '';

  final String name;
  final String? image;
  final bool inline;
  final VoidCallback onTap;

  /// Null hides the price.
  final double? price;
  final bool fromPrefix;
  String get badge => '';
  String? get heroTag => null;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    Widget img = AppMedia(
      kind: MediaKind.carCard,
      url: image,
      decodeWidth: 280,
    );
    if (heroTag != null) img = CarHero(tag: heroTag!, child: img);
    // Boards Store / iPad / Duo: «صيانة 3 سنوات» on the stage's top start
    // corner (FeatureFlags.storeCarBadges; off → no chip).
    final showBadge = FeatureSwitches.storeCarBadges && badge.isNotEmpty;
    final subText = subtitle.isEmpty
        ? null
        : Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: WordSafeText(
              subtitle,
              maxLines: context.lines(1),
              style: TextStyle(
                fontSize: context.rf(TypeScale.small),
                height: 1.4,
                color: scheme.onSurfaceVariant,
              ),
            ),
          );
    Widget stageBox({
      required double height,
      required double radius,
      required EdgeInsets padding,
    }) => Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: photoStageGradient(context),
      ),
      padding: padding,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: img),
          if (showBadge)
            PositionedDirectional(
              top: -6,
              start: -2,
              end: 0,
              child: Align(
                alignment: AlignmentDirectional.topStart,
                child: StoreCarBadge(text: badge),
              ),
            ),
        ],
      ),
    );

    if (!inline) {
      // Phone rail: a compact surface card — the car on its stage, the
      // name, then «يبدأ من ⃀ 129,900» in a quieter line.
      return Semantics(
        container: true,
        button: true,
        explicitChildNodes: true,
        child: Pressable(
          child: CardTextScale(
            child: Material(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: EdgeInsets.all(context.rs(6)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      stageBox(
                        height: context.rs(124),
                        radius: 14,
                        padding: EdgeInsets.fromLTRB(
                          context.rs(6),
                          context.rs(showBadge ? 22 : 10),
                          context.rs(6),
                          context.rs(6),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsetsDirectional.fromSTEB(
                          context.rs(6),
                          context.rs(10),
                          context.rs(6),
                          context.rs(6),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              container: true,
                              child: WordSafeText(
                                name,
                                maxLines: context.lines(1),
                                style: TextStyle(
                                  fontSize: context.rf(14.5),
                                  height: 1.3,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            ?subText,
                            if (price != null) ...[
                              SizedBox(height: context.rs(3)),
                              MergeSemantics(
                                child: Row(
                                  children: [
                                    if (fromPrefix)
                                      Text(
                                        '${t.homeFrom} ',
                                        style: TextStyle(
                                          fontSize: context.rf(11.5),
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment:
                                            AlignmentDirectional.centerStart,
                                        child: PriceText(
                                          price: price,
                                          currency: t.currency,
                                          contactForPrice:
                                              t.homeContactForPrice,
                                          fontSize: context.rf(TypeScale.label),
                                          color: scheme.onSurface,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Semantics(
      container: true,
      button: true,
      explicitChildNodes: true,
      child: Pressable(
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // iPad board: a 160-tall tile (132 stage + name row).
              // iPad_Portrait_Store: 120.
              stageBox(
                height: appLayoutOf(context) == AppLayout.tabletPortrait
                    ? 120
                    : 132,
                radius: 18,
                padding: EdgeInsets.fromLTRB(
                  context.rs(10),
                  context.rs(14),
                  context.rs(10),
                  context.rs(10),
                ),
              ),
              SizedBox(height: context.rs(8)),
              Row(
                children: [
                  Expanded(
                    child: WordSafeText(
                      name,
                      maxLines: context.lines(1),
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.body),
                        height: 1.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (price != null)
                    PriceText(
                      price: price,
                      currency: t.currency,
                      contactForPrice: t.homeContactForPrice,
                      fontSize: context.rf(13.5),
                      color: scheme.onSurface,
                    ),
                ],
              ),
              ?subText,
            ],
          ),
        ),
      ),
    );
  }
}

/// «أونلاين»: the online-store cars; taps open the car sheet.
final class _OnlineCarsRow extends StatelessWidget {
  const _OnlineCarsRow({required this.items});

  final List<OnlineVehicle> items;

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LocaleCubit>().state.languageCode;
    // MOTION_V49 #10: screen-scoped hero tags, unique per card.
    final tags = carHeroTags('store-cars', items.map((v) => v.slug));
    return _StoreCarRail(
      count: items.length,
      item: (context, i, inline) {
        final v = items[i];
        // The one car card (CarCard) — same as «كل الموديلات» and the
        // online grid; inline panes keep their column width.
        return CarCard(
          data: CarCardData.online(v, lang),
          heroTag: tags[i],
          fillHeight: true,
          // The storefront rail uses the models grid's wide, short stage
          // (board StoreModels) — the store page stays within 2 screens.
          stageAspect: 358 / 150,
          onTap: () => openCarSheet(context, v, heroTag: tags[i]),
        );
      },
    );
  }
}

/// «كل الموديلات»: the models catalogue (home feed); taps open the model
/// sheet.
final class _ModelsRow extends StatelessWidget {
  const _ModelsRow({required this.items});

  final List<SliderVehicle> items;

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final t = AppLocalizations.of(context);
    return _StoreCarRail(
      count: items.length,
      item: (context, i, inline) {
        final v = items[i];
        return CarCard(
          data: CarCardData.model(v, lang, t),
          heroTag: 'model-${v.slug}',
          fillHeight: true,
          // The storefront rail uses the models grid's wide, short stage
          // (board StoreModels) — the store page stays within 2 screens.
          stageAspect: 358 / 150,
          onTap: () => openModelSheet(context, v),
        );
      },
    );
  }
}

/// «المستعملة»: the used-cars feed; taps open that car in the used-cars
/// page (its sheet, by GUID).
final class _UsedRow extends StatelessWidget {
  const _UsedRow({required this.items});

  final List<UsedCarItem> items;

  @override
  Widget build(BuildContext context) => _StoreCarRail(
    count: items.length,
    item: (context, i, inline) {
      final c = items[i];
      return _StoreCarTile(
        name: [
          c.title(),
          if (c.carYear != null) '${c.carYear}',
        ].where((s) => s.isNotEmpty).join(' '),
        image: c.coverImage,
        inline: inline,
        price: c.price,
        fromPrefix: false,
        onTap: () => context.push(
          Uri(
            path: Routes.usedCars,
            queryParameters: {'guid': c.guid},
          ).toString(),
        ),
      );
    },
  );
}

/// A cars tab with nothing to show: a calm card instead of a gap (the
/// segment above stays), with a way to the next catalogue.
final class _NoStoreCars extends StatelessWidget {
  const _NoStoreCars({
    required this.title,
    required this.actionLabel,
    required this.onAction,
    this.body,
  });

  final String title;
  final String? body;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.rs(16),
        0,
        context.rs(16),
        context.rs(8),
      ),
      child: Semantics(
        container: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.rs(16),
              vertical: context.rs(18),
            ),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Icon(
                    Icons.search_off_rounded,
                    color: scheme.onSurfaceVariant,
                    size: 28,
                  ),
                ),
                SizedBox(width: context.rs(14)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: context.rf(14.5),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (body != null) ...[
                        SizedBox(height: context.rs(3)),
                        Text(
                          body!,
                          style: TextStyle(
                            fontSize: context.rf(12.5),
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(width: context.rs(8)),
                TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                  onPressed: onAction,
                  child: Text(actionLabel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/* ─────────────── Protection & shading packages rail ─────────────── */

final class _StorePackages extends StatelessWidget {
  const _StorePackages();

  @override
  Widget build(BuildContext context) {
    final brandDbId = context.select(
      (ThemeCubit c) => c.state.brandKey == 'lexus' ? '2' : '1',
    );
    return BlocProvider(
      // Recreate on brand switch so the catalog follows the theme.
      key: ValueKey('store-prot-$brandDbId'),
      create: (_) => ProtectionCubit(
        ProtectionRepository(sl<ApiClient>()),
        brandDbId: brandDbId,
      ),
      child: const _StorePackagesView(),
    );
  }
}

/// The store's «الحماية والتظليل» categories for other surfaces (home).
/// Owner rule: never hidden for lack of a car — [car] (the active garage
/// car) shows its own packages when it has any, else (or with no car) the
/// brand's general catalogue; the car is asked for at booking.
final class StoreProtectionPackages extends StatelessWidget {
  const StoreProtectionPackages({super.key, this.car});

  final GarageCar? car;

  @override
  Widget build(BuildContext context) {
    final brandDbId = context.select(
      (ThemeCubit c) => c.state.brandKey == 'lexus' ? '2' : '1',
    );
    final c = car;
    return BlocProvider(
      key: ValueKey('home-prot-$brandDbId-${c == null ? '' : protCarKey(c)}'),
      create: (_) {
        final cubit = ProtectionCubit(
          ProtectionRepository(sl<ApiClient>()),
          brandDbId: brandDbId,
        );
        if (c != null) {
          protSelectCar(cubit, c);
        } else {
          cubit.showCatalogue(accept: (r) => r.services.any(protectsCar));
        }
        return cubit;
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _StorePackagesView(),
          // General catalogue: «اختر سيارتك» for the car's own packages.
          Builder(
            builder: (context) {
              final generic = context.select(
                (ProtectionCubit c) => c.state.generic,
              );
              if (!generic) return const SizedBox.shrink();
              return Align(
                alignment: AlignmentDirectional.centerStart,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 8, top: 4),
                  child: TextButton.icon(
                    onPressed: () => context.push(Routes.protection),
                    icon: const HjCarIcon(size: 18),
                    label: Text(AppLocalizations.of(context).pkgPickCar),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Uses ProtectionCubit — the website's exact picker rules (brand scope,
/// year >= 2025, dedupe groups by name / models by productTypeID) — so the
/// dropdowns never repeat, and auto-selects the first group + model.
final class _StorePackagesView extends StatelessWidget {
  const _StorePackagesView();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final cubit = context.read<ProtectionCubit>();
    final state = context.watch<ProtectionCubit>().state;

    if (state.status == ProtectionStatus.loading) {
      return SkeletonRail(height: context.rs(268), itemWidth: context.rs(236));
    }
    if (state.status == ProtectionStatus.error || state.groups.isEmpty) {
      // Never a silent gap: the section says there's nothing to show.
      return AppEmptyState(
        icon: HjGlyph.shieldCheck,
        title: t.modelsNoData,
        compact: true,
      );
    }

    // Auto-select the first group/model whose catalogue has protection or
    // tint (Lexus ES, the first Lexus model, carries floor mats only).
    if (state.groupId == null && state.modelId == null && !state.generic) {
      // Guarded: extra rebuilds before the emit must not queue duplicate
      // selections, and a brand switch may have closed this cubit.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!cubit.isClosed &&
            cubit.state.groupId == null &&
            cubit.state.modelId == null) {
          cubit.autoSelect(accept: (r) => r.services.any(protectsCar));
        }
      });
    } else if (state.modelId == null) {
      final options = state.modelOptions();
      if (options.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!cubit.isClosed && cubit.state.modelId == null) {
            cubit.selectModel(options.first.id);
          }
        });
      }
    }

    final selectedModel = state.selectedModel;
    // «الحماية والتظليل»: only what protects or tints the car (rule:
    // protectsCar). Catalogue items that protect no part of it (floor
    // mats…) are not shown as protection packages.
    final all = state.result?.services ?? const <ProtectionPackage>[];
    final packages = all.where(protectsCar).toList();

    // Loading: the rail's skeleton (cards scroll on every size).
    if (state.servicesLoading) {
      return SkeletonRail(height: context.rs(150), itemWidth: context.rs(168));
    }
    if (packages.isEmpty) {
      return AppEmptyState(
        icon: HjGlyph.shieldCheck,
        title: t.modelsNoData,
        compact: true,
      );
    }
    // Owner: «الحماية والتظليل» is one horizontally scrollable rail on
    // every size (phone, Duo, Fold pane, iPad): the protection LEVELS
    // themselves, basic first ([protectionLevelsOf]), then «التظليل» and
    // «حماية PPF» («يبدأ من» their cheapest), then «عرض الكل». Nothing is
    // dropped for width: wide panes get wider cards, and the next card
    // always peeks. No new calls (same ProtectionCubit).
    final levels = protectionLevelsOf(packages);
    final tint = packages.where(isTintService).toList()
      ..sort(compareByPriceUnpricedLast);
    // A front film already shown as a level (untiered catalogue) is not
    // repeated under «حماية PPF».
    final ppf =
        packages.where((p) => isFrontPpf(p) && !levels.contains(p)).toList()
          ..sort(compareByPriceUnpricedLast);
    // General catalogue (no car / a car without packages): no sample model
    // is named, and booking goes through the protection page, which asks
    // for the car (year, then model) first.
    final vehicle = state.generic ? null : selectedModel?.name(lang);
    // The picked garage car's VIN (its car key, when that is a VIN): the
    // payment SP cannot create the order without one. A hand-picked model
    // has none - the payment step then asks for it.
    final key = (state.carKey ?? '').trim().toUpperCase();
    final vin = state.groupId == null && RegExp(r'^[A-Z0-9]{17}$').hasMatch(key)
        ? key
        : null;
    void detail(ProtectionPackage p) => state.generic
        ? context.push(Routes.protection)
        : showProtectionDetailSheet(
            context,
            package: p,
            vehicleLabel: vehicle,
            vin: vin,
          );
    final cats = <StoreProtCategory>[
      for (final p in levels) _levelCard(t, lang, p, () => detail(p)),
      if (tint.isNotEmpty)
        StoreProtCategory(
          lit: kProtCatGlassShapes,
          glassTint: true,
          title: t.storeProtCatTint,
          subtitle: t.storeProtCatTintSub,
          from: minPrice(tint),
          startsFrom: true,
          onTap: () =>
              Navigator.of(
                context,
                // Phone: the tint page over the tab bar (board Tint, its own
                // CTA); wide: inside the shell beside the side nav (iPad_Tint).
                rootNavigator: MediaQuery.sizeOf(context).width < 600,
              ).push(
                MaterialPageRoute<void>(
                  builder: (_) => TintScreen(
                    services: tint,
                    vehicleLabel: vehicle,
                    onBook: detail,
                  ),
                ),
              ),
        ),
      if (ppf.isNotEmpty)
        StoreProtCategory(
          lit: kProtCatPpfShapes,
          title: t.storeProtCatPpf,
          subtitle: t.storeProtCatPpfSub,
          from: minPrice(ppf),
          startsFrom: true,
          onTap: ppf.length == 1
              ? () => detail(ppf.single)
              : () => context.push(Routes.protection),
        ),
    ];
    if (cats.isEmpty) {
      return AppEmptyState(
        icon: HjGlyph.shieldCheck,
        title: t.modelsNoData,
        compact: true,
      );
    }

    return LayoutBuilder(
      builder: (context, box) {
        final pad = context.rs(16), gap = context.rs(10);
        final width = storeProtRailCardWidth(box.maxWidth, pad: pad, gap: gap);
        // AppScrollBehavior: mouse / trackpad drag scroll it too.
        return SingleChildScrollView(
          key: const ValueKey('store-prot-rail'),
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: pad),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final c in cats) ...[
                  SizedBox(
                    width: width,
                    child: StoreProtCategoryCard(category: c),
                  ),
                  SizedBox(width: gap),
                ],
                SizedBox(
                  width: math.max(132, width * 0.66),
                  child: StoreProtViewAllCard(
                    onTap: () => context.push(Routes.protection),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// One protection level on the rail: its name, what it covers and
  /// «يبدأ من» its price (or «تواصل لمعرفة السعر»).
  static StoreProtCategory _levelCard(
    AppLocalizations t,
    String lang,
    ProtectionPackage p,
    VoidCallback onTap,
  ) {
    final f = PackageFacts(p);
    final lit = shapesForZones(f.zones);
    final line = protectionShortLine(p.description(lang));
    return StoreProtCategory(
      lit: lit.isEmpty || f.fullBody ? kProtCatBodyShapes : lit,
      title: p.name(lang),
      subtitle: hasCoverage(f)
          ? coverageLabel(t, f)
          : line.isNotEmpty
          ? line
          : t.storeProtCatPackagesSub,
      from: p.price,
      startsFrom: true,
      onTap: onTap,
    );
  }
}

/// Width of one «الحماية والتظليل» rail card in a row [maxWidth] wide
/// ([pad] before the first card, [gap] between): the board's 200 pt on
/// phones, 216 from 520, 248 from 840 (iPad). When that would end the
/// window on (or just past) a card edge — under a fifth, or over 85%, of
/// the next card showing — the width closest to it that shows about half
/// the next card is used instead, so the rail always reads as scrollable.
double storeProtRailCardWidth(
  double maxWidth, {
  double pad = 16,
  double gap = 10,
}) {
  final target = maxWidth >= 840
      ? 248.0
      : maxWidth >= 520
      ? 216.0
      : 200.0;
  final room = maxWidth - pad;
  bool peeks(double w) {
    final slots = (room + gap) / (w + gap);
    final cut = slots - slots.floor();
    return slots >= 1 && cut >= 0.2 && cut <= 0.85;
  }

  if (peeks(target)) return target;
  var best = target;
  var bestDiff = double.infinity;
  final most = ((room + gap) / (168 + gap)).floor() + 1;
  for (var k = 1; k <= most; k++) {
    final w = ((room - gap * k) / (k + 0.5)).clamp(168.0, 320.0);
    final d = (w - target).abs();
    if (peeks(w) && d < bestDiff) {
      best = w;
      bestDiff = d;
    }
  }
  return best;
}

/// The cheapest positive price of [items], or null (the «من» line hides).
double? minPrice(Iterable<ProtectionPackage> items) {
  double? m;
  for (final p in items) {
    final v = p.price;
    if (v == null || v <= 0) continue;
    if (m == null || v < m) m = v;
  }
  return m;
}

/// Front paint-protection film: named PPF / front protection in the
/// catalogue (never a full-body tier or glass tint).
bool isFrontPpf(ProtectionPackage p) {
  if (isTintService(p)) return false;
  final n = '${p.nameAr ?? ''} ${p.nameEn ?? ''}'.toLowerCase();
  // «حماية الصدام و ربع الكبوت و ربع الرفرف»: the front-end film by its
  // parts (bumper + hood, never a full-body «كامل» package).
  final frontParts =
      n.contains('صدام') && n.contains('كبوت') && !n.contains('كامل');
  return frontParts ||
      n.contains('ppf') ||
      n.contains('أمامي') ||
      n.contains('الأمامية') ||
      n.contains('امامي') ||
      n.contains('front');
}

/// Car shapes each store category lights on its thumbnail (top view).
const Set<String> kProtCatBodyShapes = {
  CarShape.bumper,
  CarShape.hood,
  CarShape.mirrors,
  CarShape.handles,
  CarShape.sides,
  CarShape.wheels,
  CarShape.roof,
  CarShape.trunk,
};
const Set<String> kProtCatGlassShapes = {
  CarShape.wind,
  CarShape.swf,
  CarShape.swr,
  CarShape.rear,
};
const Set<String> kProtCatPpfShapes = {
  CarShape.bumper,
  CarShape.hood,
  CarShape.mirrors,
};

/// One «الحماية والتظليل» category on the store page.
final class StoreProtCategory {
  const StoreProtCategory({
    required this.lit,
    required this.title,
    required this.subtitle,
    required this.from,
    required this.onTap,
    this.glassTint = false,
    this.startsFrom = false,
  });

  /// Shapes lit on the top-view car ([CarShape]).
  final Set<String> lit;

  /// Store rail: «يبدأ من ⃀ X» over «شامل الضريبة», or «تواصل لمعرفة
  /// السعر» with no price (else the board's «من ⃀ X», hidden unpriced).
  final bool startsFrom;

  /// Lit glass drawn smoked (tint) instead of in the brand tone.
  final bool glassTint;
  final String title;
  final String subtitle;
  final double? from;
  final VoidCallback onTap;
}

/// Board category card (owner's v2 design): white, 20pt radius, hairline;
/// a light 96pt stage (radius 14) with the protection hero's top-view car
/// lying on its side (-90°), the zones this category covers lit; then the
/// bold title, the muted line and «من ⃀ 1,200».
final class StoreProtCategoryCard extends StatelessWidget {
  const StoreProtCategoryCard({super.key, required this.category});

  final StoreProtCategory category;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final c = category;
    return Semantics(
      container: true,
      button: true,
      child: Pressable(
        child: Material(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(Radii.card),
          child: InkWell(
            onTap: c.onTap,
            borderRadius: BorderRadius.circular(Radii.card),
            child: Container(
              // Board card (protthumb.py): 12pt padding.
              padding: EdgeInsets.all(context.rs(12)),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.card),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 96,
                    // Board `surface2` stage: the app's car stage tones.
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(Radii.media),
                      gradient: photoStageGradient(context),
                    ),
                    // Board: a 168pt car centred, clipped by the stage.
                    clipBehavior: Clip.antiAlias,
                    alignment: Alignment.center,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: RotatedBox(
                        // Front to the start of the stage, like the board.
                        quarterTurns: 3,
                        child: TopDownCar(
                          lit: c.lit,
                          height: 168,
                          glassTint: c.glassTint,
                          semanticLabel: c.title,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: context.rs(10)),
                  Text(
                    c.title,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.label),
                      height: 1.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  SizedBox(height: context.rs(2)),
                  Text(
                    c.subtitle,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.small),
                      height: 1.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if (c.startsFrom) ...[
                    const Spacer(),
                    SizedBox(height: context.rs(10)),
                    if ((c.from ?? 0) > 0) ...[
                      Row(
                        children: [
                          Text(
                            '${t.storeFrom} ',
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.small),
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          Flexible(
                            child: PriceText(
                              price: c.from!.roundToDouble(),
                              currency: t.currency,
                              contactForPrice: '',
                              fontSize: context.rf(TypeScale.bodyLarge),
                              color: scheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        t.storeProtVatIncluded,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.caption),
                          height: 1.4,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ] else
                      Text(
                        t.homeContactForPrice,
                        style: TextStyle(
                          fontSize: context.rf(12.5),
                          height: 1.4,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                  ] else if (c.from != null) ...[
                    const Spacer(),
                    SizedBox(height: context.rs(10)),
                    Row(
                      children: [
                        Text(
                          '${t.storeFromShort} ',
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        Flexible(
                          // Board: «من ⃀ 1,200» — whole riyals only.
                          child: PriceText(
                            price: c.from!.roundToDouble(),
                            currency: t.currency,
                            contactForPrice: '',
                            fontSize: context.rf(TypeScale.bodyLarge),
                            color: scheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Trailing «عرض الكل» card of the store's «الحماية والتظليل» rail: the
/// protection page (every level, the bundles and the add-ons). Same white,
/// 20pt-radius, hairline card as [StoreProtCategoryCard].
final class StoreProtViewAllCard extends StatelessWidget {
  const StoreProtViewAllCard({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      button: true,
      child: Pressable(
        child: Material(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(Radii.card),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(Radii.card),
            child: Container(
              padding: EdgeInsets.all(context.rs(12)),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.card),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: scheme.primary.withValues(alpha: 0.1),
                    ),
                    child: Icon(
                      // Mirrors in RTL (points to the rail's end).
                      Icons.arrow_forward_rounded,
                      size: 22,
                      color: scheme.primary,
                    ),
                  ),
                  SizedBox(height: context.rs(10)),
                  Text(
                    t.homeViewAll,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.label),
                      height: 1.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  SizedBox(height: context.rs(2)),
                  WordSafeText(
                    t.storeProtViewAllSub,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.small),
                      height: 1.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Every Hassan Jameel service the store links to (grid, "All" sheet and
/// the store search share it).
List<(Object, String, String)> storeServices(AppLocalizations t) => [
  (const BrandMarkIcon(), t.homeMeetTheModels, Routes.models),
  (HjGlyph.tool, t.mhTitle, Routes.maintenance),
  (HjGlyph.shieldCheck, t.ghSvcProtection, Routes.protection),
  (HjGlyph.bank, t.ghSvcFinance, Routes.finance),
  (HjGlyph.offer, t.offersTitle, Routes.offers),
  (HjGlyph.store, t.homeOnlineStore, Routes.onlineStore),
  (HjGlyph.parts, t.ghSpareParts, Routes.parts),
  (HjGlyph.orders, t.trackTitle, Routes.tracking),
  (const ModelPhotoIcon(), t.ucTitle, Routes.usedCars),
  (HjGlyph.document, t.finReqTitle, Routes.financeRequests),
  (HjGlyph.heart, t.favTitle, Routes.favorites),
  (HjGlyph.news, t.newsTitle, Routes.news),
  (HjGlyph.contact, t.contactTitle, Routes.contact),
];

/* ───────────────────── Phone store (v49 IA) ───────────────────── */

/// The phone storefront: title + search, the guest «add your car» card,
/// in-page jump chips, then السيارات · الصيانة · الحماية والتظليل · قطع
/// الغيار (+ the one offer banner). One scroll view of real children so the
/// chips can scroll any section into view.
final class _PhoneStore extends StatefulWidget {
  const _PhoneStore({
    required this.title,
    required this.protection,
    required this.parts,
    required this.offers,
  });

  /// The offers banner, right under the search (Store_Window).
  final Widget offers;
  final Widget title;
  final List<Widget> protection;
  final List<Widget> parts;

  @override
  State<_PhoneStore> createState() => _PhoneStoreState();
}

final class _PhoneStoreState extends State<_PhoneStore> {
  final _cars = GlobalKey();
  final _maint = GlobalKey();
  final _protection = GlobalKey();
  final _parts = GlobalKey();

  void _jump(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: context.reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final guest = context.select(
      (AuthBloc b) => b.state.status != AuthStatus.authenticated,
    );
    final chips = [
      (t.storeSvcCars, _cars),
      (t.storeSvcMaintenance, _maint),
      (t.ghSvcProtection, _protection),
      (t.storeSvcParts, _parts),
    ];
    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: ShellNav.barClearance(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          widget.title,
          // Store_Window: the offers banner right under the search.
          widget.offers,
          if (guest) const _GuestCarCard(),
          // Guest home (v49: the storefront). Usage profiles (flag off →
          // nothing): this season's checks as normal services, booking
          // asks to sign in (USAGE_SPEC GuestSeason).
          if (guest)
            GuestSeasonSlot(
              onBook: (_) => showLoginPrompt(context),
              onSignIn: () => context.push(Routes.signIn),
            ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: context.rs(16)),
            child: Row(
              children: [
                for (final (i, (label, key)) in chips.indexed)
                  Padding(
                    padding: EdgeInsetsDirectional.only(
                      end: i < chips.length - 1 ? context.rs(8) : 0,
                    ),
                    child: Semantics(
                      container: true,
                      button: true,
                      label: t.iaJumpTo(label),
                      excludeSemantics: true,
                      child: Material(
                        color: scheme.surface,
                        shape: StadiumBorder(
                          side: BorderSide(color: scheme.outlineVariant),
                        ),
                        child: InkWell(
                          customBorder: const StadiumBorder(),
                          onTap: () => _jump(key),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 44),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: context.rs(14),
                                vertical: context.rs(10),
                              ),
                              child: Center(
                                widthFactor: 1,
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: context.rf(TypeScale.small),
                                    fontWeight: FontWeight.w400,
                                  ),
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
          KeyedSubtree(key: _cars, child: const StoreCarsSection()),
          KeyedSubtree(key: _maint, child: const _StoreMaintenance()),
          Column(
            key: _protection,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: widget.protection,
          ),
          Column(
            key: _parts,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: widget.parts,
          ),
        ],
      ),
    );
  }
}

/// Guests only (mockup GuestHome): «أضف سيارتك وتابع صيانتها» → sign in.
final class _GuestCarCard extends StatelessWidget {
  const _GuestCarCard();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.rs(16),
        0,
        context.rs(16),
        context.rs(Space.m),
      ),
      child: Semantics(
        container: true,
        button: true,
        child: Material(
          color: scheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: scheme.primary, width: 1.4),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => context.push(Routes.signIn),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: context.rs(14), vertical: context.rs(Space.m)),
              child: Row(
                children: [
                  // Board GuestHome: the Tabler car glyph, not a plus.
                  HjCarIcon(color: scheme.primary, size: IconSizes.l),
                  SizedBox(width: context.rs(12)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.iaGuestCarTitle,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.bodyLarge),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: context.rs(3)),
                        Text(
                          t.iaGuestCarBody,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: context.rs(8)),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: scheme.onSurfaceVariant,
                    textDirection: Directionality.of(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// الصيانة: «احجز موعد صيانة» (the booking sheet for the active car) and
/// «باقات الصيانة الدورية» (the maintenance hub's packages).
final class _StoreMaintenance extends StatelessWidget {
  const _StoreMaintenance();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    Widget row(HjGlyph icon, String title, String sub, VoidCallback onTap) =>
        Semantics(
          container: true,
          button: true,
          explicitChildNodes: true,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: context.rs(16),
                  vertical: context.rs(8),
                ),
                // Board list row: ink2 24 pt icon, 15 pt bold title, 12 pt
                // caption, ink3 chevron.
                child: Row(
                  children: [
                    HjGlyphIcon(
                      icon,
                      size: IconSizes.l,
                      color: scheme.onSurfaceVariant,
                    ),
                    SizedBox(width: context.rs(12)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            container: true,
                            child: Text(
                              title,
                              style: TextStyle(
                                fontSize: context.rf(TypeScale.bodyLarge),
                                height: 1.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Semantics(
                            container: true,
                            child: Text(
                              sub,
                              style: TextStyle(
                                fontSize: context.rf(TypeScale.small),
                                height: 1.5,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: context.rs(12)),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: IconSizes.m,
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: t.storeSvcMaintenance,
          subtitle: _storeSubs(context) ? t.iaStoreMaintSub : null,
          actionLabel: t.homeViewAll,
          onAction: () => context.push(Routes.maintenance),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: context.rs(16)),
          child: Material(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(Radii.card),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                row(
                  HjGlyph.calendar,
                  t.iaBookMaint,
                  t.iaBookMaintSub,
                  () => openMaintenanceBooking(context),
                ),
                // Dark_Store: the boards' hairline shows on the dark card.
                Divider(
                  height: 1,
                  indent: context.rs(52),
                  color: hairlineOf(scheme),
                ),
                row(
                  HjGlyph.tool,
                  t.iaMaintPackages,
                  t.iaMaintPackagesSub,
                  () => context.push(Routes.maintenance),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A short, clean card subtitle from a protection package's CMS
/// description (boards: «تظليل عازل حراري», «ضمان 5 سنوات»): markup and
/// the leading list number («1-», «2)») dropped, cut at the first «(», «-»
/// or line break, then capped near [maxChars] at a word boundary (never
/// mid-word, no ellipsis). Never shows the raw numbered list.
String protectionShortLine(String raw, {int maxChars = 22}) {
  var s = raw
      .replaceAll(RegExp(r'<[^>]+>'), ' ')
      .replaceAll('&nbsp;', ' ')
      .trim();
  s = s.replaceFirst(RegExp(r'^\s*[\d\u0660-\u0669]+\s*[-–.)\u066B]\s*'), '');
  // A following numbered item («2-») ends the first one.
  s = s.split(RegExp(r'\s[\d\u0660-\u0669]+\s*[-–)]')).first;
  s = s.split(RegExp(r'[(\-–\n\r]')).first;
  s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (s.length > maxChars) {
    final cut = s.lastIndexOf(' ', maxChars);
    s = (cut > 0 ? s.substring(0, cut) : s.substring(0, maxChars)).trim();
  }
  return s;
}

/// iPad / fold store part rows: an icon for the part from its name (oil,
/// brakes, battery, filter, tyre, light, wiper, …).
IconData storePartIcon(String name) {
  final s = name.toLowerCase();
  bool has(List<String> k) => k.any(s.contains);
  if (has(['زيت', 'زيوت', 'oil', 'سوائل'])) return Icons.water_drop_outlined;
  if (has(['فرامل', 'فحمات', 'brake'])) return Icons.album_outlined;
  if (has(['بطار', 'batter'])) return Icons.battery_charging_full_outlined;
  if (has(['فلتر', 'filter'])) return Icons.filter_alt_outlined;
  if (has(['إطار', 'اطار', 'كفر', 'tire', 'tyre'])) {
    return Icons.trip_origin_rounded;
  }
  if (has(['لمب', 'إضاءة', 'اضاءة', 'كشاف', 'light', 'lamp'])) {
    return Icons.lightbulb_outline_rounded;
  }
  if (has(['مساح', 'wiper'])) return Icons.water_outlined;
  if (has(['حساس', 'sensor'])) return Icons.sensors_rounded;
  if (has(['وسادة', 'airbag'])) {
    return Icons.airline_seat_recline_normal_rounded;
  }
  return Icons.settings_outlined;
}

/// The signed-in user's active car for this brand, from the cached home
/// (no request); null for guests or an empty garage.
GarageCar? _activeStoreCar(BuildContext context) {
  final user = context.select((AuthBloc b) => b.state.user);
  if (user == null) return null;
  final home = AccountRepository(sl<ApiClient>()).cachedHome(user.userId);
  if (home == null) return null;
  return resolveActiveCar(
    home.garage,
    context.watch<ThemeCubit>().state.brandKey,
    // No ActiveCarCubit above the store (it is provided inside the home
    // only): read the app-wide one, never a missing provider (crashed the
    // iPad portrait store once a home was cached).
    sl.isRegistered<ActiveCarCubit>() ? sl<ActiveCarCubit>().state : null,
  );
}

/// Store section subtitles (generic copy under each title) show beside
/// side navigation only; the phone storefront keeps the titles (≤ 2
/// screens, owner 11-09).
bool _storeSubs(BuildContext context) => ShellNav.sideOf(context);
