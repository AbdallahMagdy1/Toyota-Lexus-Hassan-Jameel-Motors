import '../../../shared/layout/text_lines.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/di/injector.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/back_header.dart';
import '../../../shared/motion/car_hero.dart' show carHeroTags;
import '../../../shared/motion/stagger_in.dart';
import '../../online_store/bloc/collections_cubits.dart';
import '../../online_store/bloc/online_store_cubit.dart';
import '../../home/domain/home_models.dart';
import '../../online_store/presentation/car_sheet.dart' show openCarSheet;
import '../../online_store/presentation/online_store_screen.dart'
    show StoreCarCard;
import '../../vehicles/presentation/widgets/car_card.dart'
    show SliverCarCardGrid;
import '../../settings/bloc/locale_cubit.dart';
import '../../settings/bloc/theme_cubit.dart';
import '../../../core/design/tokens.dart';

/// Favorited cars — the hearted online-store cards in a grid.
final class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final brandKey = context.select((ThemeCubit c) => c.state.brandKey);
    return BlocProvider(
      key: ValueKey('favs-$brandKey'),
      create: (_) => OnlineStoreCubit(sl(), brandKey: brandKey),
      child: const _FavoritesView(),
    );
  }
}

final class _FavoritesView extends StatelessWidget {
  const _FavoritesView();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final store = context.watch<OnlineStoreCubit>().state;
    final favorites = context.watch<FavoritesCubit>().state;
    final lang = context.watch<LocaleCubit>().state.languageCode;

    final cars =
        store.vehicles.where((v) => favorites.contains(v.slug ?? '')).toList();
    // Saved cars the loaded catalogue no longer carries (sold / removed):
    // they stay as «لم تعد متاحة» instead of vanishing. Only judged on a
    // catalogue that really loaded — a failed load is not "sold".
    final gone = goneFavorites(store, favorites);

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          BackHeader(title: t.favTitle),
          Expanded(
            child: store.status == StoreStatus.loading
                ? SkeletonList(itemCount: 4, itemHeight: context.rs(102))
                : store.status == StoreStatus.error && favorites.isNotEmpty
                ? AppErrorState(
                    title: t.favLoadFailed,
                    retryLabel: t.stateRetry,
                    onRetry: context.read<OnlineStoreCubit>().load,
                  )
                : cars.isEmpty && gone.isEmpty
                    ? AppEmptyState(
                        icon: Icons.favorite_border_rounded,
                        title: t.favTitle,
                        message: t.favEmpty,
                        actionLabel: t.cartBrowse,
                        onAction: () => context.push(Routes.onlineStore),
                      )
                    // Board Favorites: «N سيارات محفوظة», then the saved
                    // cars as the store's car cards (two columns on a
                    // phone, more on wide panes), then the saved cars that
                    // left the catalogue with their in-stock alternatives.
                    : RefreshIndicator(
                        onRefresh: context.read<OnlineStoreCubit>().load,
                        child: CustomScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          slivers: [
                            SliverPadding(
                              padding: EdgeInsetsDirectional.fromSTEB(
                                  context.rs(20),
                                  context.rs(4),
                                  context.rs(20),
                                  context.rs(12)),
                              sliver: SliverToBoxAdapter(
                                child: Text(
                                  t.favSavedCount(cars.length + gone.length),
                                  style: TextStyle(
                                    fontSize: context.rf(TypeScale.label),
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                            if (cars.isNotEmpty)
                              SliverPadding(
                                padding: EdgeInsets.symmetric(
                                    horizontal: context.rs(16)),
                                // Staggered entrance (80 ms apart by index).
                                sliver: StaggerScope(
                                  child: SliverCarCardGrid(
                                  mainAxisSpacing: context.rs(12),
                                  crossAxisSpacing: context.rs(12),
                                  itemCount: cars.length,
                                  itemBuilder: (context, i) => StaggerIn(
                                    index: i,
                                    child: StoreCarCard(
                                      vehicle: cars[i],
                                      lang: lang,
                                      heroTag: carHeroTags(
                                        'favorites',
                                        cars.take(i + 1).map((e) => e.slug),
                                      ).last,
                                    ),
                                  ),
                                ),
                                ),
                              ),
                            SliverPadding(
                              padding: EdgeInsetsDirectional.fromSTEB(
                                  context.rs(16),
                                  context.rs(12),
                                  context.rs(16),
                                  context.rs(100)),
                              // Its own stagger (after the cars' grid).
                              sliver: StaggerScope(
                                child: SliverList.separated(
                                itemCount: gone.length,
                                separatorBuilder: (_, _) =>
                                    SizedBox(height: context.rs(12)),
                                itemBuilder: (context, i) => StaggerIn(
                                  index: i,
                                  child: _GoneFavRow(
                                    slug: gone[i],
                                    similar:
                                        similarToGone(store.vehicles, gone[i]),
                                    lang: lang,
                                  ),
                                ),
                              ),
                              ),
                            ),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

/// Saved slugs the loaded catalogue no longer has, in saved order. Empty
/// unless the catalogue really loaded with cars (a failed or empty load is
/// never read as "sold").
@visibleForTesting
List<String> goneFavorites(OnlineStoreState store, Set<String> favorites) {
  if (store.status != StoreStatus.ready || store.vehicles.isEmpty) {
    return const [];
  }
  final live = {for (final v in store.vehicles) v.slug ?? ''};
  return [for (final s in favorites) if (s.isNotEmpty && !live.contains(s)) s];
}

/// Up to three cars in stock of the same line as a gone favourite: the
/// slug's first word («camry-hybrid-2025» → «camry-…»). Real catalogue
/// rows only — nothing when the line has no car in stock.
@visibleForTesting
List<OnlineVehicle> similarToGone(List<OnlineVehicle> all, String slug) {
  final line = slug.split('-').first.toLowerCase();
  if (line.isEmpty) return const [];
  return all
      .where((v) {
        final s = (v.slug ?? '').toLowerCase();
        return s == line || s.startsWith('$line-');
      })
      .take(3)
      .toList();
}

/// «camry-hybrid-2025» → «CAMRY HYBRID 2025»: the only name a saved slug
/// carries once the car has left the catalogue.
String _slugLabel(String slug) =>
    slug.split('-').where((w) => w.isNotEmpty).join(' ').toUpperCase();

/// A saved car that is no longer in the catalogue: says so, offers up to
/// three in-stock cars of the same line, and removes the save in place.
final class _GoneFavRow extends StatelessWidget {
  const _GoneFavRow({
    required this.slug,
    required this.similar,
    required this.lang,
  });

  final String slug;
  final List<OnlineVehicle> similar;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: Corners.card,
        side: isDark ? BorderSide(color: scheme.outlineVariant) : BorderSide.none,
      ),
      child: Padding(
        padding: EdgeInsets.all(context.rs(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.favGoneTitle,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.bodyLarge),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: context.rs(2)),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        _slugLabel(slug),
                        maxLines: context.lines(1),
                        overflow: context.clip,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(TapTarget.min, TapTarget.min),
                ),
                onPressed: () => context.read<FavoritesCubit>().toggle(slug),
                child: Text(t.favGoneRemove),
              ),
            ]),
            if (similar.isNotEmpty) ...[
              SizedBox(height: context.rs(10)),
              Text(
                t.favGoneSimilar,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.small),
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              for (final v in similar)
                InkWell(
                  onTap: () => openCarSheet(context, v),
                  child: ConstrainedBox(
                    constraints:
                        const BoxConstraints(minHeight: TapTarget.min),
                    child: Row(children: [
                      Expanded(
                        child: Text(
                          '${v.name(lang)} ${v.subtitle(lang)}'.trim(),
                          maxLines: context.lines(1),
                          overflow: context.clip,
                          style: TextStyle(
                              fontSize: context.rf(TypeScale.body)),
                        ),
                      ),
                      Icon(
                        Directionality.of(context) == TextDirection.rtl
                            ? Icons.chevron_left_rounded
                            : Icons.chevron_right_rounded,
                        size: IconSizes.m,
                        color: scheme.onSurfaceVariant,
                      ),
                    ]),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

