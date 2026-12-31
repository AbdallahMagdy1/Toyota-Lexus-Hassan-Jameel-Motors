import '../../../shared/layout/text_lines.dart';
import '../../../core/theme/app_palette.dart' show AppPalette, MediaInk;
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'dart:math' as math;

import '../../../app/router/routes.dart';
import '../../../core/theme/brand_states.dart';
import '../../../core/utils/motion.dart';

import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/navigation/bottom_nav.dart';
import '../../../shared/widgets/page_dots.dart';
import '../../home/presentation/widgets/home_bits.dart' show RiyalText;
import '../../settings/bloc/locale_cubit.dart';
import '../../settings/bloc/theme_cubit.dart';
import '../data/coupons_repository.dart';
import '../domain/coupon_models.dart';
import '../../../shared/widgets/app_media.dart';
import '../../../core/design/tokens.dart';
import '../../../shared/remote/remote_slots.dart' show RemoteHomeSections;

/// Home coupon banners — the mobile take on the website's
/// CouponBannerCarousel: same content order (eyebrow → title → subtitle →
/// details → tap-to-copy code chip → supported vehicles) as a swipeable
/// card carousel that auto-advances every 6 s. Renders nothing when the
/// brand has no "show on home" coupons.
final class CouponBannerCarousel extends StatefulWidget {
  const CouponBannerCarousel({super.key});

  @override
  State<CouponBannerCarousel> createState() => _CouponBannerCarouselState();
}

final class _CouponBannerCarouselState extends State<CouponBannerCarousel> {
  // Board: 16 gutter + 326 card + 5, so the next card peeks 38 pt.
  final _page = PageController(viewportFraction: 0.89);
  List<CouponBanner> _banners = const [];
  int _index = 0;
  String? _copied;
  String? _fetchedFor;
  Timer? _auto;
  Timer? _copyReset;

  @override
  void dispose() {
    _auto?.cancel();
    _copyReset?.cancel();
    _page.dispose();
    super.dispose();
  }

  Future<void> _load(String brandKey) async {
    final list = await CouponsRepository(
      sl<ApiClient>(),
    ).homeBanners(brand: brandKey == 'lexus' ? 2 : 1);
    if (!mounted) return;
    setState(() {
      _banners = list.where((b) => b.renderable).toList();
      _index = 0;
    });
    if (_page.hasClients) _page.jumpToPage(0);
    _restartAuto();
  }

  void _restartAuto() {
    _auto?.cancel();
    if (_banners.length < 2) return;
    _auto = Timer.periodic(const Duration(seconds: 6), (_) {
      // Reduce Motion: no auto-advance; the reader swipes when ready.
      if (!mounted || !_page.hasClients || _banners.length < 2) return;
      if (context.reduceMotion) return;
      _page.animateToPage(
        (_index + 1) % _banners.length,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _copy(String code) {
    Clipboard.setData(ClipboardData(text: code));
    setState(() => _copied = code);
    _copyReset?.cancel();
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) {
      _copyReset = Timer(const Duration(milliseconds: 1500), () {
        if (mounted) setState(() => _copied = null);
      });
      return;
    }
    messenger.hideCurrentSnackBar();
    // Board Home_CouponBanner: the chip reads «✓ HJ45K» for as long as
    // the «تم نسخ الكود» toast is up.
    messenger
        .showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_rounded, size: IconSizes.m, color: MediaInk.onMedia),
              const SizedBox(width: 10),
              Expanded(child: Text(t.hmCodeCopied(code))),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          // Board: the toast floats above the floating tab bar, not over it.
          margin: EdgeInsets.fromLTRB(
            16,
            0,
            16,
            MediaQuery.paddingOf(context).bottom +
                AppBottomNav.clearance(context) +
                context.rs(36),
          ),
          duration: const Duration(seconds: 2),
        ),
      )
        .closed
        .then((_) {
          if (mounted && _copied == code) setState(() => _copied = null);
        });
  }

  @override
  Widget build(BuildContext context) {
    // Remote `home.sections` (REMOTE_CONFIG_SPEC §3.5) may hide it.
    if (!RemoteHomeSections.visible('coupons')) return const SizedBox.shrink();
    final brandKey = context.watch<ThemeCubit>().state.brandKey;
    if (brandKey != _fetchedFor) {
      _fetchedFor = brandKey;
      _load(brandKey);
    }
    if (_banners.isEmpty) return const SizedBox.shrink();

    final t = AppLocalizations.of(context);
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;

    // Board Home_CouponBanner: «قسائم حصرية» + «قسائمي» header, 326 × 196
    // cards that peek at the edge, then the dots.
    return Padding(
      padding: EdgeInsetsDirectional.only(top: context.rs(22)),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: context.rs(20)),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    container: true,
                    header: true,
                    child: Text(
                      t.hmCouponsSection,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.title),
                        height: 1.45,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    padding: EdgeInsets.zero,
                    foregroundColor: AppPalette.of(context).link,
                    textStyle: TextStyle(
                      fontFamily: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.fontFamily,
                      fontSize: context.rf(TypeScale.label),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: () => context.push(Routes.coupons),
                  child: Text(t.cpnsTitle),
                ),
              ],
            ),
          ),
          SizedBox(height: context.rs(6)),
          LayoutBuilder(
            builder: (context, box) {
              final cardW = math.min(context.rs(326), box.maxWidth - 32);
              // The card is as tall as its tallest banner's content (text
              // measured at this width and text size), never a guess: at 2×
              // a guess either cut the code chip or left ~400 pt of empty
              // gradient.
              final h = math.max(
                context.rs(196),
                [
                  for (final b in _banners)
                    _BannerCard.contentHeight(context, b, lang, cardW),
                ].fold<double>(0, math.max),
              );
              return SizedBox(
                height: h,
                child: PageView.builder(
                  controller: _page,
                  padEnds: false,
                  itemCount: _banners.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) => Padding(
                    padding: EdgeInsetsDirectional.only(
                      start: i == 0 ? 16 : 5,
                      end: 5,
                    ),
                    child: SizedBox(
                      width: cardW,
                      child: _BannerCard(
                        banner: _banners[i],
                        lang: lang,
                        copied: _copied,
                        onCopy: _copy,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          if (_banners.length > 1)
            Padding(
              padding: EdgeInsetsDirectional.only(top: context.rs(10)),
              child: PageDots(
                count: _banners.length,
                index: _index,
                activeColor: scheme.onSurface,
              ),
            ),
        ],
      ),
    ).animate().fadeIn(duration: context.reduceMotion ? 0.ms : 300.ms);
  }
}

/// One coupon card. Board Home_CouponBanner (light): the light stage the
/// home hero uses (#EBECF0 → #E3E4E8) with a brand glow from the
/// bottom-start corner, ink text, brand-accent eyebrow / subtitle / code.
/// Dark mode (no dark board — the token equivalent) and an admin banner
/// image: the dark immersive surface (image under a 45% scrim, or the
/// brand-glow stage), white text.
final class _BannerCard extends StatelessWidget {
  const _BannerCard({
    required this.banner,
    required this.lang,
    required this.copied,
    required this.onCopy,
  });

  final CouponBanner banner;
  final String lang;
  final String? copied;
  final ValueChanged<String> onCopy;

  /// The card's content height at [width]: padding, the «حصري» line, the
  /// title (≤ 2 lines), subtitle and details (their large-text line
  /// clamps lifted, as drawn), the gap and the 44 pt code row.
  static double contentHeight(
    BuildContext context,
    CouponBanner banner,
    String lang,
    double width,
  ) {
    final scaler = MediaQuery.textScalerOf(context);
    final base = DefaultTextStyle.of(context).style;
    final hasImage = (banner.bannerImageUrl ?? '').isNotEmpty;
    final textW = (width - 32) * (hasImage ? 1 : 0.66);
    double measure(String text, TextStyle style, int? lines) {
      if (text.trim().isEmpty) return 0;
      final tp = TextPainter(
        text: TextSpan(text: text, style: base.merge(style)),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        maxLines: lines,
      )..layout(maxWidth: textW);
      final h = tp.height;
      tp.dispose();
      return h;
    }

    final t = AppLocalizations.of(context);
    return 14 +
        measure(
          t.cpnExclusive,
          TextStyle(fontSize: context.rf(TypeScale.small)),
          1,
        ) +
        6 +
        measure(
          banner.title(lang),
          TextStyle(
            fontSize: context.rf(TypeScale.title),
            fontWeight: FontWeight.w700,
            height: 1.3,
          ),
          2,
        ) +
        measure(
          banner.subtitle(lang),
          TextStyle(
            fontSize: context.rf(TypeScale.label),
            fontWeight: FontWeight.w700,
          ),
          context.lines(1),
        ) +
        measure(
          banner.details(lang),
          TextStyle(fontSize: context.rf(TypeScale.small)),
          context.lines(2),
        ) +
        12 +
        math.max(44.0, scaler.scale(30)) +
        12;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final hasImage = (banner.bannerImageUrl ?? '').isNotEmpty;
    // The card is always dark, so it takes the brand's DARK identity
    // (board --cacc): Toyota red lifted toward white, Lexus champagne
    // as is — Lexus ink (light-mode primary) was ~3:1 on the card.
    final dark = context.select(
      (ThemeCubit c) => c.state.brand.colorFor(Brightness.dark),
    );
    final achromatic = BrandStates.isAchromatic(dark);
    final scheme = Theme.of(context).colorScheme;
    final light = !hasImage && Theme.of(context).brightness == Brightness.light;
    final accent = light
        ? scheme.primary
        : achromatic
        ? dark
        : Color.lerp(dark, MediaInk.onMedia, 0.35)!;
    // Text on the card: ink on the light stage, white on the dark one.
    final onCard = light ? MediaInk.inkOnLightChip : MediaInk.onMedia;
    final mutedOnCard = light
        ? scheme.onSurfaceVariant
        : MediaInk.onMedia.withValues(alpha: 0.75);
    final code = (banner.code ?? '').trim();
    final subtitle = banner.subtitle(lang);
    final details = banner.details(lang);
    final vehicles = banner.vehicles.take(6).toList();

    final carImage = vehicles
        .map((v) => v.image)
        .firstWhere((u) => (u ?? '').isNotEmpty, orElse: () => null);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: light ? MediaInk.heroLightEdge : MediaInk.stage,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // ── Backdrop: admin banner media, else the board's dark stage
          // with a brand glow rising from the bottom-start corner ──
          if (hasImage) ...[
            AppMedia(
              kind: MediaKind.backdrop,
              url: banner.bannerImageUrl,
              decodeWidth: 400,
              fallback: const SizedBox.shrink(),
            ),
            ColoredBox(color: MediaInk.scrim.withValues(alpha: 0.45)),
          ] else ...[
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.1),
                  radius: 0.9,
                  colors: light
                      ? const [MediaInk.heroLightCenter, MediaInk.heroLightEdge]
                      : const [MediaInk.heroTop, MediaInk.stage],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const AlignmentDirectional(
                    -1,
                    1,
                  ).resolve(Directionality.of(context)),
                  radius: 0.9,
                  colors: [
                    (light ? scheme.primary : dark).withValues(
                      alpha: light ? 0.14 : (achromatic ? 0.20 : 0.45),
                    ),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            // Board: the sedan always peeks from the end edge — the
            // vehicle photo when sent, else the white sedan art.
            PositionedDirectional(
              end: -26,
              // Board: the car's wheels ~50 pt above the card bottom.
              bottom: 34,
              width: 156,
              height: 90,
              child: AppMedia(
                kind: light ? MediaKind.carHero : MediaKind.carHeroDark,
                url: carImage,
                decodeWidth: 160,
                // Decorative: a missing photo leaves the card clean.
                fallback: const SizedBox.shrink(),
              ),
            ),
          ],
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(16, 14, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
Semantics(container: true, child:                 Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.sell_outlined, size: 14, color: accent),
                    const SizedBox(width: 4),
                    Text(
                      t.cpnExclusive,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ],
                )),
                const SizedBox(height: 6),
                FractionallySizedBox(
                  // Board: the copy keeps to ~2/3 of the card (the car art owns
                  // the rest), so titles wrap like the board's.
                  widthFactor: hasImage ? 1 : 0.66,
                  alignment: AlignmentDirectional.centerStart,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
Semantics(container: true, child:                       RiyalText(
                        banner.title(lang),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.title),
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                          color: onCard,
                        ),
                      )),
                      if (subtitle.isNotEmpty)
Semantics(container: true, child:                         Text(
                          subtitle,
                          maxLines: context.lines(1),
                          overflow: context.clip,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.label),
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        )),
                      if (details.isNotEmpty)
Semantics(container: true, child:                         Text(
                          details,
                          maxLines: context.lines(2),
                          overflow: context.clip,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            color: mutedOnCard,
                          ),
                        )),
                    ],
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    if (code.isNotEmpty)
                      Semantics(
                        container: true,
                        button: true,
                        label: t.hmCopyCode(code),
                        excludeSemantics: true,
                        child: InkWell(
                          borderRadius: Corners.pill,
                          onTap: () => onCopy(code),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 44),
                            child: Center(
                              widthFactor: 1,
                              child: Container(
                                constraints: const BoxConstraints(
                                  minHeight: 30,
                                ),
                                // Grows with the text (was a fixed 30 pt).
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: onCard.withValues(
                                    alpha: light ? 0.05 : 0.06,
                                  ),
                                  borderRadius: Corners.pill,
                                  border: Border.all(color: accent, width: 1.4),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  textDirection: TextDirection.ltr,
                                  children: [
                                    Icon(
                                      copied == code
                                          ? Icons.check_rounded
                                          : Icons.copy_rounded,
                                      size: 14,
                                      color: accent,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      code,
                                      textDirection: TextDirection.ltr,
                                      style: TextStyle(
                                        fontSize: context.rf(TypeScale.label),
                                        fontWeight: FontWeight.w700,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                        color: accent,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          reverse: true,
                          child: Row(
                            children: [
                              for (final (i, v) in vehicles.indexed) ...[
                                if (i > 0) const SizedBox(width: 6),
                                _VehicleChip(
                                  vehicle: v,
                                  lang: lang,
                                  onCard: onCard,
                                  light: light,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

final class _VehicleChip extends StatelessWidget {
  const _VehicleChip({
    required this.vehicle,
    required this.lang,
    required this.onCard,
    required this.light,
  });

  final CouponVehicle vehicle;
  final String lang;
  final Color onCard;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final name = vehicle.group(lang).trim().isNotEmpty
        ? vehicle.group(lang).trim()
        : vehicle.brand(lang).trim();
    return Container(
      constraints: const BoxConstraints(minHeight: 24),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: onCard.withValues(alpha: light ? 0.06 : 0.12),
        borderRadius: Corners.pill,
      ),
      child: Text(
        name,
        style: TextStyle(
          fontSize: context.rf(TypeScale.small),
          fontWeight: FontWeight.w700,
          color: onCard,
        ),
      ),
    );
  }
}
