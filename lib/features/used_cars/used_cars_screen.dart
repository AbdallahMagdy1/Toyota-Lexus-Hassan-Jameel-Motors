import '../../shared/widgets/segment_style.dart';
import '../../shared/widgets/field_focus.dart';
import '../../shared/layout/text_lines.dart';
import '../../core/theme/app_palette.dart';
import 'dart:async' show unawaited;
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import '../../core/theme/theme_factory.dart'
    show hairlineOf, kAppFontFamily;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../../shared/widgets/form_draft_scope.dart';
import '../../shared/widgets/upload_progress.dart';
import '../../shared/widgets/car_image_fallback.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/di/injector.dart';
import '../../core/network/api_client.dart';
import '../../core/network/load_failure.dart';
import '../../core/platform/haptics.dart';
import '../../core/utils/bidi.dart' show formatSaudiPhone;
import '../../core/utils/digits.dart' show latinDigits;
import '../../core/utils/motion.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/navigation/sheet_routes.dart'
    show SheetHandle, showAppModalSheet;
import '../../shared/layout/fold_layout.dart' show isFoldOpen;
import '../../shared/widgets/back_header.dart';
import '../../shared/widgets/app_states.dart';
import '../../shared/motion/stagger_in.dart';
import '../auth/bloc/auth_bloc.dart';
import '../home/presentation/widgets/home_bits.dart';
import '../settings/bloc/locale_cubit.dart';
import '../settings/bloc/theme_cubit.dart';
import 'used_cars_models.dart';
import 'used_cars_repository.dart';
import '../../shared/widgets/ltr_input.dart';
import '../../shared/widgets/whatsapp_glyph.dart';
import '../../shared/widgets/copyable_value.dart';
import '../../shared/widgets/app_media.dart';
import '../../core/format/app_dates.dart';
import '../../core/design/tokens.dart';
import '../../shared/contact/contact_links.dart';
import '../../shared/icons/hj_icons.dart';

/// سيارات مستعملة موثوقة — the website's /used-cars cycle, mobile-native:
/// approved listings grid → full detail sheet (gallery, specs, features,
/// the full inspection, WhatsApp) + the "اعرض سيارتك" submission wizard.
final class UsedCarsScreen extends StatefulWidget {
  const UsedCarsScreen({super.key, this.initialGuid});

  /// Deep-link to a SPECIFIC used car (its GUID) — opens that car's sheet.
  final String? initialGuid;

  @override
  State<UsedCarsScreen> createState() => _UsedCarsScreenState();
}

final class _UsedCarsScreenState extends State<UsedCarsScreen> {
  late Future<List<UsedCarItem>> _future;
  late String _lastBrand;
  UsedCarFilter _filter = UsedCarFilter.all;

  /// Website behavior: the active brand theme scopes the feed.
  String get _brand => sl<ThemeCubit>().state.brandKey;

  /// Throws [LoadFailure] on a failed fetch → error state with retry.
  Future<List<UsedCarItem>> _load() =>
      UsedCarsRepository(sl<ApiClient>()).list(brand: _brand);

  @override
  void initState() {
    super.initState();
    _lastBrand = _brand;
    _future = _load();
    // Deep-link: open the specific used-car sheet (fetches by GUID itself).
    final guid = widget.initialGuid;
    if (guid != null && guid.isNotEmpty) {
      final lang = sl<LocaleCubit>().state.languageCode;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showUsedCarDetail(context, guid, lang);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = sl<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;
    // Refetch when the brand switch flips while this screen is open.
    if (_brand != _lastBrand) {
      _lastBrand = _brand;
      _future = _load();
    }

    return Column(
      children: [
        SafeArea(bottom: false, child: BackHeader(title: t.ucTitle)),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              setState(() => _future = _load());
              // A failed refresh lands in the error state, not a throw.
              await _future.then<void>((_) {}, onError: (Object _) {});
            },
            child: FutureBuilder<List<UsedCarItem>>(
              future: _future,
              builder: (context, snap) {
                final all = snap.data ?? const <UsedCarItem>[];
                final filters = availableUsedCarFilters(all);
                final active = filters.contains(_filter)
                    ? _filter
                    : UsedCarFilter.all;
                final cars = applyUsedCarFilter(all, active);
                // "اعرض سيارتك" — secondary action after the list, so the
                // board's order (subtitle → pills → cards) stays intact.
                final sellCta = OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () => showSellCarWizard(context),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(t.ucSellCta),
                );
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    context.rs(16),
                    context.rs(4),
                    context.rs(16),
                    MediaQuery.paddingOf(context).bottom + context.rs(24),
                  ),
                  children: [
                    Text(
                      t.ucSubtitle,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.label),
                        height: 1.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    SizedBox(height: context.rs(12)),
                    // Mockup (UsedCars board): filter pills above the list.
                    // A pill only shows when the feed carries its field.
                    if (filters.length > 1) ...[
                      UsedCarFilterChips(
                        filters: filters,
                        selected: active,
                        onSelected: (f) => setState(() => _filter = f),
                      ),
                      SizedBox(height: context.rs(16)),
                    ],
                    if (snap.connectionState != ConnectionState.done)
                      const SkeletonGrid(itemCount: 4, aspectRatio: 0.74)
                    else if (snap.hasError)
                      // «تعذّر التحميل» + retry — never «لا توجد سيارات»
                      // when the request itself failed.
                      AppErrorState(
                        title: t.ucLoadFailed,
                        retryLabel: t.stateRetry,
                        onRetry: () => setState(() => _future = _load()),
                        compact: true,
                      )
                    else if (cars.isEmpty)
                      AppEmptyState(
                        icon: const Icon(Icons.search_off_rounded),
                        title: all.isEmpty ? t.ucEmpty : t.ucFilterNoMatch,
                        // Nothing listed: offer to list one; a filter
                        // with no match: back to every car.
                        actionLabel: all.isEmpty ? t.ucSellCta : t.stateShowAll,
                        onAction: all.isEmpty
                            ? () => showSellCarWizard(context)
                            : () => setState(() => _filter = UsedCarFilter.all),
                        compact: true,
                      )
                    else
                      // Mockup: one wide card per car (two on wide panes).
                      // Natural card heights — no fixed aspect box around text.
                      // Another filter staggers its cards in again.
                      StaggerScope(
                        key: ValueKey(active),
                        child: LayoutBuilder(
                        builder: (context, box) {
                          final cols = box.maxWidth >= 720 ? 2 : 1;
                          Widget card(int i) {
                            final Widget c = UsedCarCard(
                              car: cars[i],
                              onTap: () => _showUsedCarDetail(
                                context,
                                cars[i].guid,
                                lang,
                              ),
                            );
                            // Staggered entrance (fadeIn + slideY .2,
                            // 80 ms apart; none under Reduce Motion).
                            return c.staggerIn(i);
                          }

                          return Column(
                            children: [
                              for (
                                var r = 0;
                                r < (cars.length + cols - 1) ~/ cols;
                                r++
                              )
                                Padding(
                                  padding: EdgeInsets.only(
                                    bottom: context.rs(18),
                                  ),
                                  child: cols == 1
                                      ? card(r)
                                      : IntrinsicHeight(
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              for (
                                                var k = 0;
                                                k < cols;
                                                k++
                                              ) ...[
                                                if (k > 0)
                                                  SizedBox(
                                                    width: context.rs(12),
                                                  ),
                                                Expanded(
                                                  child:
                                                      r * cols + k < cars.length
                                                      ? card(r * cols + k)
                                                      : const SizedBox.shrink(),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                ),
                            ],
                          );
                        },
                      ),
                      ),
                    SizedBox(height: context.rs(4)),
                    sellCta,
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/* ─────────────────────────── Filters ─────────────────────────── */

/// The UsedCars board's filter pills. Each filters client-side on a real
/// field of [UsedCarItem].
enum UsedCarFilter { all, inspected, under80k, year2022 }

/// Filters whose field is present in [cars] (`all` always first). A pill is
/// hidden when no car carries its field, so it can never only empty the list.
List<UsedCarFilter> availableUsedCarFilters(List<UsedCarItem> cars) => [
  UsedCarFilter.all,
  if (cars.any((c) => c.hjInspected)) UsedCarFilter.inspected,
  if (cars.any((c) => c.mileage != null)) UsedCarFilter.under80k,
  if (cars.any((c) => c.carYear != null)) UsedCarFilter.year2022,
];

List<UsedCarItem> applyUsedCarFilter(List<UsedCarItem> cars, UsedCarFilter f) =>
    switch (f) {
      UsedCarFilter.all => cars,
      UsedCarFilter.inspected => [
        for (final c in cars)
          if (c.hjInspected) c,
      ],
      UsedCarFilter.under80k => [
        for (final c in cars)
          if (c.mileage != null && c.mileage! < 80000) c,
      ],
      UsedCarFilter.year2022 => [
        for (final c in cars)
          if (c.carYear != null && c.carYear! >= 2022) c,
      ],
    };

/// Horizontally scrolling pill row; the selected pill is filled (ink on
/// surface) and also announced as selected, so state is not color-only.
final class UsedCarFilterChips extends StatelessWidget {
  const UsedCarFilterChips({
    super.key,
    required this.filters,
    required this.selected,
    required this.onSelected,
  });

  final List<UsedCarFilter> filters;
  final UsedCarFilter selected;
  final ValueChanged<UsedCarFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    String label(UsedCarFilter f) => switch (f) {
      UsedCarFilter.all => t.ucFilterAll,
      UsedCarFilter.inspected => t.ucFilterInspected,
      UsedCarFilter.under80k => t.ucFilterUnder80k,
      UsedCarFilter.year2022 => t.ucFilter2022,
    };
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          for (final (i, f) in filters.indexed) ...[
            if (i > 0) SizedBox(width: context.rs(8)),
            // The shared choice chip (raised pill + check + bold).
            SegmentOption(
              label: label(f),
              selected: f == selected,
              onTrack: false,
              radius: Corners.pill,
              hPadding: context.rs(16),
              onTap: () => onSelected(f),
            ),
          ],
        ],
      ),
    );
  }
}

/// «كامري GLE 2022» — the board drops the brand (the feed is brand-scoped).
String usedCarHeadline(String? carName, String? modelName, int? year) => [
  carName,
  modelName,
  if (year != null) '$year',
].where((s) => (s ?? '').trim().isNotEmpty).join(' ');

/// UsedCars board card: the car on a grey stage, then name + price on one
/// line, mileage below and the inspected check line.
final class UsedCarCard extends StatelessWidget {
  const UsedCarCard({super.key, required this.car, this.onTap});

  final UsedCarItem car;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final headline = usedCarHeadline(car.carName, car.modelName, car.carYear);
    return HomeCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: AspectRatio(
              aspectRatio: 358 / 145,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: photoStageGradient(context),
                ),
                child: AppMedia(kind: MediaKind.carPhoto, url: car.coverImage, decodeWidth: 480),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              context.rs(16),
              context.rs(9),
              context.rs(16),
              context.rs(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        headline.isEmpty ? car.title() : headline,
                        maxLines: context.lines(2),
                        overflow: context.clip,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.bodyLarge),
                          fontWeight: FontWeight.w700,
                          height: 1.6,
                        ),
                      ),
                    ),
                    SizedBox(width: context.rs(10)),
                    if ((car.price ?? 0) > 0)
                      PriceText(
                        price: car.price,
                        currency: t.currency,
                        contactForPrice: t.ucPriceOnContact,
                        fontSize: context.rf(TypeScale.label),
                      )
                    else
                      Flexible(
                        child: Text(
                          t.ucPriceOnContact,
                          textAlign: TextAlign.end,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
                if (car.mileage != null) ...[
                  SizedBox(height: context.rs(4)),
                  Text(
                    '${formatPrice(car.mileage!.toDouble())} ${t.ucKm}',
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.small),
                      height: 1.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (car.hjInspected) ...[
                  SizedBox(height: context.rs(8)),
                  Row(
                    children: [
                      Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: scheme.onSurface,
                      ),
                      SizedBox(width: context.rs(6)),
                      Flexible(
                        child: Text(
                          t.ucInspectedAt,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/* ─────────────────────────── Sheet chrome ─────────────────────────── */

/// Board sheet header: start-aligned bold title (optional sub-line) and a
/// round grey close button at the end.
final class UsedSheetHeader extends StatelessWidget {
  const UsedSheetHeader({super.key, required this.title, this.subtitle});

  final String title;
  final Widget? subtitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        context.rs(20),
        context.rs(9),
        context.rs(20),
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  header: true,
                  container: true,
                  // r31 #40: the sheet title wraps, never «…».
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.title),
                      height: 1.45,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                ?subtitle,
              ],
            ),
          ),
          SizedBox(width: context.rs(12)),
          IconButton(
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            onPressed: () => Navigator.of(context).maybePop(),
            style: IconButton.styleFrom(
              backgroundColor: scheme.surfaceContainerHighest,
              foregroundColor: scheme.onSurface,
              fixedSize: const Size(44, 44),
              minimumSize: const Size(44, 44),
            ),
            icon: const Icon(Icons.close_rounded, size: 22),
          ),
        ],
      ),
    );
  }
}

/// Sticky bottom bar of the board sheets: hairline on top, buttons, and an
/// optional muted note below.
final class _SheetBottomBar extends StatelessWidget {
  const _SheetBottomBar({required this.child, this.note, this.divider = true});

  final Widget child;
  final String? note;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bottom = math.max(MediaQuery.paddingOf(context).bottom, 34.0);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        // Dark: the board's --line rule (Dark_Sell1).
        border: divider
            ? Border(top: BorderSide(color: hairlineOf(scheme)))
            : null,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          context.rs(20),
          context.rs(13),
          context.rs(20),
          bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            child,
            if (note != null) ...[
              SizedBox(height: context.rs(8)),
              Text(
                note!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.small),
                  height: 1.5,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

ButtonStyle _bigFilled(BuildContext context) => FilledButton.styleFrom(
  minimumSize: const Size.fromHeight(52),
  shape: RoundedRectangleBorder(borderRadius: Corners.media),
  textStyle: TextStyle(
    fontFamily: kAppFontFamily,
    fontSize: context.rf(TypeScale.title),
    fontWeight: FontWeight.w700,
  ),
);

ButtonStyle _bigOutlined(BuildContext context) => OutlinedButton.styleFrom(
  minimumSize: const Size(64, 52),
  foregroundColor: Theme.of(context).colorScheme.onSurface,
  side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
  shape: RoundedRectangleBorder(borderRadius: Corners.media),
  textStyle: TextStyle(
    fontFamily: kAppFontFamily,
    fontSize: context.rf(TypeScale.title),
    fontWeight: FontWeight.w700,
  ),
);

/* ─────────────────────────── Detail sheet ─────────────────────────── */

void _showUsedCarDetail(BuildContext context, String guid, String lang) {
  showModalBottomSheet<void>(
    context: context,
    // Root navigator so the sheet covers the shell's bottom-nav overlay.
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    // Unfolded fold: full width like every app sheet (no centred column).
    constraints: isFoldOpen(context) ? const BoxConstraints() : null,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.93,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (context, scroll) =>
          UsedCarDetailLoader(guid: guid, lang: lang, scroll: scroll),
    ),
  );
}

/// Loads one used car (card tap or deep link) and resolves loading /
/// not-found / failed-with-retry / content in one place.
final class UsedCarDetailLoader extends StatefulWidget {
  const UsedCarDetailLoader({
    super.key,
    required this.guid,
    required this.lang,
    this.scroll,
    this.load,
  });

  final String guid;
  final String lang;
  final ScrollController? scroll;

  /// Defaults to [UsedCarsRepository.detail]; tests pass a fake.
  final Future<UsedCarDetail> Function(String guid)? load;

  @override
  State<UsedCarDetailLoader> createState() => _UsedCarDetailLoaderState();
}

final class _UsedCarDetailLoaderState extends State<UsedCarDetailLoader> {
  late Future<UsedCarDetail> _future;

  Future<UsedCarDetail> _fetch() => (widget.load ??
      UsedCarsRepository(sl<ApiClient>()).detail)(widget.guid);

  @override
  void initState() {
    super.initState();
    _future = _fetch()..ignore();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return FutureBuilder<UsedCarDetail>(
      future: _future,
      builder: (context, snap) {
        final d = snap.data;
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (d == null) {
          final err = snap.error;
          final gone =
              err is LoadFailure && err.kind == LoadFailureKind.notFound;
          // A deep link to a sold / unlisted car says so instead of an
          // endless "tap to retry"; a network drop offers the retry.
          return gone
              ? AppEmptyState(
                  icon: const Icon(Icons.search_off_rounded),
                  title: t.ucCarNotFound,
                )
              : AppErrorState(
                  title: t.ucDetailLoadFailed,
                  retryLabel: t.stateRetry,
                  onRetry: () => setState(() {
                    _future = _fetch()..ignore();
                  }),
                );
        }
        return UsedCarDetailView(
          detail: d,
          lang: widget.lang,
          scroll: widget.scroll,
          onWhatsapp: (phone) => _whatsapp(phone, d),
        );
      },
    );
  }

  /// The seller's chat, prefilled with the listing (title · year · price)
  /// so the seller knows which car without asking.
  void _whatsapp(String phone, UsedCarDetail d) {
    final t = AppLocalizations.of(context);
    final title = usedCarWhatsAppTitle(d, widget.lang);
    openWhatsApp(
      context,
      phone,
      text: title == null ? null : t.waUsedCarAbout(title),
    );
  }
}

/// «Toyota Camry GLE 2021 · 85,000 ريال»: the listing as the seller's
/// WhatsApp prefill names it (plain text — a chat can't show the riyal
/// glyph). Null when the listing has no name.
@visibleForTesting
String? usedCarWhatsAppTitle(UsedCarDetail d, String lang) {
  final name = [
    d.title(),
    if (d.carYear != null) '${d.carYear}',
  ].where((s) => s.trim().isNotEmpty).join(' ');
  if (name.isEmpty) return null;
  final price = (d.price ?? 0) > 0
      ? '${formatPrice(d.price!)} ${lang == 'ar' ? 'ريال' : 'SAR'}'
      : null;
  return waTopic([name, price]);
}

/// UsedCarDetail board: header (title ↔ car + price once scrolled), gallery
/// card with badge + counter, title/price, 4-up spec tiles, car info,
/// seller notes, features tabs, inspection, sticky WhatsApp CTA.
final class UsedCarDetailView extends StatefulWidget {
  const UsedCarDetailView({
    super.key,
    required this.detail,
    required this.lang,
    this.scroll,
    this.onWhatsapp,
  });

  final UsedCarDetail detail;
  final String lang;
  final ScrollController? scroll;
  final ValueChanged<String>? onWhatsapp;

  @override
  State<UsedCarDetailView> createState() => _UsedCarDetailViewState();
}

final class _UsedCarDetailViewState extends State<UsedCarDetailView> {
  int _img = 0;
  int _feat = 0;
  int? _openCat;
  bool _collapsed = false;
  ScrollController? _own;

  ScrollController get _scroll =>
      widget.scroll ?? (_own ??= ScrollController());

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  void _onScroll() {
    // Once the title block has scrolled away the header carries the car.
    final c = _scroll.hasClients && _scroll.offset > 300;
    if (c != _collapsed) setState(() => _collapsed = c);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final d = widget.detail;
    final lang = widget.lang;
    final tile = scheme.surfaceContainerHighest;
    final headline = usedCarHeadline(d.carName, d.modelName, d.carYear);
    final name = headline.isEmpty ? d.title() : headline;
    final hasPrice = (d.price ?? 0) > 0;

    TextStyle muted(double fs) => TextStyle(
      fontSize: context.rf(fs),
      height: 1.5,
      color: scheme.onSurfaceVariant,
    );
    TextStyle bold(double fs) => TextStyle(
      fontSize: context.rf(fs),
      height: 1.5,
      fontWeight: FontWeight.w700,
    );
    Widget sectionTitle(String s) => Padding(
      padding: EdgeInsets.only(bottom: context.rs(14)),
      child: Semantics(
        header: true,
        container: true,
        child: Text(s, style: bold(17)),
      ),
    );

    final specs = <(String, String?)>[
      (t.ucYear, d.carYear?.toString()),
      (
        t.ucMileage,
        d.mileage == null
            ? null
            : '${formatPrice(d.mileage!.toDouble())} ${t.ucKm}',
      ),
      (t.ucFuel, d.fuelType),
      (t.ucGearbox, d.gearbox),
      (t.ucDrive, d.driveType),
      (t.ucCondition, d.condition),
      (t.ucSeats, d.seats?.toString()),
      (t.ucDoors, d.doors?.toString()),
    ].where((s) => (s.$2 ?? '').trim().isNotEmpty).toList();

    final info = <(String, String)>[
      for (final (label, value) in <(String, String?)>[
        (t.ucExtColor, d.exteriorColor),
        (t.ucIntColor, d.interiorColor),
        (t.ucOrigin, d.origin),
        (t.ucLicenseDuration, d.licenseDuration),
      ])
        if ((value ?? '').trim().isNotEmpty) (label, value!.trim()),
    ];

    final featureGroups = <(String, List<UsedCarFeature>)>[
      (t.ucSafety, d.featuresSafety),
      (t.ucComfort, d.featuresComfort),
      (t.ucTech, d.featuresTech),
      (t.ucExterior, d.featuresExterior),
    ].where((g) => g.$2.isNotEmpty).toList();
    final feat = _feat < featureGroups.length ? _feat : 0;

    final price = hasPrice
        ? PriceText(
            price: d.price,
            currency: t.currency,
            contactForPrice: t.ucPriceOnContact,
            fontSize: context.rf(24),
          )
        // Same line box as the 24px price so the tiles below don't move.
        : Text(
            t.ucPriceOnContact,
            style: bold(
              17,
            ).copyWith(height: 1.9, color: scheme.onSurfaceVariant),
          );

    final collapsedSub = Text.rich(
      TextSpan(
        children: [
          if (hasPrice) ...[
            riyalSpan(fontSize: context.rf(TypeScale.small), color: scheme.onSurfaceVariant),
            TextSpan(text: formatPrice(d.price!)),
          ] else
            TextSpan(text: t.ucPriceOnContact),
          if (d.hjInspected) TextSpan(text: ' · ${t.ucInspectedShort}'),
        ],
      ),
      style: muted(12),
    );

    return Column(
      children: [
        const SheetHandle(),
        UsedSheetHeader(
          title: _collapsed ? name : t.ucDetailTitle,
          subtitle: _collapsed ? collapsedSub : null,
        ),
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: EdgeInsets.fromLTRB(
              context.rs(20),
              context.rs(10),
              context.rs(20),
              context.rs(24),
            ),
            children: [
              // ── Gallery card ──
              ClipRRect(
                borderRadius: Corners.card,
                child: SizedBox(
                  height: context.rs(228),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: photoStageGradient(context),
                        ),
                        // Board UsedCarDetail: the stand-in sedan spans ~70 %
                        // of the stage, low on its floor.
                        child: d.images.isEmpty
                            ? Padding(
                                padding: EdgeInsets.fromLTRB(
                                  context.rs(50),
                                  context.rs(44),
                                  context.rs(50),
                                  context.rs(30),
                                ),
                                child: const CarImageFallback(stage: false),
                              )
                            : PageView(
                                onPageChanged: (i) => setState(() => _img = i),
                                children: [
                                  for (final u in d.images)
                                    AppMedia(kind: MediaKind.carGallery, url: u, decodeWidth: 480),
                                ],
                              ),
                      ),
                      if (d.hjInspected)
                        PositionedDirectional(
                          top: 12,
                          start: 12,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: context.rs(10),
                              vertical: context.rs(6),
                            ),
                            // Board UsedCarDetail (light and dark): a white pill
                            // with dark ink over the photo stage.
                            decoration: BoxDecoration(
                              color: MediaInk.onMedia,
                              borderRadius: Corners.pill,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const HjGlyphIcon(
                                  HjGlyph.shieldCheck,
                                  size: 14,
                                  color: MediaInk.panelLow,
                                ),
                                SizedBox(width: context.rs(6)),
                                Text(
                                  t.ucInspected,
                                  style: bold(
                                    12,
                                  ).copyWith(color: MediaInk.panelLow),
                                ),
                              ],
                            ),
                          ),
                        ),
                      // Large text: the counter moves to the photo's foot,
                      // clear of the «مفحوصة» chip.
                      if (d.images.length > 1)
                        PositionedDirectional(
                          top: context.largeText ? null : 12,
                          bottom: context.largeText ? 12 : null,
                          end: 12,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: context.rs(10),
                              vertical: context.rs(4),
                            ),
                            decoration: BoxDecoration(
                              color: MediaInk.scrim.withValues(alpha: 0.55),
                              borderRadius: Corners.pill,
                            ),
                            child: Text(
                              '${_img + 1} / ${d.images.length}',
                              textDirection: TextDirection.ltr,
                              style: bold(12).copyWith(color: MediaInk.onMedia),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (d.images.length > 1)
                Padding(
                  padding: EdgeInsets.only(top: context.rs(12)),
                  child: ExcludeSemantics(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < d.images.length; i++)
                          AnimatedContainer(
                            duration: context.motion(200.ms),
                            width: i == _img ? 16 : 6,
                            height: 6,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              color: i == _img
                                  ? scheme.onSurface
                                  : scheme.onSurface.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              SizedBox(height: context.rs(10)),
              Text(name, style: bold(22).copyWith(height: 1.35)),
              Align(alignment: AlignmentDirectional.centerStart, child: price),
              SizedBox(height: context.rs(14)),

              // ── Spec tiles: 4 per row (the board's grid) ──
              if (specs.isNotEmpty)
                LayoutBuilder(
                  builder: (context, box) {
                    final gap = context.rs(8);
                    // Large text: two tiles per row so values never break
                    // mid-word.
                    final per =
                        MediaQuery.textScalerOf(context).scale(10) > 12.5
                        ? 2
                        : 4;
                    final w = (box.maxWidth - gap * (per - 1)) / per;
                    Widget tileOf((String, String?) sp) => Semantics(
                      container: true,
                      child: Container(
                        width: w,
                        padding: EdgeInsetsDirectional.fromSTEB(
                          context.rs(6),
                          context.rs(9),
                          context.rs(6),
                          context.rs(10),
                        ),
                        decoration: BoxDecoration(
                          color: tile,
                          borderRadius: Corners.media,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(sp.$1, style: muted(12)),
                            SizedBox(height: context.rs(2)),
                            Text(sp.$2!, style: bold(13)),
                          ],
                        ),
                      ),
                    );
                    return Column(
                      children: [
                        for (var r = 0; r < specs.length; r += per) ...[
                          if (r > 0) SizedBox(height: gap),
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (var k = r; k < r + per; k++) ...[
                                  if (k > r) SizedBox(width: gap),
                                  k < specs.length
                                      ? tileOf(specs[k])
                                      : SizedBox(width: w),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              SizedBox(height: context.rs(16)),

              // ── معلومات السيارة ──
              if (info.isNotEmpty) ...[
                sectionTitle(t.ucCarInfo),
                Container(
                  decoration: BoxDecoration(
                    color: tile,
                    borderRadius: Corners.card,
                  ),
                  child: Column(
                    children: [
                      for (final (i, (label, value)) in info.indexed) ...[
                        if (i > 0)
                          Divider(
                            height: 1,
                            indent: context.rs(16),
                            endIndent: context.rs(16),
                            color: scheme.onSurface.withValues(alpha: 0.08),
                          ),
                        Semantics(
                          container: true,
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: context.rs(16),
                              vertical: context.rs(14),
                            ),
                            child: Row(
                              children: [
                                Text(label, style: muted(13)),
                                SizedBox(width: context.rs(12)),
                                Expanded(
                                  child: Text(
                                    value,
                                    textAlign: TextAlign.end,
                                    style: bold(13),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              if ((d.notes ?? '').trim().isNotEmpty) ...[
                SizedBox(height: context.rs(12)),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${t.ucSellerNotes} ',
                        style: bold(13).copyWith(height: 1.8),
                      ),
                      TextSpan(text: d.notes!.trim()),
                    ],
                  ),
                  style: muted(13).copyWith(height: 1.8),
                ),
              ],

              // ── التجهيزات: tabs over a check list ──
              if (featureGroups.isNotEmpty) ...[
                SizedBox(height: context.rs(20)),
                sectionTitle(t.ucFeatures),
                _PillTabs(
                  labels: [for (final g in featureGroups) g.$1],
                  selected: feat,
                  onSelected: (i) => setState(() => _feat = i),
                ),
                SizedBox(height: context.rs(12)),
                for (final f in featureGroups[feat].$2)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: context.rs(7)),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_rounded,
                          size: IconSizes.s,
                          color: scheme.onSurface,
                        ),
                        SizedBox(width: context.rs(10)),
                        Expanded(
                          child: Text(
                            f.name(lang),
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.label),
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],

              // ── فحص السيارة الشامل ──
              if (d.inspection.isNotEmpty) ...[
                SizedBox(height: context.rs(18)),
                Container(
                  padding: EdgeInsets.all(context.rs(16)),
                  decoration: BoxDecoration(
                    color: tile,
                    borderRadius: Corners.card,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          HjGlyphIcon(
                            HjGlyph.shieldCheck,
                            size: 18,
                            color: scheme.primary,
                          ),
                          SizedBox(width: context.rs(8)),
                          Expanded(
                            child: Semantics(
                              header: true,
                              container: true,
                              child: Text(t.ucInspectionTitle, style: bold(15)),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: context.rs(4)),
                      Semantics(
                        container: true,
                        child: Text(t.ucInspectionSub, style: muted(12)),
                      ),
                      SizedBox(height: context.rs(6)),
                      for (final (i, c) in d.inspection.indexed) ...[
                        Semantics(
                          button: c.items.isNotEmpty,
                          expanded: c.items.isEmpty ? null : _openCat == i,
                          child: InkWell(
                            onTap: c.items.isEmpty
                                ? null
                                : () => setState(
                                    () => _openCat = _openCat == i ? null : i,
                                  ),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 44),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      c.name(lang),
                                      style: TextStyle(
                                        fontSize: context.rf(TypeScale.label),
                                        height: 1.5,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    c.badCount == 0
                                        ? Icons.check_circle_outline_rounded
                                        : Icons.error_outline_rounded,
                                    size: IconSizes.s,
                                    color: c.badCount == 0
                                        ? scheme.onSurface
                                        : scheme.error,
                                  ),
                                  SizedBox(width: context.rs(6)),
                                  Text(
                                    c.badCount == 0
                                        ? t.ucInspOk
                                        : t.ucInspIssues(c.badCount),
                                    style: bold(13).copyWith(
                                      color: c.badCount == 0
                                          ? scheme.onSurface
                                          : scheme.error,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (_openCat == i)
                          for (final item in c.items)
                            Padding(
                              padding: EdgeInsetsDirectional.only(
                                start: context.rs(8),
                                bottom: context.rs(8),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    item.ok
                                        ? Icons.check_rounded
                                        : Icons.close_rounded,
                                    size: 14,
                                    color: item.ok
                                        ? scheme.onSurfaceVariant
                                        : scheme.error,
                                  ),
                                  SizedBox(width: context.rs(8)),
                                  Expanded(
                                    child: Text(
                                      [
                                        item.name(lang),
                                        if ((item.note ?? '').trim().isNotEmpty)
                                          '(${item.note})',
                                      ].join(' '),
                                      style: muted(12),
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
            ],
          ),
        ),
        // ── Sticky WhatsApp CTA ──
        if ((d.ownerPhone ?? '').isNotEmpty)
          _SheetBottomBar(
            note: t.ucContactNote,
            // Large text: the label alone (the glyph's room keeps it on one
            // line); the board's WhatsApp glyph below that.
            child: context.largeText
                ? FilledButton(
                    style: _bigFilled(context),
                    onPressed: () => widget.onWhatsapp?.call(d.ownerPhone!),
                    child: ButtonText(t.ucWhatsapp),
                  )
                : FilledButton.icon(
                    style: _bigFilled(context),
                    onPressed: () => widget.onWhatsapp?.call(d.ownerPhone!),
                    // UsedCarDetail board: the WhatsApp glyph.
                    icon: const WhatsAppGlyph(size: 20),
                    label: ButtonText(t.ucWhatsapp),
                  ),
          ),
      ],
    );
  }
}

/// The board's pill tabs (filter pills / features tabs): ink fill when
/// selected, surface + hairline otherwise; selection is also announced.
final class _PillTabs extends StatelessWidget {
  const _PillTabs({
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          for (final (i, l) in labels.indexed) ...[
            if (i > 0) SizedBox(width: context.rs(8)),
            Semantics(
              button: true,
              selected: i == selected,
              child: Material(
                color: i == selected ? scheme.onSurface : scheme.surface,
                shape: StadiumBorder(
                  side: BorderSide(
                    color: i == selected
                        ? scheme.onSurface
                        : scheme.outlineVariant,
                  ),
                ),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () => onSelected(i),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: context.rs(16),
                        vertical: context.rs(10),
                      ),
                      child: Center(
                        widthFactor: 1,
                        child: Text(
                          l,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.body),
                            fontWeight: i == selected
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: i == selected
                                ? scheme.surface
                                : scheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/* ─────────────────────── "اعرض سيارتك" wizard ─────────────────────── */

void showSellCarWizard(BuildContext context) {
  showAppModalSheet<void>(
    context,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (_) => const SellCarWizard(),
  );
}

/// Sell1–Sell6 + SellSent boards: six steps under a segmented progress bar,
/// labels above fields, Next/Back pinned at the bottom.
final class SellCarWizard extends StatefulWidget {
  const SellCarWizard({super.key, this.initialStep = 0});

  /// Previews/tests open a later step directly.
  @visibleForTesting
  final int initialStep;

  @override
  State<SellCarWizard> createState() => _SellCarWizardState();
}

final class _SellCarWizardState extends State<SellCarWizard> {
  late int _step = widget.initialStep.clamp(0, 5);
  bool _busy = false;
  bool _done = false;
  bool _error = false;
  bool _reqInspection = true;
  String? _reference;

  /// The photos' upload while it runs (backlog #69), else null.
  UploadProgress? _upload;

  /// Steps whose Next was pressed with a required field empty: their
  /// required fields show the red error + message.
  final Set<int> _tried = {};

  final _fields = <String, TextEditingController>{};
  final List<XFile> _photos = [];

  TextEditingController _c(String key) => _fields.putIfAbsent(
    key,
    // Sell2: «48,000» / «92,500» however the value arrives; the request
    // gets the bare number ([_digits]).
    () => _grouped.contains(key)
        ? GroupedDigitsController.thousands()
        : TextEditingController(),
  );

  /// Fields shown with thousands separators (Sell2 board).
  static const _grouped = {'mileage', 'price'};

  /// [key]'s text without the separators a grouped field adds.
  String _digits(String key) =>
      latinDigits(_c(key).text).replaceAll(',', '').trim();

  static const _required = <int, List<String>>{
    0: ['ownerName', 'ownerPhone'],
    1: ['carName', 'carYear'],
  };

  @override
  void initState() {
    super.initState();
    final user = sl<AuthBloc>().state.user;
    final lang = sl<LocaleCubit>().state.languageCode;
    _c('ownerName').text = user?.displayName(lang) ?? '';
    // «+966 55 123 4567» with a muted +966 (Sell1 board); the request
    // still gets the number in the shape the profile returned.
    _fields['ownerPhone'] = SaudiPhoneController(user?.phone);
    _c('ownerEmail').text = user?.email ?? '';
  }

  @override
  void dispose() {
    _upload?.cancel();
    _upload?.dispose();
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  bool _stepValidFor(int step) => (_required[step] ?? const <String>[]).every(
    (k) => _c(k).text.trim().isNotEmpty,
  );

  void _next() {
    if (!_stepValidFor(_step)) {
      Haptics.error();
      setState(() => _tried.add(_step));
      return;
    }
    setState(() => _step++);
  }

  Future<void> _pickPhotos() async {
    final picked = await ImagePicker().pickMultiImage(
      imageQuality: 70,
      maxWidth: 1600,
    );
    if (picked.isEmpty || !mounted) return;
    setState(() => _photos.addAll(picked));
  }

  Future<void> _pickExpiry() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(_c('licenseExpiry').text.trim()) ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 15),
    );
    if (picked == null || !mounted) return;
    String two(int v) => v.toString().padLeft(2, '0');
    setState(
      () => _c('licenseExpiry').text =
          '${picked.year}-${two(picked.month)}-${two(picked.day)}',
    );
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = false;
    });
    String? s(String key) {
      final c = _c(key);
      final v = c is SaudiPhoneController ? c.payload : c.text.trim();
      return v.isEmpty ? null : v;
    }

    int? n(String key) => int.tryParse(_digits(key));

    final images = <Map<String, dynamic>>[];
    for (final (i, x) in _photos.indexed) {
      final bytes = await x.readAsBytes();
      final name = x.name.isEmpty ? 'photo_$i.jpg' : x.name;
      images.add({
        'slot': 'photo_$i',
        'fileName': name,
        'type': name.contains('.') ? name.split('.').last : 'jpg',
        'base64': base64Encode(bytes),
      });
    }

    // Backlog #69: the photos travel in this one JSON body — its overall
    // progress shows above the CTA, with a cancel.
    final upload = images.isEmpty ? null : UploadProgress();
    if (!mounted) {
      upload?.dispose();
      return;
    }
    setState(() => _upload = upload);
    final (ok, _, reference) = await UsedCarsRepository(sl<ApiClient>())
        .submit({
          'ownerName': s('ownerName'),
          'ownerPhone': s('ownerPhone'),
          'ownerEmail': s('ownerEmail'),
          'brand': s('brand'),
          'bodyType': s('bodyType'),
          'carName': s('carName'),
          'modelName': s('modelName'),
          'carYear': n('carYear'),
          'fuelType': s('fuelType'),
          'condition': s('condition'),
          'driveType': s('driveType'),
          'seats': n('seats'),
          'doors': n('doors'),
          'exteriorColor': s('extColor'),
          'interiorColor': s('intColor'),
          'origin': s('origin'),
          'gearbox': s('gearbox'),
          'mileage': n('mileage'),
          'price': double.tryParse(_digits('price')),
          'chassisNumber': s('chassis'),
          'licenseNumber': s('licenseNo'),
          'licenseDuration': s('licenseDuration'),
          'licenseExpiry': s('licenseExpiry'),
          'notes': s('notes'),
          'selfInspected': false,
          'requestHjInspection': _reqInspection,
          'images': images,
          'inspection': const [],
        },
        onSendProgress: upload?.onSend,
        cancelToken: upload?.cancelToken,
      );
    final cancelled = upload?.cancelled ?? false;
    if (!mounted) return;
    _upload = null;
    upload?.dispose();
    // A cancel is the person's choice: back to the form, no error.
    if (!cancelled) ok ? Haptics.success() : Haptics.error();
    if (ok && !cancelled) unawaited(_draft.currentState?.sent());
    setState(() {
      _busy = false;
      _done = ok && !cancelled;
      _error = !ok && !cancelled;
      _reference = (reference ?? '').trim().isEmpty ? null : reference!.trim();
    });
  }

  /// r31 #34: the unsent listing's local draft (text fields only; the
  /// photos are picked again).
  final _draft = GlobalKey<FormDraftScopeState>();

  @override
  Widget build(BuildContext context) => FormDraftScope(
    key: _draft,
    form: 'sell_car',
    fields: () => Map.of(_fields),
    onRestore: (values) =>
        setState(() => values.forEach((k, v) => _c(k).text = v)),
    child: Builder(builder: _wizard),
  );

  Widget _wizard(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;

    TextStyle muted(double fs) => TextStyle(
      fontSize: context.rf(fs),
      height: 1.6,
      color: scheme.onSurfaceVariant,
    );

    if (_done) return _sent(context, t, scheme);

    final titles = [
      t.ucStepOwner,
      t.ucStepCar,
      t.ucStepSpecs,
      t.ucStepLicense,
      t.ucStepPhotos,
      t.ucStepReview,
    ];

    Widget field(
      String key,
      String label, {
      TextInputType? type,
      int lines = 1,
      bool required = false,
      Widget? suffix,
      String? helper,
      String Function(String value)? unit,
      String Function(String value)? display,
      VoidCallback? onTapDisplay,
    }) {
      final ltrKey = key == 'ownerPhone' || key == 'ownerEmail';
      final err =
          required && _tried.contains(_step) && _c(key).text.trim().isEmpty;
      // «البريد الإلكتروني (اختياري)»: the bracket part is regular weight.
      // Only the «(اختياري)» marker is regular; «رقم الهيكل (VIN)» stays
      // bold (Sell4 board).
      final at = label.indexOf(' (');
      final cut =
          at >= 0 &&
              RegExp(
                'اختياري|optional',
                caseSensitive: false,
              ).hasMatch(label.substring(at))
          ? at
          : -1;
      final main = cut < 0 ? label : label.substring(0, cut);
      final opt = cut < 0 ? '' : label.substring(cut);
      return Padding(
        padding: EdgeInsets.only(bottom: context.rs(14)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.only(bottom: context.rs(6)),
              child: Semantics(
                container: true,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: required ? '$label *' : main),
                      if (!required && opt.isNotEmpty)
                        TextSpan(
                          text: opt,
                          style: const TextStyle(fontWeight: FontWeight.w400),
                        ),
                    ],
                  ),
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.label),
                    height: 1.9,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            if (display != null)
              // Mockup Sell4: the expiry reads «12 مارس 2027»; the request
              // keeps the picker's yyyy-MM-dd value.
              // Tapped / its date picker open: focused like the text
              // fields above it (the theme's focus ring).
              FieldFocus(
                builder: (context, active, activate) => Semantics(
                button: true,
                child: InkWell(
                  onTap: onTapDisplay == null
                      ? null
                      : () {
                          activate();
                          onTapDisplay();
                        },
                  borderRadius: Corners.control,
                  child: InputDecorator(
                    isFocused: active,
                    isEmpty: _c(key).text.trim().isEmpty,
                    decoration: InputDecoration(
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: context.rs(14),
                        vertical: context.rs(14),
                      ),
                      suffixIcon: suffix,
                      errorText: err ? t.authRequiredField : null,
                    ),
                    child: Text(
                      display(_c(key).text.trim()),
                      style: TextStyle(fontSize: context.rf(TypeScale.subtitle)),
                    ),
                  ),
                ),
              ),
              )
            else
            Stack(
              children: [
            TextField(
              controller: _c(key),
              // Sell1 board: the first field (name) opens focused.
              autofocus: key == 'ownerName',
              keyboardType: type,
              // Phone / e-mail: LTR values on the start edge (Sell1).
              textDirection: ltrKey ? TextDirection.ltr : null,
              textAlign: ltrKey ? ltrValueAlign(context) : TextAlign.start,
              inputFormatters: key == 'ownerPhone'
                  ? const [SaudiPhoneFormatter()]
                  : _grouped.contains(key)
                  ? const [ThousandsFormatter()]
                  : null,
              minLines: lines > 1 ? 2 : null,
              maxLines: lines,
              onChanged: (_) => setState(() {}),
              // Sell4 board notes: 16 pt at a 1.6 line height.
              style: TextStyle(
                  fontSize: context.rf(TypeScale.subtitle), height: lines > 1 ? 1.6 : null),
              decoration: InputDecoration(
                // Board Sell1: every field on the plain surface — no hover
                // tint under a resting pointer.
                hoverColor: Colors.transparent,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: context.rs(14),
                  vertical: context.rs(14),
                ),
                suffixIcon: suffix,
                errorText: err ? t.authRequiredField : null,
                helperText: helper,
                helperMaxLines: 2,
                helperStyle: muted(12),
              ),
            ),
                // Mockup Sell4: «3 سنوات» — the unit follows the typed
                // number (the request keeps the bare number).
                if (unit != null && _c(key).text.trim().isNotEmpty)
                  Builder(
                    builder: (context) {
                      final style = TextStyle(fontSize: context.rf(TypeScale.subtitle));
                      final value = _c(key).text;
                      final tp = TextPainter(
                        text: TextSpan(text: value, style: style),
                        textDirection: Directionality.of(context),
                        textScaler: MediaQuery.textScalerOf(context),
                        maxLines: 1,
                      )..layout();
                      final w = tp.width;
                      tp.dispose();
                      return PositionedDirectional(
                        start: context.rs(14) + w,
                        // The duration field has no helper/error line,
                        // so the Stack is exactly the input box.
                        top: 0,
                        bottom: 0,
                        child: IgnorePointer(
                          child: Center(
                            child: Text(
                              ' ${unit(value.trim())}',
                              style: style,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ],
        ),
      );
    }

    Widget pair(Widget a, Widget b) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: a),
        SizedBox(width: context.rs(10)),
        Expanded(child: b),
      ],
    );

    Widget intro(String s) => Padding(
      padding: EdgeInsets.only(bottom: context.rs(14)),
      child: Semantics(container: true, child: Text(s, style: muted(13))),
    );

    final body = switch (_step) {
      0 => [
        intro(t.ucIntroOwner),
        field('ownerName', t.formFullName, required: true),
        field(
          'ownerPhone',
          t.formPhone,
          type: TextInputType.phone,
          required: true,
        ),
        field(
          'ownerEmail',
          t.formEmailOptional,
          type: TextInputType.emailAddress,
        ),
      ],
      1 => [
        pair(
          field('brand', t.ucBrand),
          field('carName', t.ucCarName, required: true),
        ),
        pair(
          field('modelName', t.ucModelName),
          field(
            'carYear',
            t.ucYear,
            type: TextInputType.number,
            required: true,
          ),
        ),
        pair(
          field('bodyType', t.ucBodyType),
          field('mileage', t.ucMileageKm, type: TextInputType.number),
        ),
        field(
          'price',
          t.ucPrice,
          type: TextInputType.number,
          helper: t.ucPriceHint,
          suffix: Padding(
            padding: const EdgeInsetsDirectional.only(end: 4),
            child: Center(
              widthFactor: 1,
              child: ExcludeSemantics(
                child: Text.rich(
                  riyalSpan(
                    fontSize: context.rf(TypeScale.body),
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
      2 => [
        pair(field('fuelType', t.ucFuel), field('gearbox', t.ucGearbox)),
        pair(field('driveType', t.ucDrive), field('condition', t.ucCondition)),
        pair(
          field('seats', t.ucSeats, type: TextInputType.number),
          field('doors', t.ucDoors, type: TextInputType.number),
        ),
        pair(field('extColor', t.ucExtColor), field('intColor', t.ucIntColor)),
        field('origin', t.ucOrigin),
      ],
      3 => [
        field('chassis', t.ucChassis),
        pair(
          field('licenseNo', t.ucLicenseNo),
          field(
            'licenseDuration',
            t.ucLicenseDuration,
            type: TextInputType.number,
            unit: (v) {
              final n = int.tryParse(latinDigits(v));
              return n == null ? '' : t.ucLicenseYearsUnit(n);
            },
          ),
        ),
        field(
          'licenseExpiry',
          t.ucLicenseExpiry,
          type: TextInputType.datetime,
          onTapDisplay: _pickExpiry,
          display: (v) {
            final d = DateTime.tryParse(v);
            if (d == null) return v;
            return formatDate(d, DatePatterns.dayMonthYear, Localizations.localeOf(context).languageCode);
          },
          suffix: IconButton(
            tooltip: t.ucPickDate,
            onPressed: _pickExpiry,
            icon: Icon(
              Icons.calendar_today_outlined,
              size: IconSizes.m,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        field('notes', t.ucNotesOptional, lines: 3),
        Material(
          color: scheme.surfaceContainerHighest,
          borderRadius: Corners.media,
          clipBehavior: Clip.antiAlias,
          // Board Sell4: a 60pt card; the switch knob rests at the
          // physical right when on (as Settings), in Arabic too.
          child: MergeSemantics(
            child: InkWell(
              onTap: () => setState(() => _reqInspection = !_reqInspection),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 60),
                child: Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    context.rs(14),
                    context.rs(8),
                    context.rs(12),
                    context.rs(8),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.ucReqInspection,
                              style: TextStyle(
                                fontSize: context.rf(TypeScale.label),
                                height: 1.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(t.ucReqInspectionSub, style: muted(12)),
                          ],
                        ),
                      ),
                      SizedBox(width: context.rs(10)),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Switch.adaptive(
                          activeTrackColor: scheme.primary,
                          // Padded: a 48-pt hit area (was shrink-wrapped).
                          value: _reqInspection,
                          onChanged: (v) =>
                              setState(() => _reqInspection = v),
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
      4 => [
        intro(t.ucIntroPhotos),
        CustomPaint(
          foregroundPainter: _DashedRRectPainter(
            color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
          ),
          child: OutlinedButton.icon(
            style: _bigOutlined(context).copyWith(
              side: const WidgetStatePropertyAll(BorderSide.none),
              minimumSize: const WidgetStatePropertyAll(Size.fromHeight(52)),
              textStyle: WidgetStatePropertyAll(
                TextStyle(
                  fontFamily: kAppFontFamily,
                  fontSize: context.rf(TypeScale.subtitle),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            onPressed: _pickPhotos,
            icon: const Icon(Icons.photo_camera_outlined, size: IconSizes.m),
            label: Text(t.ucAddPhotos),
          ),
        ),
        SizedBox(height: context.rs(14)),
        if (_photos.isNotEmpty) ...[
          LayoutBuilder(
            builder: (context, box) {
              final gap = context.rs(10);
              final w = (box.maxWidth - gap * 2) / 3;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final (i, x) in _photos.indexed)
                    SizedBox(
                      width: w,
                      height: w * 104 / 110,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ClipRRect(
                            borderRadius: Corners.media,
                            child: ColoredBox(
                              color: scheme.surfaceContainerHighest,
                              // Camera photos are 12MP+: decoded at the
                              // tile's pixel size (AppMedia decodeWidth).
                              child: AppMedia.image(
                                kind: MediaKind.photo,
                                image: kIsWeb
                                    ? mediaProvider(x.path, optimize: false)!
                                    : FileImage(File(x.path)),
                                decodeWidth: w,
                              ),
                            ),
                          ),
                          PositionedDirectional(
                            top: 0,
                            end: 0,
                            child: Semantics(
                              button: true,
                              label: t.ucRemovePhoto,
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () =>
                                    setState(() => _photos.removeAt(i)),
                                child: SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: Center(
                                    child: Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        color: MediaInk.scrim.withValues(
                                          alpha: 0.55,
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.close_rounded,
                                        size: 14,
                                        color: MediaInk.onMedia,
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
                ],
              );
            },
          ),
          SizedBox(height: context.rs(14)),
          Text(t.ucPhotosAdded(_photos.length), style: muted(12)),
        ],
      ],
      _ => [
        intro(t.ucIntroReview),
        Container(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: Corners.tile,
          ),
          child: Column(
            children: [
              for (final (i, (label, value)) in <(String, String)>[
                (t.formFullName, _c('ownerName').text.trim()),
                (t.formPhone, formatSaudiPhone(_c('ownerPhone').text)),
                (
                  t.ucCarName,
                  [
                    _c('carName').text.trim(),
                    _c('modelName').text.trim(),
                  ].where((s) => s.isNotEmpty).join(' '),
                ),
                (t.ucYear, _c('carYear').text.trim()),
                (
                  t.ucMileage,
                  int.tryParse(_digits('mileage')) == null
                      ? ''
                      : '${formatPrice(double.parse(_digits('mileage')))} ${t.ucKm}',
                ),
                (t.ucPrice.split(' (').first, _c('price').text.trim()),
                (t.ucStepPhotos, '${_photos.length}'),
                (
                  t.ucInspectionRow,
                  _reqInspection ? t.ucRequested : t.ucNotRequested,
                ),
              ].where((r) => r.$2.isNotEmpty).indexed) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent: context.rs(16),
                    endIndent: context.rs(16),
                    color: scheme.onSurface.withValues(alpha: 0.08),
                  ),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.rs(16),
                    vertical: context.rs(12),
                  ),
                  // Board Sell_Review: the label at the start, the value at
                  // the end edge — one column like every summary row (the
                  // label's unused share no longer pushes the value into a
                  // ragged middle column).
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          style: muted(13).copyWith(height: 1.5),
                        ),
                      ),
                      SizedBox(width: context.rs(12)),
                      Expanded(
                        child:
                            label == t.ucPrice.split(' (').first &&
                                double.tryParse(value) != null
                            ? Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: PriceText(
                                  price: double.parse(value),
                                  currency: t.currency,
                                  contactForPrice: t.ucPriceOnContact,
                                  fontSize: context.rf(TypeScale.label),
                                ),
                              )
                            : Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: Text(
                                  value,
                                  textDirection: label == t.formPhone
                                      ? TextDirection.ltr
                                      : null,
                                  style: TextStyle(
                                    fontSize: context.rf(TypeScale.label),
                                    height: 1.5,
                                    fontWeight: FontWeight.w700,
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
        SizedBox(height: context.rs(14)),
        if (_error)
          Padding(
            padding: EdgeInsets.only(bottom: context.rs(10)),
            child: Row(
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 18,
                  color: scheme.error,
                ),
                SizedBox(width: context.rs(8)),
                Expanded(
                  child: Text(
                    t.offersSubmitFailed,
                    style: TextStyle(
                      color: scheme.error,
                      fontSize: context.rf(TypeScale.label),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        Text(t.ucConsent, textAlign: TextAlign.center, style: muted(12)),
      ],
    };

    final insets = MediaQuery.viewInsetsOf(context).bottom;
    final screenH = MediaQuery.sizeOf(context).height;
    final h = math.min(
      screenH * 0.93,
      screenH - MediaQuery.paddingOf(context).top - insets,
    );
    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: SizedBox(
        height: h,
        child: Column(
          children: [
            const SheetHandle(),
            UsedSheetHeader(title: t.ucAddTitle),
            Padding(
              padding: EdgeInsets.fromLTRB(
                context.rs(20),
                context.rs(10),
                context.rs(20),
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Segmented 6-step progress: done + current are ink.
                  Semantics(
                    label: t.ucStepOf(_step + 1, 6, titles[_step]),
                    child: ExcludeSemantics(
                      child: Row(
                        children: [
                          for (var i = 0; i < 6; i++) ...[
                            if (i > 0) SizedBox(width: context.rs(4)),
                            Expanded(
                              child: AnimatedContainer(
                                duration: context.motion(220.ms),
                                height: 3,
                                decoration: BoxDecoration(
                                  color: i <= _step
                                      ? scheme.onSurface
                                      : scheme.onSurface.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: context.rs(9)),
                  Semantics(
                    container: true,
                    child: Text(
                      t.ucStepOf(_step + 1, 6, titles[_step]),
                      style: muted(12).copyWith(height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  context.rs(20),
                  context.rs(14),
                  context.rs(20),
                  context.rs(16),
                ),
                children: [
                  // r31 #34: «تابع من حيث توقفت» for an unsent listing.
                  DraftResumeSlot(
                    padding: EdgeInsets.only(bottom: context.rs(Space.m)),
                  ),
                  ...body,
                ],
              ),
            ),
            _SheetBottomBar(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_upload case final upload? when _busy)
                    UploadProgressBar(
                      progress: upload,
                      onCancel: () => setState(upload.cancel),
                    ),
                  // Large text: the two buttons stack, full width, so
                  // neither label wraps («إرسال الطلب»).
                  Flex(
                direction:
                    context.largeText ? Axis.vertical : Axis.horizontal,
                crossAxisAlignment: context.largeText
                    ? CrossAxisAlignment.stretch
                    : CrossAxisAlignment.center,
                children: [
                  expandedUnless(
                    context.largeText,
                    FilledButton(
                      style: _bigFilled(context),
                      onPressed: _busy
                          ? null
                          : _step < 5
                          ? _next
                          : _submit,
                      child: _busy
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                              ),
                            )
                          : ButtonText(_step < 5 ? t.mbNext : t.ucSubmit),
                    ),
                  ),
                  if (_step > 0) ...[
                    SizedBox(width: context.rs(10), height: context.rs(10)),
                    ConstrainedBox(
                      // Min board width; grows with large text instead of clipping.
                      constraints: BoxConstraints(minWidth: context.rs(112)),
                      child: OutlinedButton(
                        style: _bigOutlined(context),
                        onPressed: _busy ? null : () => setState(() => _step--),
                        child: Text(t.mbBack),
                      ),
                    ),
                  ],
                ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// SellSent board: a short sheet with the ink check, title, what happens
  /// next, and «تم».
  Widget _sent(BuildContext context, AppLocalizations t, ColorScheme scheme) {
    final car = usedCarHeadline(
      _c('carName').text.trim(),
      _c('modelName').text.trim(),
      int.tryParse(latinDigits(_c('carYear').text.trim())),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SheetHandle(),
        UsedSheetHeader(title: t.ucAddTitle),
        Padding(
          padding: EdgeInsets.fromLTRB(
            context.rs(28),
            context.rs(30),
            context.rs(28),
            context.rs(_reference == null ? 53 : 21),
          ),
          child: Column(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: scheme.onSurface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_rounded,
                  size: 30,
                  color: scheme.surface,
                ),
              ),
              SizedBox(height: context.rs(14)),
              Semantics(
                header: true,
                liveRegion: true,
                child: Text(
                  t.ucSentTitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: context.rf(24),
                    height: 1.35,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              SizedBox(height: context.rs(14)),
              Text(
                car.isEmpty ? t.ucSentBodyGeneric : t.ucSentBody(car),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.bodyLarge),
                  height: 1.7,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (_reference != null) ...[
                SizedBox(height: context.rs(14)),
                CopyableValue(
                  label: t.cpyRequestNo,
                  value: _reference!,
                  display: t.ucRefNo(_reference!),
                  showLabel: false,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    height: 1.5,
                    fontWeight: FontWeight.w400,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        _SheetBottomBar(
          divider: false,
          child: FilledButton(
            style: _bigFilled(context),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(t.commonDone),
          ),
        ),
      ],
    );
  }
}

/// Dashed rounded outline for the board's «أضف صور السيارة» drop zone.
final class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14)),
      );
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 9) {
        canvas.drawPath(m.extractPath(d, math.min(d + 5, m.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRRectPainter old) => old.color != color;
}
