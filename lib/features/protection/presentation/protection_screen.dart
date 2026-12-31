import '../../../shared/widgets/field_focus.dart';
import 'package:flutter/material.dart';
import '../../../shared/icons/hj_icons.dart';
import '../../../shared/layout/fold_layout.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design/tokens.dart' show Corners, IconSizes;
import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/navigation/sheet_routes.dart'
    show SheetHandle, showAppModalSheet;
import '../../../shared/car_picker/car_picker_sheet.dart';
import '../../../shared/widgets/app_dropdown.dart';
import '../../../shared/widgets/back_header.dart';
import '../../../shared/widgets/app_states.dart';
import '../../account/data/account_repository.dart';
import '../../account/domain/account_models.dart';
import '../../account/presentation/garage_sheets.dart' show showAddCarSheet;
import '../../auth/bloc/auth_bloc.dart';
import '../../home/presentation/widgets/home_bits.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../../settings/bloc/theme_cubit.dart';
import '../bloc/protection_cubit.dart';
import '../data/protection_repository.dart';
import '../domain/protection_models.dart';
import 'protection_detail_sheet.dart';
import '../../../core/theme/app_palette.dart';
import 'protection_packages_view.dart';
import '../../../shared/widgets/app_media.dart';

/// Protection & shading — the website's "Protection & polishing" with the
/// reference layout: selected-car card + my-cars pills, tier package rows
/// (popular badge, price, select CTA), the "why us" grid and a sticky
/// book-now bar.
final class ProtectionScreen extends StatelessWidget {
  const ProtectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final brandKey = context.select((ThemeCubit c) => c.state.brandKey);
    return BlocProvider(
      key: ValueKey('protection-$brandKey'),
      create: (_) => ProtectionCubit(
        ProtectionRepository(sl<ApiClient>()),
        brandDbId: brandKey == 'lexus' ? '2' : '1',
      ),
      child: const _ProtectionView(),
    );
  }
}

final class _ProtectionView extends StatelessWidget {
  const _ProtectionView();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final state = context.watch<ProtectionCubit>().state;
    final cubit = context.read<ProtectionCubit>();

    return LayoutBuilder(
      builder: (context, c) {
        // iPad / Fold (mockup iPad_Protection, Fold_Protection): a
        // start-aligned large title; phones keep the centred back header.
        final wide = c.maxWidth >= ProtectionPackagesView.kProtFoldWidth;
        final ipad = c.maxWidth >= ProtectionPackagesView.kProtIpadWidth;
        // Board Fold_Protection: the title sits over the hero pane only
        // (the packages view places it there); iPad keeps it across.
        final fold = wide && !ipad;
        return Column(
          children: [
            if (!fold)
              SafeArea(
                bottom: false,
                child: wide
                    ? ProtWideHeader(
                        title: t.ghSvcProtection,
                        subtitle: ipad ? t.protInstallSub : null,
                      )
                    : BackHeader(title: t.ghSvcProtection),
              ),
            Expanded(
              child: switch (state.status) {
                ProtectionStatus.loading => SkeletonList(
                  itemCount: 4,
                  itemHeight: context.rs(120),
                ),
                ProtectionStatus.error => AppErrorState(
                  title: t.stateErrorTitle,
                  message: t.stateErrorBody,
                  retryLabel: t.stateRetry,
                  onRetry: cubit.load,
                ),
                ProtectionStatus.ready => const _Body(),
              },
            ),
          ],
        );
      },
    );
  }
}

/// Owns the signed-in user's garage: picks the first matching car
/// automatically, then shows the packages with a «لسيارتك … · تغيير» line
/// whose sheet offers my cars, add a car and any other model.
final class _Body extends StatefulWidget {
  const _Body();

  @override
  State<_Body> createState() => _BodyState();
}

final class _BodyState extends State<_Body> {
  Future<List<GarageCar>>? _future;
  int? _futureUser;
  bool _autoSelected = false;

  void _reload(int userId) => setState(() {
    _future = AccountRepository(sl<ApiClient>()).garage(userId);
    _futureUser = userId;
  });

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthBloc b) => b.state.user);
    // Owner rule: services are never hidden for lack of a car — a guest
    // sees the brand's general catalogue and picks the car at booking.
    if (user == null) {
      _catalogueOnce(context);
      return _content(context, const [], loading: false);
    }
    if (_future == null || _futureUser != user.userId) {
      _future = AccountRepository(sl<ApiClient>()).garage(user.userId);
      _futureUser = user.userId;
    }
    final brandKey = context.select((ThemeCubit c) => c.state.brandKey);
    final wantedDbId = brandKey == 'lexus' ? '2' : '1';
    return FutureBuilder<List<GarageCar>>(
      future: _future,
      builder: (context, snap) {
        // Every garage car of the brand — a car without a productTypeID
        // still resolves through its line name (selectForCar).
        final cars = (snap.data ?? const <GarageCar>[])
            .where((c) => c.brandDbId == wantedDbId)
            .toList();
        final done = snap.connectionState == ConnectionState.done;
        if (done && cars.isNotEmpty) {
          final cubit = context.read<ProtectionCubit>();
          if (!_autoSelected && cubit.state.modelId == null) {
            _autoSelected = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && cubit.state.modelId == null) {
                protSelectCar(cubit, cars.first);
              }
            });
          }
        } else if (done) {
          _catalogueOnce(context);
        }
        return _content(
          context,
          cars,
          loading: !done,
          onAdded: () => _reload(user.userId),
        );
      },
    );
  }

  /// No car: the brand's general catalogue, once.
  void _catalogueOnce(BuildContext context) {
    if (_autoSelected) return;
    _autoSelected = true;
    final cubit = context.read<ProtectionCubit>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && cubit.state.modelId == null && cubit.state.groupId == null) {
        cubit.showCatalogue(accept: (r) => r.services.any(protectsCar));
      }
    });
  }

  Widget _content(
    BuildContext context,
    List<GarageCar> cars, {
    required bool loading,
    VoidCallback? onAdded,
  }) {
    final t = AppLocalizations.of(context);
    final state = context.watch<ProtectionCubit>().state;
    final scheme = Theme.of(context).colorScheme;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final result = state.result;
    void change() => _openCarSheet(context, cars, onAdded);
    // General catalogue (guest / no car / a car without packages): the
    // line asks for the car instead of naming a sample model.
    final carLine = _CarLine(
      label: state.generic ? null : _carLabel(state, cars, lang),
      onChange: change,
    );

    Widget? empty;
    if (state.servicesLoading || (loading && result == null)) {
      empty = SkeletonList(itemCount: 3, itemHeight: context.rs(120));
    } else if (state.servicesFailed) {
      // r31 #28: couldn't load ≠ no packages for this car.
      empty = AppErrorState(
        key: const ValueKey('protection-services-error'),
        title: t.stateErrorTitle,
        message: t.stateErrorBody,
        retryLabel: t.stateRetry,
        onRetry: context.read<ProtectionCubit>().retryServices,
        compact: true,
      );
    } else if (result == null) {
      empty = Column(
        children: [
          if (cars.isNotEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(
                context.rs(16),
                context.rs(8),
                context.rs(16),
                0,
              ),
              child: carLine,
            ),
          const _ManualPicker(),
          Padding(
            padding: EdgeInsets.all(context.rs(32)),
            child: Column(
              children: [
                HjGlyphIcon(
                  HjGlyph.shieldCheck,
                  size: IconSizes.xl,
                  color: scheme.onSurfaceVariant,
                ),
                SizedBox(height: context.rs(10)),
                Text(
                  t.protPickToStart,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: context.rf(13),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    } else if (result.services.isEmpty) {
      empty = Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              context.rs(16),
              context.rs(8),
              context.rs(16),
              0,
            ),
            child: carLine,
          ),
          Padding(
            padding: EdgeInsets.all(context.rs(36)),
            child: Center(
              child: Text(t.protNoPackages, textAlign: TextAlign.center),
            ),
          ),
        ],
      );
    }

    if (empty != null) {
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          // Unfolded fold: full width.
          constraints: BoxConstraints(
            maxWidth: isFoldOpen(context) ? double.infinity : 640,
          ),
          child: ListView(
            padding: EdgeInsets.only(
              bottom: context.rs(24) + MediaQuery.paddingOf(context).bottom,
            ),
            children: [empty],
          ),
        ),
      );
    }
    final width = MediaQuery.sizeOf(context).width;
    final fold =
        width >= ProtectionPackagesView.kProtFoldWidth &&
        width < ProtectionPackagesView.kProtIpadWidth;
    return ProtectionPackagesView(
      header: fold
          ? SafeArea(
              bottom: false,
              child: ProtWideHeader(title: t.ghSvcProtection),
            )
          : null,
      // Key resets the selection when the catalog changes.
      key: ValueKey(
        'pkgs-${result!.services.length}-${result.services.firstOrNull?.id}',
      ),
      services: result.services,
      carLine: carLine,
      vehicleLabel: state.generic ? null : _carLabel(state, cars, lang),
      // The detail sheet's label also lands in the order note, so it stays
      // the picked catalog model (unchanged payload).
      // General catalogue: the car (model + year) is asked for at booking;
      // picking it reloads this model's own packages and prices.
      onBook: state.generic ? (_) => change() : (svc) => _book(
        context,
        svc,
        _carLabel(state, cars, lang),
        state.selectedModel == null
            ? null
            : '${state.selectedModel!.name(lang)} ${state.selectedModel!.year ?? ''}'
                  .trim(),
        _pickedVin(state, cars),
      ),
    );
  }

  /// «كامري 2024 · ABC 12••» for a garage car, else the picked model.
  static String? _carLabel(
    ProtectionState state,
    List<GarageCar> cars,
    String lang,
  ) {
    final car = state.groupId == null
        ? cars.where((c) => _isPicked(c, state, cars)).firstOrNull
        : null;
    if (car != null) {
      final name = protCarName(car, lang, groups: state.groups);
      final plate = car.maskedPlate(lang);
      // LTR-isolated so «ABC 12••» never reorders inside Arabic.
      return plate.isEmpty ? name : '$name · \u2066$plate\u2069';
    }
    final model = state.selectedModel;
    if (model == null) return null;
    // Board carline «كامري 2024»: the picked model's group name, not the
    // full trim («كامري جي ال اي 2.5 سيدان … 2024») that wraps.
    final group = (state.catalog?.byKey(state.groupId) ??
            state.catalog?.lineOfGroup(model.groupId))
        ?.name(lang);
    final short = protShortName(
      (group ?? '').isNotEmpty ? group! : model.name(lang),
      state.groups.map((g) => g.name(lang)),
    );
    final year = (model.year ?? '').trim();
    return year.isEmpty || short.contains(year) ? short : '$short $year';
  }

  void _openCarSheet(
    BuildContext context,
    List<GarageCar> cars,
    VoidCallback? onAdded,
  ) {
    final cubit = context.read<ProtectionCubit>();
    showAppModalSheet<void>(
      context,
      // Board ProtCarSheet: page-grey sheet, white groups on it.
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      builder: (sheetContext) => BlocProvider.value(
        value: cubit,
        child: _CarSheet(
          cars: cars,
          onAddCar: onAdded == null
              ? null
              : () {
                  Navigator.of(sheetContext).pop();
                  showAddCarSheet(context, onAdded: onAdded);
                },
        ),
      ),
    );
  }

  /// The VIN of the garage car the packages were picked for; null when a
  /// model was chosen by hand (the payment step then asks for it). The
  /// payment SP needs it: without a VIN it cannot create the order.
  static String? _pickedVin(ProtectionState state, List<GarageCar> cars) {
    if (state.groupId != null) return null;
    final v = cars
        .where((c) => _isPicked(c, state, cars))
        .firstOrNull
        ?.vin
        ?.trim();
    return (v == null || v.isEmpty) ? null : v;
  }

  static void _book(
    BuildContext context,
    ProtectionPackage svc,
    String? carName,
    String? vehicleLabel,
    String? vin,
  ) {
    // Detail sheet (price breakdown + sections) → website payment cycle.
    // The VIN was never passed, so every app protection payment reached
    // the SP without one and failed (2026-11-07).
    showProtectionDetailSheet(
      context,
      package: svc,
      vehicleLabel: vehicleLabel,
      carName: carName,
      vin: vin,
    );
  }
}

/// Resolves [c]'s packages: its productTypeID, else its line's other
/// trims (name matched in either language), else the general catalogue.
void protSelectCar(ProtectionCubit cubit, GarageCar c) => cubit.selectForCar(
  type: c.type,
  car: protCarKey(c),
  groupId: c.productGroupId,
  names: [c.groupEn, c.groupAr, c.modelEn, c.modelAr],
  year: c.year,
  accept: (r) => r.services.any(protectsCar),
);

/// Identity of a garage car in ProtCarSheet (the VIN, else the guid).
String protCarKey(GarageCar c) =>
    (c.vin ?? '').trim().isNotEmpty ? c.vin!.trim() : (c.guid ?? c.type ?? '');

/// ProtCarSheet single selection: the car the user picked; with no pick
/// recorded, the first car of the selected type only.
bool _isPicked(GarageCar c, ProtectionState state, List<GarageCar> cars) {
  // The picked car may resolve through another trim of its line, so the
  // recorded car identity wins over the productTypeID.
  final key = state.carKey;
  if (key != null) return protCarKey(c) == key;
  if (c.type != state.modelId) return false;
  return identical(cars.firstWhere((x) => x.type == state.modelId), c);
}

/// «كامري 2024» for a garage car: the alias, else the model without a
/// repeated brand, with the year only when the model name lacks it.
/// Collapses runs of spaces in data names («كامري  جي إل» → «كامري جي إل»).
String protClean(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();

/// The short model for a full trim name: the longest known group name the
/// trim starts with («كامري جي ال اي 2.5 …» → «كامري»), else the cleaned
/// name unchanged.
String protShortName(String full, Iterable<String> groupNames) {
  final name = protClean(full);
  String? best;
  for (final g in groupNames.map(protClean)) {
    if (g.isEmpty) continue;
    if ((name == g || name.startsWith('$g ')) &&
        (best == null || g.length > best.length)) {
      best = g;
    }
  }
  return best ?? name;
}

String protCarName(
  GarageCar car,
  String lang, {
  Iterable<MaintGroup> groups = const [],
}) {
  final alias = protClean(car.alias ?? '');
  final brand = car.brand(lang).trim();
  // Board carline «كامري 2024»: the short model group when the API has it,
  // not the long trim description that wraps to three lines.
  final group =
      ((lang == 'ar' ? car.groupAr : car.groupEn) ??
              car.groupEn ??
              car.groupAr ??
              '')
          .trim();
  var model = protClean(group.isNotEmpty ? group : car.model(lang));
  if (brand.isNotEmpty && model.startsWith(brand)) {
    model = model.substring(brand.length).trim();
  }
  if (group.isEmpty) {
    model = protShortName(model, groups.map((g) => g.name(lang)));
  }
  final name = model.isEmpty ? brand : model;
  final year = (car.year ?? '').trim();
  final line = year.isEmpty || name.contains(year) ? name : '$name $year';
  // A nicknamed car leads with the nickname, then «model year».
  return alias.isEmpty
      ? line
      : [alias, line].where((x) => x.isNotEmpty).join(' · ');
}

/// «لسيارتك كامري 2024 · ABC 12••» + «تغيير» (44pt) — mockup carline.
final class _CarLine extends StatelessWidget {
  const _CarLine({required this.label, required this.onChange});

  final String? label;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  if (label != null) TextSpan(text: '${t.protForYourCar} '),
                  TextSpan(
                    text: label ?? t.pkgPickCar,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ],
              ),
              style: TextStyle(
                fontSize: context.rf(13),
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          TextButton(
            onPressed: onChange,
            style: TextButton.styleFrom(
              minimumSize: const Size(44, 44),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              foregroundColor: AppPalette.of(context).link,
            ),
            child: Text(
              t.mbChange,
              style: TextStyle(
                fontSize: context.rf(13),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// «تغيير» sheet: my cars (radio rows), add a car, then any other model
/// through the group → model pickers. Picking anything closes it.
final class _CarSheet extends StatelessWidget {
  const _CarSheet({required this.cars, this.onAddCar});

  final List<GarageCar> cars;
  final VoidCallback? onAddCar;

  /// Board ProtCarSheet car row: 60×40 photo stage, name + plate, radio.
  Widget _carRow(BuildContext context, GarageCar c, String lang,
      ProtectionState state, ProtectionCubit cubit) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final on = state.groupId == null && _isPicked(c, state, cars);
    return Semantics(
      selected: on,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: InkWell(
        onTap: () {
          Navigator.of(context).pop();
          protSelectCar(cubit, c);
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 60,
                  height: 40,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: photoStageGradient(context),
                    ),
                    child: AppMedia(kind: MediaKind.carThumb, url: c.image, decodeWidth: 60),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(protCarName(c, lang),
                        style: TextStyle(
                            fontSize: context.rf(15),
                            fontWeight: FontWeight.w700)),
                    if (c.plate(lang).isNotEmpty)
                      // Partly hidden, like every plate in the app.
                      Text('${t.protPlate}: ${c.maskedPlate(lang)}',
                          style: TextStyle(
                              fontSize: context.rf(12),
                              color: scheme.onSurfaceVariant)),
                  ],
                ),
              ),
              // Picked: brand disc with a check; else a ring (shape, not
              // colour alone).
              Icon(
                on
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 24,
                color: on ? scheme.primary : scheme.outline,
              ),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final cubit = context.read<ProtectionCubit>();
    final state = context.watch<ProtectionCubit>().state;
    // Board `.sec`: 13pt regular, muted.
    TextStyle head() => TextStyle(
      fontSize: context.rf(13),
      fontWeight: FontWeight.w400,
      color: scheme.onSurfaceVariant,
    );
    return BlocListener<ProtectionCubit, ProtectionState>(
      listenWhen: (a, b) =>
          b.groupId != null && b.modelId != null && a.modelId != b.modelId,
      listener: (context, _) => Navigator.of(context).pop(),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: SheetHandle()),
              const SizedBox(height: 4),
              // Board: «اختر السيارة» title + a round close button.
              Row(children: [
                Expanded(
                  child: Semantics(
                    container: true,
                    header: true,
                    child: Text(t.homeSelectCar,
                        style: TextStyle(
                            fontSize: context.rf(22),
                            height: 1.35,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: () => Navigator.of(context).pop(),
                  style: IconButton.styleFrom(
                      backgroundColor: scheme.surface,
                      minimumSize: const Size(44, 44)),
                  icon: const Icon(Icons.close_rounded),
                ),
              ]),
              const SizedBox(height: 14),
              if (cars.isNotEmpty || onAddCar != null) ...[
                if (cars.isNotEmpty)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: 4,
                      bottom: 8,
                    ),
                    child: Text(
                      '${t.protMyCars} (${cars.length})',
                      style: head(),
                    ),
                  ),
                // Board: one white group — a 64pt row per car (photo, name,
                // plate, radio), then «أضف سيارة».
                Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: softCardDecoration(context, radius: 20),
                  child: Column(children: [
                    for (final (k, c) in cars.indexed) ...[
                      if (k > 0)
                        Divider(
                            height: 1, indent: 88, color: scheme.outlineVariant),
                      _carRow(context, c, lang, state, cubit),
                    ],
                    if (onAddCar != null) ...[
                      if (cars.isNotEmpty)
                        Divider(
                            height: 1, indent: 52, color: scheme.outlineVariant),
                      InkWell(
                        onTap: onAddCar,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 56),
                          child: Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(children: [
                              Icon(Icons.add_circle_outline_rounded,
                                  size: 24, color: scheme.onSurfaceVariant),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(t.acAddCarShort,
                                    style: TextStyle(
                                        fontSize: context.rf(15),
                                        fontWeight: FontWeight.w700)),
                              ),
                              Icon(Icons.chevron_right_rounded,
                                  color: scheme.onSurfaceVariant),
                            ]),
                          ),
                        ),
                      ),
                    ],
                  ]),
                ),
              ],
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 4, bottom: 6),
                child: Text(t.protOtherModel, style: head()),
              ),
              const _ManualPicker(padded: false, flat: true),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 4),
                child: Text(t.protCarSheetNote,
                    style: TextStyle(
                        fontSize: context.rf(12),
                        height: 1.5,
                        color: scheme.onSurfaceVariant)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The group → model dropdown card (guest fallback / another model).
final class _ManualPicker extends StatelessWidget {
  const _ManualPicker({this.padded = true, this.flat = false});

  final bool padded;

  /// Inside the change sheet: no card chrome around the two pickers.
  final bool flat;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final state = context.watch<ProtectionCubit>().state;
    final cubit = context.read<ProtectionCubit>();
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final models = state.modelOptions();

    // Board ProtCarSheet «اختيار موديل آخر»: one white group of two 60pt
    // caption rows (السيارة / الموديل), each opening the branded picker.
    {
      final scheme = Theme.of(context).colorScheme;
      final group = state.groups.where((g) => g.id == state.groupId).firstOrNull;
      final model = models.where((m) => m.id == state.modelId).firstOrNull;
      Widget row(String caption, String? value, String placeholder,
              VoidCallback? onTap) =>
          // Tapped / its picker open: the text fields' focus ring; the
          // chosen value in bold ink.
          FieldFocus(
            builder: (context, active, activate) => Semantics(
            button: true,
            enabled: onTap != null,
            child: InkWell(
              onTap: onTap == null
                  ? null
                  : () {
                      activate();
                      onTap();
                    },
              child: Container(
                foregroundDecoration: fieldRingDecoration(
                  context,
                  active: active && onTap != null,
                  radius: Corners.card,
                ),
                constraints: const BoxConstraints(minHeight: 60),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(caption,
                              style: TextStyle(
                                  fontSize: context.rf(12),
                                  color: scheme.onSurfaceVariant)),
                          SizedBox(height: context.rs(1)),
                          Text(value ?? placeholder,
                              style: TextStyle(
                                  fontSize: context.rf(15),
                                  fontWeight: value == null
                                      ? FontWeight.w400
                                      : FontWeight.w700,
                                  color: value == null
                                      ? scheme.onSurfaceVariant
                                          .withValues(alpha: 0.7)
                                      : scheme.onSurface)),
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
          );
      final card = Container(
        clipBehavior: Clip.antiAlias,
        decoration: softCardDecoration(context, radius: 20),
        child: Column(children: [
          row(t.acFieldCar, group?.name(lang), t.homeSelectCar, () async {
            final catalog = state.catalog;
            if (catalog == null) return;
            // Shared picker: current models by category (photo + years),
            // previous models collapsed, search.
            final line = await showCarPickerSheet(
              context,
              catalog: catalog,
              title: t.homeSelectCar,
              selectedKey: state.groupId,
            );
            if (line != null) cubit.selectGroup(line.key);
          }),
          Divider(height: 1, indent: 16, color: scheme.outlineVariant),
          row(
            t.acFieldModel,
            model == null
                ? null
                : protClean('${model.name(lang)} ${model.year ?? ''}'),
            state.groupId == null ? t.protPickCarFirst : t.homeSelectModel,
            state.groupId == null
                ? null
                : () async {
                    final v = await showAppPicker<String>(
                      context,
                      title: t.homeSelectModel,
                      selected: state.modelId,
                      items: [
                        for (final m in models)
                          AppDropdownItem(
                            value: m.id ?? '',
                            label: protClean('${m.name(lang)} ${m.year ?? ''}'),
                          ),
                      ],
                    );
                    if (v != null) cubit.selectModel(v);
                  },
          ),
        ]),
      );
      return padded
          ? Padding(
              padding: EdgeInsets.fromLTRB(
                context.rs(16),
                context.rs(16),
                context.rs(16),
                0,
              ),
              child: card,
            )
          : card;
    }
  }
}
