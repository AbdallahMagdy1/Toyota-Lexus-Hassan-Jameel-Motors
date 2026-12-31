import '../../../../shared/data/car_signals.dart';
import '../../../../shared/layout/text_lines.dart';
import '../../../../core/theme/app_palette.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show SliverConstraints, SliverGridLayout;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/feature_switches.dart';
import '../../../../core/di/injector.dart';
import '../../../online_store/data/online_store_repository.dart';
import '../../../online_store/domain/stock_photos.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/data/car_benefits.dart';
import '../../../../shared/data/lowest_monthly.dart';
import '../../../../shared/motion/car_hero.dart';
import '../../../../shared/widgets/car_benefits.dart';
import '../../../../shared/widgets/card_text_scale.dart';
import '../../../../shared/widgets/price_pair.dart';
import '../../../../shared/widgets/pressable.dart';
import '../../../home/domain/home_models.dart';
import '../../../settings/bloc/theme_cubit.dart';
import '../../domain/car_category.dart';
import '../../../../shared/widgets/app_media.dart';
import '../../../../core/design/tokens.dart';

/// What one car card shows — built from an online car or a catalogue
/// model, so both read the same everywhere (store rails, the online grid,
/// the models grid, the home rails).
final class CarCardData {
  const CarCardData({
    required this.name,
    required this.line,
    required this.image,
    required this.price,
    this.imageAlt,
    this.badge = '',
    this.type,
    this.groupId,
    this.brandId,
    this.year,
    this.finance,
    this.realPhotos,
    this.stockSlug,
    this.stockProductId,
  });

  /// Online-store car: name · trim/year line · price · board badge.
  factory CarCardData.online(OnlineVehicle v, String lang) => CarCardData(
    name: v.name(lang),
    line: [
      v.subtitle(lang),
      v.year ?? '',
    ].map((s) => s.trim()).where((s) => s.isNotEmpty).join(' · '),
    image: v.image,
    // An online unit sells at its own price (one rule with the car page).
    price: onlineUnitPrice(v),
    badge: v.badge(lang),
    type: v.type,
    groupId: v.carGroupId,
    brandId: v.brandId,
    year: v.year,
    finance: FinanceCarKey.online(v).withPrice(onlineUnitPrice(v)),
    realPhotos: StockPhotoCounts.of(v.slug),
    stockSlug: v.slug,
    stockProductId: v.productId,
  );

  /// Catalogue model: name · category / hybrid / year line · price.
  /// Catalogue model: name · category / hybrid / year line · price — its
  /// cheapest online unit's when it has one ([modelCardPrice], the model
  /// page's rule), else the listed price, else on request. [online]
  /// overrides the remembered stock (tests).
  factory CarCardData.model(
    SliderVehicle v,
    String lang,
    AppLocalizations t, {
    List<OnlineVehicle>? online,
  }) {
    final priced = modelCardPrice(v, online);
    return CarCardData(
      name: v.name(lang),
      line: [
        if ((v.category ?? '').isNotEmpty) carCategoryLabel(t, v.category!),
        if (v.hybrid) t.catHybrid,
        (v.year ?? '').trim(),
      ].where((s) => s.isNotEmpty).join(' · '),
      image: v.image(lang),
      imageAlt: v.imageAlt(lang),
      price: priced.price,
      type: v.type,
      groupId: v.carGroupId,
      brandId: v.brandId,
      year: v.year,
      finance: priced.unit != null
          ? FinanceCarKey.online(priced.unit!).withPrice(priced.price)
          : FinanceCarKey.model(v),
    );
  }

  final String name;
  final String line;
  final String? image;

  /// The other language's photo (tried when [image] fails to load).
  final String? imageAlt;

  /// «يبدأ من» price incl. VAT; null → «عند الطلب».
  final double? price;
  final String badge;

  /// Offer matching keys (ERP product type = model year, car group, brand).
  final String? type;
  final String? groupId;
  final String? brandId;

  /// The model year: the offers map's year range (an offer for the 2025
  /// model is not on a 2026 car).
  final String? year;

  /// Bank price-list identity for «أو من X/شهرياً» (LowestMonthly).
  final FinanceCarKey? finance;

  /// How many REAL photos of this exact stock car exist (by SN) — the
  /// «صور حقيقية · N» chip; null = unknown (resolved from [stockSlug]),
  /// 0 = none (no chip). Catalogue models have none.
  final int? realPhotos;

  /// The online stock car's slug: lets the card resolve [realPhotos] from
  /// the stock detail (once per session, shared with the car page).
  final String? stockSlug;

  /// The stock car's ERP product: its key in the car-images feed.
  final String? stockProductId;
}

/// The one car card for online cars and catalogue models.
final class CarCard extends StatefulWidget {
  const CarCard({
    super.key,
    required this.data,
    required this.onTap,
    this.heroTag,
    this.trailing,
    this.footer,
    this.stageAspect = 16 / 10,
    this.fillHeight = false,
    this.benefits,
    this.lexus,
    this.lowest,
  });

  final CarCardData data;
  final VoidCallback onTap;
  final String? heroTag;

  /// Top-end corner of the stage (the online car's heart).
  final Widget? trailing;

  /// Line under the price (availability, «أضيفت للسلة»).
  final Widget? footer;
  final double stageAspect;

  /// The parent bounds the height (grid cell, fixed rail, IntrinsicHeight
  /// row): the stage keeps [stageAspect] and the offer line is pinned to
  /// the bottom, so every card in the list is the same size.
  final bool fillHeight;

  /// Overrides for tests / callers that already know; null → resolved
  /// from the shared session caches ([benefits]: what the live covering
  /// offers give, strongest first — an empty list = no offer applies) and
  /// the app brand ([lexus]).
  final List<CarBenefit>? benefits;
  final bool? lexus;

  /// LowestMonthly override for «أو من Y/شهرياً»; null → resolved from the
  /// session service (the ONE monthly-instalment source).
  final LowestMonthlyResult? lowest;

  @override
  State<CarCard> createState() => _CarCardState();
}

final class _CarCardState extends State<CarCard> {
  List<CarBenefit> _benefits = const [];
  bool _started = false;
  int? _real;

  @override
  void initState() {
    super.initState();
    _benefits = widget.benefits ?? const [];
    _real = widget.data.realPhotos;
  }

  @override
  void didUpdateWidget(CarCard old) {
    super.didUpdateWidget(old);
    // A lazily built grid can hand this state another car: start over.
    final a = old.data, b = widget.data;
    if (a.stockSlug != b.stockSlug || a.name != b.name || a.line != b.line) {
      _real = b.realPhotos;
      if (_real == null && b.stockSlug != null && _started) {
        _resolveRealPhotos();
      }
      _benefits = widget.benefits ?? const [];
      if (widget.benefits == null && _started) _resolveBenefits();
    }
  }

  // The car-images feed (by product, then the stock detail's SN) carries
  // this car's own photos (fallback: the stock detail). Best-effort:
  // no injector (tests, previews) or a failed fetch → no chip.
  void _resolveRealPhotos() {
    final d = widget.data;
    try {
      // Like the benefits: only inside the app (a brand in scope).
      context.read<ThemeCubit>();
      final repo = sl<OnlineStoreRepository>();
      StockPhotoCounts.resolve(
            d.stockSlug,
            productId: d.stockProductId,
            carImages: repo.carImages,
            detail: repo.detail,
            cardImage: d.image,
          )
          .then((n) {
            if (mounted && n != null && n != _real) setState(() => _real = n);
          })
          .catchError((Object _) {});
    } catch (_) {
      // No repository registered here.
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.benefits == null) _resolveBenefits();
    if (_real == null && widget.data.stockSlug != null) _resolveRealPhotos();
  }

  // Signals are best-effort: no provider / injector (tests, previews) or a
  // failed fetch leaves the card without the benefit strip (the monthly
  // line resolves inside PricePair).
  void _resolveBenefits() {
    final d = widget.data;
    try {
      loadCarBenefits(
            brandKey: context.read<ThemeCubit>().state.brandKey,
            type: d.type,
            groupId: d.groupId,
            brandId: d.brandId,
            year: d.year,
          )
          .then((b) {
            if (!mounted || (b.isEmpty && _benefits.isEmpty)) return;
            setState(() => _benefits = b);
          })
          .catchError((Object _) {});
    } catch (_) {
      // No ThemeCubit / injector here: no benefit strip.
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    final d = widget.data;
    final showBadge = FeatureSwitches.storeCarBadges && d.badge.isNotEmpty;
    Widget img = AppMedia(
      kind: MediaKind.carCard,
      url: d.image,
      altUrl: d.imageAlt,
      decodeWidth: 280,
    );
    if (widget.heroTag != null) img = CarHero(tag: widget.heroTag!, child: img);

    final real = _real ?? 0;
    final chips = <Widget>[
      if (real > 0) CarRealPhotosChip(count: real),
      if (showBadge) CarCardBadge(text: d.badge),
    ];
    // Offer notice under the price (live offers only; never on the photo).
    final now = DateTime.now();
    final benefits = [
      for (final b in _benefits)
        if (b.offer.isLiveAt(now)) b,
    ];
    final stage = ClipRRect(
      borderRadius: Corners.media,
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: photoStageGradient(context)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                context.rs(8),
                context.rs(chips.isEmpty ? 10 : 26),
                context.rs(8),
                context.rs(6),
              ),
              child: img,
            ),
            if (chips.isNotEmpty)
              PositionedDirectional(
                top: 6,
                start: 6,
                end: widget.trailing == null ? 6 : 44,
                child: Wrap(spacing: 4, runSpacing: 4, children: chips),
              ),
            if (widget.trailing != null)
              PositionedDirectional(top: 0, end: 0, child: widget.trailing!),
          ],
        ),
      ),
    );

    final info = Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        context.rs(6),
        context.rs(10),
        context.rs(6),
        context.rs(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: widget.fillHeight ? MainAxisSize.max : MainAxisSize.min,
        children: [
          // CAR_CARD_SPEC: the name on one line (14/800), the trim · year
          // on its own line (12/500, secondary) — never glued and cut off.
          Text(
            d.name,
            key: const ValueKey('car-card-title'),
            // r31 #40: one line, but at the AX text sizes it wraps.
            maxLines: context.lines(1),
            overflow: context.clip,
            style: TextStyle(
              fontSize: context.rf(TypeScale.bodyLarge),
              height: 1.3,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            d.line,
            key: const ValueKey('car-card-meta'),
            // A long trim takes a second line instead of cutting the year
            // («E Automatic (1L5) · 20…» in a 320 favourites card).
            maxLines: context.lines(2),
            overflow: context.clip,
            style: TextStyle(
              fontSize: context.rf(TypeScale.small),
              height: 1.3,
              fontWeight: FontWeight.w500,
              color: muted,
            ),
          ),
          SizedBox(height: context.rs(6)),
          // Board car cards: «Y/شهريًا» then «أو X كاش · شامل الضريبة» —
          // LowestMonthly, the same figure as the car / model pages and the
          // calculator (cash first when there is no monthly figure).
          PricePair(
            price: d.price,
            car: d.price == null ? null : d.finance,
            lowest: widget.lowest,
            compact: true,
            priceSize: context.rf(TypeScale.price),
            contactLabel: t.modelsOnRequest,
            metaSize: context.rf(TypeScale.small),
            // Board car cards: monthly first, cash after it.
            monthlyFirst: true,
          ),
          if (widget.footer != null) ...[
            SizedBox(height: context.rs(4)),
            // One line at most (availability / «أضيفت للسلة»).
            // At the large text sizes it wraps (rows grow; no «…»).
            DefaultTextStyle.merge(
              maxLines: context.lines(1),
              overflow: context.largeText ? TextOverflow.visible : null,
              child: widget.footer!,
            ),
          ],
          // CAR_CARD_SPEC 5: the offer line pinned to the card bottom, its
          // height reserved on cards without an offer (equal cards in a row).
          if (widget.fillHeight) const Spacer(),
          OfferNotice(benefits: benefits),
        ],
      ),
    );

    return Semantics(
      container: true,
      button: true,
      explicitChildNodes: true,
      child: Pressable(
        child: CardTextScale(
          child: Material(
            color: scheme.surface,
            borderRadius: Corners.card,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onTap,
              child: Padding(
                padding: EdgeInsets.all(context.rs(6)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: widget.fillHeight
                      ? MainAxisSize.max
                      : MainAxisSize.min,
                  children: [
                    // CAR_CARD_SPEC 1: a fixed 16:10 image box on every card.
                    AspectRatio(aspectRatio: widget.stageAspect, child: stage),
                    if (widget.fillHeight) Expanded(child: info) else info,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// CAR_CARD_SPEC: the card's height for a card [width] wide — the 16:10
/// image box plus the text block (name, meta, price, one footer line, the
/// reserved offer line); the text part grows with the text scale.
double carCardExtent(
  BuildContext context,
  double width, {
  double stageAspect = 16 / 10,
}) {
  final scale = MediaQuery.textScalerOf(context);
  final stage = (width - context.rs(12)) / stageAspect;
  return context.rs(12) +
      stage +
      scale.scale(152) +
      // Room for the meta's second line (a long trim · year).
      scale.scale(TypeScale.small * 1.3) +
      OfferNotice.heightOf(context) +
      // r31 #40: at the accessibility sizes the name and meta may wrap.
      (context.largeText
          ? scale.scale(TypeScale.bodyLarge * 1.3 + TypeScale.small * 1.3)
          : 0);
}

/// Grid extent at the widest grid column (240); grids use
/// [CarCardGridDelegate], which sizes to the real column.
double carCardGridExtent(BuildContext context) => carCardExtent(context, 240);

/// Columns for a car-card grid [cross] wide: cards ≤ [max], never under
/// [min] (so 320 pt at 2× text drops to one column), at most 4 (iPad).
int carGridColumns(
  double cross, {
  required double max,
  required double min,
  required double spacing,
}) {
  var n = math.min(4, math.max(1, (cross / (max + spacing)).ceil()));
  while (n > 1 && (cross - spacing * (n - 1)) / n < min) {
    n--;
  }
  return n;
}

/// The narrowest car card at this text size: 130 pt at 1×, growing with
/// the reader's text scale.
double carCardMinWidth(BuildContext context) =>
    130 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 3.0);

/// A max-cross-extent grid whose rows are exactly one car card tall at the
/// real column width (CAR_CARD_SPEC: equal rows, nothing clipped).
final class CarCardGridDelegate extends SliverGridDelegate {
  const CarCardGridDelegate({
    required this.extentFor,
    this.maxCrossAxisExtent = 240,
    this.mainAxisSpacing = 0,
    this.crossAxisSpacing = 0,
    this.minCrossAxisExtent = 0,
  });

  final double Function(double width) extentFor;

  /// Narrowest card: fewer columns (down to one) below it.
  final double minCrossAxisExtent;
  final double maxCrossAxisExtent;
  final double mainAxisSpacing;
  final double crossAxisSpacing;

  @override
  SliverGridLayout getLayout(SliverConstraints constraints) {
    final cross = constraints.crossAxisExtent;
    final n = carGridColumns(
      cross,
      max: maxCrossAxisExtent,
      min: minCrossAxisExtent,
      spacing: crossAxisSpacing,
    );
    final w = (cross - crossAxisSpacing * (n - 1)) / n;
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: n,
      mainAxisSpacing: mainAxisSpacing,
      crossAxisSpacing: crossAxisSpacing,
      mainAxisExtent: extentFor(w),
    ).getLayout(constraints);
  }

  @override
  bool shouldRelayout(CarCardGridDelegate old) => true;
}

/// The car-card grid (CAR_CARD_SPEC): columns follow the real width (2 on
/// phones, 3–4 on iPad / Fold, cards ≤ [maxCrossAxisExtent]). At normal
/// text every row is one card tall ([CarCardGridDelegate]). At the AX text
/// sizes names may wrap, so each row is as tall as its tallest card
/// (IntrinsicHeight) and nothing is clipped.
final class SliverCarCardGrid extends StatelessWidget {
  const SliverCarCardGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.mainAxisSpacing = 12,
    this.crossAxisSpacing = 12,
    this.maxCrossAxisExtent = 240,
    this.stageAspect = 16 / 10,
  });

  /// The cards' photo box ratio (the rows are sized to it).
  final double stageAspect;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double mainAxisSpacing;
  final double crossAxisSpacing;
  final double maxCrossAxisExtent;

  @override
  Widget build(BuildContext context) {
    if (!context.largeText) {
      return SliverGrid.builder(
        gridDelegate: CarCardGridDelegate(
          maxCrossAxisExtent: maxCrossAxisExtent,
          mainAxisSpacing: mainAxisSpacing,
          crossAxisSpacing: crossAxisSpacing,
          minCrossAxisExtent: carCardMinWidth(context),
          extentFor: (w) =>
              carCardExtent(context, w, stageAspect: stageAspect),
        ),
        itemCount: itemCount,
        itemBuilder: itemBuilder,
      );
    }
    return SliverLayoutBuilder(
      builder: (context, c) {
        final n = carGridColumns(
          c.crossAxisExtent,
          max: maxCrossAxisExtent,
          min: carCardMinWidth(context),
          spacing: crossAxisSpacing,
        );
        final rows = (itemCount + n - 1) ~/ n;
        return SliverList.builder(
          itemCount: rows,
          itemBuilder: (context, r) => Padding(
            padding: EdgeInsets.only(top: r == 0 ? 0 : mainAxisSpacing),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var k = 0; k < n; k++) ...[
                    if (k > 0) SizedBox(width: crossAxisSpacing),
                    Expanded(
                      child: r * n + k < itemCount
                          ? itemBuilder(context, r * n + k)
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// «صور حقيقية · N» (StoreOnline board): this stock car has N photos of
/// itself — a white chip with a camera, top-start of the stage.
final class CarRealPhotosChip extends StatelessWidget {
  const CarRealPhotosChip({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: const ValueKey('car-real-photos-chip'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: Corners.badge,
        boxShadow: [
          BoxShadow(
            color: AppPalette.of(context).shadow,
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.photo_camera_outlined,
            size: IconSizes.s,
            color: scheme.onSurface,
          ),
          const SizedBox(width: 4),
          // Never cut: the full «صور حقيقية · N» when it fits, else the
          // count beside the camera (a narrow card next to the heart).
          Flexible(
            child: LayoutBuilder(
              builder: (context, box) {
                final style = TextStyle(
                  fontSize: context.rf(TypeScale.caption),
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                );
                final full = t.clRealChip(count);
                final tp = TextPainter(
                  text: TextSpan(
                    text: full,
                    style: DefaultTextStyle.of(context).style.merge(style),
                  ),
                  textDirection: Directionality.of(context),
                  textScaler: MediaQuery.textScalerOf(context),
                  maxLines: 1,
                )..layout();
                final fits = tp.width <= box.maxWidth;
                tp.dispose();
                return Semantics(
                  label: full,
                  excludeSemantics: true,
                  child: Text(
                    fits ? full : '$count',
                    maxLines: 1,
                    softWrap: false,
                    style: style,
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

/// Board badge chip (white, brand-ink 11pt bold, radius 6).
final class CarCardBadge extends StatelessWidget {
  const CarCardBadge({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final light = Theme.of(context).brightness == Brightness.light;
    final ink = light
        ? Color.alphaBlend(
            MediaInk.scrim.withValues(alpha: 0.17),
            scheme.primary,
          )
        : scheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(
            color: AppPalette.of(context).shadow,
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: context.rf(TypeScale.caption),
          fontWeight: FontWeight.w700,
          color: ink,
        ),
      ),
    );
  }
}

/// Fixed-height rails (home, 196 wide cards): one car card tall.
double carCardRailHeight(BuildContext context) =>
    carCardExtent(context, context.rs(196));
