import '../../../shared/layout/text_lines.dart';
import '../../../core/utils/motion.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/back_header.dart';
import '../../../shared/widgets/app_states.dart';
import '../../account/bloc/active_car_cubit.dart';
import '../../account/data/account_repository.dart';
import '../../account/domain/account_models.dart';
import '../../account/domain/order_presentation.dart';
import '../../account/presentation/garage_sheets.dart' show showAddCarSheet;
import '../../account/presentation/maintenance_booking_sheet.dart';
import '../../../shared/layout/wide_split.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../home/presentation/widgets/home_bits.dart';
import '../../offers/domain/offer_time.dart' show OfferDayBuilder;
import '../../offers/bloc/offers_cubit.dart';
import '../../offers/data/offers_repository.dart';
import '../../offers/presentation/offers_screen.dart' show OfferCard;
import '../../offers/presentation/offer_thumb.dart' show offerHeroTags;
import '../../settings/bloc/locale_cubit.dart';
import '../../settings/bloc/theme_cubit.dart';
import '../bloc/maintenance_hub_cubit.dart';
import '../data/maintenance_hub_repository.dart';
import '../domain/maintenance_hub_models.dart';
import 'maintenance_next_hero.dart';
import 'periodic_interval_widgets.dart';

export 'maintenance_next_hero.dart' show MaintenanceCarHeader, HubServiceHistory;
import '../../maintenance_packages/domain/package_models.dart'
    show ItemAction, groupKm;
import '../../account/presentation/garage_sheets.dart' show showMeterSheet;
import '../../account/presentation/pm_schedule_sheet.dart' show showPmScheduleSheet;
import '../../maintenance_packages/presentation/maintenance_packages_screen.dart';
import '../../workshop/presentation/live_tracking_screen.dart';
import '../../../shared/navigation/shell_nav.dart';
import '../../../core/design/tokens.dart';


/// خدمات الصيانة — the mobile mirror of toyotahj.com/maintenance (and its
/// /maintenance/periodic sub-page): hero + stats, the 4-step journey,
/// maintenance offers, the "why Hassan Jameel" comparison + guest feedback,
/// the periodic km schedule and the final booking CTA.
final class MaintenanceHubScreen extends StatelessWidget {
  const MaintenanceHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
            create: (_) => MaintenanceHubCubit(
                MaintenanceHubRepository(sl<ApiClient>()),
                brandKey: sl<ThemeCubit>().state.brandKey)),
        BlocProvider(
            create: (_) => OffersCubit(OffersRepository(sl<ApiClient>()))),
      ],
      child: const _HubView(),
    );
  }
}

/// Opens the existing 3-step booking sheet for the user's ACTIVE car; empty
/// garage → the add-car sheet; guests → the sheet's own manual car cascade.
Future<void> _book(BuildContext context) => openMaintenanceBooking(context);

/// Public entry (store «احجز موعد صيانة» row) — same flow as the hub's
/// own book button.
Future<void> openMaintenanceBooking(BuildContext context) async {
  final user = sl<AuthBloc>().state.user;
  if (user == null) {
    showMaintenanceBookingSheet(context);
    return;
  }
  final repo = AccountRepository(sl<ApiClient>());
  var garage =
      (await repo.cachedHomeDisk(user.userId))?.garage ?? const <GarageCar>[];
  if (garage.isEmpty) garage = await repo.garage(user.userId);
  if (!context.mounted) return;
  final car = resolveActiveCar(
      garage, sl<ThemeCubit>().state.brandKey, sl<ActiveCarCubit>().state);
  if (car != null) {
    showMaintenanceBookingSheet(context, car: car);
  } else {
    showAddCarSheet(context);
  }
}

final class _HubView extends StatefulWidget {
  const _HubView();

  @override
  State<_HubView> createState() => _HubViewState();
}

final class _HubViewState extends State<_HubView> {
  final _periodicKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    // The active car's model + mileage → model tabs for that model only
    // and the schedule opened on its next due interval.
    _home.then(_applyHome).catchError((Object _) {});
  }

  void _applyHome(HomeState? h) {
    if (!mounted) return;
    final car = h?.car;
    context.read<MaintenanceHubCubit>().applyCar(
          model: car?.modelEn ?? car?.modelAr,
          nextPmKm: h?.nextPm?.nextPmkm ?? car?.nextPmKm,
          odometer: h?.nextPm?.currentOdometer ?? car?.meterReading,
          lastServiceKm: h?.nextPm?.lastPmkm,
          carKnown: car != null,
        );
  }

  /// No odometer → the existing meter sheet; after saving, the fresh home
  /// snapshot re-finds the next due interval.
  Future<void> _addReading() async {
    final car = (await _home)?.car;
    if (car == null || !mounted) return;
    showMeterSheet(context, car: car, onSaved: () {
      final user = sl<AuthBloc>().state.user;
      if (user == null) return;
      AccountRepository(sl<ApiClient>())
          .homeState(
              userId: user.userId, custId: user.custId, phone: user.phone)
          .then(_applyHome)
          .catchError((Object _) {});
    });
  }

  /// The registered home snapshot (active car + NextPM + live work order),
  /// read from the same cache Home fills — no extra request when warm.
  late final Future<HomeState?> _home = _loadHome();

  /// Service history per VIN, fetched once (see the header / history).
  final _visits = <String, Future<List<ServiceVisit>?>>{};

  Future<List<ServiceVisit>?> _visitsFor(GarageCar car) {
    final vin = (car.vin ?? '').trim();
    return _visits[vin] ??= () async {
      final userId = sl<AuthBloc>().state.user?.userId;
      if (vin.isEmpty || userId == null) return const <ServiceVisit>[];
      return AccountRepository(
        sl<ApiClient>(),
      ).serviceHistory(vin: vin, userId: userId);
    }();
  }

  static Future<HomeState?> _loadHome() async {
    final user = sl<AuthBloc>().state.user;
    if (user == null) return null;
    final repo = AccountRepository(sl<ApiClient>());
    // Warm cache first (Home already filled it); cold start → the same
    // home-state request Home makes.
    return await repo.cachedHomeDisk(user.userId) ??
        await repo.homeState(
            userId: user.userId, custId: user.custId, phone: user.phone);
  }

  @override
  Widget build(BuildContext context) {
    final isLexus =
        context.select((ThemeCubit c) => c.state.brandKey) == 'lexus';
    return Column(children: [
      SafeArea(bottom: false, child: BackHeader(title: AppLocalizations.of(context).storeSvcMaintenance)),
      Expanded(
        // Pull-to-refresh: the hub's schedule / services from the server.
        child: RefreshIndicator(
        onRefresh: context.read<MaintenanceHubCubit>().load,
        // Wide windows: the car, its services and the journey at the
        // start; the offers and the periodic schedule beside them.
        child: WideSplit(
          padding: EdgeInsets.only(
            bottom: ShellNav.barClearance(context),
          ),
          // Owner hierarchy: the server's NextPM summary first, then the
          // schedule (intervals + collapsible details), then the services,
          // offers and the journey (collapsed). Wide windows put the summary
          // and schedule on the start pane, the rest beside them.
          start: [
            FutureBuilder<HomeState?>(
              future: _home,
              builder: (context, snap) {
                final home = snap.data;
                final car = home?.car;
                // One service-history request per car, shared by the
                // header (empty-history wording) and «سجل الصيانة».
                final visits = car == null ? null : _visitsFor(car);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Board AS_Hub: the car and its next service first.
                    MaintenanceCarHeader(
                      home: home,
                      visits: visits,
                      onChangeCar: () => showAddCarSheet(context),
                      onUpdateReading: _addReading,
                      onBook: () => _book(context),
                      // Mockup: the due-package row opens باقات الصيانة.
                      onPackage: () =>
                          context.push(MaintenancePackagesScreen.path),
                      onSchedule: car == null
                          ? null
                          : () => showPmScheduleSheet(context, car: car),
                    ),
                    // Board AS_Hub / AS_Hub_NoPM: «سجل الصيانة».
                    if (car != null)
                      HubServiceHistory(
                        key: ValueKey(car.vin),
                        car: car,
                        load: () => visits!,
                      ),
                    // Guests (no car): the general periodic schedule
                    // leads (Toyota only, owner decision).
                    if (car == null &&
                        snap.connectionState == ConnectionState.done &&
                        !isLexus)
                      _PeriodicSchedule(
                          key: _periodicKey, onAddReading: _addReading),
                  ],
                );
              },
            ),
          ],
          end: [
            FutureBuilder<HomeState?>(
              future: _home,
              builder: (context, snap) =>
                  MaintenanceServiceList(workOrder: snap.data?.workOrder),
            ),
            // Registered: the general schedule follows the car's own
            // record (Toyota only).
            FutureBuilder<HomeState?>(
              future: _home,
              builder: (context, snap) => snap.data?.car != null && !isLexus
                  ? _PeriodicSchedule(
                      key: _periodicKey, onAddReading: _addReading)
                  : const SizedBox.shrink(),
            ),
            const _HubOffers(),
            const _Journey(),
          ],
        ),
        ),
      ),
    ]);
  }
}

/* ─────────────────── Service journey (mockup) ─────────────────── */

/// "رحلة صيانتك" — four numbered steps on a vertical rail.
final class _Journey extends StatelessWidget {
  const _Journey();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final steps = [
      (t.mhJourney1, t.mhJourney1Sub),
      (t.mhJourney2, t.mhJourney2Sub),
      (t.mhJourney3, t.mhJourney3Sub),
      (t.mhJourney4, t.mhJourney4Sub),
    ];
    // Background info, not a task: collapsed under its title.
    return _Collapsible(
      title: t.mhJourneyTitle,
      child: Container(
        padding: EdgeInsets.all(context.rs(16)),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: Corners.card,
        ),
        child: Column(children: [
          for (final (i, (title, sub)) in steps.indexed)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(children: [
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          color: scheme.onSurface, shape: BoxShape.circle),
                      child: Text('${i + 1}',
                          style: TextStyle(
                              fontSize: context.rf(TypeScale.body),
                              fontWeight: FontWeight.w800,
                              color: scheme.surface)),
                    ),
                    if (i < steps.length - 1)
                      Expanded(
                        child: Container(
                            width: 2, color: scheme.outlineVariant),
                      ),
                  ]),
                  SizedBox(width: context.rs(12)),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                          top: 4,
                          bottom: i < steps.length - 1 ? context.rs(18) : 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title,
                              style: TextStyle(
                                  fontSize: context.rf(TypeScale.bodyLarge),
                                  fontWeight: FontWeight.w700)),
                          const SizedBox(height: 2),
                          Text(sub,
                              style: TextStyle(
                                  fontSize: context.rf(12.5),
                                  color: scheme.onSurfaceVariant)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ]),
      ),
    );
  }
}

/// A quiet, collapsed-by-default section: title row + chevron, the body
/// on tap. Keeps secondary information off the first screen.
final class _Collapsible extends StatelessWidget {
  const _Collapsible({
    required this.title,
    required this.child,
    this.inset = true,
  });

  final String title;
  final Widget child;

  /// Page-level sections keep the 16pt gutter; nested ones (inside the
  /// already padded schedule) don't add another.
  final bool inset;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.symmetric(
          horizontal: inset ? context.rs(16) : 0, vertical: context.rs(6)),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.symmetric(horizontal: context.rs(4)),
          childrenPadding: EdgeInsets.only(bottom: context.rs(8)),
          minTileHeight: 48,
          shape: const Border(),
          collapsedShape: const Border(),
          iconColor: scheme.onSurfaceVariant,
          collapsedIconColor: scheme.onSurfaceVariant,
          title: Text(title,
              style: TextStyle(
                  fontSize: context.rf(TypeScale.bodyLarge), fontWeight: FontWeight.w700)),
          children: [child],
        ),
      ),
    );
  }
}

/* ─────────────────── Maintenance offers (typeId 3) ─────────────────── */

final class _HubOffers extends StatelessWidget {
  const _HubOffers();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final state = context.select((OffersCubit c) => c.state);
    final brandDbId = context
        .select((ThemeCubit c) => c.state.brandKey == 'lexus' ? '2' : '1');
    return OfferDayBuilder(
        builder: (context, now) =>
            _rail(context, t, lang, state, brandDbId, now));
  }

  Widget _rail(BuildContext context, AppLocalizations t, String lang,
      OffersState state, String brandDbId, DateTime now) {
    // Live offers only (expired / not-yet-started dropped).
    final offers = state
        .liveOffers(now)
        .where((o) => o.typeId == 3 && o.visibleForBrand(brandDbId))
        .toList();
    if (offers.isEmpty) return const SizedBox.shrink();
    final tags = offerHeroTags('maintenance-hub', offers.map((o) => o.slug));

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeader(title: t.mhOffers),
      // Large text (≥ 1.3×): the cards grow with their text (unlimited
      // lines), so the rail takes their own height instead of a fixed 330
      // (it overflowed by ~150 pt at 2×).
      if (context.largeText)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: context.rs(16)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, o) in offers.indexed) ...[
                if (i > 0) SizedBox(width: context.rs(Space.m)),
                SizedBox(
                  width: context.rs(310),
                  child: OfferCard(
                    offer: o,
                    lang: lang,
                    now: now,
                    heroTag: tags[i],
                  ),
                ),
              ],
            ],
          ),
        )
      else
      CardRail(
        height: context.rs(330),
        itemWidth: context.rs(310),
        itemCount: offers.length,
        itemBuilder: (context, i) => OfferCard(
          offer: offers[i],
          lang: lang,
          now: now,
          expand: true,
          heroTag: tags[i],
        ),
      ),
    ]);
  }
}

/* ───────────────── Periodic schedule (km tabs + panels) ───────────────── */

final class _PeriodicSchedule extends StatelessWidget {
  const _PeriodicSchedule({super.key, this.onAddReading});

  final VoidCallback? onAddReading;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final state = context.watch<MaintenanceHubCubit>().state;
    final cubit = context.read<MaintenanceHubCubit>();

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeader(title: t.mhPeriodicTitle, subtitle: t.mhPeriodicSub),
      switch (state.status) {
        PeriodicStatus.loading =>
          SkeletonList(itemCount: 3, itemHeight: context.rs(80)),
        PeriodicStatus.error => AppErrorState(
            title: t.mhPeriodicEmpty,
            retryLabel: t.stateRetry,
            onRetry: cubit.load,
            compact: true,
          ),
        PeriodicStatus.ready when state.details.isEmpty => Padding(
            padding: EdgeInsets.all(context.rs(24)),
            child: Center(
              child: Text(t.mhPeriodicEmpty,
                  style: TextStyle(
                      fontSize: context.rf(TypeScale.small),
                      color: scheme.onSurfaceVariant)),
            ),
          ),
        PeriodicStatus.ready => _PeriodicBody(onAddReading: onAddReading),
      },
    ]);
  }
}

final class _PeriodicBody extends StatelessWidget {
  const _PeriodicBody({this.onAddReading});

  final VoidCallback? onAddReading;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final state = context.watch<MaintenanceHubCubit>().state;
    final cubit = context.read<MaintenanceHubCubit>();

    final active = state.activeTab;
    if (active == null) return const SizedBox.shrink();
    final sections =
        parsePeriodicSections(active.content(lang), active.mileageGrouped);
    final title = active.title(lang);
    final subTitle = active.subTitle(lang);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Intervals ascending (owner-manual order): passed de-emphasised,
      // the car's next due one highlighted and scrolled into view.
      PeriodicIntervalStrip(
        rows: state.details,
        lang: lang,
        selectedIndex: state.tabIndex,
        statusOf: state.statusOf,
        onSelected: cubit.selectTab,
      ),
      SizedBox(height: context.rs(12)),
      Padding(
        padding: EdgeInsets.symmetric(horizontal: context.rs(20)),
        child: Column(
          key: ValueKey('periodic-tab-${active.id}'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (state.carKnown && !state.mileageKnown) ...[
              AddReadingHint(onAdd: onAddReading),
              SizedBox(height: context.rs(12)),
            ],
            Row(children: [
              Expanded(
                child: Text(
                    title.isNotEmpty
                        ? title
                        : intervalLabel(context, active, lang),
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.bodyLarge),
                        fontWeight: FontWeight.w700)),
              ),
              if (state.statusOf(state.tabIndex) == IntervalStatus.due)
                Text(AppLocalizations.of(context).pkgDueForCar,
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        fontWeight: FontWeight.w700,
                        color: scheme.primary)),
            ]),
            if (intervalWhicheverFirst(context, active) case final limit?) ...[
              SizedBox(height: context.rs(3)),
              Text(limit,
                  style: TextStyle(
                      fontSize: context.rf(11.5),
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface)),
            ],
            // Mileage tabs are the brand's general schedule (the payload
            // has no per-model rows for them) — say so, never another brand.
            if (periodicKm(active) != null) ...[
              SizedBox(height: context.rs(2)),
              Text(
                  AppLocalizations.of(context).schedGeneric(
                      context.read<MaintenanceHubCubit>().brandKey == 'lexus'
                          ? AppLocalizations.of(context).brandLexus
                          : AppLocalizations.of(context).brandToyota),
                  style: TextStyle(
                      fontSize: context.rf(10.5),
                      color: scheme.onSurfaceVariant)),
            ],
            if (subTitle.isNotEmpty) ...[
              SizedBox(height: context.rs(3)),
              Text(subTitle,
                  style: TextStyle(
                      fontSize: context.rf(TypeScale.caption),
                      height: 1.55,
                      color: scheme.onSurfaceVariant)),
            ],
            SizedBox(height: context.rs(12)),
            for (final (i, sec) in sections.indexed)
              _SectionPanel(
                key: ValueKey('sec-${active.id}-$i'),
                section: sec,
                open: state.openSection == i,
                onToggle: () => cubit.toggleSection(i),
                index: i,
              ),
            // «باقة» CTA: book this interval's package.
            if (periodicKm(active) case final km?) ...[
              SizedBox(height: context.rs(4)),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size(44, 48)),
                  icon: const Icon(Icons.inventory_2_outlined, size: 18),
                  label: Text(
                      AppLocalizations.of(context).schedBookInterval(groupKm(km))),
                  onPressed: () =>
                      context.push(MaintenancePackagesScreen.path),
                ),
              ),
              SizedBox(height: context.rs(12)),
            ],
            // The footnote blocks (website parity) — reference text, so
            // they sit collapsed under one row instead of filling the page.
            if (state.notes.any((n) => n.content(lang).isNotEmpty))
              _Collapsible(
                inset: false,
                title: AppLocalizations.of(context).mhNotesTitle,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final n in state.notes)
                      _NoteBlock(note: n, lang: lang),
                  ],
                ),
              ),
          ],
        ).animate().fadeIn(duration: 240.ms),
      ),
    ]);
  }
}

/// One expandable section panel — softCardDecoration + brand icon, single
/// column bullets on mobile.
final class _SectionPanel extends StatelessWidget {
  const _SectionPanel({
    super.key,
    required this.section,
    required this.open,
    required this.onToggle,
    required this.index,
  });

  final PeriodicSection section;
  final bool open;
  final VoidCallback onToggle;
  final int index;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    // Owner-manual tag per line: replace (↻) vs inspect (🔍), with the
    // word for screen readers; untagged lines keep the dot.
    Widget bullet(String text) {
      final action = actionOfItem(text);
      final t = AppLocalizations.of(context);
      return Padding(
          padding: EdgeInsets.only(bottom: context.rs(7)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: EdgeInsetsDirectional.only(
                  top: context.rs(action == ItemAction.none ? 6 : 1),
                  end: context.rs(8)),
              child: action == ItemAction.none
                  ? Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                          color: scheme.primary, shape: BoxShape.circle),
                    )
                  : Icon(
                      action == ItemAction.replace
                          ? Icons.autorenew_rounded
                          : Icons.manage_search_rounded,
                      size: 15,
                      color: scheme.primary,
                      semanticLabel: action == ItemAction.replace
                          ? t.pkgReplace
                          : t.pkgInspect,
                    ),
            ),
            Expanded(
              child: Text(text,
                  style: TextStyle(
                      fontSize: context.rf(11.5),
                      height: 1.55,
                      color: scheme.onSurface.withValues(alpha: 0.72))),
            ),
          ]),
        );
    }

    return RepaintBoundary(
      child: Container(
        margin: EdgeInsets.only(bottom: context.rs(10)),
        clipBehavior: Clip.antiAlias,
        decoration: softCardDecoration(context, radius: 18).copyWith(
          border: Border.all(
            color: open
                ? scheme.primary.withValues(alpha: 0.55)
                : scheme.outline.withValues(alpha: 0.45),
          ),
        ),
        child: Column(children: [
          InkWell(
            onTap: onToggle,
            child: Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: context.rs(14), vertical: context.rs(13)),
              child: Row(children: [
                Container(
                  width: context.rs(32),
                  height: context.rs(32),
                  decoration: BoxDecoration(
                    color: open
                        ? scheme.primary
                        : scheme.primary.withValues(alpha: 0.1),
                    borderRadius: Corners.thumb,
                  ),
                  child: Icon(Icons.checklist_rounded,
                      size: IconSizes.s,
                      color: open ? scheme.onPrimary : scheme.primary),
                ),
                SizedBox(width: context.rs(10)),
                Expanded(
                  child: Text(
                    section.title.isEmpty ? '${index + 1}' : section.title,
                    maxLines: context.lines(2),
                    overflow: context.clip,
                    style: TextStyle(
                      fontSize: context.rf(12.5),
                      fontWeight: FontWeight.w700,
                      color: open ? scheme.primary : scheme.onSurface,
                    ),
                  ),
                ),
                AnimatedRotation(
                  turns: open ? 0.5 : 0,
                  duration: context.motion(const Duration(milliseconds: 220)),
                  child: Icon(Icons.keyboard_arrow_down_rounded,
                      size: IconSizes.m,
                      color: scheme.onSurfaceVariant),
                ),
              ]),
            ),
          ),
          // Expanding body — AnimatedSize keeps it cheap and smooth.
          AnimatedSize(
            duration: context.motion(const Duration(milliseconds: 260)),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: !open
                ? const SizedBox(width: double.infinity)
                : Container(
                    width: double.infinity,
                    padding: EdgeInsets.fromLTRB(context.rs(14),
                        context.rs(2), context.rs(14), context.rs(13)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (section.subgroups.isNotEmpty)
                          for (final (si, sg)
                              in section.subgroups.indexed) ...[
                            if (sg.title.isNotEmpty) ...[
                              if (si > 0) SizedBox(height: context.rs(8)),
                              Padding(
                                padding: EdgeInsets.only(
                                    bottom: context.rs(7)),
                                child: Text(sg.title,
                                    style: TextStyle(
                                        fontSize: context.rf(10.5),
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0,
                                        color: scheme.primary)),
                              ),
                            ],
                            for (final item in sg.items) bullet(item),
                          ]
                        else
                          for (final item in section.items) bullet(item),
                      ],
                    ),
                  ),
          ),
        ]),
      ),
    );
  }
}

/// The footnote blocks under the accordion — same Id dispatch the website
/// uses: 1 = title/details table, 2/3 = bullet grid, 4 = highlighted box.
final class _NoteBlock extends StatelessWidget {
  const _NoteBlock({required this.note, required this.lang});

  final PeriodicRow note;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final title = note.title(lang);
    final content = note.content(lang);
    if (content.isEmpty) return const SizedBox.shrink();

    Widget heading() => Padding(
          padding: EdgeInsets.only(
              top: context.rs(14), bottom: context.rs(10)),
          child: Row(children: [
            Container(
              width: context.rs(30),
              height: context.rs(30),
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.1),
                borderRadius: Corners.thumb,
              ),
              child:
                  Icon(Icons.info_outline_rounded, size: 15, color: scheme.primary),
            ),
            SizedBox(width: context.rs(9)),
            Expanded(
              child: Text(title,
                  style: TextStyle(
                      fontSize: context.rf(13.5),
                      fontWeight: FontWeight.w700)),
            ),
          ]),
        );

    if (note.id == 1) {
      final rows = parsePeriodicNoteTable(content);
      if (rows.isEmpty) return const SizedBox.shrink();
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        heading(),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: softCardDecoration(context, radius: 16),
          child: Column(children: [
            for (final (i, (rowTitle, details)) in rows.indexed) ...[
              if (i > 0)
                Divider(
                    height: 1,
                    thickness: 1,
                    color: scheme.outline.withValues(alpha: 0.25)),
              Padding(
                padding: EdgeInsets.all(context.rs(13)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(rowTitle,
                        style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            fontWeight: FontWeight.w700)),
                    SizedBox(height: context.rs(6)),
                    for (final d in details)
                      Padding(
                        padding: EdgeInsets.only(bottom: context.rs(4)),
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('—  ',
                                  style: TextStyle(
                                      fontSize: context.rf(TypeScale.caption),
                                      color: scheme.primary)),
                              Expanded(
                                child: Text(d,
                                    style: TextStyle(
                                        fontSize: context.rf(TypeScale.caption),
                                        height: 1.5,
                                        color: scheme.onSurface
                                            .withValues(alpha: 0.65))),
                              ),
                            ]),
                      ),
                  ],
                ),
              ),
            ],
          ]),
        ),
      ]);
    }

    if (note.id == 2 || note.id == 3) {
      final lines = content
          .split(RegExp(r'\r?\n'))
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .map((l) => l.replaceFirst(RegExp(r'^[-•]\s*'), ''))
          .toList();
      if (lines.isEmpty) return const SizedBox.shrink();
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        heading(),
        for (final l in lines)
          Container(
            margin: EdgeInsets.only(bottom: context.rs(8)),
            padding: EdgeInsets.all(context.rs(12)),
            decoration: softCardDecoration(context, radius: 14),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                padding: EdgeInsetsDirectional.only(
                    top: context.rs(5), end: context.rs(8)),
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                      color: scheme.primary, shape: BoxShape.circle),
                ),
              ),
              Expanded(
                child: Text(l,
                    style: TextStyle(
                        fontSize: context.rf(11.5), height: 1.5)),
              ),
            ]),
          ),
      ]);
    }

    if (note.id == 4) {
      return Container(
        margin: EdgeInsets.only(top: context.rs(14)),
        padding: EdgeInsets.all(context.rs(16)),
        decoration: BoxDecoration(
          color: scheme.primary.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(18),
          border:
              Border.all(color: scheme.primary.withValues(alpha: 0.55), width: 1.4),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t.mhImportant,
              style: TextStyle(
                  fontSize: context.rf(9.5),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                  color: scheme.primary)),
          SizedBox(height: context.rs(5)),
          if (title.isNotEmpty)
            Text(title,
                style: TextStyle(
                    fontSize: context.rf(13.5),
                    fontWeight: FontWeight.w700)),
          SizedBox(height: context.rs(6)),
          Text(content,
              style: TextStyle(
                  fontSize: context.rf(11.5),
                  height: 1.6,
                  color: scheme.onSurface.withValues(alpha: 0.75))),
        ]),
      );
    }

    return const SizedBox.shrink();
  }
}

/// Mockup: the hub's services as one white grouped list — title + caption
/// rows with a chevron. «زيارتك الحالية» only while a work order is live.
@visibleForTesting
final class MaintenanceServiceList extends StatelessWidget {
  const MaintenanceServiceList({
    super.key,this.workOrder});

  final WorkOrder? workOrder;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final wo = workOrder;
    final rows = <(String, String, VoidCallback)>[
      (
        t.mhRowPeriodic,
        context.select((ThemeCubit c) => c.state.brandKey) == 'lexus'
            ? t.mhRowPeriodicSubLexus
            : t.mhRowPeriodicSub,
        () => _book(context),
      ),
      (t.mhRowRepair, t.mhRowRepairSub, () => _book(context)),
      (t.mhRowPickup, t.mhRowPickupSub, () => _book(context)),
      if (wo != null)
        (
          t.mhRowCurrentVisit,
          // Awaiting payment: say so (the tracking page carries the pay).
          [
            if (OrderPresenter.workOrder(wo).awaitingPayment) t.wdReadyToPay,
            wo.description(lang).trim(),
          ].where((s) => s.isNotEmpty).join(' · '),
          // Mockup: «زيارتك الحالية» opens the live tracking page.
          () => context.push(
              LiveTrackingScreen.location(wo.guid ?? wo.orderId ?? '')),
        ),
    ];
    return Padding(
      padding: EdgeInsets.fromLTRB(
          context.rs(16), context.rs(14), context.rs(16), 0),
      child: Material(
        color: scheme.surface,
        borderRadius: Corners.card,
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          for (final (i, (title, sub, onTap)) in rows.indexed) ...[
            if (i > 0)
              Divider(
                  height: 1,
                  indent: 16,
                  endIndent: 16,
                  color: scheme.outlineVariant),
            Semantics(
              button: true,
              child: InkWell(
                onTap: onTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 52),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 4),
                    child: Row(children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title,
                                style: TextStyle(
                                    fontSize: context.rf(TypeScale.bodyLarge),
                                    height: 1.65,
                                    fontWeight: FontWeight.w700)),
                            if (sub.isNotEmpty)
                              Text(sub,
                                  style: TextStyle(
                                      fontSize: context.rf(TypeScale.small),
                                      height: 1.5,
                                      color: scheme.onSurfaceVariant)),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded,
                          color: scheme.onSurfaceVariant),
                    ]),
                  ),
                ),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}
