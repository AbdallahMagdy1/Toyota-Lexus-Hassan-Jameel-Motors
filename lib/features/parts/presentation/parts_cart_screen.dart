import '../../../shared/widgets/brand_logo.dart' show BrandLoader;
import '../../../shared/layout/text_lines.dart';
import '../../../core/theme/app_palette.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import '../../../core/utils/bidi.dart' show formatSaudiPhone;
import '../../../core/config/feature_flags.dart';
import '../data/parts_delivery_repository.dart';
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../app/router/routes.dart';
import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/motion/check_draw.dart';
import '../../../shared/motion/stagger_in.dart';
import '../../../shared/widgets/value_crossfade.dart';
import '../../../shared/widgets/app_dropdown.dart';
import '../../../shared/widgets/back_header.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../home/presentation/widgets/home_bits.dart';
import '../../protection/data/protection_repository.dart';
import '../../protection/domain/protection_models.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../bloc/parts_cart_cubit.dart';
import '../../cart/presentation/active_car_label.dart';
import '../../../shared/layout/fold_layout.dart';
import '../../store/presentation/store_screen.dart' show storePartIcon;
import '../../coupons/data/coupon_wallet_repository.dart';
import '../../coupons/domain/wallet_coupon.dart';
import '../../settings/bloc/theme_cubit.dart';
import '../data/parts_repository.dart';
import '../../../core/network/load_failure.dart';
import '../domain/parts_cart_models.dart';
import '../domain/parts_pickup.dart';
import 'parts_order_done.dart';
import 'parts_pickup_estimate.dart';
import 'part_availability_section.dart';
import '../../../core/config/feature_switches.dart';
import '../../../shared/payments/pay_methods_screen.dart';
import '../../../shared/payments/pay_models.dart';
import '../../../shared/payments/pay_widgets.dart';
import '../../../shared/widgets/copyable_value.dart';
import '../../../shared/widgets/app_media.dart';
import '../../../core/design/tokens.dart';
import '../../../shared/icons/hj_icons.dart';
import '../../../shared/widgets/hj_car_icon.dart' show iconGlyph;
import '../../../shared/remote/sensitive_flow.dart';
import '../../../core/analytics/funnel_events.dart';
import '../../../shared/payments/payment_callbacks.dart';

const _kVatRate = 0.15;

/// Applied coupon (order-level, server-computed) — shared between the cart
/// and checkout screens, cleared with the cart.
final class PartsCoupon {
  const PartsCoupon({required this.id, required this.amount, required this.code});
  final int id;
  final double amount;
  final String code;

  static final ValueNotifier<PartsCoupon?> current = ValueNotifier(null);

  /// Pay method picked in the wide cart (iPad_/Fold_Cart) — the checkout
  /// opens on it. Null → the checkout's own default.
  static PaySelection? paySelection;
}

/// Validates [code] for the current cart (server-side, order-level) and
/// stores it in [PartsCoupon.current]. True only when a discount was really
/// applied — a "valid" verdict without a coupon id or with no amount is
/// not applied (the offer parts kit must not announce «أُضيف» or show the
/// kit price then). Shared by the cart's code box, the wide cart's coupon
/// list and the offer parts kit. Throws [LoadFailure] when the check
/// itself could not run; callers say so instead of «رمز غير صالح».
Future<bool> applyPartsCoupon(List<PartsCartItem> items, String code) async {
  final lang = sl<LocaleCubit>().state.languageCode;
  final (valid, id, amount, _) =
      await PartsRepository(sl<ApiClient>()).validateCoupon(
    code,
    [
      for (final i in items)
        {
          'productId': i.productId ?? i.guid,
          'price': i.price ?? 0,
          'qty': i.qty,
        }
    ],
    lang,
  );
  final applied = partsCouponApplied(valid: valid, id: id, amount: amount);
  PartsCoupon.current.value = applied
      ? PartsCoupon(id: id!, amount: amount, code: code)
      : null;
  return applied;
}

/// The server verdict counts as applied only with a coupon id and a
/// positive discount.
@visibleForTesting
bool partsCouponApplied({
  required bool valid,
  required int? id,
  required double amount,
}) => valid && id != null && amount > 0;

double _round2(double v) => (v * 100).roundToDouble() / 100;

/* ───────────────────────────── Cart ───────────────────────────── */

/// سلة قطع الغيار — the website's /parts/cart: line items with qty steppers,
/// the coupon box and the summary, checkout goes branch-pickup only.
final class PartsCartScreen extends StatelessWidget {
  const PartsCartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(children: [
      // Board PartsCart: «سلة القطع».
      SafeArea(bottom: false, child: BackHeader(title: t.pcCartTitle)),
      const Expanded(child: PartsCartBody()),
    ]);
  }
}

/// The spare-parts cart body (empty state / line items + coupon + summary) —
/// reused by [PartsCartScreen] and the "Spare parts cart" tab in the main
/// cart screen.
final class PartsCartBody extends StatelessWidget {
  const PartsCartBody({super.key, this.foldTitle});

  /// Fold_Cart: the cart's title row, moved to the top of the start pane
  /// so «الدفع» heads the end pane on the same line.
  final Widget? foldTitle;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final items = context.watch<PartsCartCubit>().state;
    final cubit = context.read<PartsCartCubit>();
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;

    return items.isEmpty
        ? Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.shopping_bag_outlined,
                    size: 44,
                    color: scheme.onSurface.withValues(alpha: 0.25)),
                SizedBox(height: context.rs(10)),
                Text(t.pcEmpty,
                    style: TextStyle(
                        fontSize: context.rf(13.5),
                        fontWeight: FontWeight.w700)),
                SizedBox(height: context.rs(14)),
                FilledButton(
                  style: FilledButton.styleFrom(
                      padding: EdgeInsets.symmetric(
                          horizontal: context.rs(24),
                          vertical: context.rs(11))),
                  onPressed: () => returnTo(context, Routes.parts),
                  child: Text(t.pcContinue),
                ),
              ],
            ),
          )
        : _CouponRevalidator(
            cubit: cubit,
            child: LayoutBuilder(
            builder: (context, box) =>
                // At large text a fold's half pane is too narrow for the
                // payment list; the phone cart takes the page instead.
                box.maxWidth >= (context.largeText ? 800 : 640)
                // iPad_/Fold_Cart: items, coupons | payment, totals, pay.
                ? _WideCart(
                    items: items,
                    lang: lang,
                    cubit: cubit,
                    foldTitle: foldTitle,
                  )
                // Cart board (phone): lines, «قسائمك», the code box,
                // the totals and the pinned checkout sheet.
                : _PhoneCart(items: items, lang: lang, cubit: cubit),
            ),
          );
  }
}

/// What a coupon's validity depends on: product, unit price and quantity.
@visibleForTesting
String partsCouponCartSignature(List<PartsCartItem> items) => [
      for (final i in items) '${i.productId ?? i.guid}:${i.price}:${i.qty}',
    ].join('|');

/// Re-validates the applied coupon (server-side) whenever the cart lines
/// change — a coupon valid for the old cart (minimum order, eligible
/// parts) must not silently stay on the new one. One coupon per order:
/// applying another replaces it ([PartsCoupon.current] holds one).
final class _CouponRevalidator extends StatefulWidget {
  const _CouponRevalidator({required this.cubit, required this.child});

  final PartsCartCubit cubit;
  final Widget child;

  @override
  State<_CouponRevalidator> createState() => _CouponRevalidatorState();
}

final class _CouponRevalidatorState extends State<_CouponRevalidator> {
  StreamSubscription<List<PartsCartItem>>? _sub;
  Timer? _debounce;
  late String _sig = partsCouponCartSignature(widget.cubit.state);

  @override
  void initState() {
    super.initState();
    _sub = widget.cubit.stream.listen((items) {
      final sig = partsCouponCartSignature(items);
      if (sig == _sig) return;
      _sig = sig;
      _debounce?.cancel();
      if (PartsCoupon.current.value == null || items.isEmpty) return;
      _debounce = Timer(const Duration(milliseconds: 500), _revalidate);
    });
  }

  Future<void> _revalidate() async {
    final coupon = PartsCoupon.current.value;
    if (coupon == null || !mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final t = AppLocalizations.of(context);
    final bool ok;
    try {
      ok = await applyPartsCoupon(widget.cubit.state, coupon.code);
    } on LoadFailure {
      // Couldn't re-check (offline): keep the coupon; checkout re-checks.
      return;
    }
    if (!ok && mounted) {
      messenger?.showSnackBar(
          SnackBar(content: Text(t.pcCouponRemoved(coupon.code))));
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Cart board (phone, parts tab): line cards, «قسائمك» from the wallet
/// (tap to apply — the same server check as the code box), «رمز القسيمة»,
/// the totals group, the payment strip and the checkout sheet pinned above
/// the tab bar («الإجمالي شامل الضريبة», savings, «إتمام الطلب»). Same
/// checkout maths as the payment step (VAT on top); no new calls.
final class _PhoneCart extends StatefulWidget {
  const _PhoneCart(
      {required this.items, required this.lang, required this.cubit});

  final List<PartsCartItem> items;
  final String lang;
  final PartsCartCubit cubit;

  @override
  State<_PhoneCart> createState() => _PhoneCartState();
}

final class _PhoneCartState extends State<_PhoneCart> {
  late final Future<List<WalletCoupon>> _coupons = _loadCoupons();
  final _code = TextEditingController();
  String? _applying;
  bool _busy = false;
  bool _invalid = false;

  Future<List<WalletCoupon>> _loadCoupons() async {
    try {
      final brand = sl<ThemeCubit>().state.brandKey == 'lexus' ? 2 : 1;
      final now = DateTime.now();
      final all =
          await CouponWalletRepository(sl<ApiClient>()).myCoupons(brand: brand);
      return all
          .where((c) =>
              c.renderableAt(now) &&
              (c.scope == CouponScope.parts || c.scope == CouponScope.unknown))
          .take(3)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _toggle(WalletCoupon c) async {
    final code = c.code ?? '';
    if (code.isEmpty || _applying != null) return;
    if (PartsCoupon.current.value?.code == code) {
      PartsCoupon.current.value = null;
      return;
    }
    setState(() => _applying = code);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final t = AppLocalizations.of(context);
    try {
      await applyPartsCoupon(widget.items, code);
    } on LoadFailure {
      messenger?.showSnackBar(
          SnackBar(content: Text(t.partsCouponCheckFailed)));
    }
    if (mounted) setState(() => _applying = null);
  }

  Future<void> _apply() async {
    final code = _code.text.trim();
    if (code.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _invalid = false;
    });
    final messenger = ScaffoldMessenger.maybeOf(context);
    final t = AppLocalizations.of(context);
    final bool valid;
    try {
      valid = await applyPartsCoupon(widget.cubit.state, code);
    } on LoadFailure {
      // "Couldn't check", never «رمز غير صالح» for a dropped connection.
      if (mounted) setState(() => _busy = false);
      messenger?.showSnackBar(
          SnackBar(content: Text(t.partsCouponCheckFailed)));
      return;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _invalid = !valid;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = widget.lang;
    final sec = TextStyle(
        fontSize: context.rf(TypeScale.label),
        fontWeight: FontWeight.w700,
        color: scheme.onSurfaceVariant);

    return ValueListenableBuilder<PartsCoupon?>(
      valueListenable: PartsCoupon.current,
      builder: (context, coupon, _) {
        final sub = _round2(widget.cubit.subtotal);
        final discount =
            coupon == null ? 0.0 : coupon.amount.clamp(0.0, sub).toDouble();
        final base = _round2(sub - discount);
        final total = _round2(base + _round2(base * _kVatRate));

        Widget row(String label, Widget value, {Color? color}) =>
            ConstrainedBox(
              // Board `.li`: 52pt rows.
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: context.rs(16), vertical: context.rs(6)),
                child: Row(children: [
                  Expanded(
                    child: Text(label,
                        style: TextStyle(
                            fontSize: context.rf(TypeScale.bodyLarge), color: color)),
                  ),
                  value,
                ]),
              ),
            );
        Widget money(double v, {Color? color, bool minus = false}) =>
            Text.rich(
              TextSpan(children: [
                if (minus) const TextSpan(text: '− '),
                riyalSpan(fontSize: context.rf(TypeScale.label), color: color),
                TextSpan(text: formatPrice(v)),
              ]),
              textDirection: TextDirection.ltr,
              style: TextStyle(
                  fontSize: context.rf(TypeScale.label),
                  fontStyle: FontStyle.normal,
                  color: color),
            );

        final list = ListView(
          padding: EdgeInsets.fromLTRB(
              context.rs(16), context.rs(14), context.rs(16), context.rs(24)),
          children: [
            // Board PartsCart: «لكامري 2024 · ABC 12•• · الاستلام من الفرع»
            // (home delivery is FeatureFlags.partsHomeDelivery, off).
            if (activeCarLabel(context) case final car?)
              Padding(
                padding: EdgeInsetsDirectional.only(
                    start: context.rs(4), bottom: context.rs(12)),
                child: Text(t.pcCartFor(car),
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.label),
                        color: scheme.onSurfaceVariant)),
              ),
            // Staggered entrance (fadeIn + slideY .2, 80 ms apart).
            for (final (n, it) in widget.items.indexed)
              Padding(
                padding: EdgeInsets.only(bottom: context.rs(14)),
                child: _CartLine(item: it, lang: lang, cubit: widget.cubit),
              ).staggerIn(n),
            // Board Checkout «الاستلام من فرع الخبر · جاهز …»
            // (FeatureFlags.partsPickupEstimate; off → nothing).
            if (FeatureSwitches.partsPickupEstimate)
              CartPickupLine(items: widget.items),
            FutureBuilder<List<WalletCoupon>>(
              future: _coupons,
              builder: (context, snap) {
                final coupons = snap.data ?? const <WalletCoupon>[];
                if (coupons.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsetsDirectional.fromSTEB(
                          context.rs(4), context.rs(6), context.rs(4),
                          context.rs(14)),
                      child: Semantics(
                        container: true,
                        header: true,
                        child: Text(t.cpnsYours, style: sec),
                      ),
                    ),
                    for (final c in coupons)
                      _WideCouponTile(
                        coupon: c,
                        lang: lang,
                        applied: coupon?.code == c.code,
                        busy: _applying == c.code,
                        onTap: () => _toggle(c),
                        subtotal: sub,
                      ),
                  ],
                );
              },
            ),
            // «رمز القسيمة»: label, the code field and «تطبيق».
            Padding(
              padding: EdgeInsets.only(bottom: context.rs(6)),
              child: Text(t.cpnsCodeLabel, style: sec),
            ),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: TextField(
                  controller: _code,
                  textCapitalization: TextCapitalization.characters,
                  onSubmitted: (_) => _apply(),
                  decoration: InputDecoration(
                    hintText: t.cpnsCodeHint,
                    errorText: _invalid ? t.pcCouponInvalid : null,
                    filled: true,
                    fillColor: scheme.surface,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 14),
                    border: OutlineInputBorder(
                        borderRadius: Corners.media,
                        borderSide: BorderSide(color: scheme.outline)),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: Corners.media,
                        borderSide: BorderSide(color: scheme.outline)),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: Corners.media,
                        borderSide:
                            BorderSide(color: scheme.onSurface, width: 2)),
                  ),
                ),
              ),
              SizedBox(width: context.rs(8)),
              OutlinedButton(
                onPressed: _busy ? null : _apply,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(64, 52),
                  backgroundColor: scheme.surface,
                  foregroundColor: scheme.onSurface,
                  shape: RoundedRectangleBorder(
                      borderRadius: Corners.media),
                  textStyle: TextStyle(
                      fontFamily: kAppFontFamily,
                      fontSize: context.rf(TypeScale.title),
                      fontWeight: FontWeight.w700),
                ),
                child: _busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(t.pcApply),
              ),
            ]),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () => context.push(Routes.coupons),
                style: TextButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  padding: EdgeInsets.symmetric(horizontal: context.rs(4)),
                  foregroundColor: scheme.onSurface,
                  textStyle: TextStyle(
                      fontFamily: kAppFontFamily,
                      fontSize: context.rf(TypeScale.body),
                      fontWeight: FontWeight.w400),
                ),
                child: Text(t.pcMyCoupons),
              ),
            ),
            SizedBox(height: context.rs(8)),
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: softCardDecoration(context, radius: 20),
              child: Column(children: [
                row(t.pcSumLabel, money(sub, color: scheme.onSurface)),
                if (discount > 0 && coupon != null) ...[
                  Divider(
                      height: 1, indent: 16, color: scheme.outlineVariant),
                  row(t.pcCouponOff(coupon.code),
                      money(discount, color: scheme.primary, minus: true),
                      color: scheme.primary),
                ],
                // Shipping, as the checkout prices it: branch pickup is
                // free; home delivery (when enabled) is quoted by address.
                Divider(height: 1, indent: 16, color: scheme.outlineVariant),
                row(t.pcBranchPickupLine,
                    Text(t.pcPickupFree,
                        style: TextStyle(fontSize: context.rf(TypeScale.label)))),
                if (FeatureFlags.partsHomeDelivery) ...[
                  Divider(
                      height: 1, indent: 16, color: scheme.outlineVariant),
                  row(t.pcDelivery,
                      Text(t.pcDeliveryByAddress,
                          style: TextStyle(fontSize: context.rf(TypeScale.label)))),
                ],
              ]),
            ),
            SizedBox(height: context.rs(14)),
            PayStrip(
              payContext: PayContext.parts,
              onTap: () => PayMethodsScreen.open(context),
            ),
          ],
        );

        // Board checkout sheet: white, 26pt top corners; the floating tab
        // bar sits over its lower part (MediaQuery bottom = its clearance).
        final sheet = Container(
          width: double.infinity,
          padding: EdgeInsetsDirectional.fromSTEB(context.rs(20),
              context.rs(16), context.rs(20),
              MediaQuery.paddingOf(context).bottom + context.rs(16)),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
            border: Border(top: BorderSide(color: scheme.outlineVariant)),
          ),
          // Board PartsCart: the total at the start, «إتمام الطلب» beside
          // it; stacked (button full width) when its one-line label would
          // not fit 45% of the row (text-fit rule).
          child: LayoutBuilder(builder: (context, box) {
            final label = TextStyle(
                fontFamily: kAppFontFamily,
                fontSize: context.rf(TypeScale.button),
                fontWeight: FontWeight.w700);
            final tp = TextPainter(
              text: TextSpan(text: t.pcCheckout, style: label),
              textDirection: Directionality.of(context),
              textScaler: MediaQuery.textScalerOf(context),
              maxLines: 1,
            )..layout();
            final side = tp.width + context.rs(48) <= box.maxWidth * 0.45;
            tp.dispose();
            final totals = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                      WordSafeText(t.pmTotalVat,
                          style: TextStyle(
                              fontSize: context.rf(TypeScale.small),
                              color: scheme.onSurfaceVariant)),
                      if (discount > 0 && coupon != null)
                        Text.rich(
                          payMessageWithAmount(
                            (a) => t.pcSavedWith(a, coupon.code),
                            discount,
                            fontSize: context.rf(TypeScale.small),
                            color: scheme.primary,
                            weight: FontWeight.w700,
                          ),
                          style: TextStyle(
                              fontSize: context.rf(TypeScale.small),
                              fontWeight: FontWeight.w700,
                              color: scheme.primary),
                        ),
                FadeNumber(
                  value: total,
                  builder: (context, v) => PriceText(
                    price: v,
                    currency: '',
                    contactForPrice: '',
                    fontSize: context.rf(24),
                  ),
                ),
              ],
            );
            final button = FilledButton(
              style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 52),
                  padding: EdgeInsets.symmetric(horizontal: context.rs(24)),
                  textStyle: label),
              onPressed: () => context.push(Routes.partsCheckout),
              child: Text(t.pcCheckout, softWrap: false),
            );
            return side
                ? Row(children: [
                    Expanded(child: totals),
                    SizedBox(width: context.rs(12)),
                    button,
                  ])
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      totals,
                      SizedBox(height: context.rs(12)),
                      button,
                    ],
                  );
          }),
        );
        return Column(children: [Expanded(child: list), sheet]);
      },
    );
  }
}

/// Cart board line: a white card — the part tile, name, «متوافق مع …»
/// (the active garage car; hidden without one), the price, and the 44pt
/// «+ n −» pill (− turns into remove at one).
final class _CartLine extends StatelessWidget {
  const _CartLine(
      {required this.item, required this.lang, required this.cubit});

  final PartsCartItem item;
  final String lang;
  final PartsCartCubit cubit;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final car = activeCarLabel(context);
    Widget step(IconData icon, String tip, VoidCallback? onTap) => IconButton(
          tooltip: tip,
          onPressed: onTap,
          icon: Icon(icon, size: 18),
          style: IconButton.styleFrom(
              minimumSize: const Size(44, 44),
              foregroundColor: scheme.onSurface),
        );
    return Container(
      padding: EdgeInsets.all(context.rs(16)),
      decoration: softCardDecoration(context, radius: 20),
      child: Row(children: [
        Container(
          width: 72,
          height: 64,
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: Corners.media,
          ),
          clipBehavior: Clip.antiAlias,
          child: (item.image ?? '').isEmpty
              ? iconGlyph(cartPartIcon(item.name('ar')),
                  size: 34, color: scheme.onSurfaceVariant)
              : AppMedia(kind: MediaKind.partTile, url: item.image, decodeWidth: 72),
        ),
        SizedBox(width: context.rs(12)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WordSafeText(item.name(lang),
                  maxLines: context.lines(2),
                  style: TextStyle(
                      fontSize: context.rf(TypeScale.bodyLarge), fontWeight: FontWeight.w700)),
              if (item.installWithService) PartInstallNote(item: item),
              PartStockNote(item: item),
              // Branch status from the part's cached availability.
              PartLineAvailability(
                guid: item.guid,
                lang: lang,
                leadDays: item.leadDays,
              ),
              if (car != null)
                Padding(
                  padding: EdgeInsets.only(top: context.rs(4)),
                  child: Text(t.pcFitsCar(car),
                      style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          color: scheme.onSurfaceVariant)),
                ),
              SizedBox(height: context.rs(4)),
              PriceText(
                  price: item.price,
                  currency: '',
                  contactForPrice: t.homeContactForPrice,
                  fontSize: context.rf(TypeScale.label)),
            ],
          ),
        ),
        SizedBox(width: context.rs(8)),
        Container(
          constraints: const BoxConstraints(minHeight: 44),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: Corners.pill,
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            step(
                Icons.add_rounded,
                t.a11yIncrease,
                item.maxQty != null && item.qty >= item.maxQty!
                    ? null
                    : () => cubit.setQty(item.guid, item.qty + 1)),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 20),
              child: Text('${item.qty}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: context.rf(TypeScale.subtitle), fontWeight: FontWeight.w700)),
            ),
            item.qty <= 1
                ? step(Icons.delete_outline_rounded, t.pcRemove, () {
                    cubit.remove(item.guid);
                    if (cubit.state.isEmpty) PartsCoupon.current.value = null;
                  })
                : step(Icons.remove_rounded, t.a11yDecrease,
                    () => cubit.setQty(item.guid, item.qty - 1)),
          ]),
        ),
      ]),
    );
  }
}

/// iPad_/Fold_Cart: the items, «قسائمك» (tap to apply, same server check
/// as the code box) and the code box on the start side; «الدفع» — the
/// shared method picker, the totals (checkout maths, VAT on top) and the
/// method's pay button — on the end side. Pay opens the same checkout
/// (branch + contact) on the chosen method; no new calls.
final class _WideCart extends StatefulWidget {
  const _WideCart({
    required this.items,
    required this.lang,
    required this.cubit,
    this.foldTitle,
  });

  final Widget? foldTitle;
  final List<PartsCartItem> items;
  final String lang;
  final PartsCartCubit cubit;

  @override
  State<_WideCart> createState() => _WideCartState();
}

final class _WideCartState extends State<_WideCart> {
  PaySelection _sel = PartsCoupon.paySelection ??
      PaySelection.initial(PayContext.parts, ios: payIsApple);
  late final Future<List<WalletCoupon>> _coupons = _loadCoupons();
  String? _applying;

  Future<List<WalletCoupon>> _loadCoupons() async {
    try {
      final brand = sl<ThemeCubit>().state.brandKey == 'lexus' ? 2 : 1;
      final now = DateTime.now();
      final all =
          await CouponWalletRepository(sl<ApiClient>()).myCoupons(brand: brand);
      return all
          .where((c) =>
              c.renderableAt(now) &&
              (c.scope == CouponScope.parts || c.scope == CouponScope.unknown))
          .take(3)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _toggle(WalletCoupon c) async {
    final code = c.code ?? '';
    if (code.isEmpty || _applying != null) return;
    if (PartsCoupon.current.value?.code == code) {
      PartsCoupon.current.value = null;
      return;
    }
    setState(() => _applying = code);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final t = AppLocalizations.of(context);
    try {
      await applyPartsCoupon(widget.items, code);
    } on LoadFailure {
      messenger?.showSnackBar(
          SnackBar(content: Text(t.partsCouponCheckFailed)));
    }
    if (mounted) setState(() => _applying = null);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = widget.lang;
    Widget heading(String text, {Widget? trailing}) => Padding(
          padding: EdgeInsets.only(
              top: context.rs(18), bottom: context.rs(10)),
          child: Row(children: [
            Expanded(
              child: Semantics(
                container: true,
                header: true,
                child: Text(text,
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.bodyLarge),
                        fontWeight: FontWeight.w800)),
              ),
            ),
            ?trailing,
          ]),
        );

    // Fold_Cart: two equal panes on the page (no white pane cards), the
    // pay button in a bar flush on the end pane's foot.
    final fold = isFoldOpen(context);
    final start = ListView(
      padding: EdgeInsets.fromLTRB(context.rs(16), context.rs(8),
          context.rs(16), context.rs(24) + (fold ? MediaQuery.paddingOf(context).bottom : 0)),
      children: [
        // Staggered entrance (fadeIn + slideY .2, 80 ms apart).
        for (final (n, it) in widget.items.indexed)
          Padding(
            padding: EdgeInsets.only(bottom: context.rs(10)),
            child: fold
                // Fold_Cart: each line is a white card on the page.
                ? Material(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(22),
                    clipBehavior: Clip.antiAlias,
                    child: Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: context.rs(16)),
                      child: _WideCartLine(
                          item: it, lang: lang, cubit: widget.cubit),
                    ),
                  )
                : _WideCartLine(item: it, lang: lang, cubit: widget.cubit),
          ).staggerIn(n),
        FutureBuilder<List<WalletCoupon>>(
          future: _coupons,
          builder: (context, snap) {
            final list = snap.data ?? const <WalletCoupon>[];
            // No coupons to offer: the code box alone (its totals live in
            // the payment pane). With coupons, the board's «قسائمك» card
            // replaces it; «كل القسائم» opens the wallet and its code entry.
            if (list.isEmpty) {
              if (snap.connectionState != ConnectionState.done) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: EdgeInsets.only(top: context.rs(8)),
                child: const _CartSummary(compact: true),
              );
            }
            return ValueListenableBuilder<PartsCoupon?>(
              valueListenable: PartsCoupon.current,
              builder: (context, applied, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  heading(
                    t.cpnsYours,
                    trailing: TextButton(
                      onPressed: () => context.push(Routes.coupons),
                      style: TextButton.styleFrom(
                          foregroundColor: AppPalette.of(context).link,
                          minimumSize: const Size(44, 44)),
                      child: Text(t.pcAllCoupons,
                          style: TextStyle(
                              fontSize: context.rf(TypeScale.label),
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                  for (final c in list)
                    _WideCouponTile(
                      coupon: c,
                      lang: lang,
                      applied: applied?.code == c.code,
                      busy: _applying == c.code,
                      onTap: () => _toggle(c),
                      subtotal: _round2(widget.cubit.subtotal),
                    ),
                  // A code applied from the box (not one of these) keeps
                  // the box, so it can still be changed or removed.
                  if (applied != null && !list.any((c) => c.code == applied.code))
                    Padding(
                      padding: EdgeInsets.only(top: context.rs(8)),
                      child: const _CartSummary(compact: true),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );

    final end = ValueListenableBuilder<PartsCoupon?>(
      valueListenable: PartsCoupon.current,
      builder: (context, coupon, _) {
        final sub = _round2(widget.cubit.subtotal);
        final discount =
            coupon == null ? 0.0 : coupon.amount.clamp(0.0, sub).toDouble();
        final base = _round2(sub - discount);
        final tax = _round2(base * _kVatRate);
        final total = _round2(base + tax);
        Widget line(String label, double v,
                {bool strong = false, bool minus = false}) =>
            Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: EdgeInsets.symmetric(vertical: context.rs(8)),
              decoration: BoxDecoration(
                border: Border(
                    bottom: BorderSide(color: scheme.outlineVariant)),
              ),
              child: Row(children: [
                Expanded(
                  child: Text(label,
                      style: TextStyle(
                          fontSize: context.rf(strong ? 15 : 13),
                          fontWeight:
                              strong ? FontWeight.w700 : FontWeight.w400,
                          color: strong
                              ? scheme.onSurface
                              : scheme.onSurfaceVariant)),
                ),
                if (minus)
                  Text('− ',
                      style: TextStyle(
                          fontSize: context.rf(TypeScale.label),
                          fontWeight: FontWeight.w700)),
                PriceText(
                  price: v,
                  currency: t.currency,
                  contactForPrice: '',
                  fontSize: context.rf(strong ? 17 : 13),
                ),
              ]),
            );
        final cta = PayCta(
          total: total,
          selection: _sel,
          showHeader: false,
          // Same checkout (branch + contact, same payload) on the
          // method chosen here.
          onPay: () {
            PartsCoupon.paySelection = _sel;
            context.push(Routes.partsCheckout);
          },
        );
        final list = ListView(
          padding: EdgeInsets.fromLTRB(context.rs(16),
              context.rs(fold ? 12 : 8), context.rs(16), context.rs(24)),
          children: [
            Semantics(
              container: true,
              header: true,
              child: Text(t.pcPayHeading,
                  style: TextStyle(
                      fontSize: context.rf(TypeScale.headline), fontWeight: FontWeight.w800)),
            ),
            SizedBox(height: context.rs(12)),
            PayMethodsSection(
              payContext: PayContext.parts,
              total: total,
              selection: _sel,
              onChanged: (v) => setState(() => _sel = v),
            ),
            SizedBox(height: context.rs(16)),
            line(t.pcSumLabel, sub),
            if (discount > 0 && coupon != null)
              line(t.pcCouponDiscount(coupon.code), discount, minus: true),
            line(t.pcVat, tax),
            // Shipping as the checkout prices it (branch pickup: free).
            Padding(
              padding: EdgeInsets.symmetric(vertical: context.rs(4)),
              child: Row(children: [
                Expanded(child: Text(t.pcBranchPickupLine)),
                Text(t.pcPickupFree),
              ]),
            ),
            line(t.pmTotalVat, total, strong: true),
            if (!fold) ...[
              SizedBox(height: context.rs(16)),
              cta,
            ],
          ],
        );
        if (!fold) return list;
        return Column(children: [
          Expanded(child: list),
          Material(
            color: scheme.surface,
            child: Padding(
              padding: EdgeInsets.fromLTRB(context.rs(16), context.rs(14),
                  context.rs(16),
                  context.rs(14) + MediaQuery.paddingOf(context).bottom),
              child: cta,
            ),
          ),
        ]);
      },
    );

    Widget card(Widget child) => Material(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: child,
        );
    if (fold) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(children: [
              ?widget.foldTitle,
              Expanded(child: start),
            ]),
          ),
          Expanded(child: end),
        ],
      );
    }
    // iPad_Cart: two white panes — the cart, then the payment.
    return Padding(
      padding: EdgeInsets.fromLTRB(
          context.rs(16), context.rs(8), context.rs(16), context.rs(16)),
      child: LayoutBuilder(
        builder: (context, box) => Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // iPad: the cart pane is the wider one (≈54/46, board);
            // an open fold splits at the hinge in equal halves.
            Expanded(flex: fold ? 1 : 54, child: card(start)),
            SizedBox(width: context.rs(16)),
            Expanded(flex: fold ? 1 : 46, child: card(end)),
          ],
        ),
      ),
    );
  }
}

/// Wide cart line (iPad_/Fold_Cart): icon tile, name, part no., a 44pt
/// − n + pill and the line total; remove stays one tap away.
final class _WideCartLine extends StatelessWidget {
  const _WideCartLine(
      {required this.item, required this.lang, required this.cubit});

  final PartsCartItem item;
  final String lang;
  final PartsCartCubit cubit;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    Widget step(IconData icon, String tip, VoidCallback? onTap) => IconButton(
          tooltip: tip,
          onPressed: onTap,
          icon: Icon(icon, size: 18),
          style: IconButton.styleFrom(
              minimumSize: const Size(40, 40),
              foregroundColor: scheme.onSurface),
        );
    final stepper = Container(
      decoration: BoxDecoration(
        borderRadius: Corners.pill,
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        step(
            Icons.add_rounded,
            t.a11yIncrease,
            item.maxQty != null && item.qty >= item.maxQty!
                ? null
                : () => cubit.setQty(item.guid, item.qty + 1)),
        Text('${item.qty}',
            style: TextStyle(
                fontSize: context.rf(TypeScale.bodyLarge), fontWeight: FontWeight.w700)),
        item.qty <= 1
            ? step(Icons.delete_outline_rounded, t.pcRemove, () {
                cubit.remove(item.guid);
                if (cubit.state.isEmpty) PartsCoupon.current.value = null;
              })
            : step(Icons.remove_rounded, t.a11yDecrease,
                () => cubit.setQty(item.guid, item.qty - 1)),
      ]),
    );
    // «لـكامري 2024» — the active garage car (hidden without one).
    final car = activeCarLabel(context);
    final price = PriceText(
      price: item.lineTotal,
      currency: t.currency,
      contactForPrice: t.homeContactForPrice,
      fontSize: context.rf(TypeScale.bodyLarge),
    );
    return LayoutBuilder(builder: (context, box) {
    // Fold_Cart only: the stepper and price drop under the name. iPad
    // keeps one line (icon · name/part no · stepper · price).
    final narrow = isFoldOpen(context) || box.maxWidth < (context.largeText ? 520 : 340);
    return Container(
      padding: EdgeInsets.symmetric(vertical: context.rs(12)),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Row(crossAxisAlignment: narrow ? CrossAxisAlignment.start : CrossAxisAlignment.center, children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: Corners.media,
          ),
          // The part's category icon (store mapping: filter → filter…).
          child: (item.image ?? '').isEmpty
              ? iconGlyph(cartPartIcon(item.name('ar'), wide: true),
                  size: IconSizes.l, color: scheme.onSurface)
              : AppMedia(kind: MediaKind.partTile, url: item.image, decodeWidth: 56),
        ),
        SizedBox(width: context.rs(12)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WordSafeText(item.name(lang),
                  maxLines: context.lines(2),
                  style: TextStyle(
                      fontSize: context.rf(TypeScale.bodyLarge), fontWeight: FontWeight.w700)),
              if (item.installWithService) PartInstallNote(item: item),
              PartStockNote(item: item),
              // Branch status from the part's cached availability.
              PartLineAvailability(
                guid: item.guid,
                lang: lang,
                leadDays: item.leadDays,
              ),
              if ((item.productNo ?? '').isNotEmpty)
                Text(item.productNo!,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.clip,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        color: scheme.onSurfaceVariant)),
              if (car != null)
                Text(t.pcForCar(car),
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        color: scheme.onSurfaceVariant)),
              if (narrow) ...[
                SizedBox(height: context.rs(8)),
                Row(children: [
                  stepper,
                  const Spacer(),
                  price,
                ]),
              ],
            ],
          ),
        ),
        if (!narrow) ...[
          SizedBox(width: context.rs(10)),
          stepper,
          SizedBox(width: context.rs(14)),
          price,
        ],
      ]),
    );
    });
  }
}

/// «قسائمك» row: radio check, title, code · days left, «مطبّقة» when on.
final class _WideCouponTile extends StatelessWidget {
  const _WideCouponTile({
    required this.coupon,
    required this.lang,
    required this.applied,
    required this.busy,
    required this.onTap,
    this.subtotal,
  });

  final WalletCoupon coupon;
  final String lang;
  final bool applied;
  final bool busy;
  final VoidCallback onTap;

  /// Cart subtotal: under the coupon's minimum order the tile shows the
  /// Cart board's locked state (pill, progress, «أضف قطعًا بقيمة …»).
  final double? subtotal;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final days = coupon.daysLeft(DateTime.now());
    final sub = [
      coupon.code ?? '',
      if (days != null) t.pcCouponEnds(days),
    ].where((x) => x.isNotEmpty).join(' · ');
    final min = coupon.minOrder ?? 0;
    final have = subtotal ?? 0;
    final locked = !applied && subtotal != null && min > 0 && have < min;
    return Padding(
      padding: EdgeInsets.only(bottom: context.rs(10)),
      child: Semantics(
        button: true,
        enabled: !locked,
        checked: applied,
        child: Material(
          color: scheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: Corners.tile,
            side: BorderSide(
              color: applied ? scheme.primary : scheme.outlineVariant,
              width: applied ? 2 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: Corners.tile,
            onTap: busy || locked ? null : onTap,
            child: Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: context.rs(14), vertical: context.rs(12)),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                Row(children: [
                busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Icon(
                        applied
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 22,
                        color: applied
                            ? scheme.primary
                            : scheme.onSurfaceVariant
                                .withValues(alpha: 0.8)),
                SizedBox(width: context.rs(12)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // «150 ﷼ خصم على القطع»: the app's riyal glyph.
                      RiyalText(coupon.title(lang),
                          style: TextStyle(
                              fontSize: context.rf(TypeScale.body),
                              fontWeight: FontWeight.w700)),
                      if (locked)
                        Text.rich(
                          payMessageWithAmount(
                            t.pcCouponAddToUnlock,
                            min - have,
                            fontSize: context.rf(TypeScale.small),
                            color: scheme.onSurfaceVariant,
                          ),
                          style: TextStyle(
                              fontSize: context.rf(TypeScale.small),
                              color: scheme.onSurfaceVariant),
                        )
                      else if (sub.isNotEmpty)
                        Text(sub,
                            style: TextStyle(
                                fontSize: context.rf(TypeScale.small),
                                color: scheme.onSurfaceVariant)),
                    ],
                  ),
                ),
                if (applied)
                  Text(t.pcCouponApplied,
                      style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          fontWeight: FontWeight.w700,
                          color: scheme.primary))
                else if (locked)
                  Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: context.rs(8), vertical: context.rs(3)),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: Corners.pill,
                    ),
                    child: Text(t.pcCouponLocked,
                        style: TextStyle(
                            fontSize: context.rf(TypeScale.caption),
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurfaceVariant)),
                  ),
              ]),
                // Progress toward the minimum order (board: thin ink bar).
                if (locked) ...[
                  SizedBox(height: context.rs(10)),
                  Padding(
                    padding: EdgeInsetsDirectional.only(
                        start: context.rs(34)),
                    child: ExcludeSemantics(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          value: (have / min).clamp(0.0, 1.0),
                          minHeight: 4,
                          color: scheme.onSurface,
                          backgroundColor: scheme.surfaceContainerHighest,
                        ),
                      ),
                    ),
                  ),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

final class _CartSummary extends StatefulWidget {
  const _CartSummary({this.compact = false});

  /// Wide cart: only the code box (totals + checkout live in the pay pane).
  final bool compact;

  @override
  State<_CartSummary> createState() => _CartSummaryState();
}

final class _CartSummaryState extends State<_CartSummary> {
  final _code = TextEditingController();
  bool _busy = false;
  bool _invalid = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    final code = _code.text.trim();
    if (code.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _invalid = false;
    });
    final cubit = context.read<PartsCartCubit>();
    final messenger = ScaffoldMessenger.maybeOf(context);
    final t = AppLocalizations.of(context);
    final bool valid;
    try {
      valid = await applyPartsCoupon(cubit.state, code);
    } on LoadFailure {
      // "Couldn't check", never «رمز غير صالح» for a dropped connection.
      if (mounted) setState(() => _busy = false);
      messenger?.showSnackBar(
          SnackBar(content: Text(t.partsCouponCheckFailed)));
      return;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _invalid = !valid;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final cubit = context.watch<PartsCartCubit>();
    final sub = _round2(cubit.subtotal);

    return ValueListenableBuilder<PartsCoupon?>(
      valueListenable: PartsCoupon.current,
      builder: (context, coupon, _) {
        final discount =
            coupon == null ? 0.0 : coupon.amount.clamp(0.0, sub).toDouble();
        final total = _round2(sub - discount);
        return Container(
          padding: EdgeInsets.all(context.rs(16)),
          decoration: softCardDecoration(context, radius: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!widget.compact) ...[
              Text(t.pcSummary,
                  style: TextStyle(
                      fontSize: context.rf(TypeScale.bodyLarge), fontWeight: FontWeight.w700)),
              SizedBox(height: context.rs(12)),
              ],
              // Coupon box — server-validated, order-level discount.
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: _code,
                    decoration: InputDecoration(
                      hintText: t.pcCoupon,
                      hintStyle: TextStyle(
                          fontSize: context.rf(11.5),
                          color: scheme.onSurfaceVariant),
                      prefixIcon: const Icon(Icons.sell_outlined, size: 17),
                      isDense: true,
                      errorText: _invalid ? t.pcCouponInvalid : null,
                      border: OutlineInputBorder(
                          borderRadius: Corners.pill),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                    ),
                  ),
                ),
                SizedBox(width: context.rs(8)),
                FilledButton(
                  style: FilledButton.styleFrom(
                      padding: EdgeInsets.symmetric(
                          horizontal: context.rs(18),
                          vertical: context.rs(11))),
                  onPressed: _busy ? null : _apply,
                  child: _busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(t.pcApply),
                ),
              ]),
              if (!widget.compact) ...[
              SizedBox(height: context.rs(14)),
              _amountRow(context, t.pcSubtotal, sub),
              if (discount > 0)
                _amountRow(context, t.pcDiscount, -discount,
                    color: Theme.of(context).colorScheme.onSurface),
              Divider(
                  height: context.rs(20),
                  color: scheme.outline.withValues(alpha: 0.35)),
              _amountRow(context, t.pcTotal, total, big: true),
              SizedBox(height: context.rs(14)),
              FilledButton(
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                    textStyle: TextStyle(fontFamily: kAppFontFamily, 
                        fontSize: context.rf(TypeScale.body),
                        fontWeight: FontWeight.w700)),
                onPressed: () => context.push(Routes.partsCheckout),
                child: Text(t.pcCheckout),
              ),
              SizedBox(height: context.rs(8)),
              Center(
                child: TextButton(
                  onPressed: () => returnTo(context, Routes.parts),
                  child: Text(t.pcContinue,
                      style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          fontWeight: FontWeight.w700)),
                ),
              ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _amountRow(BuildContext context, String label, double value,
      {bool big = false, Color? color}) {
    return Padding(
      padding: EdgeInsets.only(bottom: context.rs(6)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: context.rf(big ? 14 : 12),
                  fontWeight: big ? FontWeight.w700 : FontWeight.w600)),
          // The total crossfades to its new value after a qty / coupon change.
          if (big)
            FadeNumber(
              value: value.abs(),
              builder: (context, v) => PriceText(
                  price: v,
                  currency: '',
                  contactForPrice: '',
                  fontSize: context.rf(TypeScale.subtitle),
                  color: color),
            )
          else
            PriceText(
                price: value.abs(),
                currency: '',
                contactForPrice: '',
                fontSize: context.rf(12.5),
                color: color),
        ],
      ),
    );
  }
}

/* ─────────────────────────── Checkout ─────────────────────────── */

enum _PayId { myfatoorah, tabby, tamara, sadad }

extension on _PayId {
  String get method => switch (this) {
        _PayId.myfatoorah => 'myFatoorah',
        _PayId.tabby => 'tabby',
        _PayId.tamara => 'tamara',
        _PayId.sadad => 'sadad',
      };
}

/// إتمام الطلب والدفع — the website's /parts/checkout, mobile-native and
/// BRANCH PICKUP ONLY (no delivery): branch + contact + payment method +
/// VAT summary → Site_SpareParts_Payment → gateway WebView / Sadad number.
final class PartsCheckoutScreen extends StatefulWidget {
  const PartsCheckoutScreen({super.key});

  @override
  State<PartsCheckoutScreen> createState() => _PartsCheckoutScreenState();
}

final class _PartsCheckoutScreenState extends State<PartsCheckoutScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();

  List<MaintBranch> _branches = const [];

  /// The pickup branches could not load (r31 #28): the row offers retry.
  bool _branchesFailed = false;

  Future<void> _loadBranches() async {
    try {
      final b = await ProtectionRepository(
        sl<ApiClient>(),
      ).branches(strict: true);
      if (!mounted) return;
      setState(() {
        _branchesFailed = false;
        _branches = b;
        _branchId = b.firstOrNull?.id;
      });
      _loadEstimate();
    } on LoadFailure {
      if (mounted) setState(() => _branchesFailed = true);
    }
  }
  String? _branchId;

  // Home delivery (FeatureFlags.partsHomeDelivery): never true while the
  // flag is off, so the checkout payload stays exactly as before.
  bool _delivery = false;
  final _city = TextEditingController();
  final _address = TextEditingController();
  PartsDeliveryQuote? _quote;
  bool _quoting = false;

  /// The contact row opens the editable fields (always open when empty).
  bool _editContact = false;

  double get _shipping =>
      _delivery && (_quote?.available ?? false) ? (_quote?.fee ?? 0) : 0;

  Future<void> _fetchQuote() async {
    final user = sl<AuthBloc>().state.user;
    if (user == null ||
        _city.text.trim().isEmpty ||
        _address.text.trim().isEmpty) {
      return;
    }
    final cart = context.read<PartsCartCubit>();
    setState(() => _quoting = true);
    final q = await PartsDeliveryRepository(sl<ApiClient>()).quote(
      userId: user.userId,
      city: _city.text.trim(),
      address: _address.text.trim(),
      products: [
        for (final i in cart.state)
          {'id': i.productId ?? i.guid, 'quantity': i.qty},
      ],
    );
    if (!mounted) return;
    setState(() {
      _quoting = false;
      _quote = q;
    });
  }
  // Opens on the method picked in the wide cart, when there was one.
  PaySelection _sel = PartsCoupon.paySelection ??
      PaySelection.initial(PayContext.parts, ios: payIsApple);

  /// Existing backend channel per method: Apple Pay, card and STC Pay all
  /// go through MyFatoorah; BNPL to the chosen provider; SADAD as before.
  _PayId get _pay => switch (_sel.method) {
        PayMethod.applePay || PayMethod.card || PayMethod.stcPay =>
          _PayId.myfatoorah,
        PayMethod.bnpl => _sel.provider == BnplProvider.tabby
            ? _PayId.tabby
            : _PayId.tamara,
        PayMethod.sadad => _PayId.sadad,
      };

  bool _busy = false;
  bool _fieldError = false;
  String? _error;
  String? _sadad;
  String? _orderId;
  bool _success = false;

  /// PartsCheckout «من الفرع · اليوم بعد 4:00 م · مجانًا»
  /// (FeatureFlags.partsPickupEstimate); null while off.
  PartsPickupEstimate? _estimate;

  void _loadEstimate() {
    if (!FeatureSwitches.partsPickupEstimate) return;
    final branch = _branchId;
    PickupEstimates.load(branch, context.read<PartsCartCubit>().state).then(
      (e) {
        if (mounted && branch == _branchId) setState(() => _estimate = e);
      },
    );
  }

  String _branchSub(AppLocalizations t, String lang) {
    final e = _estimate;
    return e == null
        ? t.pcPickupFree
        : '${pickupWhen(t, e.readyAt, lang)} · ${t.pcPickupFree}';
  }

  /// PurchaseDone «جاهز للاستلام» (FeatureFlags.partsPickupReadyTime);
  /// always null while the flag is off.
  DateTime? _readyAt;

  /// PurchaseDone: what was ordered and paid, kept before the cart clears.
  List<PartsDoneLine> _doneLines = const [];
  double _donePaid = 0;

  @override
  void initState() {
    super.initState();
    final user = sl<AuthBloc>().state.user;
    final lang = sl<LocaleCubit>().state.languageCode;
    _name.text = user?.displayName(lang) ?? '';
    _phone.text = user?.phone ?? '';
    _email.text = user?.email ?? '';
    _loadBranches();
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _email, _city, _address]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _payNow() async {
    // One tap = one order: a second tap while the checkout / gateway is
    // still running sends nothing (_busy is set before the first await).
    if (_busy) return;
    final t = AppLocalizations.of(context);
    final cart = context.read<PartsCartCubit>();
    final user = sl<AuthBloc>().state.user;
    if (user == null) {
      context.push(Routes.signIn);
      return;
    }
    if (_name.text.trim().isEmpty ||
        _phone.text.trim().isEmpty ||
        (!_delivery && _branchId == null) ||
        (_delivery && !(_quote?.available ?? false)) ||
        cart.state.isEmpty) {
      setState(() => _fieldError = true);
      return;
    }
    setState(() {
      _busy = true;
      _fieldError = false;
      _error = null;
    });

    final lang = sl<LocaleCubit>().state.languageCode;
    final sub = _round2(cart.subtotal);
    final coupon = PartsCoupon.current.value;
    final discount =
        coupon == null ? 0.0 : coupon.amount.clamp(0.0, sub).toDouble();
    final base = _round2(sub - discount);
    final tax = _round2(base * _kVatRate);
    final total = _round2(base + tax + _shipping);

    // The website checkout payload, verbatim (branch pickup only).
    final res = await PartsRepository(sl<ApiClient>()).checkout({
      'lang': lang,
      'userId': '${user.userId}',
      'products': [
        for (final i in cart.state)
          {
            'id': i.productId ?? i.guid,
            'quantity': i.qty,
            'price': i.price ?? 0,
            'isStock': i.inStock,
            // Planned (FeatureFlags.partInstallAddon): only on lines the
            // customer chose to have fitted — absent otherwise.
            if (i.installWithService) 'installWithService': true,
            if (i.installWithService) 'installPrice': i.installPrice ?? 0,
          }
      ],
      'finalTotal': total,
      'totalTaxAmount': tax,
      'totalDiscount': discount,
      'amountShipping': _delivery ? _shipping : 0,
      'subAmountTotal': sub,
      'miniDownPayment': 0,
      'paymentAmount': total,
      'methodPayment': _pay.method,
      'paymentTypeId': 'Cash',
      'byBranch': !_delivery,
      'byLocation': _delivery,
      'infoBranch': _delivery ? null : _branchId,
      if (_delivery)
        'infoLocation': {
          'city': _city.text.trim(),
          'address': _address.text.trim(),
        },
      'callbackUrl': PaymentCallbacks.of(
        Localizations.localeOf(context).languageCode,
      ).parts(paid: true),
      if (discount > 0 && coupon != null) 'couponId': coupon.id,
      if (discount > 0) 'couponAmount': discount,
    });

    if (!mounted) return;
    if (res == null) {
      setState(() {
        _busy = false;
        _error = t.offersSubmitFailed;
      });
      return;
    }

    final status = (res['status'] ?? '').toString().toLowerCase();
    final urlPayment = (res['urlPayment'] ?? '').toString();
    final sadad = (res['sadadNumber'] ?? '').toString();
    final orderGuid = (res['orderGuid'] ?? '').toString();
    final orderId = (res['orderId'] ?? '').toString();
    _readyAt = partsReadyAtFrom(res);
    final message = (res['messageError'] ?? '').toString();

    // URL / Sadad WIN over messageError (legacy SP quirk, like the website).
    if (sadad.isNotEmpty && sadad != 'null') {
      cart.clear();
      PartsCoupon.current.value = null;
      setState(() {
        _busy = false;
        _sadad = sadad;
        _orderId = orderId;
      });
      return;
    }
    if (urlPayment.isNotEmpty && urlPayment != 'null') {
      final paid = await Navigator.of(context, rootNavigator: true)
          .push<bool>(MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _PartsGatewayPage(
          url: urlPayment,
          orderGuid: orderGuid,
          payType: _pay.name,
        ),
      ));
      if (!mounted) return;
      if (paid == true) {
        FunnelEvents.partsPurchase(
          value: total,
          items: cart.count,
          orderId: orderId,
        );
        _snapshotDone(cart, total);
        cart.clear();
        PartsCoupon.current.value = null;
        setState(() {
          _busy = false;
          _success = true;
          _orderId = orderId;
        });
      } else {
        setState(() {
          _busy = false;
          _error = t.pcPayFailed;
        });
      }
      return;
    }
    if (status == 'success') {
      FunnelEvents.partsPurchase(
        value: total,
        items: cart.count,
        orderId: orderId,
      );
      _snapshotDone(cart, total);
      cart.clear();
      PartsCoupon.current.value = null;
      setState(() {
        _busy = false;
        _success = true;
        _orderId = orderId;
      });
      return;
    }
    setState(() {
      _busy = false;
      _error = message.isNotEmpty && message != 'null'
          ? message
          : t.offersSubmitFailed;
    });
  }

  void _snapshotDone(PartsCartCubit cart, double total) {
    final lang = sl<LocaleCubit>().state.languageCode;
    _donePaid = total;
    _doneLines = [
      for (final i in cart.state)
        (
          name: (lang == 'ar' ? i.nameAr : i.nameEn) ?? i.nameAr ?? i.nameEn ?? '',
          qty: i.qty,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final cart = context.watch<PartsCartCubit>();

    if (_success && _sadad == null) {
      final branch = _branches.where((b) => b.id == _branchId).firstOrNull;
      final city = (lang == 'ar' ? branch?.cityAr : branch?.cityEn) ?? '';
      return PartsOrderDoneView(
        orderId: _orderId,
        lines: _doneLines,
        branch: _delivery
            ? null
            : [branch?.name(lang) ?? '', city.trim()]
                .where((x) => x.isNotEmpty)
                .join(' · '),
        readyAt: _delivery || _readyAt == null
            ? null
            : formatPickupReady(t, _readyAt!, lang),
        paid: _donePaid,
        method: payMethodName(t, _sel.method),
        invoiceEmailed: _email.text.trim().isNotEmpty,
      );
    }

    if (_success || _sadad != null) {
      return Column(children: [
        SafeArea(bottom: false, child: BackHeader(title: t.pcCheckoutTitle)),
        Expanded(child: _resultView(t, scheme)),
      ]);
    }

    final sub = _round2(cart.subtotal);
    final coupon = PartsCoupon.current.value;
    final discount =
        coupon == null ? 0.0 : coupon.amount.clamp(0.0, sub).toDouble();
    final base = _round2(sub - discount);
    final tax = _round2(base * _kVatRate);
    final total = _round2(base + tax + _shipping);

    InputDecoration deco(String label) => InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: Corners.media),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        );

    // The phone formatted «+966 50 000 0000» and LTR-isolated.
    final contactLine = [_name.text.trim(), formatSaudiPhone(_phone.text)]
        .where((x) => x.isNotEmpty)
        .join(' · ');
    final showContactFields =
        _editContact || _name.text.trim().isEmpty || _phone.text.trim().isEmpty;
    Widget groupRow({
      required Object icon,
      required String label,
      required String value,
      Widget? trailing,
      VoidCallback? onTap,
    }) =>
        Semantics(
          button: onTap != null,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              // Board PartsCheckout `.li`: 52px rows.
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(children: [
                  iconGlyph(icon, size: IconSizes.l, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label,
                            style: TextStyle(
                                fontSize: context.rf(TypeScale.small),
                                color: scheme.onSurfaceVariant)),
                        Text(value,
                            style: TextStyle(
                                fontSize: context.rf(TypeScale.label),
                                fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  ?trailing,
                  if (onTap != null)
                    Icon(Icons.chevron_right_rounded,
                        color: scheme.onSurfaceVariant),
                ]),
              ),
            ),
          ),
        );

    // Mockup PartsCheckout: the order lines, «طريقة الاستلام» radio
    // cards, one group (pickup branch · contact · coupon), payment, the
    // totals, then pay.
    return Column(children: [
      SafeArea(bottom: false, child: BackHeader(title: t.pcCheckout)),
      Expanded(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              context.rs(16), context.rs(8), context.rs(16), context.rs(24)),
          children: [
            // Staggered entrance (fadeIn + slideY .2, 80 ms apart).
            for (final (n, i) in cart.state.indexed)
              Container(
                margin: EdgeInsets.only(bottom: context.rs(10)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: softCardDecoration(context, radius: 20),
                child: Row(children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      borderRadius: Corners.media,
                      gradient: photoStageGradient(context),
                    ),
                    child: (i.image ?? '').isEmpty
                        ? HjGlyphIcon(HjGlyph.tool,
                            size: 22, color: scheme.onSurface)
                        : AppMedia(kind: MediaKind.partTile, url: i.image, decodeWidth: 48),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        WordSafeText('${i.name(lang)} × ${i.qty}',
                            maxLines: context.lines(2),
                            style: TextStyle(
                                fontSize: context.rf(TypeScale.label),
                                fontWeight: FontWeight.w700)),
                        if (i.installWithService) PartInstallNote(item: i),
                        if ((i.productNo ?? '').isNotEmpty)
                          Text(i.productNo!,
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.clip,
                              textDirection: TextDirection.ltr,
                              style: TextStyle(
                                  fontSize: context.rf(TypeScale.small),
                                  color: scheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  PriceText(
                      price: i.lineTotal,
                      currency: t.currency,
                      contactForPrice: '',
                      fontSize: context.rf(TypeScale.label)),
                ]),
              ).staggerIn(n),

            // ── طريقة الاستلام ──
            Padding(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.only(
                        top: context.rs(4), bottom: context.rs(8)),
                    child: Semantics(
                      header: true,
                      container: true,
                      child: Text(t.pcPickupMethod,
                          style: TextStyle(
                              fontSize: context.rf(TypeScale.title),
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                  // Mockup PartsCheckout: radio cards; branch pickup alone
                  // (selected) until home delivery is switched on.
                  if (!FeatureFlags.partsHomeDelivery)
                    _FulfilCard(
                      title: t.pcFromBranch,
                      sub: _branchSub(t, lang),
                      selected: true,
                      onTap: () {},
                    )
                  else
                    // Mockup PartsCheckout: two radio cards side by side.
                    Row(
                      children: [
                        Expanded(
                          child: _FulfilCard(
                            title: t.pcFromBranch,
                            sub: _branchSub(t, lang),
                            selected: !_delivery,
                            onTap: () => setState(() => _delivery = false),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _FulfilCard(
                            title: t.pcDelivery,
                            sub: _quote?.available == true && _quote?.fee != null
                                ? priceLabel(_quote!.fee!)
                                : t.pcDeliveryByAddress,
                            selected: _delivery,
                            onTap: () => setState(() => _delivery = true),
                          ),
                        ),
                      ],
                    ),
                  if (_delivery) ...[
                    SizedBox(height: context.rs(12)),
                    TextField(
                      controller: _city,
                      autofillHints: const [AutofillHints.addressCity],
                      decoration: deco('${t.pcCity} *'),
                      onSubmitted: (_) => _fetchQuote(),
                    ),
                    SizedBox(height: context.rs(10)),
                    TextField(
                      controller: _address,
                      autofillHints: const [AutofillHints.fullStreetAddress],
                      minLines: 1,
                      maxLines: 3,
                      decoration: deco('${t.pcAddress} *'),
                      onSubmitted: (_) => _fetchQuote(),
                    ),
                    SizedBox(height: context.rs(10)),
                    if (_quote != null)
                      RiyalText(
                        _quote!.available
                            ? [
                                '${t.pcDeliveryFee}: ${priceLabel(_quote!.fee ?? 0)}',
                                _quote!.message(lang),
                              ].where((x) => x.isNotEmpty).join(' · ')
                            : (_quote!.message(lang).isNotEmpty
                                ? _quote!.message(lang)
                                : t.pcDeliveryUnavailable),
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(44, 44),
                          foregroundColor: scheme.onSurface,
                        ),
                        onPressed: _quoting ? null : _fetchQuote,
                        child: Text(t.pcGetQuote),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(height: context.rs(12)),

            Material(
              color: scheme.surface,
              borderRadius: Corners.card,
              clipBehavior: Clip.antiAlias,
              child: Column(children: [
                if (!_delivery && _branchesFailed && _branches.isEmpty)
                  ListTile(
                    key: const ValueKey('pickup-branches-error'),
                    minTileHeight: TapTarget.min,
                    leading: Icon(Icons.error_outline_rounded,
                        size: IconSizes.l, color: scheme.error),
                    title: Text(t.stateErrorTitle),
                    trailing: TextButton(
                      onPressed: _loadBranches,
                      child: Text(t.stateRetry),
                    ),
                  )
                else if (!_delivery) ...[
                  Row(children: [
                    const SizedBox(width: 16),
                    Icon(Icons.location_on_outlined,
                        size: IconSizes.l, color: scheme.onSurfaceVariant),
                    Expanded(
                      child: AppDropdownRow<String>(
                        label: t.pcPickupBranch,
                        value: _branchId,
                        hint: t.pcChooseBranch,
                        items: [
                          for (final b in _branches)
                            AppDropdownItem(
                                value: b.id ?? '', label: b.name(lang)),
                        ],
                        onChanged: (v) {
                          setState(() {
                            _branchId = v;
                            _estimate = null;
                          });
                          _loadEstimate();
                        },
                      ),
                    ),
                  ]),
                  Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: scheme.outlineVariant),
                ],
                groupRow(
                  icon: Icons.person_outline_rounded,
                  label: t.pcContact,
                  value: contactLine.isEmpty ? '—' : contactLine,
                  onTap: () => setState(() => _editContact = !_editContact),
                ),
                if (coupon != null && discount > 0) ...[
                  Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: scheme.outlineVariant),
                  groupRow(
                    icon: HjGlyph.offer,
                    label: t.pcCouponRow,
                    value: coupon.code,
                    trailing: Padding(
                      padding: const EdgeInsetsDirectional.only(end: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        textDirection: TextDirection.ltr,
                        children: [
                          Text('−',
                              style: TextStyle(
                                  fontSize: context.rf(TypeScale.label),
                                  fontWeight: FontWeight.w700,
                                  color: _brandInk(context))),
                          PriceText(
                              price: discount,
                              currency: '',
                              contactForPrice: '',
                              fontSize: context.rf(TypeScale.label),
                              color: _brandInk(context)),
                        ],
                      ),
                    ),
                  ),
                ],
              ]),
            ),
            if (showContactFields) ...[
              SizedBox(height: context.rs(10)),
              Row(children: [
                Expanded(
                    child: TextField(
                        autofillHints: const [AutofillHints.name],
                        controller: _name,
                        onChanged: (_) => setState(() {}),
                        decoration: deco('${t.formFullName} *'))),
                SizedBox(width: context.rs(10)),
                Expanded(
                    child: TextField(
                        autofillHints: const [AutofillHints.telephoneNumber],
                        controller: _phone,
                        onChanged: (_) => setState(() {}),
                        keyboardType: TextInputType.phone,
                        textDirection: TextDirection.ltr,
                        decoration: deco('${t.formPhone} *'))),
              ]),
              SizedBox(height: context.rs(10)),
              TextField(
                  autofillHints: const [AutofillHints.email],
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
                  decoration: deco(t.formEmailOptional)),
            ],
            SizedBox(height: context.rs(12)),

            // ── طريقة الدفع ── (the one shared picker)
            PayMethodsSection(
              payContext: PayContext.parts,
              total: total,
              selection: _sel,
              enabled: !_busy,
              onChanged: (v) => setState(() => _sel = v),
            ),
            SizedBox(height: context.rs(12)),

            // ── الملخص ── Mockup PartsCheckout: one white group of 44px
            // rows; the total and pay button live in the sticky footer.
            Material(
              color: scheme.surface,
              borderRadius: Corners.card,
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _sum(context, t.pcSumLabel, sub),
                  if (discount > 0 && coupon != null)
                    _sum(context, t.pcCouponDiscount(coupon.code), -discount,
                        color: _brandInk(context)),
                  if (!_delivery)
                    _sumText(context, t.pcBranchPickupLine, t.pcPickupFree)
                  else
                    _sum(context, t.pcDeliveryFee, _shipping),
                  _sum(context, t.pcVat, tax),
                ],
              ),
            ),
            SizedBox(height: context.rs(14)),
            Text(
              t.pcTermsAgree,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: context.rf(TypeScale.small),
                  height: 1.5,
                  color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
      // Mockup sticky footer: «الإجمالي شامل الضريبة» + savings, the total,
      // then the method's pay button.
      DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surface.withValues(alpha: 0.94),
          border: Border(top: BorderSide(color: scheme.outlineVariant)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_fieldError || _error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      _error ?? t.formCheckFields,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: scheme.error, fontSize: context.rf(TypeScale.small)),
                    ),
                  ),
                PayCta(
                  total: total,
                  selection: _sel,
                  busy: _busy,
                  note: discount > 0 ? _savedNote(context, t, discount) : null,
                  onPay: cart.state.isEmpty ? null : _payNow,
                ),
              ],
            ),
          ),
        ),
      ),
    ]);
  }

  /// «وفّرت ⃀ 9 بالقسيمة» — the amount with the riyal glyph.
  Widget _savedNote(BuildContext context, AppLocalizations t, double v) {
    const mark = '\u0000';
    final parts = t.pcSavedCoupon(mark).split(mark);
    final style = TextStyle(
      fontSize: context.rf(TypeScale.small),
      fontWeight: FontWeight.w700,
      color: _brandInk(context),
    );
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(parts.first, style: style),
        PriceText(
            price: v,
            currency: '',
            contactForPrice: '',
            fontSize: context.rf(TypeScale.small),
            color: _brandInk(context)),
        if (parts.length > 1) Text(parts.last, style: style),
      ],
    );
  }

  Widget _sumText(BuildContext context, String label, String value) =>
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: Text(label,
                    style: TextStyle(fontSize: context.rf(TypeScale.bodyLarge), height: 1.65)),
              ),
              Text(value,
                  style: TextStyle(
                      fontSize: context.rf(TypeScale.label), fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      );

  Color _brandInk(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Theme.of(context).brightness == Brightness.dark
        ? scheme.primary
        : Color.alphaBlend(
            MediaInk.scrim.withValues(alpha: 0.17), scheme.primary);
  }

  Widget _sum(BuildContext context, String label, double value,
      {Color? color}) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Expanded(
              child: Text(label,
                  style: TextStyle(fontSize: context.rf(TypeScale.bodyLarge), height: 1.65)),
            ),
            if (value < 0)
              Text('−',
                  style: TextStyle(
                      fontSize: context.rf(TypeScale.label),
                      fontWeight: FontWeight.w700,
                      color: color)),
            PriceText(
                price: value.abs(),
                currency: '',
                contactForPrice: '',
                fontSize: context.rf(TypeScale.label),
                color: color),
          ],
        ),
      ),
    );
  }

  Widget _resultView(AppLocalizations t, ColorScheme scheme) {
    final sadad = _sadad;
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Order placed: the check draws once (+ success haptic); a Sadad
          // bill is still pending payment, so it keeps the static receipt.
          if (sadad != null)
            Icon(Icons.receipt_long_rounded, size: 54, color: scheme.primary)
          else
            const Center(child: CheckDraw(size: 54)),
          const SizedBox(height: 14),
          Text(sadad != null ? t.pcSadadTitle : t.pcSuccess,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: TypeScale.subtitle, fontWeight: FontWeight.w700)),
          if ((_orderId ?? '').isNotEmpty && _orderId != 'null') ...[
            const SizedBox(height: 6),
            CopyableValue(
                label: t.cpyOrderNo,
                value: _orderId!,
                showLabel: false,
                textAlign: TextAlign.center,
                leading: '${t.pcOrderNo}:',
                style: TextStyle(
                    fontSize: TypeScale.small,
                    fontWeight: FontWeight.w400,
                    color: scheme.onSurfaceVariant)),
          ],
          if (sadad != null) ...[
            const SizedBox(height: 16),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(Radii.media),
              ),
              child: CopyableValue(
                label: t.cpySadadNo,
                value: sadad,
                showLabel: false,
                grouping: CopyGrouping.fours,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 8),
            Text(t.pcSadadHint,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 11.5,
                    height: 1.5,
                    color: scheme.onSurfaceVariant)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
                shape: const StadiumBorder()),
            // Owner decision: a placed order lands on Orders (طلباتي).
            onPressed: () => context.go(Routes.tracking),
            child: Text(t.commonDone),
          ),
        ],
      ),
    );
  }
}

/// Provider gateway WebView — intercepts the app callback URL, verifies the
/// payment with the backend and pops with the result.
final class _PartsGatewayPage extends StatefulWidget {
  const _PartsGatewayPage({
    required this.url,
    required this.orderGuid,
    required this.payType,
  });

  final String url;
  final String orderGuid;
  final String payType;

  @override
  State<_PartsGatewayPage> createState() => _PartsGatewayPageState();
}

final class _PartsGatewayPageState extends State<_PartsGatewayPage> {
  late final WebViewController _controller;
  bool _verifying = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: (request) {
          if (PaymentCallbacks.matches(
            request.url,
            PaymentCallbacks.partsPath,
          )) {
            _verify();
            return NavigationDecision.prevent;
          }
          return NavigationDecision.navigate;
        },
      ))
      ..loadRequest(Uri.parse(widget.url));
  }

  Future<void> _verify() async {
    if (_verifying) return;
    setState(() => _verifying = true);
    final res = await PartsRepository(sl<ApiClient>())
        .paymentStatus(widget.orderGuid, widget.payType);
    if (!mounted) return;
    final ok = (res?['status'] ?? '').toString().toLowerCase() == 'success';
    Navigator.of(context).pop(ok);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Material(
      child: SafeArea(
        child: Column(children: [
          Row(children: [
            IconButton(
 tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              onPressed: () => Navigator.of(context).pop(false),
              icon: const Icon(Icons.close_rounded),
            ),
            Expanded(
              child: Text(t.payGatewayTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: TypeScale.bodyLarge, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 48),
          ]),
          Expanded(
            child: _verifying
                ? const BrandLoader()
                : SensitiveFlowScope(
                    child: WebViewWidget(controller: _controller),
                  ),
          ),
        ]),
      ),
    );
  }
}

/// Pickup / delivery radio card (mockup PartsCheckout): 2px ink ring and a
/// filled radio when selected — never colour alone.
final class _FulfilCard extends StatelessWidget {
  const _FulfilCard({
    required this.title,
    required this.sub,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String sub;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      child: Material(
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: Corners.tile,
          // PartsCheckout board: the unpicked option keeps a visible
          // mid-grey outline (the hairline token vanishes on white).
          side: BorderSide(
            color: selected
                ? scheme.onSurface
                : scheme.onSurfaceVariant.withValues(alpha: 0.8),
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.label),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    // Mockup: picked = brand disc with a check, else a ring.
                    Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_off_rounded,
                      size: 22,
                      color: selected
                          ? scheme.primary
                          : scheme.onSurfaceVariant.withValues(alpha: 0.8),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                RiyalText(
                  sub,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The store's part icon; filters («فلتر زيت» is a filter, not oil) take
/// the boards' generic part wrench on the phone (Cart board) and the
/// filter glyph on iPad / Fold (iPad_Cart, Fold_Cart: [wide]).
Object cartPartIcon(String name, {bool wide = false}) {
  final n = name.toLowerCase();
  if (n.contains('فلتر') || n.contains('filter')) {
    if (wide) return Icons.filter_alt_outlined;
    return HjGlyph.tool;
  }
  return storePartIcon(name);
}


/// «+ التركيب في موعد صيانتك · ⃀ 80» under a cart / checkout line the
/// customer chose to have fitted (FeatureFlags.partInstallAddon).
final class PartInstallNote extends StatelessWidget {
  const PartInstallNote({super.key, required this.item});

  final PartsCartItem item;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final style = TextStyle(
        fontSize: context.rf(TypeScale.small), height: 1.5, color: scheme.onSurfaceVariant);
    return Padding(
      padding: EdgeInsets.only(top: context.rs(2)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Flexible(child: Text('${t.pcInstallLine} · ', style: style)),
        PriceText(
          price: item.installTotal,
          currency: t.currency,
          contactForPrice: '',
          fontSize: context.rf(TypeScale.small),
          color: scheme.onSurfaceVariant,
        ),
      ]),
    );
  }
}

/// «المتوفر الآن: 2» at the stock cap, or «2 متوفرة الآن · الباقي خلال 5
/// أيام» when more is ordered than the stock and the rest has a lead time.
/// Nothing otherwise (or when the stock is unknown).
final class PartStockNote extends StatelessWidget {
  const PartStockNote({super.key, required this.item});

  final PartsCartItem item;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final stock = item.stockQty;
    final String? text;
    if (stock != null && item.partlyBackOrdered) {
      text = t.pcStockRestLater(stock, item.leadDays!);
    } else if (item.maxQty != null && item.qty >= item.maxQty!) {
      text = t.pcStockMax(stock!);
    } else {
      text = null;
    }
    if (text == null) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(top: context.rs(4)),
      child: Text(
        text,
        style: TextStyle(
          fontSize: context.rf(TypeScale.small),
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
