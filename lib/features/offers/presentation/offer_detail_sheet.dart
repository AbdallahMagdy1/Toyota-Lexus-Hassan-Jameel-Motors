import '../../../shared/widgets/segment_style.dart';
import '../../../shared/widgets/field_focus.dart';
import '../../../shared/media/image_dedupe.dart' show DistinctMediaBuilder;
import '../../../shared/layout/text_lines.dart';
import '../../../core/theme/app_palette.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../../shared/icons/hj_icons.dart' show HjGlyph, HjGlyphIcon;
import '../../../shared/widgets/board_checkbox.dart';
import 'package:flutter/services.dart' show TextInputFormatter;
import '../../../core/utils/motion.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../shared/navigation/sheet_exit.dart';
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;

import '../../../app/router/routes.dart';
import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/time_pills.dart';
import '../../../shared/layout/edge_bleed.dart';
import '../../../shared/widgets/car_image_fallback.dart';
import '../../../shared/navigation/sheet_routes.dart';
import '../../../shared/share/platform_share.dart';
import '../../../shared/share/site_links.dart';
import '../../../shared/widgets/app_dropdown.dart';
import '../../protection/domain/protection_models.dart' show MaintBranch;
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/availability_calendar.dart';
import '../../account/bloc/active_car_cubit.dart';
import '../../account/data/account_repository.dart';
import '../../account/domain/account_models.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../finance/presentation/finance_docs_section.dart';
import '../../finance/domain/finance_models.dart'
    show FinanceBank, offerRateRange;
import '../../finance/domain/finance_math.dart' show computeFinance;
import '../../home/domain/home_models.dart' show OnlineVehicle;
import '../../finance/presentation/widgets/bank_logo.dart';
import '../../finance/presentation/finance_lead_sheet.dart'
    show AbsherAutofillButton;
import '../../guest_home/presentation/guest_home_view.dart'
    show showLoginPrompt;
import '../../home/presentation/widgets/home_bits.dart';
import '../../online_store/data/online_store_repository.dart';
import '../../online_store/presentation/widgets/method_forms.dart'
    show CustGroupField;
import '../../protection/data/protection_repository.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../../settings/bloc/theme_cubit.dart';
import '../bloc/offer_form_cubit.dart';
import '../bloc/offers_cubit.dart';
import '../data/offers_repository.dart';
import '../domain/offer_models.dart';
import 'offers_screen.dart' show OfferCountdown, OfferPriceTag;
import 'offer_price_bits.dart';
import '../domain/offer_time.dart' show isOfferLive, riyadhWallClock;
import 'offer_thumb.dart';
import '../../../shared/motion/car_hero.dart' show CarHero;
import '../../../shared/widgets/page_dots.dart';
import 'offer_parts_kit_view.dart';
import '../../../core/config/feature_switches.dart';
import '../../parts/presentation/parts_cart_screen.dart' show applyPartsCoupon;
import '../../../shared/motion/check_draw.dart';
import '../../../shared/widgets/brand_logo.dart';
import '../../../shared/widgets/back_header.dart' show BackDisc;
import '../../../core/utils/bidi.dart' show bidiJoin, ltrPercent;
import '../../../shared/widgets/copyable_value.dart';
import '../../../shared/widgets/app_media.dart';
import '../../../core/format/app_dates.dart';
import '../../../core/format/app_numbers.dart';
import '../../../core/design/tokens.dart';
import '../../../shared/data/lowest_monthly.dart';
import '../../../shared/data/car_signals.dart' show carFinanceBanks;
import '../../../shared/widgets/price_pair.dart';
import '../../account/presentation/success_actions.dart' show addToCalendar;
import '../../notifications/local_reminders.dart';

/// Whether the offer flow opens as full pages (phones, width < 600:
/// boards OfferVehicle / OfferMaintenance / OfferFinance / OfferDetail /
/// OfferReserve / OfferSent) instead of sheets (iPad, Fold, Duo).
bool offerOpensAsPage(BuildContext context) => opensAsPhonePage(context);

/// Opens the offer detail (website /offers/{slug}): a full page on phones
/// (over the tab bar), a hero bottom sheet on wider windows. With a
/// [heroTag] (and the card's [image]) the card's image flies into the
/// detail's header.
void showOfferDetailSheet(
  BuildContext context,
  String? slug, {
  String? heroTag,
  String? image,
}) {
  if (slug == null || slug.isEmpty) return;
  if (offerOpensAsPage(context)) {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          body: OfferDetailSheet(
            slug: slug,
            page: true,
            heroTag: heroTag,
            image: image,
          ),
        ),
      ),
    );
    return;
  }
  showHeroBottomSheet<void>(
    context,
    // Board: the offer reads as a full page.
    heightFactor: 0.95,
    sharedElement: heroTag != null,
    builder: (_) =>
        OfferDetailSheet(slug: slug, heroTag: heroTag, image: image),
  );
}

final class OfferDetailSheet extends StatelessWidget {
  const OfferDetailSheet({
    super.key,
    required this.slug,
    this.page = false,
    this.heroTag,
    this.image,
  });

  final String slug;

  /// Shown as a full page (phones): the hero / top bar clear the status
  /// bar. False in the sheet.
  final bool page;

  /// The opening card's hero tag and image: the header shows that image
  /// from the first frame (while the detail loads) so the hero lands.
  final String? heroTag;
  final String? image;

  @override
  Widget build(BuildContext context) {
    final userId = sl<AuthBloc>().state.user?.userId ?? 0;
    final brandKey = context.read<ThemeCubit>().state.brandKey;
    return BlocProvider(
      create: (_) => OfferDetailCubit(
        OffersRepository(sl<ApiClient>()),
        slug,
        // Signed-in: maintenance offers can be booked for the user's car.
        garage: userId > 0
            ? () => AccountRepository(sl<ApiClient>()).garage(userId)
            : null,
        // The home screen's garage: the user's car from the first frame.
        cachedGarage: userId > 0
            ? AccountRepository(sl<ApiClient>()).cachedHome(userId)?.garage
            : null,
        brandKey: brandKey,
        activeVin: sl<ActiveCarCubit>().state,
        // Arabic names for Latin-only offer vehicles (site model catalogue).
        modelCatalog: () async => [
          for (final g in (await ProtectionRepository(
            sl<ApiClient>(),
          ).settings()).$1)
            (id: g.id, brandId: g.brandId, nameAr: g.nameAr, nameEn: g.nameEn),
        ],
      ),
      child: _DetailView(page: page, heroTag: heroTag, image: image),
    );
  }
}

final class _DetailView extends StatelessWidget {
  const _DetailView({this.page = false, this.heroTag, this.image});

  final bool page;
  final String? heroTag;
  final String? image;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final state = context.watch<OfferDetailCubit>().state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final brandKey = context.select((ThemeCubit c) => c.state.brandKey);
    final wantedDbId = brandKey == 'lexus' ? '2' : '1';
    // Phone page: the status-bar height the hero / top bar clear.
    final top = page ? MediaQuery.paddingOf(context).top : 0.0;
    // Phone page while loading or failed: a way back above the state.
    Widget withBack(Widget child) => !page
        ? child
        : Column(
            children: [
              SafeArea(
                bottom: false,
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      context.rs(8),
                      context.rs(6),
                      context.rs(8),
                      0,
                    ),
                    child: BackDisc(
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                  ),
                ),
              ),
              Expanded(child: child),
            ],
          );

    // Mockup: grey page (--bg) with white cards on it, not a white sheet.
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        top: false,
        child: switch (state.status) {
          // Opened from a card: its image already holds the header (the
          // hero lands on it) while the rest shimmers.
          OfferDetailStatus.loading => withBack(
            SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      context.rs(16),
                      context.rs(12),
                      context.rs(16),
                      context.rs(16),
                    ),
                    child: image != null || heroTag != null
                        ? OfferImage(url: image, heroTag: heroTag, radius: 20)
                        : Shimmer(
                            child: SkeletonBox(
                              width: double.infinity,
                              height: context.rs(200),
                              radius: 20,
                            ),
                          ),
                  ),
                  const Shimmer(
                    child: SkeletonList(itemCount: 3, itemHeight: 76),
                  ),
                ],
              ),
            ),
          ),
          OfferDetailStatus.error => withBack(
            AppErrorState(title: t.stateErrorTitle, message: t.homeErrorRetry),
          ),
          // Board OfferDetail (parts kit; FeatureFlags.offerPartsKit): the
          // kit page. Off, or no `partsKit` → the regular detail below.
          OfferDetailStatus.ready
              when FeatureSwitches.offerPartsKit &&
                  state.detail?.partsKit != null =>
            OfferPartsKitView(
              detail: state.detail!,
              kit: state.detail!.partsKit!,
              lang: lang,
              applyCoupon: applyPartsCoupon,
              topInset: top,
              onShopped: () =>
                  goFromSheet(context, Routes.partsCart, push: true),
            ),
          OfferDetailStatus.ready => Builder(
            builder: (context) {
              final myVehicle = state.myCarVehicle(wantedDbId);
              final mine = state.useMyCar && myVehicle != null;
              return _DetailBody(
                detail: state.detail!,
                vehicles: state.vehicles(wantedDbId),
                activePackageId: state.activePackageId,
                // "My car" (mockup OfferMaintenance) books the supported
                // vehicle that covers it; otherwise the rail decides.
                // Mockup (OfferVehicle): the first variant is preselected so
                // the CTA is live; a tap on another card changes it.
                selectedVehicle: mine
                    ? myVehicle
                    : state.selectedVehicle ??
                          state.vehicles(wantedDbId).firstOrNull,
                myCar: myVehicle == null ? null : state.myCar,
                mine: mine,
                eligibility: state.eligibility(wantedDbId),
                activeCar: state.activeCar,
                garageGroupIds: state.garageGroupIds,
                garageCars: state.garageCars,
                lang: lang,
                topInset: top,
                page: page,
                heroTag: heroTag,
                image: image,
              );
            },
          ),
        },
      ),
    );
  }
}

/// CMS fields may carry simple HTML (<p>, <br>, &nbsp;): show it as text,
/// one paragraph per block, instead of printing the tags.
String _plainText(String s) => s
    .replaceAll(
      RegExp(r'<br\s*/?>|</p>|</li>|</div>', caseSensitive: false),
      '\n',
    )
    .replaceAll(RegExp(r'<[^>]+>'), '')
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&amp;', '&');

/// Board OfferMaintenance: «الشروط والأحكام ›» opens the terms on their
/// own sheet (title, close, scrollable text).
/// The day before [endDate] at 10:00 (the coupon reminder's rule); null
/// once that moment has passed or without an end date.
DateTime? offerReminderAt(DateTime? endDate, DateTime now) {
  if (endDate == null) return null;
  final day = DateTime(endDate.year, endDate.month, endDate.day - 1, 10);
  return day.isAfter(now) ? day : null;
}

/// «ذكّرني قبل الانتهاء بيوم»: a real notification on this phone at [at]
/// (Riyadh 10:00 the day before the offer ends — LocalReminders), not a
/// calendar file through the share sheet (owner review 2026-11-07: the
/// share sheet confused customers, Google Calendar is often not a share
/// target on Android, and a dismissed sheet saved nothing silently).
///
/// Tap once → «سنذكّرك · الجمعة 28 نوفمبر»; tap again → cancelled. The
/// same offer can never be scheduled twice (one key per offer). With
/// notifications off for the app, a snackbar says so and offers the old
/// «أضف إلى التقويم» as the fallback.
final class OfferRemindButton extends StatefulWidget {
  const OfferRemindButton({
    super.key,
    required this.title,
    required this.at,
    this.slug,
  });

  final String title;
  final DateTime at;

  /// The offer's slug: the reminder's key and where its tap opens.
  final String? slug;

  String get _key {
    final s = (slug ?? '').trim();
    return 'offer:${s.isEmpty ? title.trim() : s}';
  }

  String get _route {
    final s = (slug ?? '').trim();
    return s.isEmpty
        ? Routes.offers
        : '${Routes.offers}?slug=${Uri.encodeQueryComponent(s)}';
  }

  @override
  State<OfferRemindButton> createState() => _OfferRemindButtonState();
}

final class _OfferRemindButtonState extends State<OfferRemindButton> {
  DateTime? _set;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    LocalReminders.changes.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    LocalReminders.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final at = await LocalReminders.scheduledAt(widget._key);
    if (mounted) setState(() => _set = at);
  }

  Future<void> _calendarFallback(AppLocalizations t, Rect? origin) =>
      addToCalendar(
        title: t.offersReminderTitle(widget.title),
        start: widget.at,
        duration: const Duration(minutes: 30),
        origin: origin,
      );

  Future<void> _toggle() async {
    if (_busy) return;
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final box = context.findRenderObject();
    final origin = box is RenderBox && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    setState(() => _busy = true);
    try {
      if (_set != null) {
        await LocalReminders.cancel(widget._key);
        messenger?.showSnackBar(SnackBar(content: Text(t.rmdCancelled)));
        return;
      }
      final r = await LocalReminders.schedule(
        key: widget._key,
        at: widget.at,
        title: t.offersReminderTitle(widget.title),
        body: t.offersReminderBody,
        route: widget._route,
      );
      switch (r) {
        case ReminderResult.scheduled:
          messenger?.showSnackBar(SnackBar(content: Text(t.rmdSet)));
        case ReminderResult.permissionDenied:
          messenger?.showSnackBar(
            SnackBar(
              content: Text(t.rmdDenied),
              action: SnackBarAction(
                label: t.mbAddToCalendar,
                onPressed: () => _calendarFallback(t, origin),
              ),
            ),
          );
        case ReminderResult.unavailable:
          // No local scheduling here: the calendar file, as before.
          await _calendarFallback(t, origin);
        case ReminderResult.tooLate:
          break;
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final set = _set;
    return OutlinedButton.icon(
      key: const ValueKey('offer-remind'),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(TapTarget.min + 4),
      ),
      onPressed: _busy ? null : _toggle,
      icon: Icon(
        set == null
            ? Icons.notifications_active_outlined
            : Icons.check_circle_outline_rounded,
        size: IconSizes.s,
      ),
      label: ButtonText(
        set == null
            ? t.offersRemindMe
            : t.rmdOnLabel(formatDate(set, DatePatterns.weekdayDayMonth, lang)),
      ),
    );
  }
}

Future<void> _showOfferTerms(
  BuildContext context,
  String terms, {
  String? title,
  DateTime? endDate,
  String? slug,
  String? bookLabel,
  VoidCallback? onBook,
}) {
  final t = AppLocalizations.of(context);
  return showAppModalSheet<void>(
    context,
    builder: (context) {
      final scheme = Theme.of(context).colorScheme;
      return ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            16,
            8,
            16,
            16 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        t.offersTerms,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.headline),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SheetCloseButton(),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Text(
                    terms,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.body),
                      height: 1.7,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              if (title != null &&
                  offerReminderAt(endDate, DateTime.now()) != null) ...[
                const SizedBox(height: 12),
                OfferRemindButton(
                  title: title,
                  at: offerReminderAt(endDate, DateTime.now())!,
                  slug: slug,
                ),
              ],
              // Board OfferTerms: the page's own CTA under the terms.
              if (onBook != null && bookLabel != null) ...[
                const SizedBox(height: 12),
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
                  onPressed: () {
                    Navigator.of(context).pop();
                    onBook();
                  },
                  child: Text(bookLabel),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

/// Consecutive runs of the same model (the list is already grouped by
/// [arrangeOfferVehicles]).
List<List<OfferVehicle>> _byModel(List<OfferVehicle> vs) {
  final out = <List<OfferVehicle>>[];
  for (final v in vs) {
    if (out.isNotEmpty &&
        offerVehicleModelKey(out.last.first) == offerVehicleModelKey(v)) {
      out.last.add(v);
    } else {
      out.add([v]);
    }
  }
  return out;
}

String _modelName(OfferVehicle v, String lang) {
  final ar = (v.groupAr ?? '').trim();
  if (lang == 'ar' && ar.isNotEmpty) return ar;
  final g = (v.groupEn ?? '').trim();
  return g.isNotEmpty ? g : v.name(lang);
}

/// Owner W11: the offer's images at the top of the detail — shown whole
/// (no crop) at a wide 16:9, capped in height on iPad / Fold / Duo; a
/// swipeable gallery with dots when there are several; tap to zoom.
final class _OfferGallery extends StatefulWidget {
  const _OfferGallery({required this.urls, this.square = true});

  final List<String> urls;

  /// False for the full-bleed car hero (no rounded corners).
  final bool square;

  @override
  State<_OfferGallery> createState() => _OfferGalleryState();
}

final class _OfferGalleryState extends State<_OfferGallery> {
  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final radius = widget.square ? 18.0 : 0.0;
    // One slide per picture: the same artwork under two URLs or uploaded
    // twice shows once (one slide while the small decodes are pending).
    return DistinctMediaBuilder<String>(
      items: widget.urls,
      urlOf: (u) => u,
      builder: (context, urls) => LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final h = math.min(
          w / kOfferBannerAspect,
          math.max(220.0, MediaQuery.sizeOf(context).height * 0.42),
        );
        Widget slide(String? url) => Semantics(
          button: url != null,
          label: t.offersImagesA11y,
          child: GestureDetector(
            onTap: url == null ? null : () => _zoom(context, url),
            child: OfferBanner(
              url: url,
              aspectRatio: w / h,
              radius: radius,
              logicalWidth: w,
            ),
          ),
        );
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: h,
              child: urls.length < 2
                  ? slide(urls.firstOrNull)
                  : PageView.builder(
                      controller: _controller,
                      itemCount: urls.length,
                      onPageChanged: (i) => setState(() => _index = i),
                      itemBuilder: (_, i) => slide(urls[i]),
                    ),
            ),
            if (urls.length > 1) ...[
              const SizedBox(height: 8),
              PageDots(
                count: urls.length,
                index: _index.clamp(0, urls.length - 1),
                activeColor: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 4),
            ],
          ],
        );
      },
      ),
    );
  }

  void _zoom(BuildContext context, String url) => _zoomOfferImage(context, url);
}

/// Tap an offer image to see it whole, pinch-zoomable, over black.
final class _Zoomable extends StatelessWidget {
  const _Zoomable({required this.url, required this.child});

  final String? url;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final u = (url ?? '').trim();
    if (u.isEmpty) return child;
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).offersImagesA11y,
      child: GestureDetector(
        onTap: () => _zoomOfferImage(context, u),
        child: child,
      ),
    );
  }
}

void _zoomOfferImage(BuildContext context, String url) {
  showDialog<void>(
    context: context,
    useRootNavigator: true,
    barrierColor: MediaInk.scrim,
    builder: (ctx) => Stack(
      children: [
        Positioned.fill(
          child: InteractiveViewer(
            maxScale: 5,
            child: Center(
              child: AppMedia(
                kind: MediaKind.viewer,
                url: url,
                decodeWidth: MediaQuery.sizeOf(ctx).width,
              ),
            ),
          ),
        ),
        PositionedDirectional(
          top: MediaQuery.paddingOf(ctx).top + 8,
          end: 8,
          child: IconButton(
            tooltip: MaterialLocalizations.of(ctx).closeButtonTooltip,
            style: IconButton.styleFrom(
              minimumSize: const Size(44, 44),
              backgroundColor: MediaInk.onMedia.withValues(alpha: 0.24),
              foregroundColor: MediaInk.onMedia,
            ),
            onPressed: () => Navigator.of(ctx).pop(),
            icon: const Icon(Icons.close_rounded),
          ),
        ),
      ],
    ),
  );
}

/// Owner W11: «مدة العرض» (start – end) and the price / discount the list
/// payload carries (prices behind FeatureFlags.offerPrices, as elsewhere).
final class _OfferFacts extends StatelessWidget {
  const _OfferFacts({
    required this.offer,
    required this.lang,
    this.withPrice = true,
  });

  final SiteOffer offer;
  final String lang;

  /// Finance offers show the validity only (their price is the calculator).
  final bool withPrice;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    String fmt(DateTime d) => formatDate(d, DatePatterns.yMMMd, lang);
    final start = offer.startDate, end = offer.endDate;
    final validity = start != null && end != null
        ? t.offersValidFromTo(
            fmt(riyadhWallClock(start)),
            fmt(riyadhWallClock(end)),
          )
        : end != null
        ? t.offersValidUntil(fmt(riyadhWallClock(end)))
        : null;
    final pct = offer.discountPercent;
    final showPct =
        withPrice && FeatureSwitches.offerPrices && pct != null && pct > 0;
    final showPrice = withPrice && OfferPriceTag.shows(offer);
    if (validity == null && !showPct && !showPrice) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: EdgeInsets.only(top: context.rs(14)),
      child: Container(
        padding: EdgeInsets.all(context.rs(14)),
        decoration: softCardDecoration(context, radius: 20),
        child: Row(
          children: [
            Icon(
              Icons.event_available_outlined,
              size: 22,
              color: scheme.onSurfaceVariant,
            ),
            SizedBox(width: context.rs(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.offersValidity,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.small),
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if (validity != null)
                    Text(
                      validity,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.body),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ),
            if (showPct)
              Container(
                margin: const EdgeInsetsDirectional.only(start: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: scheme.primary,
                  borderRadius: Corners.pill,
                ),
                child: Text(
                  t.partsDiscountPct(pct.round()),
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    fontWeight: FontWeight.w700,
                    color: scheme.onPrimary,
                  ),
                ),
              ),
            if (showPrice) ...[
              const SizedBox(width: 8),
              OfferPriceTag(offer: offer, stacked: true),
            ],
          ],
        ),
      ),
    );
  }
}

final class _DetailBody extends StatelessWidget {
  const _DetailBody({
    required this.detail,
    required this.vehicles,
    required this.activePackageId,
    required this.selectedVehicle,
    required this.lang,
    this.myCar,
    this.mine = false,
    this.topInset = 0,
    this.page = false,
    this.heroTag,
    this.image,
    this.garageGroupIds = const [],
    this.garageCars = const [],
    this.eligibility,
    this.activeCar,
  });

  /// Whether the offer covers the user's [activeCar] (null: no car or no
  /// vehicle list — nothing is claimed).
  final ({bool covered, String? range})? eligibility;
  final GarageCar? activeCar;

  /// The user's garage model groups (garage models listed first).
  final List<String> garageGroupIds;

  /// The user's garage cars: the «سياراتي» tag on the rail.
  final List<OfferGarageCar> garageCars;

  /// Phone page: the status-bar height the hero / top bar clear (0 in the
  /// sheet), and whether the reserve form follows as a page too.
  final double topInset;
  final bool page;

  /// The opening card's hero tag / image (see [OfferDetailSheet]).
  final String? heroTag;
  final String? image;

  final OfferDetail detail;
  final List<OfferVehicle> vehicles;
  final int? activePackageId;
  final OfferVehicle? selectedVehicle;
  final String lang;

  /// The user's garage car when the offer covers it (else null), and
  /// whether "my car" is the chosen side of the switch.
  final GarageCar? myCar;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final cubit = context.read<OfferDetailCubit>();
    final o = detail.offer;
    final paragraphs = _plainText(
      detail.description(lang),
    ).split('\n').map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
    final terms = _plainText(detail.terms(lang)).trim();
    final excerpt = o.excerpt(lang).trim();
    final end = o.endDate;
    final showPackages = !detail.reservationOnly && detail.packages.isNotEmpty;
    final activePkg = detail.packages
        .where((p) => p.id == activePackageId)
        .firstOrNull;
    // Requesting is impossible outside the offer window (Riyadh dates).
    final live = isOfferLive(o.startDate, o.endDate, DateTime.now());
    // Board OfferVehicle: the car the offer is for, when it lists its cars
    // (the selected one) and that car has a photo.
    final OfferVehicle? leadCar =
        !detail.isMaintenanceOffer &&
            !detail.isFinanceOffer &&
            selectedVehicle != null &&
            (selectedVehicle!.image ?? '').trim().isNotEmpty
        ? selectedVehicle
        : null;

    // Sticky summary line (mockup: "E 2.5 هايبرد ……… ⃀ 129,900"): the
    // chosen package (with its price) or the chosen car.
    final summaryLabel = showPackages && activePkg != null
        ? activePkg.title(lang)
        : selectedVehicle != null
        ? '${selectedVehicle!.groupEn ?? ''} ${offerVehicleYears(selectedVehicle!)}'
              .trim()
        : null;
    // Package prices are live catalogue data (the website shows them), so
    // they are NOT behind FeatureFlags.offerPrices; the flag gates only the
    // planned list-price fields — struck prices / savings — everywhere.
    final summaryPrice = showPackages ? activePkg?.price : null;
    // Struck price only for the SAME package (its own priceBefore); the
    // offer-level priceBefore is never compared with a package price.
    final double? oldPrice =
        FeatureSwitches.offerPrices &&
            activePkg != null &&
            showPackages &&
            activePkg.hasSaving
        ? activePkg.priceBefore
        : null;

    final Widget? vehicleRail = vehicles.isEmpty || mine
        ? null
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: context.rs(12)),
              _SectionTitle(t.offersSupportedVehicles),
              // ONE strip for every model (garage models first, then the
              // newest; years newest → oldest): the model name is inside
              // each card. A heading + one half-width card per model made
              // the page run long and half empty.
              OfferTrimStrip(
                vehicles: [for (final g in _byModel(vehicles)) ...g],
                selected: selectedVehicle,
                garageCars: garageCars,
                lang: lang,
                onSelected: cubit.selectVehicle,
              ),
            ],
          );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Board OfferVehicle: the offer name under the type in the bar;
        // OfferMaintenance carries the name in the bar itself.
        // OfferFinance starts straight on the bank card.
        // Board OfferVehicle: a car offer with its cars leads with the car
        // («كامري هايبرد 2025»); the offer itself is the tagged line under
        // it. Without a car list the offer name is the title.
        if (leadCar != null) ...[
          Text(
            leadCar.carLabel(arabic: lang == 'ar'),
            style: TextStyle(
              fontSize: context.rf(TypeScale.display),
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
          SizedBox(height: context.rs(4)),
          Row(
            children: [
              HjGlyphIcon(
                HjGlyph.offer,
                size: IconSizes.s,
                color: scheme.onSurfaceVariant,
              ),
              SizedBox(width: context.rs(6)),
              Expanded(
                child: Text(
                  o.title(lang),
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.label),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ] else if (detail.isMaintenanceOffer) ...[
          // Board OfferMaintenance: «عرض صيانة» with «✓ لسيارتك» when the
          // offer covers the active car, then the offer's name.
          Row(
            children: [
              Expanded(
                child: Text(
                  o.typeName(lang),
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (eligibility?.covered == true)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  // A status tag, not a filter: the success token's soft
                  // fill and check with ink text (brand-red read as an
                  // alert on Toyota).
                  decoration: BoxDecoration(
                    color: AppPalette.of(context).success.withValues(alpha: 0.12),
                    borderRadius: Corners.pill,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_rounded,
                        size: IconSizes.s,
                        color: AppPalette.of(context).success,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        t.offersForYourCar,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          SizedBox(height: context.rs(10)),
          Text(
            o.title(lang),
            style: TextStyle(
              fontSize: context.rf(TypeScale.display),
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
        ] else if (!detail.isFinanceOffer)
          Text(
            o.title(lang),
            style: TextStyle(
              fontSize: context.rf(TypeScale.display),
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
        if (excerpt.isNotEmpty && !detail.isFinanceOffer) ...[
          SizedBox(height: context.rs(4)),
          Text(
            excerpt,
            style: TextStyle(
              fontSize: context.rf(TypeScale.label),
              height: 1.5,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
        // Board OfferMaintenance: «سعر العرض» — the chosen package's price
        // (catalogue data), VAT included, under the description.
        if (detail.isMaintenanceOffer && summaryPrice != null) ...[
          SizedBox(height: context.rs(14)),
          Text(
            t.offersOfferPrice,
            style: TextStyle(
              fontSize: context.rf(TypeScale.small),
              color: scheme.onSurfaceVariant,
            ),
          ),
          PriceText(
            price: summaryPrice,
            currency: t.currency,
            contactForPrice: '',
            fontSize: context.rf(TypeScale.display),
          ),
          Text(
            t.osInclVat,
            style: TextStyle(
              fontSize: context.rf(TypeScale.small),
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
        // Board OfferMaintenance_Ended: an ended offer reached from an old
        // link or notification says so (and why it can't be booked)
        // instead of a countdown.
        if (end != null && end.isBefore(DateTime.now())) ...[
          SizedBox(height: context.rs(16)),
          _EndedNotice(end: end, lang: lang),
        ] else if (end != null && !detail.isFinanceOffer) ...[
          SizedBox(height: context.rs(16)),
          OfferCountdown(endDate: end),
        ],
        // Board OfferVehicle: the offer's own banner sits under its facts
        // when the hero shows the car.
        if (leadCar != null &&
            (detail.banner(lang) ?? '').trim().isNotEmpty) ...[
          SizedBox(height: context.rs(16)),
          OfferImage(url: detail.banner(lang), radius: 20),
        ],
        // Owner W11: validity and price / discount at a glance (MoC: the
        // validity is shown for every offer type, finance included).
        _OfferFacts(offer: o, lang: lang, withPrice: !detail.isFinanceOffer),
        if (eligibility != null && activeCar != null) ...[
          SizedBox(height: context.rs(12)),
          _EligibilityLine(
            eligibility: eligibility!,
            car: activeCar!,
            lang: lang,
          ),
        ],
        // Mockup OfferMaintenance: "my car / another car" + the car card.
        if (myCar != null) ...[
          SizedBox(height: context.rs(14)),
          _CarSwitch(
            labels: [t.offersForMyCar, t.offersForAnotherCar],
            selected: mine ? 0 : 1,
            onSelected: (i) => cubit.setUseMyCar(i == 0),
          ),
          if (mine) ...[
            SizedBox(height: context.rs(12)),
            _MyCarOfferCard(car: myCar!, lang: lang),
          ],
        ],
        if (detail.isFinanceOffer) ...[
          SizedBox(height: context.rs(16)),
          _BankStrip(detail: detail, lang: lang),
          // Board OfferFinance: «احسب قسطك» — the shared car calculator
          // with this offer's bank; shown only when the car's price is
          // public (never estimates from a hidden price).
          _OfferCalcCard(
            detail: detail,
            vehicle: selectedVehicle,
            lang: lang,
            fallback: vehicleRail,
            onApply: () => _onReserve(context),
            // Board: the car row has a chevron — pick another trim.
            onChangeCar: vehicles.length < 2
                ? null
                : () async {
                    final i = await showAppPicker<int>(
                      context,
                      title: t.offersSupportedVehicles,
                      items: [
                        for (final (i, v) in vehicles.indexed)
                          AppDropdownItem(
                            value: i,
                            label: offerVehicleTitle(v, lang),
                          ),
                      ],
                      selected: selectedVehicle == null
                          ? null
                          : vehicles.indexOf(selectedVehicle!),
                    );
                    if (i != null) cubit.selectVehicle(vehicles[i]);
                  },
          ),
        ],
        if (paragraphs.isNotEmpty) ...[
          SizedBox(height: context.rs(16)),
          for (final p in paragraphs)
            Padding(
              padding: EdgeInsetsDirectional.only(bottom: context.rs(8)),
              child: Text(
                p,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.bodyLarge),
                  height: 1.65,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
        if (showPackages) ...[
          SizedBox(height: context.rs(12)),
          _SectionTitle(t.offersPackages),
          if (detail.packagesFromPrice != null)
            Padding(
              padding: EdgeInsetsDirectional.only(bottom: context.rs(8)),
              child: Row(
                children: [
                  Text(
                    '${t.homeFrom} ',
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.small),
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  PriceText(
                    price: detail.packagesFromPrice,
                    currency: t.currency,
                    contactForPrice: '',
                    fontSize: context.rf(TypeScale.label),
                  ),
                  SizedBox(width: context.rs(6)),
                  Flexible(
                    child: VatNote(fontSize: context.rf(TypeScale.caption)),
                  ),
                ],
              ),
            ),
          for (final pkg in detail.orderedPackages)
            _PackageCard(
              pkg: pkg,
              lang: lang,
              selected: pkg.id == activePackageId,
              onTap: () => cubit.selectPackage(pkg.id),
            ),
        ],
        // Board OfferFinance: no «اختر الفئة» rail — the calculator's car
        // row (with its chevron) picks the trim. The rail stays only when
        // the calculator can't show (no public price).
        if (vehicleRail != null && !detail.isFinanceOffer) vehicleRail,
        // Board OfferVehicle: a car offer that allows installments links to
        // the finance hub («يتوفر التمويل على هذا العرض»).
        if (!detail.isFinanceOffer &&
            detail.isVehicleOffer &&
            o.allowInstallments) ...[
          SizedBox(height: context.rs(16)),
          Container(
            padding: EdgeInsetsDirectional.fromSTEB(
              context.rs(16),
              context.rs(6),
              context.rs(8),
              context.rs(6),
            ),
            decoration: softCardDecoration(context, radius: 20),
            child: Row(
              children: [
                Icon(
                  Icons.account_balance_outlined,
                  size: 22,
                  color: scheme.onSurfaceVariant,
                ),
                SizedBox(width: context.rs(12)),
                Expanded(
                  child: Text(
                    t.hmFinanceAvailable,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.label),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    foregroundColor: AppPalette.of(context).link,
                    textStyle: TextStyle(
                      fontFamily: kAppFontFamily,
                      fontSize: context.rf(TypeScale.label),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: () =>
                      goFromSheet(context, Routes.finance, push: true),
                  child: Text(t.hmStartFinance),
                ),
              ],
            ),
          ),
        ],
        // Boards OfferMaintenance / OfferDetail: «ذكّرني قبل الانتهاء بيوم» —
        // a calendar event the day before the offer ends (like coupons).
        if (offerReminderAt(end, DateTime.now()) case final at?) ...[
          SizedBox(height: context.rs(12)),
          OfferRemindButton(title: o.title(lang), at: at, slug: o.slug),
        ],
        // Board OfferMaintenance: one white group — «اختر الوقت ›» (opens
        // the booking form, where the date and live hour slots are picked)
        // over «الشروط والأحكام».
        if (detail.isMaintenanceOffer || terms.isNotEmpty) ...[
          SizedBox(height: context.rs(16)),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: softCardDecoration(context, radius: 20),
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                children: [
                  if (detail.isMaintenanceOffer)
                    InkWell(
                      onTap:
                          live && (vehicles.isEmpty || selectedVehicle != null)
                          ? () => _onReserve(context)
                          : null,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 52),
                        child: Padding(
                          padding: EdgeInsetsDirectional.symmetric(
                            horizontal: context.rs(16),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  t.offersPickTime,
                                  style: TextStyle(
                                    fontSize: context.rf(TypeScale.bodyLarge),
                                    fontWeight: FontWeight.w700,
                                  ),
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
                  if (detail.isMaintenanceOffer && terms.isNotEmpty)
                    Divider(
                      height: 1,
                      indent: context.rs(16),
                      color: scheme.outlineVariant,
                    ),
                  // Board OfferMaintenance: «الشروط والأحكام ›» is a
                  // navigation row; the terms open in their own sheet.
                  if (terms.isNotEmpty)
                    InkWell(
                      onTap: () => _showOfferTerms(
                        context,
                        terms,
                        title: o.title(lang),
                        endDate: end,
                        slug: o.slug,
                        bookLabel: t.pkgBook,
                        onBook:
                            live &&
                                (vehicles.isEmpty || selectedVehicle != null)
                            ? () => _onReserve(context)
                            : null,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 52),
                        child: Padding(
                          padding: EdgeInsetsDirectional.symmetric(
                            horizontal: context.rs(16),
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
                                Icons.chevron_right_rounded,
                                size: IconSizes.m,
                                color: scheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
        SizedBox(height: context.rs(12)),
      ],
    );

    // Board OfferVehicle (car offers): a dark hero with the car and a
    // floating back button, then «type» over the offer name.
    // OfferMaintenance / OfferFinance: a top bar — back chevron and the
    // offer's own name centred — straight into the content.
    final carHero = !detail.isMaintenanceOffer && !detail.isFinanceOffer;
    // Phone page: the boards' back disc (surface, hairline, soft shadow).
    final Widget back = page
        ? BackDisc(onTap: () => Navigator.of(context).maybePop())
        : IconButton(
            // Board: a back chevron (auto-mirrors in RTL).
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => Navigator.of(context).maybePop(),
            style: IconButton.styleFrom(
              minimumSize: const Size(44, 44),
              backgroundColor: scheme.surface,
              foregroundColor: scheme.onSurface,
            ),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          );
    // Share the offer's website page (/offers/{slug}); the button's own
    // context anchors the iPad popover.
    final Widget share = Builder(
      builder: (button) => IconButton(
        key: const ValueKey('offer-share'),
        tooltip: t.hShare,
        onPressed: () => shareLink(
          button,
          title: o.title(lang),
          url: offerPageUrl(appBrand, o.slug),
        ),
        style: IconButton.styleFrom(
          minimumSize: const Size(TapTarget.min, TapTarget.min),
          backgroundColor: scheme.surface,
          foregroundColor: scheme.onSurface,
        ),
        icon: const Icon(Icons.ios_share_rounded, size: IconSizes.m),
      ),
    );
    return Column(
      children: [
        if (!carHero)
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              context.rs(8),
              context.rs(10) + topInset,
              context.rs(8),
              0,
            ),
            child: Row(
              children: [
                back,
                const SizedBox(width: 8),
                Expanded(
                  child: Semantics(
                    container: true,
                    header: true,
                    // Board OfferFinance: the nav names the bank («عرض تمويل
                    // الراجحي»); the offer headline is not repeated.
                    child: Text(
                      detail.isFinanceOffer &&
                              detail.bankName(lang).trim().isNotEmpty
                          ? t.offersFinanceNavTitle(
                              detail.bankName(lang).trim(),
                            )
                          // Board OfferMaintenance: «تفاصيل العرض» in the
                          // bar, the offer's name heads the page.
                          : detail.isMaintenanceOffer
                          ? t.offersDetailsNav
                          : o.title(lang),
                      textAlign: TextAlign.center,
                      maxLines: context.lines(2),
                      overflow: context.clip,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.title),
                        height: 1.45,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                // Mirrors the back disc (44) + gap so a two-line title stays
                // centred and never touches the buttons.
                const SizedBox(width: 8),
                share,
              ],
            ),
          ),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (carHero &&
                    leadCar == null &&
                    detail.gallery(lang).length > 1)
                  // Board OfferVehicle: the dark hero with a floating back
                  // button. Owner W11: it shows the offer's own images
                  // whole (gallery when several); no banner → the sedan.
                  Stack(
                    children: [
                      Container(
                        color: MediaInk.stage,
                        padding: EdgeInsets.only(top: topInset),
                        child: _OfferGallery(
                          urls: detail.gallery(lang),
                          square: false,
                        ),
                      ),
                      PositionedDirectional(
                        top: context.rs(10) + topInset,
                        start: context.rs(8),
                        child: back,
                      ),
                      PositionedDirectional(
                        top: context.rs(10) + topInset,
                        end: context.rs(8),
                        child: share,
                      ),
                    ],
                  ),
                if (carHero &&
                    (leadCar != null || detail.gallery(lang).length < 2))
                  // Board OfferVehicle: the page sheet rises over the hero
                  // with a 24 pt rounded top (the cap below).
                  SizedBox(
                    height: context.rs(294) + topInset,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (leadCar != null) ...[
                          // Board OfferVehicle: the car on its light stage.
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: photoStageGradient(context),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              context.rs(24),
                              context.rs(48) + topInset,
                              context.rs(24),
                              context.rs(40),
                            ),
                            child: CarHero(
                              tag: heroTag,
                              child: AppMedia(
                                kind: MediaKind.carHero,
                                url: leadCar.image,
                                decodeWidth: 640,
                                paintStage: false,
                              ),
                            ),
                          ),
                        ] else ...[
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                center: Alignment(0, 0.24),
                                radius: 0.9,
                                colors: [MediaInk.heroTop, MediaInk.stage],
                              ),
                            ),
                          ),
                          // Board OfferVehicle: no banner → the centred sedan.
                          // Opened from a card: its image flies in here.
                          CarHero(
                            tag: heroTag,
                            child: _Zoomable(
                              url: image ?? detail.banner(lang),
                              child: AppMedia(
                                kind: MediaKind.offerCover,
                                url: image ?? detail.banner(lang),
                                decodeWidth: 480,
                                paintStage: false,
                              ),
                            ),
                          ),
                        ],
                        PositionedDirectional(
                          top: context.rs(10) + topInset,
                          start: context.rs(8),
                          child: back,
                        ),
                        PositionedDirectional(
                          top: context.rs(10) + topInset,
                          end: context.rs(8),
                          child: share,
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: 24,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Theme.of(context).scaffoldBackgroundColor,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(24),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    context.rs(16),
                    context.rs(carHero ? 16 : 6),
                    context.rs(16),
                    context.rs(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Maintenance / finance offers: the offer's own
                      // artwork leads the page at its full 16:9 (it was
                      // never shown before).
                      if (!carHero &&
                          (heroTag != null ||
                              (image ?? detail.banner(lang) ?? '')
                                  .isNotEmpty)) ...[
                        SizedBox(height: context.rs(6)),
                        // Owner W11: several images → a swipeable gallery.
                        if (detail.gallery(lang).length > 1)
                          _OfferGallery(urls: detail.gallery(lang))
                        else
                          _Zoomable(
                            url: image ?? detail.banner(lang),
                            child: OfferImage(
                              url: image ?? detail.banner(lang),
                              heroTag: heroTag,
                              radius: 20,
                            ),
                          ),
                        // The content's first row brings its own top gap.
                      ],
                      if (carHero)
                        Text(
                          o.typeName(lang),
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      content,
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // Sticky CTA — reserve is the app's registered-only action: guests
        // get the benefit prompt, signed-in users get the website form.
        Container(
          padding: EdgeInsetsDirectional.fromSTEB(
            context.rs(16),
            context.rs(12),
            context.rs(16),
            context.rs(12),
          ),
          decoration: BoxDecoration(
            color: scheme.surface,
            border: Border(top: BorderSide(color: scheme.outlineVariant)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Large text: the summary and validity scroll inside a cap
              // (a fifth of the screen), so the bar never hides half the
              // page («560» cut at rest); the CTA stays whole below.
              _capUnless(
                !context.largeText,
                MediaQuery.sizeOf(context).height * 0.2,
                Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
              // Board OfferFinance: the sticky bar is the CTA alone.
              if (!detail.isFinanceOffer &&
                  summaryLabel != null &&
                  summaryLabel.isNotEmpty) ...[
                // Large text: the name over the price, so neither squeezes
                // the other («Ca/mry» beside «تواصل لمعرفة السعر» at 2×).
                Flex(
                  direction:
                      context.largeText ? Axis.vertical : Axis.horizontal,
                  crossAxisAlignment: context.largeText
                      ? CrossAxisAlignment.stretch
                      : CrossAxisAlignment.center,
                  children: [
                    expandedUnless(
                      context.largeText,
                      // Board OfferMaintenance: the struck-through price
                      // before the offer («700») when the API sends it
                      // (FeatureFlags.offerPrices); else the package name.
                      oldPrice != null
                          ? Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  StruckPrice(
                                    price: oldPrice,
                                    fontSize: context.rf(TypeScale.label),
                                  ),
                                  OfferSavingLabel(
                                    before: oldPrice,
                                    now: summaryPrice,
                                    fontSize: context.rf(TypeScale.small),
                                  ),
                                ],
                              ),
                            )
                          // Large text, maintenance: the package name is the
                          // page's own title; the capped bar keeps the price
                          // and the validity line whole instead.
                          : context.largeText && detail.isMaintenanceOffer
                          ? const SizedBox.shrink()
                          : Text(
                              summaryLabel,
                              maxLines: context.lines(1),
                              overflow: context.clip,
                              style: TextStyle(
                                fontSize: context.rf(TypeScale.label),
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // 0 / null → «تواصل لمعرفة السعر», never «⃀ 0».
                        PriceText(
                          price: summaryPrice,
                          currency: t.currency,
                          contactForPrice: t.homeContactForPrice,
                          fontSize: context.rf(TypeScale.title),
                        ),
                        if ((summaryPrice ?? 0) > 0)
                          VatNote(fontSize: context.rf(TypeScale.caption)),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: context.rs(10)),
              ],
              // MoC: validity + terms always visible right above the CTA.
              _ValidityTermsLine(
                offer: o,
                lang: lang,
                terms: terms,
                live: live,
              ),
                    ],
                  ),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(borderRadius: Corners.control),
                  textStyle: TextStyle(
                    fontFamily: kAppFontFamily,
                    fontSize: context.rf(TypeScale.title),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                // With a supported-vehicles rail the request is only valid
                // for one of those cars — the CTA stays disabled until the
                // user taps a card. Offers without a rail submit as before.
                onPressed: live && (vehicles.isEmpty || selectedVehicle != null)
                    ? () => _onReserve(context)
                    : null,
                // Board copy: «احجز بالعرض» (maintenance), «ابدأ طلب
                // التمويل» (finance), «اشترِ الآن» (cars — buying never
                // says «احجز», board OfferVehicle).
                child: Text(
                  o.endDate != null && o.endDate!.isBefore(DateTime.now())
                      ? t.offersEndedCta
                      : detail.isFinanceOffer
                      ? t.hmStartFinance
                      : detail.isMaintenanceOffer
                      ? t.pkgBook
                      // No price → the contact action (it opens the contact
                      // form), never «اشترِ الآن» beside «تواصل لمعرفة السعر».
                      : (summaryPrice ?? 0) > 0
                      ? t.cpBuyNow
                      : t.csNextCallback,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _onReserve(BuildContext context) {
    final o = detail.offer;
    // Never request an expired / not-yet-started offer (the sheet may have
    // stayed open past the end).
    if (!isOfferLive(o.startDate, o.endDate, DateTime.now())) return;
    final auth = sl<AuthBloc>().state;
    if (auth.status != AuthStatus.authenticated) {
      // The website lets anonymous visitors apply; the app requires an
      // account for any reservation/application — benefit prompt instead.
      // Owner W11: sign-in returns to this same offer.
      final slug = detail.offer.slug;
      showLoginPrompt(
        context,
        returnTo: slug == null || slug.isEmpty
            ? null
            : '${Routes.offers}?slug=${Uri.encodeQueryComponent(slug)}',
      );
      return;
    }
    final kind = detail.isFinanceOffer
        ? OfferFormKind.finance
        : detail.isMaintenanceOffer
        ? OfferFormKind.reserve
        : OfferFormKind.contact;
    showOfferFormSheet(
      context,
      detail: detail,
      kind: kind,
      vehicle: selectedVehicle,
      myCar: mine ? myCar : null,
      page: page,
    );
  }
}

/// Two-way switch (mockup .seg): 44pt targets, the selected side is a raised
/// white pill with bold text and announced as selected.
final class _CarSwitch extends StatelessWidget {
  const _CarSwitch({
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    // The shared choice control (CustGroupField / store segment): the
    // systemFill track, the raised thumb with a check and a bold label,
    // `selected` semantics; stacked when a label would wrap in its half.
    return LayoutBuilder(
      builder: (context, c) {
        final stacked = segmentsStack(context, labels, c.maxWidth);
        return Container(
          key: const ValueKey('offer-car-switch'),
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: AppPalette.of(context).systemFill,
            borderRadius: stacked ? Corners.media : Corners.pill,
          ),
          child: Flex(
            direction: stacked ? Axis.vertical : Axis.horizontal,
            crossAxisAlignment: stacked
                ? CrossAxisAlignment.stretch
                : CrossAxisAlignment.center,
            children: [
              for (final (i, label) in labels.indexed)
                expandedUnless(
                  stacked,
                  SegmentOption(
                    label: label,
                    selected: i == selected,
                    radius: stacked ? Corners.thumb : Corners.pill,
                    onTap: () => onSelected(i),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Mockup OfferMaintenance car card: the car on its stage, "{model} {year}
/// · plate" and "{km} km · covered by the offer".
final class _MyCarOfferCard extends StatelessWidget {
  const _MyCarOfferCard({required this.car, required this.lang});

  final GarageCar car;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final title = car.carLine(lang);
    // Latin plate (mockup: "ABC 12••"), read left-to-right in both
    // languages; the Arabic one only when there's no Latin plate.
    final plate = car.maskedPlate('en');
    final km = car.meterReading;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 14, 12),
      decoration: softCardDecoration(context, radius: 18),
      child: Row(
        children: [
          Container(
            width: 72,
            height: 48,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: Corners.thumb,
              gradient: photoStageGradient(context),
            ),
            child: (car.image ?? '').isNotEmpty
                ? AppMedia(
                    kind: MediaKind.carThumb,
                    url: car.image,
                    decodeWidth: 80,
                  )
                : BrandMark(size: 24, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      // Each part isolated: a Latin model name («ES 2024»)
                      // keeps the same order as an Arabic one in both brands.
                      TextSpan(text: bidiJoin([title, plate])),
                    ],
                  ),
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.bodyLarge),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    if (km != null && km > 0)
                      '${formatPrice(km.toDouble())} ${t.acKm}',
                    t.offersCoveredByOffer,
                  ].join(' · '),
                  style: TextStyle(
                    fontSize: context.rf(12.5),
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Mockup t-head section title (17pt bold) with the standard gap below.
final class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        context.rs(4),
        0,
        context.rs(4),
        context.rs(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: context.rf(TypeScale.title),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Rail card (mockup "اختر الفئة"): white card, car on a light stage, name;
/// selected = 2pt brand ring + check badge, one at a time.
/// Board OfferFinance fallback (no public price for the calculator): the
/// offer's trims in ONE horizontal strip. Each card names its model and
/// year (two lines, never «URBAN CRUISER 2…») and shows «من … /شهريًا» —
/// the lowest monthly over the bank lists, else on the car's own store
/// price (QuotePriceSource.carPrice). A trim with neither is hidden.
@visibleForTesting
final class OfferTrimStrip extends StatefulWidget {
  const OfferTrimStrip({
    super.key,
    required this.vehicles,
    required this.selected,
    required this.lang,
    required this.onSelected,
    this.garageCars = const [],
    this.storeCars,
  });

  final List<OfferVehicle> vehicles;
  final OfferVehicle? selected;
  final String lang;
  final ValueChanged<OfferVehicle> onSelected;
  /// The user's garage cars: only the row that is one of them carries
  /// «سياراتي» (not every trim / year of the same model).
  final List<OfferGarageCar> garageCars;

  /// Test seam; defaults to the online store's cars (their public prices).
  final Future<List<OnlineVehicle>>? storeCars;

  @override
  State<OfferTrimStrip> createState() => _OfferTrimStripState();
}

final class _OfferTrimStripState extends State<OfferTrimStrip> {
  late final Future<List<OnlineVehicle>> _cars =
      (widget.storeCars ?? OnlineStoreRepository(sl<ApiClient>()).vehicles())
          .catchError((Object _) => const <OnlineVehicle>[]);

  @override
  Widget build(BuildContext context) {
    if (widget.vehicles.isEmpty) return const SizedBox.shrink();
    // Every eligible car the offer lists is a card (owner: «سيارة أخرى»
    // must list every covered type). The monthly line is extra: it fills
    // in once the store prices / bank lists load, and a car with no price
    // simply shows none — it is never hidden for it.
    return FutureBuilder<List<OnlineVehicle>>(
      future: _cars,
      builder: (context, snap) {
        final prices = <String, double>{
          for (final c in snap.data ?? const <OnlineVehicle>[])
            if (c.showPrice && (c.minPrice ?? 0) > 0 && c.slug != null)
              c.slug!: c.minPrice!,
        };
        final done = snap.connectionState == ConnectionState.done;
        return LowestMonthlyBuilder(
          builder: (context, s) {
            final cards = [
              for (final v in widget.vehicles)
                (
                  v: v,
                  r: !done || s == null
                      ? null
                      : s.of(
                          FinanceCarKey(
                            slug: v.slug,
                            year: v.year,
                            type: v.productTypeId,
                            price: prices[v.slug],
                          ),
                        ),
                ),
            ];
            // «سياراتي» only on the row that is the user's own car.
            final mine = offerGarageRows(widget.vehicles, widget.garageCars);
            // Edge to edge of the page, clipped there (a `Clip.none` rail
            // painted over the offer image beside it on Duo).
            return EdgeBleed(
              extent: context.rs(16),
              child: SingleChildScrollView(
                key: const ValueKey('offer-trim-strip'),
                scrollDirection: Axis.horizontal,
                padding: EdgeInsetsDirectional.symmetric(
                  horizontal: context.rs(16),
                ),
                // Every card of the strip as tall as the tallest (a card
                // with the «سياراتي» tag or a monthly line stood taller
                // than its neighbours on iPad).
                child: IntrinsicHeight(
                  child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, (v: v, r: r)) in cards.indexed) ...[
                      if (i > 0) SizedBox(width: context.rs(10)),
                      _VehicleCard(
                        vehicle: v,
                        lang: widget.lang,
                        lowest: r,
                        inGarage: mine.contains(offerVehicleIdentity(v)),
                        selected: v == widget.selected,
                        onTap: () => widget.onSelected(v),
                      ),
                    ],
                  ],
                ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

final class _VehicleCard extends StatelessWidget {
  const _VehicleCard({
    required this.vehicle,
    required this.lang,
    required this.lowest,
    required this.selected,
    required this.onTap,
    this.inGarage = false,
  });

  final OfferVehicle vehicle;
  final String lang;

  /// «من … /شهريًا» when a bank list or the car's own price quotes it;
  /// null → no monthly line (the car stays selectable).
  final LowestMonthlyResult? lowest;
  final bool selected;
  final bool inGarage;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final year = offerVehicleYears(vehicle);
    final trim = offerVehicleTrim(vehicle, lang);
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: context.motion(const Duration(milliseconds: 220)),
          width: context.rs(170),
          padding: EdgeInsets.all(context.rs(10)),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: Corners.card,
            border: Border.all(
              color: selected
                  ? scheme.primary
                  : isDark
                  ? scheme.outlineVariant
                  : scheme.surface,
              width: 2,
            ),
          ),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: context.rs(80),
                    width: double.infinity,
                    padding: EdgeInsets.all(context.rs(6)),
                    decoration: BoxDecoration(
                      borderRadius: Corners.control,
                      gradient: photoStageGradient(context),
                    ),
                    child: AppMedia(
                      kind: MediaKind.carCard,
                      url: vehicle.image,
                      decodeWidth: 150,
                    ),
                  ),
                  SizedBox(height: context.rs(6)),
                  // The model name + year, two lines (no «URBAN CRUISER 2…»).
                  // A year range («2018–2026») is its own run, under the
                  // name when both don't fit (it read «2018– ES» / «2026»
                  // at 2× on 320); a card too narrow even for the range
                  // wraps it after the dash, never inside a year.
                  if (year.contains('–'))
                    Wrap(
                      spacing: context.rs(4),
                      children: [
                        Text(
                          _modelName(vehicle, lang),
                          maxLines: context.lines(2),
                          overflow: context.clip,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.label),
                            height: 1.3,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                        Text(
                          year,
                          key: const ValueKey('offer-trim-years'),
                          maxLines: context.lines(2),
                          overflow: context.clip,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.label),
                            height: 1.3,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                      ],
                    )
                  else
                    Text(
                      [
                        _modelName(vehicle, lang),
                        if (year.isNotEmpty) year,
                      ].join(' '),
                      maxLines: context.lines(2),
                      overflow: context.clip,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.label),
                        height: 1.3,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                  // The type / trim, so two cards of one model and year
                  // never look the same («GLE 2.5» · «GLX 2.5»).
                  if (trim.isNotEmpty)
                    Text(
                      trim,
                      key: const ValueKey('offer-trim-name'),
                      maxLines: context.lines(2),
                      overflow: context.clip,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.caption),
                        height: 1.35,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  if (inGarage) ...[
                    SizedBox(height: context.rs(4)),
                    Row(
                      key: const ValueKey('trim-in-garage'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.garage_outlined,
                          size: IconSizes.s,
                          color: scheme.primary,
                        ),
                        SizedBox(width: context.rs(4)),
                        Flexible(
                          child: Text(
                            t.acMyGarage,
                            maxLines: context.lines(1),
                            overflow: context.clip,
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.caption),
                              fontWeight: FontWeight.w700,
                              color: scheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  // «من … /شهريًا»: bank list, else the car's own price.
                  if (lowest != null)
                    PricePair.monthly(car: null, lowest: lowest),
                ],
              ),
              if (selected)
                PositionedDirectional(
                  top: 0,
                  end: 0,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      size: 14,
                      color: scheme.onPrimary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _BankStrip extends StatelessWidget {
  const _BankStrip({required this.detail, required this.lang});

  final OfferDetail detail;
  final String lang;

  /// The rate tile = THIS offer's rate over its cars («3.3–3.8%», mig 376/
  /// 380 — each supported car has its own rate); the offer API's
  /// financeRate is the bank's base rate, shown only when the offer has no
  /// running car rows.
  @override
  Widget build(BuildContext context) => FutureBuilder<List<FinanceBank>>(
    future: carFinanceBanks(),
    builder: (context, snap) => _BankStripBody(
      detail: detail,
      lang: lang,
      range: offerRateRange([
        for (final b in snap.data ?? const <FinanceBank>[]) ...b.offerRules,
      ], detail.offer.id),
    ),
  );
}

final class _BankStripBody extends StatelessWidget {
  const _BankStripBody({
    required this.detail,
    required this.lang,
    required this.range,
  });

  final OfferDetail detail;
  final String lang;
  final ({double min, double max})? range;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final name = detail.bankName(lang);
    final rate = detail.financeRate;
    final r = range;
    final tiles = <(String, String)>[
      if (r != null)
        (
          ltrPercent(
            r.min == r.max
                ? _trimRate(r.min)
                : '${_trimRate(r.min)}–${_trimRate(r.max)}',
          ),
          t.offersRateLabel,
        )
      else if (rate != null)
        (ltrPercent(_trimRate(rate)), t.offersRateLabel),
      if (detail.defaultFinancePeriod != null)
        ('${detail.defaultFinancePeriod}', t.offersDefaultMonths),
      if (detail.maxFinancePeriod != null)
        ('${detail.maxFinancePeriod}', t.offersMaxMonths),
    ];
    return Container(
      padding: EdgeInsets.all(context.rs(16)),
      decoration: softCardDecoration(context, radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Board OfferFinance: the bank logo in a 96 × 52 white tile at
          // the start, then «جهة التمويل» over the bank name.
          Row(
            children: [
              Container(
                width: 96,
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: MediaInk.onMedia,
                  borderRadius: Corners.thumb,
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: Center(
                  child: BankLogo(url: detail.bankLogo, name: name, height: 36),
                ),
              ),
              SizedBox(width: context.rs(12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.offersFinancingBy,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.title),
                        fontWeight: FontWeight.w700,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (tiles.isNotEmpty) ...[
            SizedBox(height: context.rs(24)),
            _StatTiles(tiles: tiles),
          ],
        ],
      ),
    );
  }
}

/// The bank card's stats («3.49% نسبة التمويل», «60 شهرًا …»): side by
/// side while every value and every label word fits its tile; else one
/// full-width row per stat (value at the start, label after it), so
/// «3.4 / 9%» and «افتراضيـ / ة» never break (320pt, 2× text).
final class _StatTiles extends StatelessWidget {
  const _StatTiles({required this.tiles});

  final List<(String, String)> tiles;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final scaler = MediaQuery.textScalerOf(context);
    final dir = Directionality.of(context);
    final valueStyle = TextStyle(
      fontSize: context.rf(19),
      fontWeight: FontWeight.w700,
      color: scheme.onSurface,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final labelStyle = TextStyle(
      fontSize: context.rf(TypeScale.small),
      height: 1.35,
      color: scheme.onSurfaceVariant,
    );
    final pad = context.rs(12);
    final gap = context.rs(10);
    double widthOf(String s, TextStyle st) {
      final tp = TextPainter(
        // The inherited font (the theme's family), as the Text paints.
        text: TextSpan(
          text: s,
          style: DefaultTextStyle.of(context).style.merge(st),
        ),
        textDirection: dir,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final w = tp.width;
      tp.dispose();
      return w;
    }

    // The widest thing a tile must hold on one line: a whole value, or
    // the longest single word of a label.
    final need = [
      for (final (value, label) in tiles) ...[
        widthOf(value, valueStyle),
        for (final w in label.split(RegExp(r'\s+')))
          if (w.isNotEmpty) widthOf(w, labelStyle),
      ],
    ].fold<double>(0, (a, b) => a > b ? a : b);

    Widget tile(String value, String label, {required bool row}) => Container(
      padding: EdgeInsetsDirectional.symmetric(horizontal: pad, vertical: pad),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: Corners.media,
      ),
      child: row
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(value, style: valueStyle),
                SizedBox(width: pad),
                Expanded(child: Text(label, style: labelStyle)),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(value, style: valueStyle),
                Text(label, style: labelStyle),
              ],
            ),
    );

    return LayoutBuilder(
      builder: (context, c) {
        final n = tiles.length;
        final inner = (c.maxWidth - gap * (n - 1)) / n - pad * 2;
        if (need <= inner) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, (value, label)) in tiles.indexed) ...[
                  if (i > 0) SizedBox(width: gap),
                  Expanded(child: tile(value, label, row: false)),
                ],
              ],
            ),
          );
        }
        return Column(
          key: const ValueKey('offer-stat-rows'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, (value, label)) in tiles.indexed) ...[
              if (i > 0) SizedBox(height: context.rs(8)),
              tile(value, label, row: true),
            ],
          ],
        );
      },
    );
  }
}

/// «مصرف الراجحي · 3.3–3.8%»: the bank + THIS offer's rate over its cars
/// (mig 376/380); the API's financeRate (the bank's base rate) only when the
/// offer has no running car rows.
final class _OfferBankRateLine extends StatelessWidget {
  const _OfferBankRateLine({
    required this.detail,
    required this.lang,
    required this.style,
  });

  final OfferDetail detail;
  final String lang;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<FinanceBank>>(
    future: carFinanceBanks(),
    builder: (context, snap) {
      final r = offerRateRange([
        for (final b in snap.data ?? const <FinanceBank>[]) ...b.offerRules,
      ], detail.offer.id);
      final rate = r != null
          ? ltrPercent(
              r.min == r.max
                  ? _trimRate(r.min)
                  : '${_trimRate(r.min)}–${_trimRate(r.max)}',
            )
          : detail.financeRate != null
          ? ltrPercent(_trimRate(detail.financeRate!))
          : null;
      final bank = detail.bankName(lang);
      return Text(rate == null ? bank : '$bank · $rate', style: style);
    },
  );
}

/// 3.49 → "3.49", 4.0 → "4" — the board shows the rate without padding.
String _trimRate(double r) {
  final s = r.toStringAsFixed(2);
  return s.replaceFirst(RegExp(r'\.?0+$'), '');
}

/// Package radio card (mockup "الباقات"): radio dot, title + description,
/// price at the end; the selected one gets a 2pt brand ring.
final class _PackageCard extends StatelessWidget {
  const _PackageCard({
    required this.pkg,
    required this.lang,
    required this.selected,
    required this.onTap,
  });

  final OfferPackage pkg;
  final String lang;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: EdgeInsetsDirectional.only(bottom: context.rs(8)),
      child: Semantics(
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: Material(
          color: scheme.surface,
          borderRadius: Corners.card,
          child: InkWell(
            onTap: onTap,
            borderRadius: Corners.card,
            child: AnimatedContainer(
              duration: context.motion(const Duration(milliseconds: 180)),
              constraints: const BoxConstraints(minHeight: 64),
              padding: EdgeInsets.all(context.rs(14)),
              decoration: BoxDecoration(
                borderRadius: Corners.card,
                border: Border.all(
                  color: selected
                      ? scheme.primary
                      : isDark
                      ? scheme.outlineVariant
                      : scheme.surface,
                  width: 2,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected ? scheme.primary : null,
                      border: selected
                          ? null
                          : Border.all(
                              color: scheme.onSurfaceVariant,
                              width: 1.5,
                            ),
                    ),
                    child: selected
                        ? Icon(
                            Icons.check_rounded,
                            size: 14,
                            color: scheme.onPrimary,
                          )
                        : null,
                  ),
                  SizedBox(width: context.rs(12)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pkg.title(lang),
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.bodyLarge),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (pkg.description(lang).isNotEmpty) ...[
                          SizedBox(height: context.rs(2)),
                          // What's included, in full (no 2-line cut).
                          Text(
                            pkg.description(lang),
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.small),
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(width: context.rs(10)),
                  // Live catalogue price (not flag-gated); its own struck
                  // price + saving only behind FeatureFlags.offerPrices.
                  // Flexible: at 200 % text on a 320 phone the price wraps
                  // instead of pushing the row 8 px past the card.
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (FeatureSwitches.offerPrices && pkg.hasSaving)
                          StruckPrice(
                            price: pkg.priceBefore!,
                            fontSize: context.rf(TypeScale.small),
                          ),
                        PriceText(
                          price: pkg.price,
                          currency: t.currency,
                          contactForPrice: t.homeContactForPrice,
                          fontSize: context.rf(TypeScale.bodyLarge),
                        ),
                        if (FeatureSwitches.offerPrices && pkg.hasSaving)
                          OfferSavingLabel(
                            before: pkg.priceBefore,
                            now: pkg.price,
                            fontSize: context.rf(TypeScale.caption),
                          ),
                        if ((pkg.price ?? 0) > 0)
                          VatNote(fontSize: context.rf(TypeScale.micro)),
                      ],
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

/* ───────────────────────── Application form sheet ───────────────────────── */

void showOfferFormSheet(
  BuildContext context, {
  required OfferDetail detail,
  required OfferFormKind kind,
  OfferVehicle? vehicle,
  GarageCar? myCar,
  bool page = false,
}) {
  final lang = sl<LocaleCubit>().state.languageCode;
  OfferFormCubit create() => OfferFormCubit(
    kind: kind,
    detail: detail,
    vehicle: vehicle,
    myCar: myCar,
    offersRepo: OffersRepository(sl<ApiClient>()),
    onlineRepo: sl<OnlineStoreRepository>(),
    protectionRepo: ProtectionRepository(sl<ApiClient>()),
    user: sl<AuthBloc>().state.user,
    lang: lang,
  );
  // Phones, car offers (boards OfferReserve → OfferSent): a full page.
  // The maintenance / finance forms (OfferMaintForm, OfferFinForm) stay
  // sheets over the offer page, as do all forms on wider windows.
  if (offerFormOpensAsPage(page: page, kind: kind)) {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          body: SafeArea(
            bottom: false,
            child: BlocProvider(
              create: (_) => create(),
              child: const _OfferFormView(page: true),
            ),
          ),
        ),
      ),
    );
    return;
  }
  showAppModalSheet<void>(
    context,
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    // Board OfferReserve / OfferSent: a full-height page, not a half sheet.
    builder: (ctx) => SizedBox(
      height: MediaQuery.sizeOf(ctx).height * 0.95,
      child: BlocProvider(
        create: (_) => OfferFormCubit(
          kind: kind,
          detail: detail,
          vehicle: vehicle,
          myCar: myCar,
          offersRepo: OffersRepository(sl<ApiClient>()),
          onlineRepo: sl<OnlineStoreRepository>(),
          protectionRepo: ProtectionRepository(sl<ApiClient>()),
          user: sl<AuthBloc>().state.user,
          lang: lang,
        ),
        child: const _OfferFormView(),
      ),
    ),
  );
}

/// Test seam: the offer application form for the [OfferFormCubit] (and
/// [LocaleCubit]) provided above it, as the sheet shows it.
@visibleForTesting
Widget offerFormViewForTesting() => const _OfferFormView();

/// Whether an offer form opens as a page: only the car-offer reservation
/// ([OfferFormKind.contact]) on a phone offer page ([page]).
bool offerFormOpensAsPage({required bool page, required OfferFormKind kind}) =>
    page && kind == OfferFormKind.contact;

final class _OfferFormView extends StatelessWidget {
  const _OfferFormView({this.page = false});

  /// Shown as a full page (phone OfferReserve / OfferSent): no grabber,
  /// the board's back disc.
  final bool page;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.watch<OfferFormCubit>();
    final state = cubit.state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;
    final detail = cubit.detail;

    if (state.phase == OfferFormPhase.done) {
      // Mockup (OfferSent board): ink check disc, start-aligned title and
      // note, a white summary card with the offer, then "track my
      // requests" (primary) and "back to home" (text).
      final ref = (cubit.reference ?? '').trim();
      Widget row(String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            container: true,
            child: Text(
              label,
              style: TextStyle(
                fontSize: context.rf(TypeScale.small),
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          Semantics(
            container: true,
            child: Text(
              value,
              style: TextStyle(
                fontSize: context.rf(TypeScale.bodyLarge),
                fontWeight: FontWeight.w700,
                height: 1.4,
              ),
            ),
          ),
        ],
      );
      // Board OfferSent: ink disc with a white check, title, the advisor
      // promise, a summary card (request no., offer, car); the two actions
      // pinned at the bottom.
      // Board OfferSent: a white page; the rows sit on it between
      // hairlines (no grey page, no card).
      final carName = cubit.vehicle == null
          ? ''
          : '${cubit.vehicle!.name(lang)} ${cubit.vehicle!.year ?? ''}'.trim();
      return ColoredBox(
        color: scheme.surface,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                // Board OfferSent: the disc ~150pt from the top of the screen
                // (the page sits under the status bar, the sheet below it).
                padding: EdgeInsets.fromLTRB(24, page ? 103 : 134, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: scheme.onSurface,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: CheckDraw(
                            size: 64,
                            color: scheme.surface,
                            fill: scheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Semantics(
                      container: true,
                      header: true,
                      liveRegion: true,
                      child: Text(
                        t.csDoneTitle,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.display),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      cubit.kind == OfferFormKind.reserve
                          ? t.offersSubmitted
                          // Board: the car is named in the promise.
                          : carName.isNotEmpty
                          // The Latin car name as its own isolate so
                          // «لـ» doesn't reorder it.
                          ? t.hmSalesCallbackCar('\u2068$carName\u2069')
                          : t.hmSalesCallback,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.body),
                        height: 1.6,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (ref.isNotEmpty) ...[
                            // Board OfferSent: label over the number; the
                            // number copies (button + long-press).
                            CopyableValue(
                              label: t.cpyRequestNo,
                              value: ref,
                              labelStyle: TextStyle(
                                fontSize: context.rf(TypeScale.small),
                              ),
                              style: TextStyle(
                                fontSize: context.rf(TypeScale.bodyLarge),
                                fontWeight: FontWeight.w700,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Divider(height: 1, color: scheme.outlineVariant),
                            const SizedBox(height: 10),
                          ],
                          row(t.offersSentOffer, detail.offer.title(lang)),
                          // A reserve (maintenance) request names its car here;
                          // car requests name it in the promise above.
                          if (cubit.vehicle != null &&
                              cubit.kind == OfferFormKind.reserve) ...[
                            const SizedBox(height: 10),
                            Divider(height: 1, color: scheme.outlineVariant),
                            const SizedBox(height: 10),
                            row(t.offersVehicle, carName),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                8,
                24,
                12 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                    // A maintenance-offer booking opens its own tracking
                    // («حجوزاتي»; the list when the GUID is not known
                    // yet): offer bookings never appear under /tracking.
                    onPressed: () {
                      final guid = cubit.bookingGuid;
                      goFromSheet(
                        context,
                        cubit.kind != OfferFormKind.reserve
                            ? Routes.tracking
                            : guid == null
                            ? Routes.bookings
                            : Routes.booking(guid),
                      );
                    },
                    child: Text(
                      cubit.kind == OfferFormKind.reserve
                          ? t.bkTrackThis
                          : t.offersSentTrack,
                    ),
                  ),
                  const SizedBox(height: 4),
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      foregroundColor: scheme.onSurface,
                      textStyle: TextStyle(
                        fontFamily: kAppFontFamily,
                        fontSize: context.rf(TypeScale.bodyLarge),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: () {
                      goFromSheet(context, Routes.home);
                    },
                    child: Text(t.offersSentHome),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final periods = [
      24,
      36,
      48,
      60,
    ].where((p) => p <= (detail.maxFinancePeriod ?? 60)).toList();

    // Board OfferMaintForm / OfferReserve / OfferFinForm: the fields scroll,
    // the send button stays pinned at the bottom.
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, page ? 6 : 14, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!page) ...[
                    const Center(child: SheetHandle()),
                    const SizedBox(height: 12),
                  ],
                  // Board OfferReserve (car offers): a page bar — back chevron and
                  // the centred title; the offer is named on the car card below.
                  if (cubit.kind == OfferFormKind.contact)
                    Row(
                      children: [
                        if (page)
                          BackDisc(
                            onTap: () => Navigator.of(context).maybePop(),
                          )
                        else
                          IconButton(
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).backButtonTooltip,
                            onPressed: () => Navigator.of(context).maybePop(),
                            style: IconButton.styleFrom(
                              minimumSize: const Size(44, 44),
                              backgroundColor: scheme.surface,
                              foregroundColor: scheme.onSurface,
                            ),
                            icon: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 18,
                            ),
                          ),
                        Expanded(
                          child: Semantics(
                            container: true,
                            header: true,
                            child: Text(
                              t.offersBuyWithOffer,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: context.rf(TypeScale.title),
                                height: 1.45,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    )
                  else
                    // Board: title + offer name at the start, a close button at the
                    // end.
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Semantics(
                                container: true,
                                header: true,
                                child: Text(
                                  switch (cubit.kind) {
                                    OfferFormKind.reserve => t.offersReserve,
                                    OfferFormKind.contact =>
                                      t.offersBuyWithOffer,
                                    OfferFormKind.finance =>
                                      t.offersApplyFinance,
                                  },
                                  style: TextStyle(
                                    fontSize: context.rf(TypeScale.display),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                // Board OfferFinForm: «عرض تمويل الراجحي» (the
                                // finance offer is named by its bank).
                                cubit.kind == OfferFormKind.finance &&
                                        detail.bankName(lang).trim().isNotEmpty
                                    ? t.offersFinanceNavTitle(
                                        detail.bankName(lang).trim(),
                                      )
                                    : detail.offer.title(lang),
                                style: TextStyle(
                                  fontSize: context.rf(TypeScale.small),
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: MaterialLocalizations.of(
                            context,
                          ).closeButtonTooltip,
                          onPressed: () => Navigator.of(context).maybePop(),
                          style: IconButton.styleFrom(
                            minimumSize: const Size(44, 44),
                            backgroundColor: scheme.surface,
                            foregroundColor: scheme.onSurface,
                          ),
                          icon: const CloseGlyph(),
                        ),
                      ],
                    ),
                  const SizedBox(height: 16),
                  // The car is fixed to the supported vehicle picked on the detail
                  // sheet's rail — shown read-only so the user sees what they're
                  // requesting (single source of truth: the rail selection).
                  // Board OfferFinForm opens on the bank, not the car card.
                  if (cubit.vehicle != null &&
                      cubit.kind == OfferFormKind.contact) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: softCardDecoration(context, radius: 20),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              // Mockup OfferReserve: the car on a small stage.
                              Container(
                                width: 72,
                                height: 48,
                                clipBehavior: Clip.antiAlias,
                                decoration: BoxDecoration(
                                  borderRadius: Corners.thumb,
                                  gradient: photoStageGradient(context),
                                ),
                                // Board OfferReserve: the sedan art without a photo.
                                child: (cubit.vehicle!.image ?? '').isNotEmpty
                                    ? AppMedia(
                                        kind: MediaKind.carThumb,
                                        url: cubit.vehicle!.image,
                                        decodeWidth: 80,
                                      )
                                    : const CarImageFallback(stage: false),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Board OfferReserve: the trim in bold, then
                                    // «عرض: …» with the offer.
                                    Text(
                                      cubit.vehicle!.name(lang),
                                      maxLines: context.lines(1),
                                      overflow: context.clip,
                                      style: TextStyle(
                                        fontSize: context.rf(
                                          TypeScale.bodyLarge,
                                        ),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    // A long offer name wraps once instead of being
                                    // cut mid-word.
                                    Text(
                                      t.hmOfferLine(detail.offer.title(lang)),
                                      maxLines: context.lines(2),
                                      overflow: context.clip,
                                      style: TextStyle(
                                        fontSize: context.rf(TypeScale.small),
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          // Website VehicleSummary spec chips: petrol/seats/cyl/HP.
                          if ([
                            cubit.vehicle!.petrol,
                            cubit.vehicle!.seatsNumber,
                            cubit.vehicle!.cylinders,
                            cubit.vehicle!.hp,
                          ].any((s) => (s ?? '').isNotEmpty)) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: context.rs(6),
                              runSpacing: context.rs(6),
                              children: [
                                for (final (label, value) in [
                                  (t.specFuel, cubit.vehicle!.petrol),
                                  (t.specSeats, cubit.vehicle!.seatsNumber),
                                  (t.specCylinders, cubit.vehicle!.cylinders),
                                  (t.specHp, cubit.vehicle!.hp),
                                ])
                                  if ((value ?? '').isNotEmpty)
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: context.rs(9),
                                        vertical: context.rs(4),
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: Corners.pill,
                                        border: Border.all(
                                          color: scheme.outline.withValues(
                                            alpha: 0.55,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        '$label · $value',
                                        style: TextStyle(
                                          fontSize: context.rf(TypeScale.micro),
                                          fontWeight: FontWeight.w700,
                                          color: scheme.onSurface.withValues(
                                            alpha: 0.7,
                                          ),
                                        ),
                                      ),
                                    ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  // Finance offer: "Financing by {bank} · {rate}%" header + Absher.
                  if (cubit.kind == OfferFormKind.finance) ...[
                    if (detail.bankName(lang).isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: softCardDecoration(context, radius: 20),
                        child: Row(
                          children: [
                            BankLogo(
                              url: detail.bankLogo,
                              name: detail.bankName(lang),
                              height: 34,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Board OfferFinForm: a 12pt muted caption over
                                  // «مصرف الراجحي · 3.49%» in 16pt bold.
                                  Text(
                                    t.offersFinancingBy,
                                    style: TextStyle(
                                      fontSize: context.rf(TypeScale.small),
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                  _OfferBankRateLine(
                                    detail: detail,
                                    lang: lang,
                                    style: TextStyle(
                                      fontSize: context.rf(TypeScale.subtitle),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    AbsherAutofillButton(onFilled: cubit.applyAbsher),
                    const SizedBox(height: 12),
                    // «نوع العميل»: the shared segmented choice (same labels as
                    // the store and finance forms).
                    CustGroupField(
                      groups: state.custGroups,
                      selectedId: state.custGroupId,
                      lang: lang,
                      onChanged: (g) {
                        if (g.id != null) cubit.selectCustGroup(g.id!);
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                  // Boards OfferMaintForm / OfferReserve: «السيارة» — the
                  // car this booking is for (the garage car, or the trim
                  // picked under «سيارة أخرى»); a tap goes back to the offer
                  // page, where the car is chosen.
                  if (cubit.kind == OfferFormKind.reserve &&
                      cubit.carLine(lang).isNotEmpty) ...[
                    KeyedSubtree(
                      key: const ValueKey('offer-form-car'),
                      child: _PickRow(
                        label: t.offersVehicle,
                        value: cubit.carLine(lang),
                        onTap: () => Navigator.of(context).maybePop(),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (cubit.kind == OfferFormKind.reserve &&
                      detail.packages.isNotEmpty) ...[
                    // Board OfferMaintForm: «الباقة» as a grouped row — caption
                    // over the picked package, chevron; opens the picker.
                    Builder(
                      builder: (context) {
                        final pkg = detail.packages
                            .where((p) => p.id == state.packageId)
                            .firstOrNull;
                        return _PickRow(
                          label: t.offersPackage,
                          value: pkg?.title(lang) ?? '—',
                          onTap: () async {
                            final v = await showAppPicker<int>(
                              context,
                              title: t.offersPackage,
                              items: [
                                for (final p in detail.packages)
                                  AppDropdownItem(
                                    value: p.id,
                                    label: p.title(lang),
                                  ),
                              ],
                              selected: state.packageId,
                            );
                            if (v != null) cubit.selectPackage(v);
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                  ],
                  // Mockup OfferReserve: the fields as a grouped list — one white
                  // card, a row per field (caption label over the value). Board
                  // OfferReserve (car offers): a signed-in customer's name and
                  // phone are already known, so the card is not shown (still sent).
                  if (!(cubit.kind == OfferFormKind.contact &&
                      cubit.name.text.trim().isNotEmpty &&
                      cubit.phone.text.trim().isNotEmpty))
                    _FieldGroup(
                      children: [
                        _Field(
                          autofillHints: const [AutofillHints.name],
                          controller: cubit.name,
                          label: t.formFullName,
                        ),
                        _Field(
                          autofillHints: const [AutofillHints.telephoneNumber],
                          controller: cubit.phone,
                          label: t.formPhone,
                          keyboard: TextInputType.phone,
                          ltr: true,
                        ),
                        _Field(
                          autofillHints: const [AutofillHints.email],
                          controller: cubit.email,
                          label: t.formEmailOptional,
                          hint: t.hmEmailHint,
                          keyboard: TextInputType.emailAddress,
                          ltr: true,
                        ),
                      ],
                    ),
                  if (!(cubit.kind == OfferFormKind.contact &&
                      cubit.name.text.trim().isNotEmpty &&
                      cubit.phone.text.trim().isNotEmpty))
                    const SizedBox(height: 14),
                  if (cubit.kind == OfferFormKind.reserve) ...[
                    // Board OfferMaintForm: year | odometer side by side, then VIN.
                    // A year-range car: «سنة الصنع» is picked from its range
                    // (the finance form's years), never left empty.
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: cubit.reserveYears.isNotEmpty
                              ? _FieldGroup(
                                  key: const ValueKey('offer-form-year-pick'),
                                  children: [
                                    _PickField(
                                      label: t.offersYear,
                                      value:
                                          cubit.reserveYears.contains(
                                            state.year,
                                          )
                                          ? state.year
                                          : null,
                                      hint: t.mbuySelect,
                                      onTap: () async {
                                        final y = await showAppPicker<String>(
                                          context,
                                          title: t.offersYear,
                                          searchable: false,
                                          items: [
                                            for (final y in cubit.reserveYears)
                                              AppDropdownItem(
                                                value: y,
                                                label: y,
                                              ),
                                          ],
                                          selected: state.year,
                                        );
                                        if (y != null) cubit.selectYear(y);
                                      },
                                    ),
                                  ],
                                )
                              : _FieldGroup(
                                  children: [
                                    _Field(
                                      controller: cubit.year,
                                      label: t.offersYear,
                                      keyboard: TextInputType.number,
                                      ltr: true,
                                    ),
                                  ],
                                ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _FieldGroup(
                            children: [
                              _Field(
                                controller: cubit.meter,
                                label: t.hmMeterKm,
                                grouped: true,
                                keyboard: TextInputType.number,
                                ltr: true,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _FieldGroup(
                      children: [
                        _Field(
                          controller: cubit.vin,
                          label: t.offersVinOptional,
                          copyLabel: t.cpyVin,
                          ltr: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Preferred slot — the SAME availability calendar + hour-slot
                    // cycle the maintenance booking uses (per-day capacity badges,
                    // holidays, live GetAllAvailableHours slots). Offer rule: no
                    // same-day booking — the earliest selectable day is TOMORROW.
                    // Board OfferMaintForm: two white cards — «التاريخ المفضّل» /
                    // «الوقت المفضّل», caption over the picked value.
                    // Large text: the two cards stack, each the full width.
                    Flex(
                      direction: context.largeText
                          ? Axis.vertical
                          : Axis.horizontal,
                      crossAxisAlignment: context.largeText
                          ? CrossAxisAlignment.stretch
                          : CrossAxisAlignment.start,
                      children: [
                        expandedUnless(
                          context.largeText,
                          _PickCard(
                            icon: Icons.calendar_month_outlined,
                            label: t.hmPrefDate,
                            value: state.prefDate == null
                                ? t.protPickDate
                                : formatDate(
                                    state.prefDate!,
                                    DatePatterns.weekdayDayMonth,
                                    lang,
                                  ),
                            onTap: () async {
                              final now = DateTime.now();
                              final d = await showAvailabilityCalendarSheet(
                                context,
                                selected: state.prefDate,
                                // Same-day booking blocked for offer reservations.
                                minDate: DateTime(
                                  now.year,
                                  now.month,
                                  now.day,
                                ).add(const Duration(days: 1)),
                                // Dashboard mig 1146: each day counts only
                                // this offer's booking hours.
                                service: cubit.hoursService,
                              );
                              if (d != null) cubit.pickPrefDate(d);
                            },
                          ),
                        ),
                        const SizedBox(width: 10, height: 10),
                        expandedUnless(
                          context.largeText,
                          _PickCard(
                            icon: Icons.schedule_rounded,
                            label: t.hmPrefTime,
                            busy: state.hoursLoading,
                            value: state.prefTime != null
                                ? twelveHour(
                                    state.prefTime!,
                                    Localizations.localeOf(
                                      context,
                                    ).languageCode,
                                  )
                                : state.hoursFailed
                                // Request failed: «تعذّر تحميل الأوقات · إعادة
                                // المحاولة», tap reloads the same day.
                                ? t.hoursLoadFailedRetry
                                : (state.prefDate != null &&
                                          !state.hoursLoading &&
                                          state.hours.isEmpty
                                      ? t.protNoHours
                                      : t.offersPickTime),
                            // Enabled once a date is picked and its slots arrived;
                            // after a failed load the tap retries that day.
                            onTap: state.hoursFailed && state.prefDate != null
                                ? () => cubit.pickPrefDate(state.prefDate!)
                                : state.prefDate == null ||
                                      state.hoursLoading ||
                                      state.hours.isEmpty
                                ? null
                                : () async {
                                    final lang = Localizations.localeOf(
                                      context,
                                    ).languageCode;
                                    final h = await showAppPicker<String>(
                                      context,
                                      title: t.offersPickTime,
                                      // Board PickerSheet: «الخميس 22 أكتوبر» (the
                                      // picked day) under the title; a few slots,
                                      // so no search pill.
                                      // «… · فرع الخبر» once a branch is picked
                                      // (FeatureFlags.offerRequestBranch).
                                      subtitle: [
                                        formatDate(
                                          state.prefDate!,
                                          DatePatterns.weekdayDayMonth,
                                          lang,
                                        ),
                                        if (FeatureSwitches.offerRequestBranch)
                                          cubit.branches.value
                                                  .where(
                                                    (b) =>
                                                        b.id ==
                                                        cubit.branchId.value,
                                                  )
                                                  .firstOrNull
                                                  ?.name(lang) ??
                                              '',
                                      ].where((x) => x.isNotEmpty).join(' · '),
                                      searchable: false,
                                      items: [
                                        for (final h in state.hours)
                                          AppDropdownItem(
                                            value: h,
                                            label: twelveHour(
                                              h,
                                              Localizations.localeOf(
                                                context,
                                              ).languageCode,
                                            ),
                                          ),
                                      ],
                                      selected: state.prefTime,
                                    );
                                    if (h != null) cubit.setPrefTime(h);
                                  },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (cubit.kind == OfferFormKind.finance) ...[
                    // Website: label switches ID ↔ CR with the buying-as choice.
                    _FieldGroup(
                      children: [
                        _Field(
                          controller: cubit.identity,
                          label: state.needIdentity
                              ? t.formIdentity
                              : t.finCommercialReg,
                          keyboard: TextInputType.number,
                          ltr: true,
                        ),
                        _Field(
                          controller: cubit.income,
                          label: t.offersIncome,
                          grouped: true,
                          keyboard: TextInputType.number,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Manufacture year — dropdown over fromYear..toYear (newest
                    // first); free entry only when no range exists (website).
                    if (cubit.manufactureYears.isNotEmpty) ...[
                      AppDropdown<String>(
                        label: t.offersYear,
                        value: cubit.manufactureYears.contains(state.year)
                            ? state.year
                            : null,
                        items: [
                          for (final y in cubit.manufactureYears)
                            AppDropdownItem(value: y, label: y),
                        ],
                        onChanged: cubit.selectYear,
                      ),
                      const SizedBox(height: 12),
                    ] else ...[
                      _FieldGroup(
                        children: [
                          _Field(
                            controller: cubit.year,
                            label: t.offersYear,
                            keyboard: TextInputType.number,
                            ltr: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                    ],
                    // Finance period dropdown (website DSelect, default 60 mo).
                    AppDropdown<int>(
                      label: t.offersPeriod,
                      value: periods.contains(state.period)
                          ? state.period
                          : null,
                      items: [
                        for (final p in periods)
                          AppDropdownItem(value: p, label: '$p ${t.finMo}'),
                      ],
                      onChanged: cubit.selectPeriod,
                    ),
                    const SizedBox(height: 12),
                    _FieldGroup(
                      children: [
                        _Field(
                          controller: cubit.advance,
                          label: t.finFirstPayOptional,
                          grouped: true,
                          keyboard: TextInputType.number,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (cubit.kind == OfferFormKind.contact) ...[
                    // Board: one group — السيارة · الباقة · رقم الهيكل.
                    _FieldGroup(
                      children: [
                        if (cubit.vehicle != null) ...[
                          _InfoRow(
                            onTap: () => Navigator.of(context).maybePop(),
                            label: t.offersVehicle,
                            // FeatureFlags.offerRequestBranch: the Arabic name
                            // when `groupAr` is sent; off → as before.
                            value: cubit.vehicle!.carLabel(
                              arabic:
                                  FeatureSwitches.offerRequestBranch &&
                                  lang == 'ar',
                            ),
                          ),
                          _InfoRow(
                            onTap: () => Navigator.of(context).maybePop(),
                            label: t.offersPackage,
                            value: cubit.vehicle!.name(lang),
                          ),
                        ],
                        // Board OfferReserve «الفرع | الخبر»
                        // (FeatureFlags.offerRequestBranch; no row while off).
                        if (FeatureSwitches.offerRequestBranch)
                          ValueListenableBuilder<List<MaintBranch>>(
                            valueListenable: cubit.branches,
                            builder: (context, list, _) =>
                                ValueListenableBuilder<String?>(
                                  valueListenable: cubit.branchId,
                                  builder: (context, id, _) => OfferBranchRow(
                                    branches: list,
                                    selectedId: id,
                                    lang: lang,
                                    onPicked: (v) => cubit.branchId.value = v,
                                  ),
                                ),
                          ),
                        // Board OfferReserve: «أضفه لاحقًا» while empty, with the
                        // group's chevron.
                        _Field(
                          controller: cubit.vin,
                          label: t.offersVinOptional,
                          hint: t.hmAddLaterHint,
                          chevron: true,
                          copyLabel: t.cpyVin,
                          ltr: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      t.hmSalesCallback,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        height: 1.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 14),
                  ] else ...[
                    _FieldGroup(
                      children: [
                        _Field(
                          controller: cubit.note,
                          label: t.formNoteOptional,
                          hint: t.hmNoteHint,
                          maxLines: 3,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                  ],
                  // Finance: required-documents block + privacy consent (website).
                  if (cubit.kind == OfferFormKind.finance) ...[
                    FinanceDocsSection(
                      needIdentity: state.needIdentity,
                      sector: state.workType,
                      onSector: cubit.setWorkType,
                      docs: state.docs,
                      docNames: state.docNames,
                      onDoc: cubit.setDoc,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        SizedBox(
                          width: 32,
                          child: BoardCheckbox(
                            value: state.accepted,
                            onChanged: (v) => cubit.setAccepted(v ?? false),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            t.cmpConsent,
                            style: TextStyle(
                              fontSize: context.rf(10.5),
                              height: 1.45,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          // Boards OfferReserve / OfferFinForm: a white bottom bar with a
          // hairline on top, 16pt sides.
          Container(
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              12 + MediaQuery.paddingOf(context).bottom,
            ),
            decoration: BoxDecoration(
              color: scheme.surface,
              border: Border(top: BorderSide(color: scheme.outlineVariant)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (state.phase == OfferFormPhase.failed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      t.offersSubmitFailed,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: scheme.error,
                        fontSize: context.rf(TypeScale.small),
                      ),
                    ),
                  ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    // Until the terms are accepted the CTA uses the theme's
                    // shared disabled colours (no pale brand tint).
                    shape: RoundedRectangleBorder(
                      borderRadius: Corners.control,
                    ),
                    textStyle: TextStyle(
                      fontFamily: kAppFontFamily,
                      fontSize: context.rf(TypeScale.title),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed:
                      state.phase == OfferFormPhase.busy ||
                          (cubit.kind == OfferFormKind.finance &&
                              !state.accepted)
                      ? null
                      : () => context.read<OfferFormCubit>().submit(lang),
                  child: state.phase == OfferFormPhase.busy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.4),
                        )
                      : Text(
                          cubit.kind == OfferFormKind.finance
                              ? t.hmSendRequestFin
                              : t.hmSendRequest,
                        ),
                ),
                if (cubit.kind == OfferFormKind.finance && !state.accepted)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      t.hmConsentHint,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Mockup grouped list (.group): one white card, hairline dividers
/// between rows (inset from the start edge like the mockup's .li rows).
final class _FieldGroup extends StatelessWidget {
  const _FieldGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: softCardDecoration(context, radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, c) in children.indexed) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                indent: 16,
                color: scheme.outline.withValues(alpha: 0.6),
              ),
            c,
          ],
        ],
      ),
    );
  }
}

/// A grouped-list row that opens a picker, drawn like [_Field] (caption
/// over the bold value, the same paddings) so it lines up beside one —
/// board OfferMaintForm «سنة الصنع» for a year-range car.
final class _PickField extends StatelessWidget {
  const _PickField({
    required this.label,
    required this.value,
    required this.hint,
    required this.onTap,
  });

  final String label;

  /// Null → [hint] in the placeholder ink.
  final String? value;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FieldFocus(
      builder: (context, active, activate) => Container(
        constraints: const BoxConstraints(minHeight: 60),
        foregroundDecoration: fieldRingDecoration(
          context,
          active: active,
          radius:
              softCardDecoration(context, radius: 18).borderRadius!
                  as BorderRadius,
        ),
        child: Semantics(
          button: true,
          label: label,
          value: value ?? hint,
          excludeSemantics: true,
          child: InkWell(
            onTap: () {
              activate();
              onTap();
            },
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          16,
                          8,
                          16,
                          0,
                        ),
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.label),
                            height: 1.4,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          16,
                          1,
                          16,
                          8,
                        ),
                        child: Text(
                          value ?? hint,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.bodyLarge),
                            fontWeight: value == null
                                ? FontWeight.w400
                                : FontWeight.w700,
                            color: value == null
                                ? scheme.onSurfaceVariant.withValues(
                                    alpha: 0.7,
                                  )
                                : scheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 12),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: IconSizes.m,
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

/// A grouped-list row: caption label above the value, no box of its own
/// (the group card is the container). 60pt rows like the mockup's .li.
final class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    this.autofillHints,
    required this.label,
    this.keyboard,
    this.maxLines = 1,
    this.ltr = false,
    this.hint,
    this.grouped = false,
    this.chevron = false,
    this.copyLabel,
  });

  /// Board OfferReserve VIN row: a decorative chevron at the end, like the
  /// rows above it in the same group.
  final bool chevron;

  /// An identifier field (the prefilled VIN): a copy button at the end
  /// while it has a value, through the shared copy path.
  final String? copyLabel;

  /// Numeric field shown with thousands separators («44,700»).
  final bool grouped;
  final String? hint;
  final TextEditingController controller;
  final Iterable<String>? autofillHints;
  final String label;
  final TextInputType? keyboard;
  final int maxLines;
  final bool ltr;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Board .li field: a 13 pt caption over the 15 pt bold value. The
    // caption is drawn here (a floating label would render it at 75 %); the
    // field carries it as its accessible name.
    // Typing in it: the 2 pt focus ring every field of the form shows
    // (the picker and choice fields ring the same way when tapped).
    return FieldFocus(
      canRequestFocus: false,
      builder: (context, active, _) => Container(
        constraints: const BoxConstraints(minHeight: 60),
        foregroundDecoration: fieldRingDecoration(
          context,
          active: active,
          radius:
              softCardDecoration(context, radius: 18).borderRadius!
                  as BorderRadius,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0),
              child: ExcludeSemantics(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.label),
                    height: 1.4,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    label: label,
                    // LTR codes (VIN, phone) are one unbroken run: at large
                    // text the field's scale drops just enough for the whole
                    // value to show instead of scrolling it out of view.
                    child: _FitLtr(
                      enabled: ltr,
                      controller: controller,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.bodyLarge),
                        fontWeight: FontWeight.w700,
                      ),
                      child: TextField(
                        autofillHints: autofillHints,
                        controller: controller,
                        keyboardType: keyboard,
                        inputFormatters: grouped
                            ? const [_ThousandsFormatter()]
                            : null,
                        maxLines: maxLines,
                        textDirection: ltr ? TextDirection.ltr : null,
                        // LTR values (phone, VIN, numbers) still hug the label's side
                        // in Arabic: for an LTR field "end" is the right edge.
                        // (TextAlign.right, absolute: the Arabic hint then sits there
                        // too instead of the far edge.)
                        textAlign:
                            ltr &&
                                Directionality.of(context) == TextDirection.rtl
                            ? TextAlign.right
                            : TextAlign.start,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.bodyLarge),
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: hint,
                          // Board placeholder: the light ink (#B4B0A7-ish), not the
                          // caption grey.
                          hintStyle: TextStyle(
                            fontSize: context.rf(TypeScale.bodyLarge),
                            fontWeight: FontWeight.w400,
                            color: scheme.onSurfaceVariant.withValues(
                              alpha: 0.7,
                            ),
                          ),
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: const EdgeInsetsDirectional.fromSTEB(
                            16,
                            1,
                            16,
                            8,
                          ),
                          // The hint wraps (no «مثل: أفضّل الاستلام ق…»).
                          hintMaxLines: 4,
                        ),
                      ),
                    ),
                  ),
                ),
                if (copyLabel != null)
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: controller,
                    builder: (context, v, _) {
                      if (v.text.trim().isEmpty) return const SizedBox.shrink();
                      final a = AppLocalizations.of(
                        context,
                      ).copyLabel(copyLabel!);
                      return Semantics(
                        button: true,
                        label: a,
                        excludeSemantics: true,
                        onTap: () => copyToClipboard(
                          context,
                          value: v.text,
                          label: copyLabel,
                        ),
                        child: IconButton(
                          tooltip: a,
                          iconSize: 20,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                          color: scheme.primary,
                          icon: const Icon(Icons.content_copy_rounded),
                          onPressed: () => copyToClipboard(
                            context,
                            value: v.text,
                            label: copyLabel,
                          ),
                        ),
                      );
                    },
                  ),
                // The chevron sits outside the LTR field so it stays on the
                // row's end edge in Arabic.
                if (chevron)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      end: 12,
                      bottom: 8,
                    ),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: IconSizes.m,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// «احسب قسطك» entry for a finance offer (board OfferFinance). Looks up the
/// selected car's public price in the online store; without one the card is
/// hidden. Opens the shared finance calculator with this offer's bank.
final class _OfferCalcCard extends StatefulWidget {
  const _OfferCalcCard({
    required this.detail,
    required this.vehicle,
    required this.lang,
    required this.onApply,
    this.onChangeCar,
    this.fallback,
  });

  /// Shown instead when no public price exists (the trim rail).
  final Widget? fallback;
  final OfferDetail detail;
  final OfferVehicle? vehicle;
  final String lang;
  final VoidCallback onApply;
  final VoidCallback? onChangeCar;

  @override
  State<_OfferCalcCard> createState() => _OfferCalcCardState();
}

final class _OfferCalcCardState extends State<_OfferCalcCard> {
  late final Future<List<OnlineVehicle>> _cars = OnlineStoreRepository(
    sl<ApiClient>(),
  ).vehicles();

  /// The finance banks with their running offer car rows (session-cached):
  /// the offer API sends the bank's BASE rate, the car's own offer rate
  /// comes from these rows (mig 376/380). Failure → base rate.
  late final Future<List<FinanceBank>> _banks = carFinanceBanks().catchError(
    (Object _) => const <FinanceBank>[],
  );

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return FutureBuilder<List<OnlineVehicle>>(
      future: _cars,
      builder: (context, snap) {
        final v = widget.vehicle;
        final group = (v?.groupEn ?? '').trim().toLowerCase();
        final match = (snap.data ?? const <OnlineVehicle>[])
            .where(
              (c) =>
                  c.showPrice &&
                  (c.minPrice ?? 0) > 0 &&
                  ((v?.slug != null && c.slug == v!.slug) ||
                      (group.isNotEmpty &&
                          (c.groupEn ?? '').trim().toLowerCase() == group)),
            )
            .firstOrNull;
        if (v == null || match == null) {
          // Still loading: nothing; no public price: the trim rail.
          return snap.connectionState == ConnectionState.done
              ? widget.fallback ?? const SizedBox.shrink()
              : const SizedBox.shrink();
        }
        final d = widget.detail;
        // The offer's own terms; the rule picks max ≥ 12, else default
        // ≥ 12 — no invented 60 (no term → no estimate).
        final probe = FinanceBank(
          defaultFinancePeriod: d.defaultFinancePeriod ?? 0,
          maxFinancePeriod: d.maxFinancePeriod ?? 0,
        );
        final period = financeRuleTerm(probe);
        if (period == null) {
          return widget.fallback ?? const SizedBox.shrink();
        }
        final bank = FinanceBank(
          guid: d.bankGuid,
          nameAr: d.bankNameAr,
          nameEn: d.bankNameEn,
          logo: d.bankLogo,
          financeRate: d.financeRate ?? 0,
          // Website computeFinance inputs; 0 (no down/final payment, no
          // fees) when the offer API doesn't send them.
          advancedPaymentRate: d.advancedPaymentRate ?? 0,
          lastPaymentRate: d.lastPaymentRate ?? 0,
          managementFees: d.managementFees ?? 0,
          financePeriod: period,
          defaultFinancePeriod: period,
          maxFinancePeriod: (d.maxFinancePeriod ?? 0) >= 12
              ? d.maxFinancePeriod!
              : period,
        );
        // The offer's bank priced for the chosen car: its offer row's rate
        // (else the offer's main rate) while the offer runs, else the base.
        return FutureBuilder<List<FinanceBank>>(
          future: _banks,
          builder: (context, bs) {
            if (bs.connectionState != ConnectionState.done) {
              return const SizedBox.shrink();
            }
            final rules = [
              for (final b in bs.data ?? const <FinanceBank>[]) ...b.offerRules,
            ];
            final priced = bank
                .withOfferRules(rules)
                .forCarIds(
                  brandId: match.brandId,
                  groupId: match.carGroupId,
                  year: match.year,
                  type: match.type,
                );
            return _InlineCalc(
              bank: priced,
              car: FinanceCarKey.online(match),
              price: match.minPrice!,
              carLabel: [
                match.name(widget.lang),
                if ((match.year ?? '').isNotEmpty) match.year!,
              ].join(' · '),
              lang: widget.lang,
              t: t,
              scheme: scheme,
              onChangeCar: widget.onChangeCar,
            );
          },
        );
      },
    );
  }
}

/// Board OfferFinance «احسب قسطك», inline: the car and its public price,
/// the net salary, the term, the down payment (10–50 %), then the estimated
/// monthly and final payments from this offer's bank (computeFinance — the
/// website's formula; no network).
final class _InlineCalc extends StatefulWidget {
  const _InlineCalc({
    required this.bank,
    required this.car,
    required this.price,
    required this.carLabel,
    required this.lang,
    required this.t,
    required this.scheme,
    this.onChangeCar,
  });

  final VoidCallback? onChangeCar;
  final FinanceBank bank;

  /// The car for the honest comparison with the regular LowestMonthly.
  final FinanceCarKey car;
  final double price;
  final String carLabel;
  final String lang;
  final AppLocalizations t;
  final ColorScheme scheme;

  @override
  State<_InlineCalc> createState() => _InlineCalcState();
}

final class _InlineCalcState extends State<_InlineCalc> {
  late int _period = widget.bank.defaultFinancePeriod;
  // The offer's own down rate when it is one of the 10–50 % steps.
  late int _downPct = _offerDownPct();

  int _offerDownPct() {
    final r = widget.bank.advancedPaymentRate;
    return r >= 10 && r <= 50 && r % 5 == 0 ? r.toInt() : 10;
  }

  final _salary = TextEditingController();

  @override
  void dispose() {
    _salary.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    final scheme = widget.scheme;
    final terms = {
      ...[36, 48, 60, 72].where((p) => p <= widget.bank.maxFinancePeriod),
      widget.bank.defaultFinancePeriod,
    }.toList()..sort();
    if (!terms.contains(_period)) _period = widget.bank.defaultFinancePeriod;
    final est = computeFinance(
      widget.price,
      widget.bank,
      _period,
      customFirstPay: widget.price * _downPct / 100,
    );
    TextStyle cap() => TextStyle(
      fontSize: context.rf(TypeScale.small),
      height: 1.5,
      color: scheme.onSurfaceVariant,
    );
    // «⃀ 12,000» as one unbreakable LTR run.
    InlineSpan money(double v) => riyalAmountSpan(formatNumber(v.round()));
    // Board .li row: 64 pt, bold 15 title over a 12 pt caption.
    // Board OfferFinance: only the car row shows a chevron; the term and
    // down-payment rows open their pickers without one.
    Widget row(
      String title,
      Widget caption, {
      VoidCallback? onTap,
      bool chevron = true,
    }) {
      final body = ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: context.rs(16),
            vertical: context.rs(8),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      container: true,
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.bodyLarge),
                          height: 1.65,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Semantics(container: true, child: caption),
                  ],
                ),
              ),
              if (onTap != null && chevron)
                Icon(
                  Icons.chevron_right_rounded,
                  size: IconSizes.m,
                  color: scheme.onSurfaceVariant,
                ),
            ],
          ),
        ),
      );
      return onTap == null
          ? body
          : Semantics(
              button: true,
              child: InkWell(onTap: onTap, child: body),
            );
    }

    Widget divider() => Divider(
      height: 1,
      indent: context.rs(16),
      color: scheme.outlineVariant,
    );
    return Padding(
      padding: EdgeInsets.only(top: context.rs(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: context.rs(4)),
            child: Semantics(
              container: true,
              header: true,
              child: Text(
                t.fhCalcTitle,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.title),
                  height: 1.45,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          SizedBox(height: context.rs(10)),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: softCardDecoration(context, radius: 20),
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                children: [
                  row(
                    t.offersVehicle,
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: '${widget.carLabel} · '),
                          money(widget.price),
                        ],
                      ),
                      style: cap(),
                      strutStyle: StrutStyle(
                        fontSize: context.rf(TypeScale.small),
                        height: 1.5,
                        forceStrutHeight: true,
                      ),
                    ),
                    onTap: widget.onChangeCar,
                  ),
                  divider(),
                  row(
                    t.hmNetSalary,
                    TextField(
                      controller: _salary,
                      keyboardType: TextInputType.number,
                      style: cap(),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                        hintText: '0',
                        hintStyle: cap(),
                      ),
                    ),
                  ),
                  divider(),
                  row(
                    t.offersPeriod,
                    Text(t.hmMonths(_period), style: cap()),
                    chevron: false,
                    onTap: () async {
                      final v = await showAppPicker<int>(
                        context,
                        title: t.offersPeriod,
                        items: [
                          for (final p in terms)
                            AppDropdownItem(value: p, label: t.hmMonths(p)),
                        ],
                        selected: _period,
                      );
                      if (v != null && mounted) setState(() => _period = v);
                    },
                  ),
                  divider(),
                  row(
                    t.fhCalcDown,
                    Text.rich(
                      TextSpan(
                        children: [
                          money(est.firstPay),
                          TextSpan(text: ' · $_downPct%'),
                        ],
                      ),
                      style: cap(),
                      strutStyle: StrutStyle(
                        fontSize: context.rf(TypeScale.small),
                        height: 1.5,
                        forceStrutHeight: true,
                      ),
                    ),
                    chevron: false,
                    onTap: () async {
                      final v = await showAppPicker<int>(
                        context,
                        title: t.fhCalcDown,
                        items: [
                          for (var p = 10; p <= 50; p += 5)
                            AppDropdownItem(value: p, label: '$p%'),
                        ],
                        selected: _downPct,
                      );
                      if (v != null && mounted) setState(() => _downPct = v);
                    },
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: context.rs(12)),
          // Board: the estimate card — captions at the start, the monthly
          // amount (24 pt) at the end.
          Container(
            padding: EdgeInsets.all(context.rs(16)),
            decoration: softCardDecoration(context, radius: 20),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        container: true,
                        child: Text(t.hmMonthlyEstimate, style: cap()),
                      ),
                      // «مع عرض مصرف …» — this offer's bank and rate.
                      if (widget.bank.name(widget.lang).isNotEmpty)
                        Text(
                          t.lmOfferWith(widget.bank.name(widget.lang)),
                          style: cap(),
                        ),
                      Semantics(
                        container: true,
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(text: '${t.fhCalcLast} '),
                              money(est.lastPay),
                            ],
                          ),
                          style: cap(),
                          strutStyle: StrutStyle(
                            fontSize: context.rf(TypeScale.small),
                            height: 1.5,
                            forceStrutHeight: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Text.rich(
                  money(est.monthly),
                  style: TextStyle(
                    fontSize: context.rf(24),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          // Honest comparison with the regular LowestMonthly (each bank's
          // own rates and term) — never hidden when a bank beats the offer.
          LowestMonthlyBuilder(
            builder: (context, s) {
              final r = s?.of(widget.car);
              if (r == null) return const SizedBox.shrink();
              final diff = r.monthly - est.monthly;
              if (diff.abs() < 1) return const SizedBox.shrink();
              return Padding(
                padding: EdgeInsets.fromLTRB(
                  context.rs(4),
                  context.rs(10),
                  context.rs(4),
                  0,
                ),
                child: Text.rich(
                  TextSpan(
                    children: diff > 0
                        ? [
                            TextSpan(text: '${t.lmOfferSaves} '),
                            money(diff),
                            TextSpan(text: t.carCardPerMonth),
                          ]
                        : [
                            TextSpan(
                              text:
                                  '${t.lmOfferNotLowest(r.bank.name(widget.lang))} ',
                            ),
                            money(r.monthly),
                            TextSpan(
                              text:
                                  '${t.carCardPerMonth} · '
                                  '${t.lmTermMonths(r.term)}',
                            ),
                          ],
                  ),
                  style: cap(),
                ),
              );
            },
          ),
          SizedBox(height: context.rs(12)),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: context.rs(4)),
            child: Text(t.hmCalcDisclaimer, style: cap()),
          ),
        ],
      ),
    );
  }
}

/// Board OfferMaintForm date / time card: caption over the picked value
/// (or the prompt), an ink2 icon at the start; 60 pt, whole card tappable.
final class _PickCard extends StatelessWidget {
  const _PickCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.busy = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final card = softCardDecoration(context, radius: 18);
    // Tapped (its picker open, then back on it): the text fields' focus
    // ring, like every other field of the form.
    return FieldFocus(
      builder: (context, active, activate) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: card,
        foregroundDecoration: fieldRingDecoration(
          context,
          active: active && onTap != null,
          radius: card.borderRadius! as BorderRadius,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap == null
                ? null
                : () {
                    activate();
                    onTap!();
                  },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            icon,
                            size: IconSizes.m,
                            color: scheme.onSurfaceVariant,
                          ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Semantics(
                            container: true,
                            child: Text(
                              label,
                              style: TextStyle(
                                fontSize: context.rf(TypeScale.small),
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          Semantics(
                            container: true,
                            child: WordSafeText(
                              value,
                              // Wraps at a space only — never «الخمي/س» or «…».
                              maxLines: context.lines(2),
                              style: TextStyle(
                                fontSize: context.rf(TypeScale.bodyLarge),
                                fontWeight: FontWeight.w700,
                                color: onTap == null
                                    ? scheme.onSurfaceVariant
                                    : scheme.onSurface,
                              ),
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
    );
  }
}

/// A grouped picker row (boards OfferMaintForm «الباقة», OfferFinForm
/// «الشراء بصفة»): caption over the bold value, chevron; opens a picker.
final class _PickRow extends StatelessWidget {
  const _PickRow({required this.label, required this.value, this.onTap});

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final card = softCardDecoration(context, radius: 18);
    return FieldFocus(
      builder: (context, active, activate) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: card,
        // Tapped / back from its picker: the text fields' focus ring.
        foregroundDecoration: fieldRingDecoration(
          context,
          active: active && onTap != null,
          radius: card.borderRadius! as BorderRadius,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Semantics(
            container: true,
            button: true,
            explicitChildNodes: true,
            child: InkWell(
              onTap: onTap == null
                  ? null
                  : () {
                      activate();
                      onTap!();
                    },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 60),
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 12, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Semantics(
                              container: true,
                              child: Text(
                                label,
                                style: TextStyle(
                                  fontSize: context.rf(TypeScale.small),
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            Semantics(
                              container: true,
                              child: Text(
                                value,
                                style: TextStyle(
                                  fontSize: context.rf(TypeScale.bodyLarge),
                                  fontWeight: FontWeight.w700,
                                ),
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
        ),
      ),
    );
  }
}

/// Groups digits as the user types («44700» → «44,700»).
final class _ThousandsFormatter extends TextInputFormatter {
  const _ThousandsFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final grouped = groupThousands(newValue.text);
    // Already grouped: keep the platform's selection (forcing the caret to
    // the end on every update fights the keyboard and can freeze it).
    if (grouped == newValue.text) return newValue;
    return TextEditingValue(
      text: grouped,
      selection: TextSelection.collapsed(offset: grouped.length),
    );
  }
}

/// A read-only grouped row: caption over the bold value (board OfferReserve
/// «السيارة», «الباقة»).
/// Board OfferReserve «الفرع | الخبر»: caption over the picked branch's
/// city (else its name), chevron; opens the branch picker. Empty until the
/// branches load (FeatureFlags.offerRequestBranch).
final class OfferBranchRow extends StatelessWidget {
  const OfferBranchRow({
    super.key,
    required this.branches,
    required this.selectedId,
    required this.lang,
    required this.onPicked,
  });

  final List<MaintBranch> branches;
  final String? selectedId;
  final String lang;
  final ValueChanged<String> onPicked;

  static String labelOf(MaintBranch b, String lang) {
    final city = ((lang == 'ar' ? b.cityAr : b.cityEn) ?? '').trim();
    return city.isNotEmpty ? city : b.name(lang);
  }

  @override
  Widget build(BuildContext context) {
    if (branches.isEmpty) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final picked = branches.where((b) => b.id == selectedId).firstOrNull;
    return FieldFocus(
      builder: (context, active, activate) => Semantics(
        button: true,
        child: Container(
          // Tapped / its picker open: the text fields' focus ring.
          foregroundDecoration: fieldRingDecoration(
            context,
            active: active,
            radius: Corners.card,
          ),
          child: InkWell(
            onTap: () => activate(() async {
              final v = await showAppPicker<String>(
                context,
                title: t.protBranch,
                items: [
                  for (final b in branches)
                    if ((b.id ?? '').isNotEmpty)
                      AppDropdownItem(value: b.id!, label: b.name(lang)),
                ],
                selected: selectedId,
              );
              if (v != null) onPicked(v);
            }),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            t.protBranch,
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.small),
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            picked == null ? '—' : labelOf(picked, lang),
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.bodyLarge),
                              fontWeight: FontWeight.w700,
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
      ),
    );
  }
}

final class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.onTap});

  final String label;
  final String value;

  /// Board OfferReserve: the car / package rows carry a chevron — a tap
  /// goes back to the offer page, where the trim is picked.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final body = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          16,
          8,
          onTap == null ? 16 : 12,
          8,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Semantics(
              container: true,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.small),
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            Semantics(
              container: true,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.bodyLarge),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (onTap == null) return body;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Row(
          children: [
            Expanded(child: body),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: Icon(
                Icons.chevron_right_rounded,
                size: IconSizes.m,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// «يشمل سيارتك» / «لا يشمل سيارتك (كامري 2015) — يشمل 2018-2024» — icon
/// + words (never colour alone). Only for a signed-in user's car.
final class _EligibilityLine extends StatelessWidget {
  const _EligibilityLine({
    required this.eligibility,
    required this.car,
    required this.lang,
  });

  final ({bool covered, String? range}) eligibility;
  final GarageCar car;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final label = [
      ((lang == 'ar' ? car.groupAr : car.groupEn) ?? car.displayName(lang))
          .trim(),
      (car.year ?? '').trim(),
    ].where((x) => x.isNotEmpty).join(' ');
    final covered = eligibility.covered;
    final text = covered
        ? t.offersCoversYourCar
        : eligibility.range != null
        ? t.offersNotYourCar(label, eligibility.range!)
        : t.offersNotYourCarShort(label);
    final color = covered ? scheme.primary : scheme.onSurfaceVariant;
    return Semantics(
      container: true,
      child: Row(
        children: [
          Icon(
            covered ? Icons.check_circle_outline : Icons.info_outline,
            size: 18,
            color: color,
          ),
          SizedBox(width: context.rs(8)),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: context.rf(TypeScale.label),
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sticky line right above the CTA: «ساري حتى …» (or «انتهى» / «يبدأ
/// العرض في …») and the «الشروط والأحكام» link — always visible (MoC).
final class _ValidityTermsLine extends StatelessWidget {
  const _ValidityTermsLine({
    required this.offer,
    required this.lang,
    required this.terms,
    required this.live,
  });

  final SiteOffer offer;
  final String lang;
  final String terms;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    String fmt(DateTime d) => formatDate(d, DatePatterns.yMMMd, lang);
    final start = offer.startDate, end = offer.endDate;
    // Dates shown as Riyadh calendar dates.
    DateTime r(DateTime d) => riyadhWallClock(d);
    final now = DateTime.now();
    final String? validity = start != null && start.isAfter(now)
        ? t.offersNotStarted(fmt(r(start)))
        : !live
        ? (end != null && end.isBefore(now)
              ? t.offersEndedOn(fmt(r(end)))
              : t.offersEnded)
        : end != null
        ? t.offersValidUntil(fmt(r(end)))
        : null;
    if (validity == null && terms.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: context.rs(6)),
      child: Row(
        children: [
          if (validity != null)
            Expanded(
              child: Text(
                validity,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.small),
                  fontWeight: live ? FontWeight.w400 : FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            )
          else
            const Spacer(),
          if (terms.isNotEmpty)
            TextButton(
              onPressed: () => _showOfferTerms(context, terms),
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                foregroundColor: AppPalette.of(context).link,
                textStyle: TextStyle(
                  fontFamily: kAppFontFamily,
                  fontSize: context.rf(TypeScale.small),
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: Text(t.offersTerms),
            ),
        ],
      ),
    );
  }
}

/// «انتهى هذا العرض في …» and why it can't be booked (board
/// OfferMaintenance_Ended) — icon + words, never colour alone.
final class _EndedNotice extends StatelessWidget {
  const _EndedNotice({required this.end, required this.lang});

  final DateTime end;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final date = formatDate(riyadhWallClock(end), DatePatterns.yMMMd, lang);
    return Semantics(
      container: true,
      child: Container(
        padding: EdgeInsets.all(context.rs(14)),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: Corners.card,
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.schedule_outlined,
              size: IconSizes.s,
              color: scheme.onSurfaceVariant,
            ),
            SizedBox(width: context.rs(8)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.offersEndedNoticeTitle(date),
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.label),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: context.rs(4)),
                  Text(
                    t.offersEndedNoticeBody,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.small),
                      height: 1.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lowers the text scale of an LTR code field (VIN, phone) just enough for
/// its whole value to fit the field (32 pt of padding), so the code is
/// never scrolled out of view or cut.
final class _FitLtr extends StatelessWidget {
  const _FitLtr({
    required this.enabled,
    required this.controller,
    required this.style,
    required this.child,
  });

  final bool enabled;
  final TextEditingController controller;
  final TextStyle style;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    return LayoutBuilder(
      builder: (context, box) => ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, v, _) {
          final scaler = MediaQuery.textScalerOf(context);
          if (v.text.isEmpty || !box.maxWidth.isFinite) return child;
          final tp = TextPainter(
            text: TextSpan(
              text: v.text,
              style: DefaultTextStyle.of(context).style.merge(style),
            ),
            textDirection: TextDirection.ltr,
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          final room = box.maxWidth - 40;
          final w = tp.width;
          tp.dispose();
          if (w <= room || room <= 0) return child;
          final base = style.fontSize ?? 16;
          final now = scaler.scale(base);
          return MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(now * room / w / base)),
            child: child,
          );
        },
      ),
    );
  }
}

/// [child] as is when [off], else scrolling inside [maxHeight].
Widget _capUnless(bool off, double maxHeight, Widget child) => off
    ? child
    : ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: SingleChildScrollView(child: child),
      );
