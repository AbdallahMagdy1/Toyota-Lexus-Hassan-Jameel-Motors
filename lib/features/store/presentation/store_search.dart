import '../../../shared/layout/text_lines.dart';
import 'dart:async';

import '../../../shared/layout/fold_posture.dart' show BookStartPane;
import 'package:flutter/material.dart';
import '../../../shared/widgets/search_outline_icon.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/arabic_search.dart';
import '../../../core/utils/digits.dart' show latinDigits;
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/back_header.dart';
import '../../../shared/widgets/hj_car_icon.dart';
import '../../home/domain/home_models.dart';
import '../../home/presentation/widgets/home_bits.dart';
import '../../online_store/data/online_store_repository.dart';
import '../../online_store/presentation/car_sheet.dart';
import '../../online_store/presentation/widgets/online_store_states.dart';
import '../../parts/data/parts_repository.dart';
import '../../parts/domain/parts_models.dart';
import '../../parts/presentation/parts_screen.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../../../shared/layout/fold_layout.dart' show wideLayoutAt;
import '../../../shared/widgets/app_media.dart';
import '../../../core/design/tokens.dart';
import '../../../shared/data/lowest_monthly.dart' show FinanceCarKey;
import '../../../shared/widgets/price_pair.dart' show PricePair;
import '../../../core/theme/app_palette.dart' show AppPalette;
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import '../../../core/analytics/funnel_events.dart';

/// The store's one search (mockup: "Search a car, part or package"):
/// online cars filtered on the device, parts from the parts search API
/// (debounced), and the store services by name.
Future<void> openStoreSearch(
  BuildContext context, {
  required List<(Object, String, String)> services,
}) {
  // Phone (StoreSearch): full screen over the tab bar. Fold / iPad
  // (Fold_ / iPad_StoreSearch): inside the shell so its navigation stays.
  final wide = wideLayoutAt(context, MediaQuery.sizeOf(context).width);
  return Navigator.of(context, rootNavigator: !wide).push(
    MaterialPageRoute<void>(
      // Book posture: the start pane only, never across the crease.
      builder: (_) => BookStartPane(child: _StoreSearchPage(services: services)),
    ),
  );
}

final class _StoreSearchPage extends StatefulWidget {
  const _StoreSearchPage({required this.services});

  final List<(Object, String, String)> services;

  @override
  State<_StoreSearchPage> createState() => _StoreSearchPageState();
}

final class _StoreSearchPageState extends State<_StoreSearchPage> {
  final _q = TextEditingController();
  late final Future<List<OnlineVehicle>> _cars =
      OnlineStoreRepository(sl<ApiClient>()).vehicles();
  final _parts = PartsRepository(sl<ApiClient>());
  List<PartItem> _partHits = const [];
  bool _partsLoading = false;
  Timer? _debounce;

  /// Board StoreSearch chips: 0 all, 1 cars, 2 parts, 3 services.
  int _kind = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _q.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    setState(() {});
    _debounce?.cancel();
    final q = v.trim();
    if (q.length < 2) {
      setState(() => _partHits = const []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      setState(() => _partsLoading = true);
      // Part numbers typed on an Arabic keypad (٠-٩) reach the server as
      // Western digits; the text itself is sent as typed.
      final r = await _parts.search(freeText: latinDigits(q), pageSize: 8);
      if (!mounted || _q.text.trim() != q) return;
      FunnelEvents.search(area: 'store', term: q, results: r.totalCount);
      setState(() {
        _partHits = r.items;
        _partsLoading = false;
      });
    });
  }

  void _clear() {
    _q.clear();
    _onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final q = _q.text.trim().toLowerCase();
    // Matching is folded (alef / ya / ta-marbuta, ٠-٩ → 0-9).
    final nq = normalizeForSearch(q);
    final width = MediaQuery.sizeOf(context).width;
    final wide = wideLayoutAt(context, width);
    final ink2 = scheme.onSurfaceVariant;

    Widget section(String title) => Padding(
          padding: EdgeInsets.fromLTRB(4, wide ? 0 : 14, 4, 6),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Semantics(
              container: true,
              child: Text(title, style: TextStyle(fontSize: TypeScale.label, color: ink2)),
            ),
          ),
        );

    Widget group(List<Widget> rows) => Container(
          clipBehavior: Clip.antiAlias,
          decoration: softCardDecoration(context, radius: 20),
          child: Column(children: [
            for (final (i, r) in rows.indexed) ...[
              if (i > 0) const Divider(height: 1, indent: 52),
              r,
            ],
          ]),
        );

    Widget row({
      required double minHeight,
      required List<Widget> children,
      required VoidCallback onTap,
    }) =>
        Semantics(
          button: true,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: minHeight),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(children: children),
              ),
            ),
          ),
        );

    Widget chevron() =>
        Icon(Icons.chevron_right_rounded, size: 22, color: ink2);

    const titleStyle = TextStyle(fontSize: TypeScale.bodyLarge, fontWeight: FontWeight.w700);
    final capStyle = TextStyle(fontSize: TypeScale.small, height: 1.5, color: ink2);

    final field = TextField(
      controller: _q,
      autofocus: true,
      onChanged: _onChanged,
      textInputAction: TextInputAction.search,
      cursorColor: scheme.primary,
      style: const TextStyle(fontSize: TypeScale.bodyLarge),
      decoration: InputDecoration(
        hintText: t.storeSearchHint,
        filled: true,
        fillColor: scheme.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        prefixIcon: SearchOutlineIcon(size: 20, color: ink2),
        suffixIcon: _q.text.isEmpty
            ? null
            : IconButton(
                tooltip: t.storeSearchClear,
                onPressed: _clear,
                icon: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: ink2.withValues(alpha: 0.75),
                  ),
                  child: Icon(Icons.close_rounded,
                      size: 12, color: scheme.surface),
                ),
              ),
        border: OutlineInputBorder(
          borderRadius: Corners.pill,
          borderSide: BorderSide(color: scheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: Corners.pill,
          borderSide: BorderSide(color: scheme.outline),
        ),
        // Focus = 2px ink (theme), never brand red.
        focusedBorder: OutlineInputBorder(
          borderRadius: Corners.pill,
          borderSide: BorderSide(color: scheme.onSurface, width: 2),
        ),
      ),
    );

    final Widget header = wide
        ? Padding(
            // Fold panes: 20 outer / 21 at the hinge; iPad: 16.
            padding: width < 1000
                ? const EdgeInsetsDirectional.fromSTEB(20, 3, 21, 0)
                : const EdgeInsets.fromLTRB(16, 17, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: Row(children: [
                  BackDisc(onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(t.storeSearchTitle,
                        style: TextStyle(
                            fontSize: width >= 1000 ? 24 : 22,
                            height: 1.15,
                            fontWeight: FontWeight.w700)),
                  ),
                ]),
                ),
                const SizedBox(height: 14),
                field,
                const SizedBox(height: 14),
              ],
            ),
          )
        // Board StoreSearch (phone): the field and «إلغاء» (ink) beside it.
        : Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 4, 0),
            child: Row(children: [
              Expanded(child: field),
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  foregroundColor: AppPalette.of(context).link,
                  textStyle: const TextStyle(
                      fontFamily: kAppFontFamily,
                      fontSize: TypeScale.bodyLarge,
                      fontWeight: FontWeight.w700),
                ),
                onPressed: () => Navigator.of(context).maybePop(),
                child: Text(t.pfCancel, softWrap: false),
              ),
            ]),
          );

    final body = q.isEmpty
        ? const SizedBox.shrink()
        : FutureBuilder<List<OnlineVehicle>>(
            future: _cars,
            builder: (context, snap) {
              final cars = (snap.data ?? const <OnlineVehicle>[])
                  .where((v) => normalizeForSearch(
                        '${v.name('ar')} ${v.name('en')} ${v.subtitle('ar')} ${v.subtitle('en')}',
                      ).contains(nq))
                  .take(8)
                  .toList();
              final svcs = widget.services
                  .where((s) => normalizeForSearch(s.$2).contains(nq))
                  .toList();
              final nothing = q.length >= 2 &&
                  cars.isEmpty &&
                  svcs.isEmpty &&
                  _partHits.isEmpty &&
                  !_partsLoading &&
                  snap.connectionState == ConnectionState.done;
              if (nothing) {
                // Board StoreSearchEmpty: «لا نتائج لـ «…»», then «هل
                // تقصد» — the query's own words that do match a car or a
                // service (the words that matched nothing dropped) — and
                // «تصفّح بدلًا من ذلك»: the store's real sections.
                final all = snap.data ?? const <OnlineVehicle>[];
                bool hits(String w) {
                  final nw = normalizeForSearch(w);
                  return all.any((v) => normalizeForSearch(
                            '${v.name('ar')} ${v.name('en')}',
                          ).contains(nw)) ||
                      widget.services
                          .any((x) => normalizeForSearch(x.$2).contains(nw));
                }
                final words = q
                    .split(RegExp(r'\s+'))
                    .where((w) => w.trim().length >= 2)
                    .toList();
                final didYouMean = words.length < 2
                    ? const <String>[]
                    : [for (final w in words) if (hits(w)) w];
                return ListView(
                  padding: EdgeInsets.fromLTRB(
                      16, wide ? 56 : 48, 16, context.rs(40)),
                  children: [
                    StoreStateMessage(
                      icon: Icons.search_off_rounded,
                      title: t.storeSearchNoResultsFor(q),
                      message: t.storeSearchNoResultsBody,
                    ),
                    if (didYouMean.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          Text(t.storeSearchDidYouMean,
                              style: TextStyle(
                                  fontSize: TypeScale.label, color: ink2)),
                          for (final w in didYouMean)
                            ActionChip(
                              label: Text(w),
                              onPressed: () {
                                _q.text = w;
                                _q.selection = TextSelection.collapsed(
                                    offset: w.length);
                                _onChanged(w);
                              },
                            ),
                        ],
                      ),
                    ],
                    if (widget.services.isNotEmpty) ...[
                      section(t.storeSearchBrowseInstead),
                      group([
                        for (final (icon, label, route) in widget.services)
                          row(
                            minHeight: 52,
                            onTap: () {
                              final router = GoRouter.of(context);
                              Navigator.of(context).pop();
                              router.push(route);
                            },
                            children: [
                              iconGlyph(icon, size: 22, color: ink2),
                              const SizedBox(width: 12),
                              Expanded(child: Text(label, style: titleStyle)),
                              chevron(),
                            ],
                          ),
                      ]),
                    ],
                  ],
                );
              }
              final carSec = <Widget>[
                if (cars.isNotEmpty) ...[
                  section(t.storeSearchCars),
                  group([
                    for (final v in cars)
                      // Board StoreSearch: the car on its stage, the name,
                      // trim · year and the monthly first, then the cash.
                      row(
                        minHeight: 92,
                        onTap: () => openCarSheet(context, v),
                        children: [
                          // Large text: a smaller thumb leaves the name and
                          // trim their words whole («E Automa/tic»).
                          Container(
                            width: context.largeText ? 64 : 104,
                            height: context.largeText ? 44 : 72,
                            padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
                            decoration: BoxDecoration(
                              gradient: photoStageGradient(context),
                              borderRadius: Corners.thumb,
                            ),
                            child: AppMedia(
                                kind: MediaKind.carThumb,
                                url: v.image,
                                decodeWidth: 104),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                WordSafeText(v.name(lang), style: titleStyle),
                                WordSafeText(
                                    [v.subtitle(lang), v.year ?? '']
                                        .where((x) => x.isNotEmpty)
                                        .join(' · '),
                                    style: capStyle),
                                // «Y/شهريًا · أو X كاش» — LowestMonthly.
                                if (v.showPrice && (v.minPrice ?? 0) > 0)
                                  PricePair(
                                    price: v.minPrice,
                                    car: FinanceCarKey.online(v),
                                    compact: true,
                                    showFrom: false,
                                    monthlyFirst: true,
                                  ),
                              ],
                            ),
                          ),
                          chevron(),
                        ],
                      ),
                  ]),
                ],
              ];
              final partSec = <Widget>[
                if (_partsLoading || _partHits.isNotEmpty) ...[
                  section(t.storeSearchParts),
                  if (_partsLoading && _partHits.isEmpty)
                    Semantics(
                      liveRegion: true,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        decoration: softCardDecoration(context, radius: 20),
                        child: Row(children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: scheme.onSurface,
                              backgroundColor: scheme.outline,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(t.storeSearchPartsLoading,
                                style: TextStyle(fontSize: TypeScale.label, color: ink2)),
                          ),
                        ]),
                      ),
                    )
                  else
                    group([
                      for (final p in _partHits)
                        row(
                          minHeight: 64,
                          onTap: () =>
                              showPartDetailSheet(context, part: p, lang: lang),
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(p.name(lang),
                                      maxLines: context.lines(1),
                                      overflow: context.clip,
                                      style: titleStyle),
                                  Text(p.productNo ?? '',
                                      textDirection: TextDirection.ltr,
                                      style: capStyle),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            PriceText(
                              price: p.effectivePrice,
                              currency: t.currency,
                              contactForPrice: t.homeContactForPrice,
                              fontSize: TypeScale.label,
                            ),
                          ],
                        ),
                    ]),
                ],
              ];
              final svcSec = <Widget>[
                if (svcs.isNotEmpty) ...[
                  section(t.storeSearchServices),
                  group([
                    for (final (icon, label, route) in svcs)
                      row(
                        minHeight: 52,
                        onTap: () {
                          final router = GoRouter.of(context);
                          Navigator.of(context).pop();
                          router.push(route);
                        },
                        children: [
                          iconGlyph(icon, size: 22, color: ink2),
                          const SizedBox(width: 12),
                          Expanded(child: Text(label, style: titleStyle)),
                          chevron(),
                        ],
                      ),
                  ]),
                ],
              ];
              if (wide) {
                // Fold / iPad: cars (+ services) start, parts end. No car
                // or service hits: the parts take the start column instead
                // of leaving it empty (L_iPad_StoreSearch).
                final partsOnly = carSec.isEmpty && svcSec.isEmpty;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: ListView(
                        padding: EdgeInsetsDirectional.fromSTEB(
                            width < 1000 ? 20 : 16, 0, width < 1000 ? 21 : 10, 40),
                        children: partsOnly
                            ? partSec
                            : [
                                ...carSec,
                                if (carSec.isNotEmpty && svcSec.isNotEmpty)
                                  const SizedBox(height: 14),
                                ...svcSec,
                              ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: EdgeInsetsDirectional.fromSTEB(
                            width < 1000 ? 21 : 10, 0, width < 1000 ? 20 : 16, 40),
                        children: partsOnly ? const [] : partSec,
                      ),
                    ),
                  ],
                );
              }
              // Board StoreSearch: «الكل N · سيارات N · قطع N · خدمات N»
              // chips narrow the results to one kind.
              final counts = [
                cars.length,
                _partHits.length,
                svcs.length,
              ];
              final kinds = [
                for (final (i, n) in counts.indexed)
                  if (n > 0) i + 1,
              ];
              final kind = kinds.contains(_kind) ? _kind : 0;
              final labels = [
                t.storeSearchAllN(counts.fold<int>(0, (a, b) => a + b)),
                for (final k in kinds)
                  switch (k) {
                    1 => t.storeSearchCarsN(counts[0]),
                    2 => t.storeSearchPartsN(counts[1]),
                    _ => t.storeSearchServicesN(counts[2]),
                  },
              ];
              return ListView(
                padding: EdgeInsets.fromLTRB(16, 0, 16, context.rs(40)),
                children: [
                  if (kinds.length > 1)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: FilterChipsRow(
                        labels: labels,
                        selectedIndex: kind == 0 ? 0 : kinds.indexOf(kind) + 1,
                        onSelected: (i) =>
                            setState(() => _kind = i == 0 ? 0 : kinds[i - 1]),
                      ),
                    ),
                  if (kind == 0 || kind == 1) ...carSec,
                  if (kind == 0 || kind == 2) ...partSec,
                  if (kind == 0 || kind == 3) ...svcSec,
                ],
              );
            },
          );

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (wide && width < 1000)
              // Fold: header + field sit in the start pane only.
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FractionallySizedBox(widthFactor: 0.5, child: header),
              )
            else
              header,
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}
