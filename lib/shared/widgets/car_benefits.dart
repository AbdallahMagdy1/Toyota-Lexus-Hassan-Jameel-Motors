import '../../core/design/data_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/design/tokens.dart';
import '../../core/format/app_dates.dart';

import '../../core/utils/responsive.dart';
import '../../features/offers/domain/offer_time.dart';
import '../../features/offers/presentation/offer_detail_sheet.dart';
import '../../features/settings/bloc/theme_cubit.dart';
import '../../l10n/app_localizations.dart';
import '../data/car_benefits.dart';
import '../data/car_signals.dart';
import '../../features/offers/domain/offer_models.dart';
import '../icons/hj_icons.dart';
import 'hj_car_icon.dart' show iconGlyph;
import '../layout/text_lines.dart' show WordSafeText;

/// The app brand is Lexus ([override] first; no ThemeCubit → Toyota).
bool benefitBrandIsLexus(BuildContext context, [bool? override]) {
  if (override != null) return override;
  try {
    return context.read<ThemeCubit>().state.brandKey == 'lexus';
  } catch (_) {
    return false;
  }
}

/// Icon of a benefit (shape + label carry the meaning, never colour alone).
Object carBenefitIcon(CarBenefit b) => switch (b.kind) {
  // Board `.bf`: Tabler building-bank for every finance benefit.
  CarBenefitKind.finance => HjGlyph.bank,
  CarBenefitKind.maintenance => HjGlyph.tool,
  CarBenefitKind.warranty => HjGlyph.shieldCheck,
  CarBenefitKind.protection => HjGlyph.shieldCheck,
  CarBenefitKind.gift => Icons.card_giftcard_rounded,
  CarBenefitKind.other => HjGlyph.offer,
};

/// «مزايا: …» — every benefit label for screen readers.
String carBenefitsA11y(AppLocalizations t, List<CarBenefit> b, String lang) =>
    t.carBenefitsA11y(
      b.map((x) => x.saleLabel(t, lang)).join(lang == 'ar' ? '، ' : ', '),
    );

/// Brand palette for benefit surfaces: Toyota a brand tint, Lexus a dark,
/// restrained band with champagne accents.
final class _BenefitInk {
  _BenefitInk(BuildContext context, {required bool lexus}) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (lexus) {
      // Board `.lexus .bf`: light band + ink in light mode, dark band +
      // champagne in dark mode (never a black band on a light page).
      band = dark ? DataColors.lexusBandDark : DataColors.lexusBandLight;
      text = dark ? DataColors.lexusBandAccent : DataColors.lexusBandInkLight;
      accent = text;
      tile = dark ? scheme.surfaceContainerHighest : DataColors.lexusTileLight;
      tileInk = DataColors.lexusBandAccent;
      chip = dark ? scheme.surfaceContainerHighest : DataColors.lexusChipLight;
      chipInk = dark ? DataColors.lexusChipInkDark : DataColors.lexusTileLight;
    } else {
      final p = scheme.primary;
      // Toyota: a brand tint over the theme surface; ink from the theme.
      band = Color.alphaBlend(
        p.withValues(alpha: dark ? 0.30 : 0.11),
        scheme.surface,
      );
      text = dark
          ? scheme.onSurface
          : Color.alphaBlend(scheme.onSurface.withValues(alpha: 0.17), p);
      accent = dark
          ? Color.alphaBlend(scheme.onSurface.withValues(alpha: 0.2), p)
          : p;
      tile = Color.alphaBlend(
        p.withValues(alpha: dark ? 0.22 : 0.10),
        scheme.surface,
      );
      tileInk = dark ? scheme.onSurface : text;
      chip = tile;
      chipInk = tileInk;
    }
  }

  late final Color band;
  late final Color text;
  late final Color accent;
  late final Color tile;
  late final Color tileInk;
  late final Color chip;
  late final Color chipInk;
}

/// Offer notice (spec OFFER_NOTICE_SPEC, `.ofn`): a hairline, a small
/// Tabler tag glyph, the strongest offer's title on one line and a quiet
/// count of the others («عرض آخر» / «عرضان آخران» / «N عروض أخرى»).
/// No fill, no red, never over the photo — colour only lives in the
/// offer's own banner.
///
/// Card variant ([inline] false): a fixed-height line pinned to the bottom
/// of the card's text block; with no offer it still reserves its height
/// ([reserve]) so every card in a row is the same size. Inline variant: the
/// car page's line under the name (no hairline).
final class OfferNotice extends StatelessWidget {
  const OfferNotice({
    super.key,
    required this.benefits,
    this.inline = false,
    this.reserve = true,
    this.onTap,
  });

  final List<CarBenefit> benefits;
  final bool inline;
  final bool reserve;
  final VoidCallback? onTap;

  /// Height of the card variant at this text scale (incl. the 6pt gap).
  /// Two lines are reserved: the server's offer name wraps instead of
  /// ending in «…» (owner: no ellipsis on short labels).
  static double heightOf(BuildContext context) =>
      // The label's own size ([rf]: larger on tablet / fold panes), or
      // the reserved box cut the second line mid-way (Fold_Store ES card).
      MediaQuery.textScalerOf(context).scale(context.rf(11.5)) *
          1.3 *
          lines(context) +
      14;

  /// Lines reserved for the offer name: three from 1.75× text, where two
  /// lines of a narrow card cut the name's last word.
  static int lines(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(10) >= 17.5 ? 3 : 2;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (benefits.isEmpty) {
      return inline || !reserve
          ? const SizedBox.shrink()
          : SizedBox(
              key: const ValueKey('offer-notice-empty'),
              height: heightOf(context),
            );
    }
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final more = benefits.length - 1;
    final size = inline ? 13.0 : 11.5;
    final row = Row(
      children: [
        iconGlyph(
          HjGlyph.tag,
          size: inline ? 15 : 14,
          color: scheme.onSurfaceVariant,
        ),
        const SizedBox(width: 6),
        Flexible(
          flex: 3,
          // Words whole («سيارت/ك» broke in a narrow store card at 2×).
          child: WordSafeText(
            benefits.first.saleLabel(t, lang),
            maxLines: inline ? null : lines(context),
            style: TextStyle(
              fontSize: context.rf(size),
              height: 1.3,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
        ),
        if (more > 0) ...[
          const SizedBox(width: 4),
          Flexible(
            flex: 0,
            child: Text(
              // The card: the count only (short, never cut); inline rows
              // keep «· N عروض أخرى».
              inline ? '· ${t.ofnMore(more)}' : '+$more',
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: context.rf(size),
                height: 1.3,
                fontWeight: FontWeight.w500,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ],
    );
    final until = benefits.first.validUntil;
    Widget body = inline
        ? ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 32),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              // The car page names how long the purchase offer runs.
              child: until == null
                  ? row
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        row,
                        Padding(
                          padding: const EdgeInsetsDirectional.only(start: 21),
                          child: Text(
                            t.offersValidUntil(
                              formatDate(until, DatePatterns.yMMMd, lang),
                            ),
                            key: const ValueKey('offer-notice-until'),
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.small),
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          )
        // Board `.car-card [data-ofn]`: 6pt above, a hairline, 7pt, the line.
        : Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Container(
              height: heightOf(context) - 6,
              padding: const EdgeInsets.only(top: 7),
              alignment: AlignmentDirectional.topStart,
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: scheme.outlineVariant)),
              ),
              child: row,
            ),
          );
    if (onTap != null) body = InkWell(onTap: onTap, child: body);
    return Semantics(
      key: const ValueKey('offer-notice'),
      container: true,
      label: carBenefitsA11y(t, benefits, lang),
      button: onTap != null,
      child: ExcludeSemantics(child: body),
    );
  }
}

/// Loads a car's benefits once (session caches) unless [override] is given.
Future<List<CarBenefit>> _benefitsFuture(
  BuildContext context, {
  List<CarBenefit>? override,
  String? type,
  String? groupId,
  String? brandId,
  String? slug,
  String? year,
}) {
  if (override != null) return Future.value(override);
  try {
    final brand = context.read<ThemeCubit>().state.brandKey;
    return loadCarBenefits(
      brandKey: brand,
      type: type,
      groupId: groupId,
      brandId: brandId,
      slug: slug,
      year: year,
    ).catchError((Object _) => const <CarBenefit>[]);
  } catch (_) {
    // No ThemeCubit / injector (tests, previews): no benefits.
    return Future.value(const <CarBenefit>[]);
  }
}

/// «مزايا تشملها هذه السيارة» under a car page's price: one row per stated
/// benefit (icon, label, «ساري حتى …», its value when the offer sends both
/// prices) → the offer detail. Plain car offers stay in CoveringOffers.
/// Renders nothing when none apply.
final class CarBenefitsSection extends StatefulWidget {
  const CarBenefitsSection({
    super.key,
    this.type,
    this.groupId,
    this.brandId,
    this.year,
    required this.lang,
    this.padding = EdgeInsets.zero,
    this.benefits,
    this.lexus,
  });

  final String? type;
  final String? groupId;
  final String? brandId;

  /// The car's model year (the offer map's year range).
  final String? year;
  final String lang;

  /// Around the section, only when it shows.
  final EdgeInsetsGeometry padding;

  /// Overrides for tests / callers that already know.
  final List<CarBenefit>? benefits;
  final bool? lexus;

  @override
  State<CarBenefitsSection> createState() => _CarBenefitsSectionState();
}

final class _CarBenefitsSectionState extends State<CarBenefitsSection> {
  Future<List<CarBenefit>>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= _benefitsFuture(
      context,
      override: widget.benefits,
      type: widget.type,
      groupId: widget.groupId,
      brandId: widget.brandId,
      year: widget.year,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return FutureBuilder<List<CarBenefit>>(
      future: _future,
      builder: (context, snap) => OfferDayBuilder(
        builder: (context, now) {
          final list = [
            for (final b in snap.data ?? const <CarBenefit>[])
              if (b.kind != CarBenefitKind.other && b.offer.isLiveAt(now)) b,
          ];
          if (list.isEmpty) return const SizedBox.shrink();
          return Padding(
            padding: widget.padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.only(bottom: context.rs(4)),
                  child: Semantics(
                    container: true,
                    header: true,
                    child: Text(
                      t.carPurchaseOffersHeading(list.length),
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.title),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                // Board OnlineCar `.cfg-rows`: a row per offer under a
                // hairline — the offer's icon tile, its name, «ساري حتى …
                // · متبقٍ N يومًا», the chevron.
                for (final (i, b) in list.indexed)
                  CarOfferRow(
                    divider: i > 0,
                    glyph: carBenefitIcon(b),
                    title: b.saleLabel(t, widget.lang),
                    end: b.validUntil,
                    now: now,
                    lang: widget.lang,
                    onTap: () => showOfferDetailSheet(context, b.offer.slug),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Board OnlineCar `.cfg-row`: 56pt min, the 38pt icon tile (brand tint;
/// Lexus an outlined tile in ink), the name (14 bold), the date line (12)
/// and a chevron; a hairline above all but the first.
final class CarOfferRow extends StatelessWidget {
  const CarOfferRow({
    super.key,
    required this.glyph,
    required this.title,
    required this.lang,
    required this.onTap,
    this.end,
    this.now,
    this.divider = false,
  });

  /// An [HjGlyph] or [IconData] (iconGlyph).
  final Object glyph;
  final String title;
  final String lang;
  final VoidCallback onTap;
  final DateTime? end;
  final DateTime? now;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lexus = benefitBrandIsLexus(context, null);
    final ink = _BenefitInk(context, lexus: lexus);
    final e = end;
    String? when;
    if (e != null) {
      final wall = riyadhWallClock(e);
      final today = now ?? DateTime.now();
      final days = DateTime(wall.year, wall.month, wall.day)
          .difference(DateTime(today.year, today.month, today.day))
          .inDays;
      when = [
        t.offersValidUntil(formatDate(wall, DatePatterns.yMMMd, lang)),
        if (days >= 0) t.storeOfferDaysLeft(days),
      ].join(' · ');
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        border: divider
            ? Border(top: BorderSide(color: scheme.outlineVariant))
            : null,
      ),
      child: MergeSemantics(
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: context.rs(7)),
              child: Row(
                children: [
                  Container(
                    key: const ValueKey('offer-icon-tile'),
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: lexus ? null : ink.tile,
                      borderRadius: BorderRadius.circular(Radii.tile),
                      border: lexus
                          ? Border.all(color: scheme.outlineVariant)
                          : null,
                    ),
                    child: iconGlyph(
                      glyph,
                      size: IconSizes.m,
                      color: lexus ? scheme.onSurface : ink.tileInk,
                    ),
                  ),
                  SizedBox(width: context.rs(12)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.body),
                            height: 1.4,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (when != null)
                          Text(
                            when,
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.small),
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: IconSizes.m,
                    color: scheme.onSurfaceVariant,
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

/// Read-only benefit chips beside a car line (cart row, order summary):
/// the strongest [max], then «+N». Renders nothing when none apply.
final class CarBenefitChips extends StatefulWidget {
  const CarBenefitChips({
    super.key,
    this.type,
    this.groupId,
    this.brandId,
    this.slug,
    required this.lang,
    this.max = 2,
    this.padding = EdgeInsets.zero,
    this.benefits,
    this.lexus,
  });

  final String? type;
  final String? groupId;
  final String? brandId;

  /// Online-car slug, to find the model keys when only [type] is known.
  final String? slug;
  final String lang;
  final int max;
  final EdgeInsetsGeometry padding;
  final List<CarBenefit>? benefits;
  final bool? lexus;

  @override
  State<CarBenefitChips> createState() => _CarBenefitChipsState();
}

final class _CarBenefitChipsState extends State<CarBenefitChips> {
  Future<List<CarBenefit>>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= _benefitsFuture(
      context,
      override: widget.benefits,
      type: widget.type,
      groupId: widget.groupId,
      brandId: widget.brandId,
      slug: widget.slug,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final ink = _BenefitInk(
      context,
      lexus: benefitBrandIsLexus(context, widget.lexus),
    );
    Widget chip(Widget child) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: ink.chip,
        borderRadius: BorderRadius.circular(Radii.badge),
      ),
      child: child,
    );
    final style = TextStyle(
      fontSize: context.rf(TypeScale.caption),
      fontWeight: FontWeight.w700,
      color: ink.chipInk,
    );
    return FutureBuilder<List<CarBenefit>>(
      future: _future,
      builder: (context, snap) => OfferDayBuilder(
        builder: (context, now) {
          final list = [
            for (final b in snap.data ?? const <CarBenefit>[])
              if (b.offer.isLiveAt(now)) b,
          ];
          if (list.isEmpty) return const SizedBox.shrink();
          final shown = list.take(widget.max).toList();
          final more = list.length - shown.length;
          return Padding(
            padding: widget.padding,
            child: Semantics(
              container: true,
              label: carBenefitsA11y(t, list, widget.lang),
              child: ExcludeSemantics(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final b in shown)
                      chip(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            iconGlyph(
                              carBenefitIcon(b),
                              size: IconSizes.s,
                              color: ink.chipInk,
                            ),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                b.saleLabel(t, widget.lang),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: style,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (more > 0)
                      chip(
                        Text(
                          '+$more',
                          textDirection: TextDirection.ltr,
                          style: style,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/* ───────────── «عروض تمويل وشراء عامة» (brand-wide purchase offers) ───────────── */

/// Purchase offers the supported-cars map ties to no model (a bank's
/// finance rates, a brand-wide sale): listed apart under «عروض تمويل وشراء
/// عامة», each with its date → its detail. Never presented as offers on
/// this model. Nothing when there are none.
final class CarGeneralOffers extends StatefulWidget {
  const CarGeneralOffers({super.key, required this.lang, this.offers});

  final String lang;

  /// Override (tests).
  final List<SiteOffer>? offers;

  @override
  State<CarGeneralOffers> createState() => _CarGeneralOffersState();
}

final class _CarGeneralOffersState extends State<CarGeneralOffers> {
  Future<List<SiteOffer>>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_future != null) return;
    if (widget.offers != null) {
      _future = Future.value(widget.offers);
      return;
    }
    try {
      final brand = brandDbIdOf(context.read<ThemeCubit>().state.brandKey);
      _future = carOffersData()
          .then(
            (d) => generalPurchaseOffers(
              rows: d.$1,
              offers: d.$2,
              brandDbId: brand,
              now: DateTime.now(),
            ),
          )
          .catchError((Object _) => const <SiteOffer>[]);
    } catch (_) {
      _future = Future.value(const <SiteOffer>[]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return FutureBuilder<List<SiteOffer>>(
      future: _future,
      builder: (context, snap) {
        final list = snap.data ?? const <SiteOffer>[];
        if (list.isEmpty) return const SizedBox.shrink();
        // Board OnlineCar: «عروض تمويل وشراء عامة (N)» is one more row of
        // the offers list (bank tile, chevron); it opens the list.
        return KeyedSubtree(
          key: const ValueKey('car-general-offers'),
          child: CarOfferRow(
            divider: true,
            glyph: HjGlyph.bank,
            title: t.carGeneralOffersHeading(list.length),
            lang: widget.lang,
            onTap: () => showModalBottomSheet<void>(
              useRootNavigator: true,
              context: context,
              useSafeArea: true,
              isScrollControlled: true,
              builder: (sheet) => SafeArea(
                child: ListView(
                  shrinkWrap: true,
                  padding: EdgeInsets.all(sheet.rs(Space.l)),
                  children: [
                    Text(
                      t.carGeneralOffersHeading(list.length),
                      style: TextStyle(
                        fontSize: sheet.rf(TypeScale.title),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    for (final (i, o) in list.indexed)
                      CarOfferRow(
                        divider: i > 0,
                        glyph: HjGlyph.bank,
                        title: o.title(widget.lang),
                        end: o.endDate,
                        lang: widget.lang,
                        onTap: () {
                          Navigator.of(sheet).pop();
                          showOfferDetailSheet(context, o.slug);
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
