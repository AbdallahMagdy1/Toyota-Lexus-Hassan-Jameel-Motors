import '../../../shared/layout/text_lines.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/network/load_failure.dart';
import '../../home/domain/home_models.dart' show OnlineVehicle;
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import '../../../shared/motion/stagger_in.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/layout/fold_layout.dart';
import '../../../shared/widgets/car_benefits.dart';
import '../../../shared/widgets/app_header.dart';
import '../../home/presentation/widgets/home_bits.dart';
import '../../online_store/data/online_store_repository.dart';
import '../../online_store/presentation/car_sheet.dart';
import '../../parts/bloc/parts_cart_cubit.dart';
import '../../parts/presentation/parts_cart_screen.dart'
    show PartsCartBody;
import '../../settings/bloc/locale_cubit.dart';
import '../../../core/di/injector.dart';
import '../bloc/cart_cubit.dart';
import '../domain/cart_item.dart';
import '../domain/cart_recheck.dart';
import 'active_car_label.dart';
import '../../../shared/widgets/app_media.dart';
import '../../../core/design/tokens.dart';
import '../../../shared/data/lowest_monthly.dart' show FinanceCarKey;
import '../../../shared/widgets/price_pair.dart' show PricePair;

/// "My Cart" — two tabs under the header, parts first like the mockup: the
/// spare-parts cart (the /parts/cart body, embedded) and the vehicles cart
/// (white item cards + a checkout sheet pinned at the bottom). Cart handling
/// mirrors the website: local truth + account sync.
final class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

final class _CartScreenState extends State<CartScreen>
    with SingleTickerProviderStateMixin {
  // Opens on the vehicles tab when only the vehicles cart has items (e.g.
  // right after adding a car), else on parts — the mockup's first tab.
  // Built in initState, not lazily: a layout that never reads it (Fold
  // parts-only) would otherwise create it in dispose, reading providers
  // from a deactivated context.
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(
      length: 2,
      vsync: this,
      initialIndex: context.read<PartsCartCubit>().state.isEmpty &&
              context.read<CartCubit>().state.isNotEmpty
          ? 1
          : 0,
    );
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final vehicleItems = context.watch<CartCubit>().state;
    final partsItems = context.watch<PartsCartCubit>().state;
    final scheme = Theme.of(context).colorScheme;
    final labelStyle = TextStyle(
        fontFamily: kAppFontFamily,
        fontSize: context.rf(TypeScale.body),
        fontWeight: FontWeight.w700);
    // Fold_Cart (parts only): the title row tops the start pane, beside
    // «الدفع» in the end pane.
    final foldParts = isFoldOpen(context) &&
        !context.largeText &&
        partsItems.isNotEmpty &&
        vehicleItems.isEmpty;
    final titleRow = Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
                context.rs(16), context.rs(4), context.rs(8), context.rs(10)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.cartTitle,
                          style: TextStyle(
                              fontSize: context.rf(TypeScale.display),
                              fontWeight: FontWeight.w700,
                              height: 1.35)),
                      // iPad_/Fold_Cart: «قطع لسيارتك كامري 2024» from the
                      // active garage car (phone layout unchanged).
                      if (MediaQuery.sizeOf(context).width >= 600 &&
                          partsItems.isNotEmpty &&
                          activeCarLabel(context) != null)
                        Text(t.cartPartsForCar(activeCarLabel(context)!),
                            style: TextStyle(
                                fontSize: context.rf(TypeScale.small),
                                color: scheme.onSurfaceVariant)),
                    ],
                  ),
                ),
                // Boards Cart / iPad_Cart / Fold_Cart: no clear-all (an
                // undo-less wipe); each line keeps its own remove.
              ]),
            ),
          );
    return SafeArea(
      top: false,
      bottom: false,
      child: Column(
        children: [
          // Mockup: a tab root — brand header, t-title, then the iOS-style
          // segmented control with live counts.
          const AppHeader(showMenu: false),
          if (!foldParts) titleRow,
          // State_EmptyCart: both carts empty → one centred empty state
          // (no segment), parts first, then browse cars.
          if (partsItems.isEmpty && vehicleItems.isEmpty)
            const Expanded(child: CartEmptyState())
          // iPad_Cart / Fold_Cart: on wide screens with only one cart in
          // use, no segment — that cart fills the page (parts: the
          // two-pane checkout).
          else if (MediaQuery.sizeOf(context).width >= 600 &&
              (partsItems.isEmpty || vehicleItems.isEmpty))
            Expanded(
              child: partsItems.isNotEmpty
                  ? PartsCartBody(foldTitle: foldParts ? titleRow : null)
                  : const _VehiclesCartTab(),
            )
          else ...[
          Padding(
            padding: EdgeInsets.symmetric(horizontal: context.rs(16)),
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: scheme.onSurfaceVariant.withValues(alpha: 0.12),
                borderRadius: Corners.thumb,
              ),
              child: TabBar(
                controller: _tab,
                indicator: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: Corners.badge,
                  border: Border.all(color: scheme.outlineVariant, width: 0.5),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                labelColor: scheme.onSurface,
                unselectedLabelColor: scheme.onSurface,
                labelStyle: labelStyle,
                unselectedLabelStyle:
                    labelStyle.copyWith(fontWeight: FontWeight.w400),
                splashBorderRadius: Corners.badge,
                // The labels shrink to fit their half (2× text on 320 cut
                // «السيارات (1)» to «لسيارات (1»); they never wrap or clip.
                tabs: [
                  for (final l in [
                    '${t.cartTabParts} (${partsItems.length})',
                    '${t.cartTabVehicles} (${vehicleItems.length})',
                  ])
                    Tab(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(l, maxLines: 1, softWrap: false),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(height: context.rs(4)),
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: const [
                PartsCartBody(),
                _VehiclesCartTab(),
              ],
            ),
          ),
          ],
        ],
      ),
    );
  }
}

/// State_EmptyCart board: cart icon in a soft circle, title, one line of
/// help, "Shop spare parts" (primary) and "Browse cars" (text).
/// State_EmptyCart board: «أضف قطعًا مطابقة لـ ES 2024، …» (Toyota
/// «لكامري 2024») once the active car is known, else «لسيارتك».
String cartEmptyBodyFor(AppLocalizations t, String? car) {
  if (car == null || car.trim().isEmpty) return t.cartEmptyBody;
  if (t.localeName != 'ar') return t.cartEmptyBodyCar(car);
  final arabic = RegExp(r'^[\u0600-\u06FF]').hasMatch(car);
  return t.cartEmptyBodyCar(arabic ? 'ل$car' : 'لـ $car');
}

final class CartEmptyState extends StatelessWidget {
  const CartEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    // State_EmptyCart: the block starts ~103pt under the title (22 gap +
    // 90 margin, measured against the board).
    return Align(
      alignment: Alignment.topCenter,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            context.rs(24), context.rs(103), context.rs(24),
            MediaQuery.paddingOf(context).bottom + context.rs(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: scheme.onSurface.withValues(alpha: 0.05),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.shopping_cart_outlined,
                      size: 30, color: scheme.onSurface),
                ),
              ),
              SizedBox(height: context.rs(18)),
              Semantics(
                container: true,
                header: true,
                child: Text(t.pcEmpty,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.title),
                        fontWeight: FontWeight.w700)),
              ),
              SizedBox(height: context.rs(8)),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: context.rs(36)),
                child: Text(cartEmptyBodyFor(t, activeCarLabel(context)),
                  textAlign: TextAlign.center,
                  // The body role (15): three levels on the screen.
                  style: TextStyle(
                      fontSize: context.rf(TypeScale.bodyLarge),
                      height: 1.6,
                      color: scheme.onSurfaceVariant)),
              ),
              SizedBox(height: context.rs(20)),
              FilledButton(
                onPressed: () => context.go(Routes.parts),
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52)),
                child: Text(t.cartShopParts),
              ),
              SizedBox(height: context.rs(10)),
              TextButton(
                onPressed: () => context.push(Routes.onlineStore),
                style: TextButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    foregroundColor: scheme.onSurface),
                child: Text(t.ccBrowseCars,
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.bodyLarge),
                        fontWeight: FontWeight.w500)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The vehicles cart — white item cards + the checkout sheet (phone) or a
/// side checkout panel (wide panes, mockup iPad two-pane cart).
final class _VehiclesCartTab extends StatefulWidget {
  const _VehiclesCartTab();

  @override
  State<_VehiclesCartTab> createState() => _VehiclesCartTabState();
}

final class _VehiclesCartTabState extends State<_VehiclesCartTab> {
  /// Per-slug verdict from the live online list (price changed / no longer
  /// available); empty until the check returns, or when it could not run.
  Map<String, CartLineCheck> _checks = const {};

  @override
  void initState() {
    super.initState();
    _recheck();
  }

  /// The cart keeps the price a car was added at; on open, compare with the
  /// live list, adopt today's price and say so on the line.
  Future<void> _recheck() async {
    final cart = context.read<CartCubit>();
    if (cart.state.isEmpty) return;
    final List<OnlineVehicle> live;
    try {
      live = await sl<OnlineStoreRepository>().vehiclesOrThrow();
    } on LoadFailure {
      // Couldn't reach the list: keep the lines as they are — never mark
      // a car «لم تعد متاحة» because of a weak connection (r31 #28).
      return;
    }
    if (!mounted) return;
    final checks = recheckCart(cart.state, live);
    cart.updatePrices({
      for (final e in checks.entries)
        if (e.value.status == CartLineStatus.priceChanged &&
            e.value.newPrice != null)
          e.key: e.value.newPrice!,
    });
    setState(() => _checks = checks);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final items = context.watch<CartCubit>().state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;
    if (items.isEmpty) {
      // CartCars (empty): car icon, why it is empty, browse CTA, and a
      // quiet link to My orders for a car that is already reserved.
      // CartCars board: the block sits ~70pt under the segment (not
      // vertically centred).
      return Align(
        alignment: Alignment.topCenter,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(context.rs(16), context.rs(68),
              context.rs(16), MediaQuery.paddingOf(context).bottom + 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 64,
                    height: 64,
                    // Board: a ~22pt glyph centred in the grey disc (without
                    // the alignment the glyph stretched to the full 64).
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        shape: BoxShape.circle),
                    child: Icon(Icons.shopping_cart_outlined,
                        size: 26, color: scheme.onSurface),
                  ),
                ),
                SizedBox(height: context.rs(16)),
                Text(t.ccEmptyTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.title),
                        fontWeight: FontWeight.w800)),
                SizedBox(height: context.rs(8)),
                // CartCars board: the help text wraps in a ~300pt column.
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: context.rs(28)),
                  child: Text(t.ccEmptyBody,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: context.rf(TypeScale.label),
                          height: 1.6,
                          color: scheme.onSurfaceVariant)),
                ),
                SizedBox(height: context.rs(24)),
                FilledButton(
                  onPressed: () => context.push(Routes.onlineStore),
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      textStyle: TextStyle(
                          fontFamily: kAppFontFamily,
                          fontSize: context.rf(TypeScale.subtitle),
                          fontWeight: FontWeight.w800)),
                  child: Text(t.ccBrowseCars),
                ),
                SizedBox(height: context.rs(12)),
                OutlinedButton(
                  onPressed: () => context.go(Routes.tracking),
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      backgroundColor: scheme.surface,
                      foregroundColor: scheme.onSurface,
                      textStyle: TextStyle(
                          fontFamily: kAppFontFamily,
                          fontSize: context.rf(TypeScale.bodyLarge),
                          fontWeight: FontWeight.w800)),
                  child: Text(t.ccTrackReserved, textAlign: TextAlign.center),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Staggered entrance (StaggerIn: fadeIn + slideY .2, 80 ms apart by
    // index, once per row; none under Reduce Motion).
    Widget row(int i) => StaggerIn(
      index: i,
      child: _CartRow(
        item: items[i],
        lang: lang,
        check: _checks[items[i].slug],
      ),
    );

    final payable = items
        .where((i) => _checks[i.slug]?.status != CartLineStatus.unavailable)
        .firstOrNull;
    final payButton = FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape:
            RoundedRectangleBorder(borderRadius: Corners.control),
        textStyle: TextStyle(
            fontFamily: kAppFontFamily,
            fontSize: context.rf(TypeScale.title),
            fontWeight: FontWeight.w700),
      ),
      // A car no longer sold online cannot be paid for: checkout opens the
      // first car still available, and is disabled when none is.
      onPressed: payable == null
          ? null
          : () => openCartItemInStore(context, payable),
      child: Text(t.cartMakePayment),
    );

    return LayoutBuilder(builder: (context, box) {
      // Wide pane: items panel + checkout panel side by side.
      if (box.maxWidth >= 840) {
        return Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
              context.rs(16), context.rs(10), context.rs(16), context.rs(16)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ListView.separated(
                  padding: EdgeInsets.zero,
                  itemCount: items.length,
                  separatorBuilder: (_, _) => SizedBox(height: context.rs(10)),
                  itemBuilder: (context, i) => row(i),
                ),
              ),
              SizedBox(width: context.rs(16)),
              SizedBox(
                width: 360,
                child: Container(
                  padding: EdgeInsets.all(context.rs(16)),
                  decoration: softCardDecoration(context, radius: 20),
                  child: payButton,
                ),
              ),
            ],
          ),
        );
      }
      return Column(
        children: [
          Expanded(
            child: ListView.separated(
              padding: EdgeInsetsDirectional.fromSTEB(
                  context.rs(16), context.rs(10), context.rs(16), context.rs(16)),
              itemCount: items.length,
              separatorBuilder: (_, _) => SizedBox(height: context.rs(10)),
              itemBuilder: (context, i) => row(i),
            ),
          ),
          // Mockup checkout sheet: white, 26pt top corners, hairline top;
          // the floating tab bar sits over its lower part.
          Container(
            width: double.infinity,
            padding: EdgeInsetsDirectional.fromSTEB(
                context.rs(20),
                context.rs(16),
                context.rs(20),
                MediaQuery.paddingOf(context).bottom + context.rs(16)),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(26)),
              border: Border(top: BorderSide(color: scheme.outlineVariant)),
            ),
            child: payButton,
          ),
        ],
      );
    });
  }
}

/// Resolve the live catalog row for a cart item and open its purchase sheet.
Future<void> openCartItemInStore(BuildContext context, CartItem item) async {
  final List<OnlineVehicle> vehicles;
  final t = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  try {
    vehicles = await sl<OnlineStoreRepository>().vehiclesOrThrow();
  } on LoadFailure {
    // r31 #28: say it could not load (with a retry) instead of a dead tap.
    messenger?.showSnackBar(
      SnackBar(
        content: Text(t.stateErrorTitle),
        action: SnackBarAction(
          label: t.stateRetry,
          onPressed: () {
            if (context.mounted) openCartItemInStore(context, item);
          },
        ),
      ),
    );
    return;
  }
  if (!context.mounted) return;
  final match = vehicles.where((v) => v.slug == item.slug).firstOrNull;
  if (match != null) {
    await openCarSheet(context, match);
  } else {
    messenger?.showSnackBar(SnackBar(content: Text(t.linkItemGone)));
  }
}

/// Mockup cart item: white card, photo tile, name + price, and a remove
/// button at the end. Tapping the card opens the car's purchase sheet.
final class _CartRow extends StatelessWidget {
  const _CartRow({required this.item, required this.lang, this.check});

  final CartItem item;
  final String lang;
  final CartLineCheck? check;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: Corners.card,
        side: isDark
            ? BorderSide(color: scheme.outlineVariant)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openCartItemInStore(context, item),
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
              context.rs(16), context.rs(14), context.rs(8), context.rs(14)),
          child: Row(
            children: [
              // Car on the light photo stage, like the mockup's .photo.
              Container(
                width: context.rs(72),
                height: context.rs(64),
                padding: EdgeInsets.all(context.rs(4)),
                decoration: BoxDecoration(
                  borderRadius: Corners.media,
                  gradient: photoStageGradient(context),
                ),
                child: AppMedia(kind: MediaKind.carThumb, url: item.image, decodeWidth: 90),
              ),
              SizedBox(width: context.rs(12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name(lang),
                      maxLines: context.lines(2),
                      overflow: context.clip,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.bodyLarge),
                        fontWeight: FontWeight.w700,
                        height: 1.4,
                      ),
                    ),
                    SizedBox(height: context.rs(4)),
                    // The car's price + «أو من Y/شهرياً» (LowestMonthly).
                    PricePair(
                      price: item.price,
                      car: FinanceCarKey.cart(item),
                      compact: true,
                      showFrom: false,
                      priceSize: context.rf(TypeScale.label),
                    ),
                    if (check != null &&
                        check!.status != CartLineStatus.unchanged)
                      CartLineNotice(check: check!),
                    // What the live offers covering this car give.
                    CarBenefitChips(
                      type: item.modelTypeId,
                      slug: item.slug,
                      lang: lang,
                      padding: EdgeInsets.only(top: context.rs(6)),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: t.pcRemove,
                onPressed: () => removeWithUndo(context, item, lang),
                style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
                icon: Icon(Icons.delete_outline_rounded,
                    size: 22, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Removes [item] and offers «تراجع» for a few seconds (accidental taps on
/// the bin are common); undo puts the car back in the same place.
Future<void> removeWithUndo(
  BuildContext context,
  CartItem item,
  String lang,
) async {
  final cart = context.read<CartCubit>();
  final messenger = ScaffoldMessenger.of(context);
  final t = AppLocalizations.of(context);
  final index = cart.state.indexWhere((i) => i.slug == item.slug);
  await cart.remove(item);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(t.hCartRemoved(item.name(lang))),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: t.wsdUndo,
          onPressed: () => cart.restore(item, index < 0 ? 0 : index),
        ),
      ),
    );
}

/// Under a cart line: «تغيّر السعر · كان ⃀ X» or «لم تعد متاحة أونلاين».
/// Text + icon (never colour alone) and announced to screen readers.
final class CartLineNotice extends StatelessWidget {
  const CartLineNotice({super.key, required this.check});

  final CartLineCheck check;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final gone = check.status == CartLineStatus.unavailable;
    final text = gone
        ? t.hCartUnavailable
        : t.hCartPriceChanged(priceLabel(check.oldPrice ?? 0));
    final ink = gone ? scheme.error : scheme.onSurfaceVariant;
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: EdgeInsets.only(top: context.rs(Space.xs)),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Icon(
                gone ? Icons.block_rounded : Icons.sell_outlined,
                size: IconSizes.s,
                color: ink,
              ),
            ),
            SizedBox(width: context.rs(Space.xs)),
            Flexible(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.small),
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
