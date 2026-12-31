import 'package:flutter/material.dart';
import '../../../core/utils/bidi.dart' show bidiJoin;
import '../../../core/theme/app_palette.dart' show AppPalette;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/router/routes.dart';
import '../../../core/config/feature_flags.dart';
import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/app_dropdown.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/back_header.dart';
import '../../../shared/motion/stagger_in.dart';
import '../../account/bloc/active_car_cubit.dart';
import '../../account/domain/account_models.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../../shared/layout/wide_split.dart';
import '../../account/presentation/garage_sheets.dart' show showMeterSheet;
import '../../maintenance_hub/presentation/periodic_interval_widgets.dart';
import '../../maintenance_hub/domain/maintenance_hub_models.dart';
import '../../maintenance_hub/presentation/maintenance_hub_screen.dart'
    show openMaintenanceBooking;
import '../../settings/bloc/theme_cubit.dart';
import '../../workshop/presentation/workshop_bits.dart';
import '../bloc/packages_cubit.dart';
import '../data/packages_repository.dart';
import '../domain/package_models.dart';
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;

import '../../../shared/widgets/brand_logo.dart';
import '../../../core/design/tokens.dart';
import '../../../shared/icons/hj_icons.dart';
/// باقات الصيانة — the periodic packages for the active car: km tabs, the
/// selected package's items and (once the tiers endpoint ships) basic vs
/// extended tiers. Reached from the maintenance hub.
final class MaintenancePackagesScreen extends StatelessWidget {
  const MaintenancePackagesScreen({super.key});

  static const path = '${Routes.maintenance}/packages';

  @override
  Widget build(BuildContext context) {
    final user = sl<AuthBloc>().state.user;
    return BlocProvider(
      create: (_) => PackagesCubit(
        source: PackagesRepository(sl<ApiClient>()),
        userId: user?.userId ?? 0,
        brandKey: sl<ThemeCubit>().state.brandKey,
        activeVin: sl<ActiveCarCubit>().state,
        tiersEnabled: FeatureFlags.maintenancePackageTiers,
      ),
      child: Builder(
        builder: (context) {
          final cubit = context.read<PackagesCubit>();
          return PackagesView(
            state: context.watch<PackagesCubit>().state,
            onRetry: cubit.load,
            onTab: cubit.selectTab,
            onTier: cubit.selectTier,
            onChangeCar: () => _pickCar(context, cubit),
            onBook: () => openMaintenanceBooking(context),
            onAddReading: () {
              final car = cubit.state.car;
              if (car == null) return;
              showMeterSheet(
                context,
                car: car,
                onSaved: () => cubit.selectCar(car),
              );
            },
          );
        },
      ),
    );
  }

  static Future<void> _pickCar(
    BuildContext context,
    PackagesCubit cubit,
  ) async {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final garage = cubit.state.garage;
    if (garage.length < 2) return;
    final picked = await showAppPicker<GarageCar>(
      context,
      title: t.pkgPickCar,
      selected: cubit.state.car,
      items: [
        for (final c in garage)
          AppDropdownItem(
            value: c,
            label: c.carTitle(lang),
            subtitle: [
              ?c.carSubtitle(lang),
              if (c.maskedPlate(lang).isNotEmpty) c.maskedPlate(lang),
            ].join(' · '),
            iconWidget: const BrandMarkIcon(),
          ),
      ],
    );
    if (picked == null) return;
    sl<ActiveCarCubit>().select(picked.vin);
    await cubit.selectCar(picked);
  }
}

/// Pure layout (tests + preview pump it directly).
final class PackagesView extends StatelessWidget {
  const PackagesView({
    super.key,
    required this.state,
    this.onRetry,
    this.onTab,
    this.onTier,
    this.onChangeCar,
    this.onBook,
    this.onAddReading,
  });

  final PackagesState state;
  final VoidCallback? onRetry;
  final ValueChanged<int>? onTab;
  final ValueChanged<int>? onTier;
  final VoidCallback? onChangeCar;
  final VoidCallback? onBook;
  final VoidCallback? onAddReading;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final scheme = Theme.of(context).colorScheme;
    final tab = state.tab;
    final tier = state.tier;

    final List<Widget> carRow = [
          if (state.car != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          WsText(
                            '${t.pkgForCar} ',
                            style: WsType.label(
                              context,
                            ).copyWith(color: scheme.onSurfaceVariant),
                          ),
                          WsText(
                            bidiJoin([
                              state.car!.carLine(lang),
                              state.car!.maskedPlate(lang),
                            ]),
                            style: WsType.label(context).copyWith(
                              color: scheme.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (state.garage.length > 1)
                      TextButton(
                        onPressed: onChangeCar,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(44, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          // Owner rule: links are ink.
                          foregroundColor: AppPalette.of(context).link,
                          textStyle: TextStyle(fontFamily: kAppFontFamily, 
                            fontSize: context.rf(TypeScale.label),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: WsText(t.pkgChange),
                      ),
                  ],
                ),
              ),
            ),
      if (state.car != null && !state.mileageKnown)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: AddReadingHint(onAdd: onAddReading),
        ),
    ];
    final List<Widget> detail = tab == null
        ? const []
        : [
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _PackageCard(state: state, tab: tab, lang: lang),
          ),
          if (state.quote != null && state.quote!.tiers.isNotEmpty) ...[
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Semantics(
                label: t.pkgTierGroup,
                container: true,
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, tr) in state.quote!.tiers.indexed) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Expanded(
                          // Staggered entrance (fadeIn + slideY .2, 80 ms
                          // apart).
                          child: _TierCard(
                            tier: tr,
                            lang: lang,
                            selected: i == state.tierIndex,
                            onTap: () => onTier?.call(i),
                          ).staggerIn(i),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: WsText(t.pkgPricesNote, style: WsType.cap(context)),
            ),
          ],
        ];

    final Widget body = switch (state.load) {
      PackagesLoad.loading => SkeletonList(
        itemCount: 3,
        itemHeight: context.rs(96),
      ),
      PackagesLoad.error => AppErrorState(
        title: t.mhPeriodicEmpty,
        retryLabel: t.stateRetry,
        onRetry: onRetry,
      ),
      PackagesLoad.ready when tab == null => AppEmptyState(
        icon: HjGlyph.tool,
        title: t.mhPeriodicEmpty,
      ),
      PackagesLoad.ready => WideSplit(
        padding: const EdgeInsets.only(top: 6, bottom: 24),
        // Wide: the intervals list beside the selected interval's detail.
        start: [
          ...carRow,
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: PeriodicIntervalRail(
              rows: state.details,
              lang: lang,
              selectedIndex: state.tabIndex,
              statusOf: state.statusOf,
              onSelected: (i) => onTab?.call(i),
            ),
          ),
        ],
        end: detail,
        single: [
          ...carRow,
          const SizedBox(height: 14),
          PeriodicIntervalStrip(
            rows: state.details,
            lang: lang,
            selectedIndex: state.tabIndex,
            statusOf: state.statusOf,
            onSelected: (i) => onTab?.call(i),
          ),
          ...detail,
        ],
      ),
    };

    return Column(
      children: [
        SafeArea(bottom: false, child: BackHeader(title: t.pkgTitle)),
        Expanded(child: body),
        if (state.load == PackagesLoad.ready && tab != null)
          Container(
            padding: EdgeInsets.fromLTRB(16, 12, 16, wsBottomInset(context)),
            decoration: BoxDecoration(
              color: scheme.surface,
              border: Border(top: BorderSide(color: scheme.outlineVariant)),
            ),
            child: WsButton(
              onPressed: onBook,
              child: tier != null && (tier.price ?? 0) > 0
                  ? wsLabelWithAmount(
                      context,
                      (a) => t.pkgBookTier(tier.definite(lang), a),
                      tier.price!,
                      size: context.rf(17),
                      color: scheme.onPrimary,
                    )
                  : WsText(
                      switch (kmOfLabel(
                        tab.maintenanceEn ?? tab.maintenanceAr ?? '',
                      )) {
                        final km? => t.schedBookInterval(groupKm(km)),
                        null => t.pkgBook,
                      },
                    ),
            ),
          ),
      ],
    );
  }
}

/// «باقة 45,000 كم» + due pill + duration + the item list.
final class _PackageCard extends StatelessWidget {
  const _PackageCard({
    required this.state,
    required this.tab,
    required this.lang,
  });

  final PackagesState state;
  final PeriodicRow tab;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final km = kmOfLabel(tab.maintenanceEn ?? tab.maintenanceAr ?? '');
    final title = km != null
        ? t.pkgPackageKm(groupKm(km))
        : (tab.title(lang).isNotEmpty ? tab.title(lang) : tab.tab(lang));
    final quote = state.quote;
    final sub = quote?.duration(lang).isNotEmpty == true
        ? quote!.duration(lang)
        : tab.subTitle(lang);
    // Tagged items from the tiers endpoint, else the schedule's own lines
    // tagged by their verb («تغيير» / «فحص»).
    final List<(String, ItemAction)> items =
        quote != null && quote.items.isNotEmpty
        ? [for (final i in quote.items) (i.name(lang), i.action)]
        : [
            for (final i in periodicItems(
              parsePeriodicSections(tab.content(lang), tab.mileageGrouped),
            ))
              (i, actionOfItem(i)),
          ];
    final limit = intervalWhicheverFirst(context, tab);
    final due = state.dueIndex == state.tabIndex;

    return WsCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: WsText(title, style: WsType.head(context))),
              if (due)
                WsText(
                  t.pkgDueForCar,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.label),
                    fontWeight: FontWeight.w700,
                    color: brandInk(context),
                  ),
                ),
            ],
          ),
          if (limit != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: WsText(limit, style: WsType.label(context, bold: true)),
            ),
          if (sub.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 10),
              child: WsText(sub, style: WsType.cap(context)),
            )
          else
            const SizedBox(height: 10),
          if (items.isNotEmpty)
            GroupedScheduleItems(items: items)
          else
            // Lines the schedule parser can't split: the text as sent
            // (tags stripped), never an empty card.
            WsText(
              tab
                  .content(lang)
                  .replaceAll(RegExp(r'<[^>]*>'), '\n')
                  .split('\n')
                  .map((l) => l.trim())
                  .where((l) => l.isNotEmpty)
                  .join('\n'),
              style: WsType.label(context),
            ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}

/// One tier («أساسية» / «شاملة»): radio card with a check at the end.
final class _TierCard extends StatelessWidget {
  const _TierCard({
    required this.tier,
    required this.lang,
    required this.selected,
    required this.onTap,
  });

  final PackageTier tier;
  final String lang;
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
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WsText(
                        tier.name(lang),
                        style: WsType.body(context, bold: true),
                      ),
                      if (tier.desc(lang).isNotEmpty)
                        WsText(tier.desc(lang), style: WsType.cap(context)),
                      const SizedBox(height: 6),
                      // Priced: the amount + «شامل ضريبة القيمة المضافة»;
                      // 0 / null: «تواصل لمعرفة السعر», never «⃀ 0».
                      if ((tier.price ?? 0) > 0) ...[
                        wsAmount(context, tier.price!, size: 17),
                        WsText(AppLocalizations.of(context).osInclVat,
                            style: WsType.cap(context)),
                      ] else
                        WsText(AppLocalizations.of(context).homeContactForPrice,
                            style: WsType.cap(context)),
                    ],
                  ),
                ),
                Container(
                  width: 24,
                  height: 24,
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
