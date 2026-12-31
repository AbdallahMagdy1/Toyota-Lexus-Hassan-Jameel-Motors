import '../../../core/theme/app_palette.dart' show MediaInk;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../home/presentation/widgets/home_bits.dart';
import '../../parts/bloc/parts_cart_cubit.dart';
import '../../parts/domain/parts_cart_models.dart';
import '../domain/offer_models.dart';
import '../domain/offer_time.dart' show isOfferLive, offerDaysLeft;
import 'offer_price_bits.dart';
import 'offers_screen.dart' show OfferTypeNameUse, offerTypeDisplayName;
import '../../../shared/widgets/copyable_value.dart';
import '../../../shared/widgets/app_media.dart';
import '../../../core/design/tokens.dart';

/// What «تسوّق الطقم» does after the kit lines are in the parts cart:
/// apply the offer code (the app passes `applyPartsCoupon`) and go on.
typedef KitCouponApplier =
    Future<bool> Function(List<PartsCartItem> cart, String code);

/// Board OfferDetail (parts-kit offer, FeatureFlags.offerPartsKit): dark
/// stage, «قطع الغيار · متبقٍ 9 أيام», the offer title and contents, three
/// tiles (price «بدلًا من …», «4 قطع في الطقم», «ساعتان للاستلام»), the
/// auto-applied code, terms and branches, and a sticky «بعد الخصم ⃀ 520» +
/// «تسوّق الطقم» that puts the kit in the parts cart.
final class OfferPartsKitView extends StatefulWidget {
  const OfferPartsKitView({
    super.key,
    required this.detail,
    required this.kit,
    required this.lang,
    required this.applyCoupon,
    required this.onShopped,
    this.now,
    this.topInset = 0,
  });

  /// Shown as a full page (phones): the status-bar height the dark stage
  /// runs up under, so the back button clears it. 0 in a sheet.
  final double topInset;

  final OfferDetail detail;
  final OfferPartsKit kit;
  final String lang;
  final KitCouponApplier applyCoupon;

  /// After the kit is in the cart (the app closes the sheet and opens the
  /// parts cart).
  final VoidCallback onShopped;

  /// Test seam for the countdown.
  final DateTime? now;

  @override
  State<OfferPartsKitView> createState() => _OfferPartsKitViewState();
}

final class _OfferPartsKitViewState extends State<OfferPartsKitView> {
  bool _busy = false;
  bool _termsOpen = false;

  /// The offer code was rejected for the cart: the sheet stays, shows the
  /// real cart total (no offer discount) and lets the user continue.
  double? _failedTotal;

  Future<void> _shop() async {
    if (_busy) return;
    if (_failedTotal != null) {
      widget.onShopped();
      return;
    }
    final o = widget.detail.offer;
    if (!isOfferLive(o.startDate, o.endDate, widget.now ?? DateTime.now())) {
      return;
    }
    final t = AppLocalizations.of(context);
    final cart = context.read<PartsCartCubit>();
    final view = View.of(context);
    final dir = Directionality.of(context);
    setState(() => _busy = true);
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
    final code = widget.kit.couponCode;
    var applied = true;
    if (code != null) {
      try {
        applied = await widget.applyCoupon(cart.state, code);
      } catch (_) {
        applied = false;
      }
    }
    if (!mounted) return;
    if (!applied) {
      // Never pretend the kit price applies: show what the cart costs.
      final total = cart.state.fold<double>(
          0, (sum, i) => sum + (i.price ?? 0) * i.qty);
      setState(() {
        _busy = false;
        _failedTotal = total;
      });
      SemanticsService.sendAnnouncement(view, t.ofkCouponFailed, dir);
      return;
    }
    setState(() => _busy = false);
    SemanticsService.sendAnnouncement(view, t.partsKitAdded, dir);
    widget.onShopped();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = widget.lang;
    final d = widget.detail;
    final o = d.offer;
    final kit = widget.kit;
    final end = o.endDate;
    final now = widget.now ?? DateTime.now();
    final live = isOfferLive(o.startDate, end, now);
    final days = offerDaysLeft(end, now);
    final type = offerTypeDisplayName(
      t,
      o.typeId,
      o.typeName(lang),
      // Board OfferDetail: «قطع الغيار · متبقٍ 9 أيام» (the chip wording).
      OfferTypeNameUse.chip,
    );
    final caption = days == null
        ? type
        : t.ofkCaption(type, live ? t.homeDaysLeft(days) : t.offersEnded);
    final body = d.description(lang).trim().isNotEmpty
        ? d.description(lang).trim()
        : o.excerpt(lang).trim();
    final terms = d.terms(lang).trim();
    final branches = kit.branches(lang);
    final muted = scheme.onSurfaceVariant;
    final cap = TextStyle(fontSize: context.rf(TypeScale.small), height: 1.5, color: muted);

    Widget tile(Widget value, Widget label) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: Corners.media,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DefaultTextStyle.merge(
              style: TextStyle(
                fontSize: context.rf(18),
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
              child: value,
            ),
            DefaultTextStyle.merge(style: cap, child: label),
          ],
        ),
      ),
    );

    final back = IconButton(
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      onPressed: () => Navigator.of(context).maybePop(),
      style: IconButton.styleFrom(
        minimumSize: const Size(44, 44),
        backgroundColor: scheme.surface.withValues(alpha: 0.82),
        foregroundColor: scheme.onSurface,
      ),
      icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
    );

    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              ListView(
                padding: EdgeInsets.zero,
                children: [
                  // Board: a 300pt dark stage with the art, the content
                  // sheet overlapping it by 26pt.
                  SizedBox(
                    height: context.rs(300) + widget.topInset,
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment(0, 0.1),
                          radius: 0.8,
                          colors: [MediaInk.heroTop, MediaInk.stage],
                          stops: [0, 0.75],
                        ),
                      ),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          context.rs(39),
                          context.rs(100) + widget.topInset,
                          context.rs(39),
                          context.rs(40),
                        ),
                        child: AppMedia(kind: MediaKind.offerBanner, url: d.banner(lang), paintStage: false),
                      ),
                    ),
                  ),
                  Transform.translate(
                    offset: Offset(0, -context.rs(26)),
                    child: Container(
                      padding: EdgeInsets.fromLTRB(
                        context.rs(16),
                        context.rs(20),
                        context.rs(16),
                        context.rs(8),
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(26),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            caption,
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.small),
                              height: 1.5,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                          SizedBox(height: context.rs(14)),
                          Semantics(
                            header: true,
                            child: Text(
                              o.title(lang),
                              style: TextStyle(
                                fontSize: context.rf(TypeScale.display),
                                height: 1.35,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (body.isNotEmpty) ...[
                            SizedBox(height: context.rs(14)),
                            Text(
                              body,
                              style: TextStyle(
                                fontSize: context.rf(TypeScale.bodyLarge),
                                height: 1.6,
                                color: muted,
                              ),
                            ),
                          ],
                          SizedBox(height: context.rs(14)),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              tile(
                                PriceText(
                                  price: kit.price,
                                  currency: t.currency,
                                  contactForPrice: '',
                                  fontSize: context.rf(18),
                                ),
                                kit.priceBefore == null
                                    ? Text(t.ofkAfterDiscount)
                                    : Wrap(
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Text(t.ofkInsteadOf),
                                          StruckPrice(
                                            price: kit.priceBefore!,
                                            fontSize: context.rf(TypeScale.small),
                                          ),
                                        ],
                                      )),
                              const SizedBox(width: 8),
                              tile(
                                Text(t.ofkPieces(kit.pieceCount)),
                                Text(t.ofkInKit),
                              ),
                              if ((kit.pickupHours ?? 0) > 0) ...[
                                const SizedBox(width: 8),
                                tile(
                                  Text(t.ofkPickupHours(kit.pickupHours!)),
                                  Text(t.ofkForPickup),
                                ),
                              ],
                            ],
                          ),
                          if (kit.couponCode != null) ...[
                            SizedBox(height: context.rs(14)),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: softCardDecoration(
                                context,
                                radius: 20,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(t.ofkCouponCode, style: cap),
                                        CopyableValue(
                                          label: t.cpyCouponCode,
                                          value: kit.couponCode!,
                                          showLabel: false,
                                          style: TextStyle(
                                            fontSize: context.rf(TypeScale.bodyLarge),
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Flexible(
                                    child: Text(t.ofkAutoApplied, style: cap),
                                  ),
                                ],
                              ),
                            ),
                            // The no-stacking rule, stated where the code is
                            // (applying it replaces any other coupon).
                            Padding(
                              padding: const EdgeInsetsDirectional.only(
                                start: 4,
                                top: 6,
                              ),
                              child: Text(t.ofkNoStacking, style: cap),
                            ),
                          ],
                          if (terms.isNotEmpty || branches.isNotEmpty) ...[
                            SizedBox(height: context.rs(14)),
                            Container(
                              decoration: softCardDecoration(
                                context,
                                radius: 20,
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                children: [
                                  if (terms.isNotEmpty) ...[
                                    InkWell(
                                      onTap: () => setState(
                                        () => _termsOpen = !_termsOpen,
                                      ),
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          minHeight: 52,
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                          ),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  t.offersTerms,
                                                  style: TextStyle(
                                                    fontSize: context.rf(TypeScale.bodyLarge),
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                              Icon(
                                                _termsOpen
                                                    ? Icons
                                                          .keyboard_arrow_up_rounded
                                                    : Icons
                                                          .chevron_right_rounded,
                                                color: muted,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (_termsOpen)
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          16,
                                          0,
                                          16,
                                          14,
                                        ),
                                        child: Align(
                                          alignment:
                                              AlignmentDirectional.centerStart,
                                          child: Text(
                                            terms,
                                            style: cap.copyWith(height: 1.7),
                                          ),
                                        ),
                                      ),
                                  ],
                                  if (terms.isNotEmpty && branches.isNotEmpty)
                                    Divider(
                                      height: 1,
                                      indent: 16,
                                      endIndent: 16,
                                      color: scheme.outlineVariant,
                                    ),
                                  if (branches.isNotEmpty)
                                    ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minHeight: 64,
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 10,
                                        ),
                                        child: Align(
                                          alignment:
                                              AlignmentDirectional.centerStart,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                t.ofkBranches,
                                                style: TextStyle(
                                                  fontSize: context.rf(TypeScale.bodyLarge),
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              Text(
                                                branches.join(' · '),
                                                style: cap,
                                              ),
                                            ],
                                          ),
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
                  ),
                ],
              ),
              PositionedDirectional(
                top: context.rs(12) + widget.topInset,
                start: context.rs(12),
                child: back,
              ),
            ],
          ),
        ),
        // Sticky: «بعد الخصم ⃀ 520» over «تسوّق الطقم».
        DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surface,
            border: Border(top: BorderSide(color: scheme.outlineVariant)),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              context.rs(16),
              context.rs(12),
              context.rs(16),
              context.rs(12) + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_failedTotal != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline,
                            size: 18, color: scheme.error),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            t.ofkCouponFailed,
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.small),
                              fontWeight: FontWeight.w700,
                              color: scheme.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _failedTotal != null
                                ? t.ofkCartTotal
                                : t.ofkAfterDiscount,
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.label),
                              fontWeight: FontWeight.w700,
                              color: muted,
                            ),
                          ),
                          if (_failedTotal == null)
                            OfferSavingLabel(
                              before: kit.priceBefore,
                              now: kit.price,
                              fontSize: context.rf(TypeScale.small),
                            ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        PriceText(
                          price: _failedTotal ?? kit.price,
                          currency: t.currency,
                          contactForPrice: t.homeContactForPrice,
                          fontSize: context.rf(TypeScale.title),
                        ),
                        VatNote(fontSize: context.rf(TypeScale.caption)),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: context.rs(10)),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: Corners.control,
                    ),
                    textStyle: TextStyle(
                      fontFamily: kAppFontFamily,
                      fontSize: context.rf(TypeScale.title),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: _busy || !live ? null : _shop,
                  child: Text(
                    _failedTotal != null ? t.ofkGoToCart : t.ofkShopKit,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
