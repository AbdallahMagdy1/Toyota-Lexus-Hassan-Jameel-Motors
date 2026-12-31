import '../../usage/presentation/usage_more.dart'
    show AddCarUsageStep, persistAddCarUsage;
import '../../usage/presentation/usage_screens.dart' show usageRepo;
import '../../../shared/layout/text_lines.dart';
import '../../../core/theme/app_palette.dart';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/theme_factory.dart'
    show hairlineOf, kAppFontFamily;
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../shared/icons/hj_icons.dart';
import '../../../shared/car_picker/car_catalog.dart';
import '../../../shared/navigation/sheet_exit.dart';

import '../../../app/router/routes.dart';
import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/bidi.dart' show groupThousands;
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/navigation/sheet_routes.dart';
import '../../../shared/widgets/app_dropdown.dart';
import '../../../shared/widgets/segment_style.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../home/presentation/widgets/home_bits.dart';
import '../../protection/data/protection_repository.dart';
import '../../protection/domain/protection_models.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../../settings/bloc/theme_cubit.dart';
import '../data/account_repository.dart';
import '../domain/account_models.dart';
import 'maintenance_booking_sheet.dart';
import 'pm_schedule_sheet.dart';
import 'widgets/garage_car_status.dart';
import '../../../shared/widgets/ltr_input.dart';
import '../../../shared/widgets/copyable_value.dart';
import '../../../shared/widgets/app_media.dart';
import '../../../core/design/tokens.dart';
import 'widgets/recall_widgets.dart';
import '../../../shared/widgets/action_pair.dart';

/* ═══════════════════════════ Add car ═══════════════════════════ */

/// Two paths, per the spec: "I own a car" → pickers + VIN + name → register;
/// "I don't" → the online store.
void showAddCarSheet(BuildContext context, {VoidCallback? onAdded}) {
  showAppModalSheet<void>(
    context,
    backgroundColor: sheetSurface(context),
    builder: (_) => BlocProvider(
      create: (_) => _AddCarCubit(
        AccountRepository(sl<ApiClient>()),
        ProtectionRepository(sl<ApiClient>()),
        userId: sl<AuthBloc>().state.user?.userId ?? 0,
        // The app's brand is picked first (L_AddCar_Form: Lexus).
        brandDbId: sl<ThemeCubit>().state.brandKey == 'lexus' ? '2' : '1',
      ),
      child: _AddCarView(onAdded: onAdded),
    ),
  );
}

enum _AddPhase { choose, form, busy, done, failed }

final class _AddCarState extends Equatable {
  const _AddCarState({
    this.phase = _AddPhase.choose,
    this.groups = const [],
    this.models = const [],
    this.brandDbId = '1',
    this.year,
    this.groupId,
    this.modelId,
    this.reason,
  });

  final _AddPhase phase;
  final List<MaintGroup> groups;
  final List<MaintModel> models;
  final String brandDbId; // 1 Toyota / 2 Lexus
  final String? year;
  final String? groupId;
  final String? modelId; // productTypeID

  final String? reason;

  List<String> years() {
    final ys =
        groups
            .where((g) => g.brandId == brandDbId)
            .map((g) => g.year ?? '')
            .where((y) => y.isNotEmpty)
            .toSet()
            .toList()
          ..sort((a, b) => b.compareTo(a));
    return ys;
  }

  List<MaintGroup> groupOptions() {
    final seen = <String>{};
    return groups
        .where(
          (g) =>
              g.brandId == brandDbId &&
              (year == null || g.year == year) &&
              seen.add('${g.nameEn}'.toUpperCase()),
        )
        .toList();
  }

  List<MaintModel> modelOptions() {
    if (groupId == null) return const [];
    final seen = <String>{};
    return models
        .where(
          (m) =>
              m.groupId == groupId &&
              (year == null || m.year == year) &&
              (m.id ?? '').isNotEmpty &&
              seen.add(m.id!),
        )
        .toList();
  }

  _AddCarState copyWith({
    _AddPhase? phase,
    List<MaintGroup>? groups,
    List<MaintModel>? models,
    String? brandDbId,
    String? Function()? year,
    String? Function()? groupId,
    String? Function()? modelId,
    String? Function()? reason,
  }) => _AddCarState(
    phase: phase ?? this.phase,
    groups: groups ?? this.groups,
    models: models ?? this.models,
    brandDbId: brandDbId ?? this.brandDbId,
    year: year == null ? this.year : year(),
    groupId: groupId == null ? this.groupId : groupId(),
    modelId: modelId == null ? this.modelId : modelId(),
    reason: reason == null ? this.reason : reason(),
  );

  @override
  List<Object?> get props => [
    phase,
    groups,
    models,
    brandDbId,
    year,
    groupId,
    modelId,
    reason,
  ];
}

final class _AddCarCubit extends Cubit<_AddCarState> {
  _AddCarCubit(
    this._account,
    this._protection, {
    required this.userId,
    String brandDbId = '1',
  }) : super(_AddCarState(brandDbId: brandDbId)) {
    _load();
  }

  final AccountRepository _account;
  final ProtectionRepository _protection;
  final int userId;

  final vin = TextEditingController();
  final plate = TextEditingController();
  final alias = TextEditingController();

  Future<void> _load() async {
    final (groups, models) = await _protection.settings();
    if (isClosed) return;
    // Toyota / Lexus through the shared picker catalogue (one name per
    // line, current models first, years newest first); other brands as sent.
    List<MaintGroup> lines(String b) => CarCatalog.build(
      groups: groups,
      models: models,
      brandDbId: b,
    ).asGroups(b);
    emit(
      state.copyWith(
        groups: [
          ...lines('1'),
          ...lines('2'),
          ...groups.where((g) => g.brandId != '1' && g.brandId != '2'),
        ],
        models: models,
      ),
    );
  }

  void startForm() => emit(state.copyWith(phase: _AddPhase.form));
  void selectBrand(String id) => emit(
    state.copyWith(
      brandDbId: id,
      year: () => null,
      groupId: () => null,
      modelId: () => null,
    ),
  );
  void selectYear(String? y) => emit(
    state.copyWith(year: () => y, groupId: () => null, modelId: () => null),
  );
  void selectGroup(String? id) =>
      emit(state.copyWith(groupId: () => id, modelId: () => null));
  void selectModel(String? id) => emit(state.copyWith(modelId: () => id));

  Future<void> submit() async {
    final v = vin.text.trim().toUpperCase();
    if (v.length != 17 || state.groupId == null || state.year == null) {
      emit(state.copyWith(phase: _AddPhase.failed, reason: () => 'invalid'));
      return;
    }
    emit(state.copyWith(phase: _AddPhase.busy, reason: () => null));
    final p = plate.text.trim();
    final (ok, reason) = await _account.addCar({
      'userId': userId,
      'brand': state.brandDbId,
      'productGroupId': state.groupId,
      'modelId': state.year,
      'carId': state.modelId,
      'structureNo': v,
      'boardNoAr': p.isEmpty ? null : p,
      'boardNoEn': p.isEmpty ? null : p,
      'alias': alias.text.trim().isEmpty ? null : alias.text.trim(),
    });
    if (isClosed) return;
    emit(
      state.copyWith(
        phase: ok ? _AddPhase.done : _AddPhase.failed,
        reason: () => reason,
      ),
    );
  }

  @override
  Future<void> close() {
    vin.dispose();
    plate.dispose();
    alias.dispose();
    return super.close();
  }
}

/// Mockup L_AddCar_*: Lexus cars and models read as their Latin codes
/// («ES», «ES 300h F SPORT») in both languages, Toyota ones in the UI
/// language («كامري»). The catalog's English name drops its «Lexus »
/// prefix; without one the localized name stays.
@visibleForTesting
String addCarCatalogLabel(String localized, String? nameEn, {required bool lexus}) {
  final en = (nameEn ?? '').trim();
  if (!lexus || en.isEmpty) return localized;
  final bare = en.replaceFirst(RegExp(r'^lexus(\s+|$)', caseSensitive: false), '').trim();
  return bare.isEmpty ? localized : bare;
}

final class _AddCarView extends StatelessWidget {
  const _AddCarView({this.onAdded});

  final VoidCallback? onAdded;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.watch<_AddCarCubit>();
    final state = cubit.state;
    final lang = context.watch<LocaleCubit>().state.languageCode;

    // Mockup AddCar_Done: ink check, title, what it unlocks, «تم».
    if (state.phase == _AddPhase.done) {
      final g = state.groupOptions().where((x) => x.id == state.groupId);
      final name = [
        g.isEmpty
            ? ''
            : addCarCatalogLabel(
                g.first.name(lang),
                g.first.nameEn,
                lexus: state.brandDbId == '2',
              ),
        state.year ?? '',
      ].where((x) => x.trim().isNotEmpty).join(' ');
      // Usage profiles (flag off): step 2/2 «كيف تستخدم سيارتك غالبًا؟»
      // before the done page (board AddCar_Usage); «تخطَّ» allowed.
      if (usageRepo() != null) {
        return _UsageStepGate(
          carId: cubit.vin.text.trim().toUpperCase(),
          done: GarageSheetFrame(
            children: [
              GarageSuccess(
                title: t.acAddCarDoneTitle,
                body: name.isEmpty
                    ? t.acAddCarDoneBodyGeneric
                    : t.acAddCarDoneBody(name),
                cta: t.commonDone,
                onDone: () {
                  Navigator.of(context).pop();
                  onAdded?.call();
                },
              ),
            ],
          ),
        );
      }
      return GarageSheetFrame(
        children: [
          GarageSuccess(
            title: t.acAddCarDoneTitle,
            body: name.isEmpty
                ? t.acAddCarDoneBodyGeneric
                : t.acAddCarDoneBody(name),
            cta: t.commonDone,
            onDone: () {
              Navigator.of(context).pop();
              onAdded?.call();
            },
          ),
        ],
      );
    }

    // Mockup AddCar_Choose: owns a car → form; doesn't → the store.
    if (state.phase == _AddPhase.choose) {
      return GarageSheetFrame(
        title: t.acAddCarTitle,
        sub: t.acAddCarSub,
        children: [
          FilledButton.icon(
            style: garagePrimaryButton(context),
            onPressed: cubit.startForm,
            icon: const Icon(Icons.add_rounded, size: IconSizes.m),
            label: Text(t.acHaveCar),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            style: garageSecondaryButton(context),
            onPressed: () {
              goFromSheet(context, Routes.onlineStore, push: true);
            },
            icon: const HjGlyphIcon(HjGlyph.store, size: IconSizes.m),
            label: ButtonText(t.acNoCar),
          ),
        ],
      );
    }

    final vinLen = cubit.vin.text.trim().length;
    final vinError = state.phase != _AddPhase.failed
        ? null
        : switch (state.reason) {
            'duplicate_vin' => t.acDuplicateVin,
            'invalid_vin' => t.acInvalidVin,
            'invalid' => vinLen != 17 ? t.acInvalidVin : null,
            _ => null,
          };
    final pickError =
        state.phase == _AddPhase.failed &&
            state.reason == 'invalid' &&
            (state.year == null || state.groupId == null)
        ? t.acCompleteFields
        : null;
    final otherError =
        state.phase == _AddPhase.failed &&
            !{'duplicate_vin', 'invalid_vin', 'invalid'}.contains(state.reason)
        ? t.offersSubmitFailed
        : null;

    // Mockup AddCar_Form: brand chips, one group of picker rows, the VIN
    // field with its counter, plate + nickname side by side, sticky CTA.
    return GarageSheetFrame(
      title: t.acRegisterCar,
      // Board AddCar_Form: a tall sheet (top ≈ 96) with the CTA pinned.
      tall: true,
      footer: FilledButton(
        style: garagePrimaryButton(context),
        onPressed: state.phase == _AddPhase.busy
            ? null
            : () => context.read<_AddCarCubit>().submit(),
        child: state.phase == _AddPhase.busy
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              )
            : Text(t.acAddCarCta),
      ),
      children: [
        Semantics(
          container: true,
          // A Wrap: at 2× on 320 the two chips (the chosen one with its
          // check) flow onto a second row instead of overflowing.
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (id, label) in [('1', 'Toyota'), ('2', 'Lexus')])
                _BrandChip(
                  label: label,
                  selected: state.brandDbId == id,
                  onTap: () => cubit.selectBrand(id),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GarageGroup(
          children: [
            AppDropdownRow<String>(
              label: t.offersYear,
              value: state.year,
              items: [
                for (final y in state.years())
                  AppDropdownItem(value: y, label: y),
              ],
              onChanged: cubit.selectYear,
            ),
            AppDropdownRow<String>(
              label: t.acFieldCar,
              sheetTitle: t.homeSelectCar,
              value: state.groupId,
              items: [
                for (final g in state.groupOptions())
                  AppDropdownItem(
                    value: g.id ?? '',
                    label: addCarCatalogLabel(
                      g.name(lang),
                      g.nameEn,
                      lexus: state.brandDbId == '2',
                    ),
                  ),
              ],
              onChanged: cubit.selectGroup,
            ),
            AppDropdownRow<String>(
              label: t.acFieldModel,
              sheetTitle: t.homeSelectModel,
              value: state.modelId,
              enabled: state.groupId != null,
              items: [
                for (final m in state.modelOptions())
                  AppDropdownItem(
                    value: m.id ?? '',
                    // FSI…PDI: a Latin model name stays one isolated run,
                    // so the year keeps its place after it in Arabic.
                    label:
                        '\u2068${addCarCatalogLabel(m.name(lang), m.nameEn, lexus: state.brandDbId == '2')}\u2069 · ${m.year ?? ''}'
                            .trim(),
                  ),
              ],
              onChanged: cubit.selectModel,
            ),
          ],
        ),
        if (pickError != null) ...[
          const SizedBox(height: 6),
          GarageError(pickError),
        ],
        const SizedBox(height: 14),
        GarageField(
          controller: cubit.vin,
          label: t.acVin,
          maxLength: 17,
          ltr: true,
          caps: true,
          counterMax: 17,
          help: t.acVinHelp,
          error: vinError,
        ),
        const SizedBox(height: 10),
        // Large text: the plate and the car's name stack, each full width
        // (side by side the plate «3C 1287» was cut and the hint ran to
        // three lines).
        Flex(
          direction: context.largeText ? Axis.vertical : Axis.horizontal,
          crossAxisAlignment: context.largeText
              ? CrossAxisAlignment.stretch
              : CrossAxisAlignment.start,
          children: [
            expandedUnless(
              context.largeText,
              GarageField(
                controller: cubit.plate,
                label: t.acPlateOptional,
                ltr: true,
              ),
            ),
            const SizedBox(width: 10, height: 10),
            expandedUnless(
              context.largeText,
              GarageField(
                controller: cubit.alias,
                label: t.acAliasOptional,
                hint: t.acAliasHint,
                maxLength: 40,
              ),
            ),
          ],
        ),
        if (otherError != null) ...[
          const SizedBox(height: 10),
          GarageError(otherError),
        ],
      ],
    );
  }
}

/// Toyota / Lexus pill (mockup brand chips: 44 tall): the shared choice
/// chip ([SegmentOption] — raised pill, check, bold label, `selected`).
final class _BrandChip extends StatelessWidget {
  const _BrandChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minWidth: 64),
    child: SegmentOption(
      label: label,
      selected: selected,
      onTrack: false,
      radius: Corners.pill,
      hPadding: 20,
      labelDirection: TextDirection.ltr,
      onTap: onTap,
    ),
  );
}

/* ═══════════════════════ Meter reading ═══════════════════════ */

/// Customer odometer update — branch readings are never replaced; the newest
/// reading wins at read time with its source shown.
///
/// [initialKm] prefills the field with the reading the caller shows (Home
/// «آخر قراءة»), selected so typing replaces it.
void showMeterSheet(
  BuildContext context, {
  required GarageCar car,
  VoidCallback? onSaved,
  int? initialKm,
}) {
  showAppModalSheet<void>(
    context,
    backgroundColor: sheetSurface(context),
    builder: (_) => BlocProvider(
      create: (_) => _MeterCubit(
        AccountRepository(sl<ApiClient>()),
        car: car,
        userId: sl<AuthBloc>().state.user?.userId ?? 0,
      )..prefill(initialKm),
      child: _MeterView(car: car, onSaved: onSaved),
    ),
  );
}

final class _MeterState extends Equatable {
  const _MeterState({
    this.busy = false,
    this.error,
    this.latestKnown,
    this.done = false,
  });

  final bool busy;
  final String? error; // invalid | lower_than_last
  final int? latestKnown;
  final bool done;

  @override
  List<Object?> get props => [busy, error, latestKnown, done];
}

final class _MeterCubit extends Cubit<_MeterState> {
  _MeterCubit(this._repo, {required this.car, required this.userId})
    : super(const _MeterState());

  final AccountRepository _repo;
  final GarageCar car;
  final int userId;
  final controller = TextEditingController();

  void prefill(int? km) {
    if (km == null || km <= 0) return;
    // CarMeter board: «45,120» (ThousandsFormatter keeps it while typing).
    final text = groupThousands('$km');
    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection(baseOffset: 0, extentOffset: text.length),
    );
  }

  Future<void> save() async {
    final v = int.tryParse(ungroupDigits(controller.text));
    if (v == null || v <= 0) {
      emit(const _MeterState(error: 'invalid'));
      return;
    }
    emit(const _MeterState(busy: true));
    final (ok, reason, latest) = await _repo.addMeterReading(
      vin: car.vin ?? '',
      userId: userId,
      reading: v,
    );
    if (isClosed) return;
    emit(
      ok
          ? const _MeterState(done: true)
          : _MeterState(error: reason ?? 'invalid', latestKnown: latest),
    );
  }

  @override
  Future<void> close() {
    controller.dispose();
    return super.close();
  }
}

final class _MeterView extends StatelessWidget {
  const _MeterView({required this.car, this.onSaved});

  final GarageCar car;
  final VoidCallback? onSaved;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.watch<_MeterCubit>();
    final state = cubit.state;

    final error = switch (state.error) {
      null => null,
      'lower_than_last' when state.latestKnown != null => t.acLowerReading(
        formatPrice(state.latestKnown!.toDouble()),
      ),
      _ => t.acInvalidReading,
    };

    // Mockup CarMeter(+_Error): title + last verified reading, the field
    // with «كم», a help line (or the error), «حفظ القراءة».
    // Saved: pop THIS sheet exactly once, and only while it is the top
    // route. Popping from build() re-ran on every rebuild while the sheet
    // closed, and a pop from a route that is no longer on top closes the
    // route above or under it instead.
    return BlocListener<_MeterCubit, _MeterState>(
      listenWhen: (a, b) => !a.done && b.done,
      listener: (context, _) {
        final route = ModalRoute.of(context);
        if (route != null && route.isCurrent) {
          Navigator.of(context).pop();
          onSaved?.call();
        }
      },
      child: GarageSheetFrame(
      title: t.acUpdateMeter,
      sub: car.meterReading == null
          ? null
          : t.acLastBranchReading(formatPrice(car.meterReading!.toDouble())),
      footer: FilledButton(
        style: garagePrimaryButton(context),
        onPressed: state.busy ? null : cubit.save,
        child: state.busy
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              )
            : Text(t.acMeterSave),
      ),
      children: [
        GarageField(
          controller: cubit.controller,
          label: t.acCurrentKm,
          number: true,
          autofocus: true,
          ltr: true,
          suffix: t.acKm,
          help: t.acMeterHelp,
          helpOutside: true,
          error: error,
        ),
      ],
      ),
    );
  }
}

/* ═══════════════════════ Vehicle hub ═══════════════════════ */

/// Compact Vehicle Hub — overview + next-PM (backend-computed) + actions.
/// [onChanged] fires after edits that alter the garage (e.g. renaming).
/// CarHub sheet height: from 53 under the top inset to the bottom (board
/// top ≈ 97 on an 844 phone with a 44 status bar), within 80–95%.
@visibleForTesting
double carHubHeightFactor(Size window, double topInset) {
  if (window.height <= 0) return 0.8;
  return ((window.height - topInset - 53) / window.height).clamp(0.8, 0.95);
}

void showVehicleHubSheet(
  BuildContext context, {
  required GarageCar car,
  VoidCallback? onChanged,
}) {
  showHeroBottomSheet<void>(
    context,
    // Board CarHub: the sheet tops out just under the 53pt page header.
    heightFactor: carHubHeightFactor(
      MediaQuery.sizeOf(context),
      MediaQuery.paddingOf(context).top,
    ),
    builder: (_) => _VehicleHub(car: car, onChanged: onChanged),
  );
}

final class _VehicleHub extends StatefulWidget {
  const _VehicleHub({required this.car, this.onChanged});

  final GarageCar car;
  final VoidCallback? onChanged;

  @override
  State<_VehicleHub> createState() => _VehicleHubState();
}

final class _VehicleHubState extends State<_VehicleHub> {
  /// Locally applied nickname so the open hub reflects a rename instantly
  /// (the garage refresh happens behind it via [_VehicleHub.onChanged]).
  String? _alias;

  void _rename(AppLocalizations t) {
    showRenameCarSheet(
      context,
      car: widget.car,
      onRenamed: (alias) {
        if (!mounted) return;
        setState(() => _alias = alias);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(t.alSaved)));
        widget.onChanged?.call();
      },
    );
  }

  late Future<NextPm?> _nextPm = _loadNextPm();

  /// A reading or the schedule basis changed: refetch the next service
  /// (and let the garage behind refresh too).
  void _carDataChanged() {
    if (mounted) setState(() => _nextPm = _loadNextPm());
    widget.onChanged?.call();
  }

  void _openSchedule() => showPmScheduleSheet(
    context,
    car: widget.car,
    onChanged: _carDataChanged,
  );

  Future<NextPm?> _loadNextPm() async {
    final car = widget.car;
    if ((car.vin ?? '').isEmpty || (car.modelCode ?? '').trim().isEmpty) {
      return null;
    }
    final repo = AccountRepository(sl<ApiClient>());
    final userId = sl<AuthBloc>().state.user?.userId;
    final live = await repo.nextPm(
      vin: car.vin!,
      modelCode: car.modelCode!.trim(),
      userId: userId,
    );
    if (live?.nextPmkm != null || userId == null) return live;
    // The home snapshot already carries NextPM for the active car.
    final home = await repo.cachedHomeDisk(userId);
    return home?.car?.vin == car.vin ? home?.nextPm : live;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;
    final car = widget.car;
    // [copy] names an identifier (VIN, plate): its value gets the shared
    // copy button + long-press copy.
    Widget detail(String k, String v, {Widget? action, String? copy}) =>
        Container(
      constraints: const BoxConstraints(minHeight: 46),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: hairlineOf(scheme))),
      ),
      // An ID never breaks mid-value («JTDB / 00000 / …» at 2× text):
      // when label + value + copy don't fit one line, the value drops
      // under its label with the full width.
      child: LayoutBuilder(builder: (context, box) {
        final keyStyle = TextStyle(
          fontSize: context.rf(12.5),
          color: scheme.onSurfaceVariant,
        );
        final scaler = MediaQuery.textScalerOf(context);
        double w(String text, double size, FontWeight weight) {
          final tp = TextPainter(
            text: TextSpan(
              text: text,
              style: TextStyle(
                fontFamily: kAppFontFamily,
                fontSize: size,
                fontWeight: weight,
              ),
            ),
            textDirection: Directionality.of(context),
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          final r = tp.width;
          tp.dispose();
          return r;
        }

        final need = w(k, keyStyle.fontSize!, FontWeight.w400) +
            12 +
            w(v, context.rf(TypeScale.label), FontWeight.w700) +
            (copy != null ? 52 : 0) +
            (action != null ? 120 : 0);
        final stacked = need > box.maxWidth;
        // Stacked and still wider than its line (a 17-char VIN at 2x on
        // 320): the value scales down to one line instead of splitting
        // a digit off. The tracking CopyableValue adds is counted too.
        final valueSize = context.rf(TypeScale.label);
        final room = box.maxWidth -
            (copy != null ? 52 : 0) -
            (action != null ? 128 : 0);
        final valueWidth = w(v, valueSize, FontWeight.w700) +
            scaler.scale(0.3) * v.length;
        final fitSize = stacked && valueWidth > room
            ? valueSize * room / valueWidth * 0.98
            : valueSize;
        final row = Row(
        children: [
          if (!stacked) ...[Text(k, style: keyStyle), const SizedBox(width: 12)],
          // The value takes all the room left (a full 17-char VIN fits),
          // pushed to the end; ellipsis only when it truly overflows.
          Expanded(
            child: Align(
              alignment: stacked
                  ? AlignmentDirectional.centerStart
                  : AlignmentDirectional.centerEnd,
              child: copy != null && v != '—'
                  ? CopyableValue(
                      label: copy,
                      value: v,
                      showLabel: false,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: fitSize,
                        fontWeight: FontWeight.w700,
                      ),
                    )
                  : Text(
                      v,
                      textDirection: TextDirection.ltr,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: fitSize,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
          if (action != null) ...[const SizedBox(width: 8), action],
        ],
      );
        if (!stacked) return row;
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(k, style: keyStyle),
              row,
            ],
          ),
        );
      }),
    );

    // Mockup CarHub: stage, name + pencil, the next-service card, the
    // details card (meter row with «تحديث»), book + two secondary actions.
    return Material(
      color: sheetSurface(context),
      child: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            const Center(child: SheetHandle()),
            const SizedBox(height: 12),
            // The car is the sheet's hero: a tall stage, the car filling
            // its width on a soft ground shadow.
            Container(
              height: context.rs(196),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: photoStageGradient(context),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PositionedDirectional(
                    start: context.rs(40),
                    end: context.rs(40),
                    bottom: context.rs(14),
                    height: context.rs(26),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          colors: [
                            MediaInk.scrim.withValues(alpha: 0.28),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      context.rs(10),
                      context.rs(16),
                      context.rs(10),
                      context.rs(14),
                    ),
                    child: AppMedia(kind: MediaKind.carCard, url: car.image, decodeWidth: 400),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Large text: the rename pill under the name («كامر/ي» broke
            // beside it at 2× on 320).
            Flex(
              direction: context.largeText ? Axis.vertical : Axis.horizontal,
              crossAxisAlignment: context.largeText
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.center,
              children: [
                expandedUnless(
                  context.largeText,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        // The nickname when set, else «model year».
                        car.carTitle(lang, aliasOverride: _alias),
                        maxLines: context.lines(1),
                        overflow: context.clip,
                        style: TextStyle(
                          fontSize: context.rf(21),
                          height: 1.25,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        // FeatureFlags.garageCarStatus: «… · فضي معدني».
                        // Mockup CarHub: the model line (the user's own
                        // name for the car when they set one).
                        garageCarSubtitle(
                          car,
                          car.carSubtitle(lang, aliasOverride: _alias) ??
                              garageModelLine(car, lang),
                          lang,
                        ),
                        maxLines: context.lines(2),
                        overflow: context.clip,
                        style: TextStyle(
                          fontSize: context.rf(12.5),
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      // FeatureFlags.recalls: «استدعاء» / «مجدول».
                      RecallTag(car: car),
                    ],
                  ),
                ),
                const SizedBox(width: 10, height: 10),
                // Owner: the rename entry must be easy to find — a labelled
                // «تسمية السيارة» pill, not a bare pencil.
                TextButton.icon(
                  // Board: the disc is the sheet's own surface — in dark mode
                  // a bare pencil (the sheet there is the surface colour).
                  // A compact tonal pill (both themes) so it reads as an
                  // action without outweighing the car's name.
                  style: TextButton.styleFrom(
                    backgroundColor: scheme.brightness == Brightness.dark
                        ? scheme.surfaceContainerHighest
                        : scheme.surface,
                    foregroundColor: scheme.onSurface,
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: StadiumBorder(
                      side: BorderSide(color: hairlineOf(scheme)),
                    ),
                    textStyle: TextStyle(
                      fontFamily: kAppFontFamily,
                      fontSize: context.rf(TypeScale.label),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onPressed: () => _rename(t),
                  icon: const Icon(Icons.edit_outlined, size: IconSizes.s),
                  label: Text(t.acNameCar),
                ),
              ],
            ),
            FutureBuilder<NextPm?>(
              future: _nextPm,
              builder: (context, snap) {
                final pm = snap.data;
                final next = pm?.nextPmkm;
                // The card opens the schedule, so it also shows when the
                // car is past the plan or the next step needs a reading.
                if (pm == null ||
                    (next == null &&
                        !pm.pastPlan &&
                        !pm.needsReading)) {
                  return const SizedBox(height: 14);
                }
                final left = pm.remainingKM;
                final progress = pm.progress;
                return Padding(
                  padding: const EdgeInsets.only(top: 14, bottom: 14),
                  child: Material(
                    color: scheme.surface,
                    borderRadius: Corners.card,
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: _openSchedule,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: scheme.primary.withValues(
                                      alpha: 0.12,
                                    ),
                                    borderRadius: Corners.control,
                                  ),
                                  child: HjGlyphIcon(
                                    HjGlyph.tool,
                                    size: IconSizes.m,
                                    color: scheme.primary,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        t.acNextService,
                                        style: TextStyle(
                                          fontSize: context.rf(TypeScale.small),
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                      Text(
                                        next != null
                                            ? t.acNextServiceKm(
                                                formatPrice(next.toDouble()),
                                              )
                                            : pm.pastPlan
                                            ? t.svcPlanPastPlanShort
                                            : t.acPmNeedsReading,
                                        style: TextStyle(
                                          fontSize: context.rf(
                                            next != null ? 15 : 13.5,
                                          ),
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (next != null && left != null)
                                  Text(
                                    left >= 0
                                        ? t.acKmLeft(
                                            formatPrice(left.toDouble()),
                                          )
                                        : t.acKmOverdue(
                                            formatPrice((-left).toDouble()),
                                          ),
                                    style: TextStyle(
                                      fontSize: context.rf(TypeScale.small),
                                      color: left < 0
                                          ? scheme.error
                                          : scheme.onSurfaceVariant,
                                    ),
                                  ),
                                // Opens the full schedule (steps + basis).
                                Semantics(
                                  label: t.svcPlanOpenA11y,
                                  child: Icon(
                                    Icons.chevron_right_rounded,
                                    size: IconSizes.m,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            if (progress != null) ...[
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: Corners.pill,
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 6,
                                  color: scheme.primary,
                                  backgroundColor: scheme.outlineVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: Corners.card,
              ),
              clipBehavior: Clip.antiAlias,
              child: Transform.translate(
                offset: const Offset(0, -1),
                child: Column(
                  children: [
                    detail(t.acVin, car.vin ?? '—', copy: t.cpyVin),
                    detail(
                      t.acPlate,
                      car.plate(lang).isEmpty ? '—' : car.plate(lang),
                      copy: t.cpyPlate,
                    ),
                    detail(t.acModelCode, (car.modelCode ?? '—').trim()),
                    detail(
                      t.acLastMaintenance,
                      car.maintenanceLastDate == null
                          ? '—'
                          : car.maintenanceLastDate!
                                .toIso8601String()
                                .substring(0, 10),
                    ),
                    // The reading the next service is worked out from (the
                    // newest of the branch's and the customer's), not only
                    // the garage row's branch reading.
                    FutureBuilder<NextPm?>(
                      future: _nextPm,
                      builder: (context, snap) {
                        final km =
                            snap.data?.currentOdometer ?? car.meterReading;
                        return detail(
                      t.acMeter,
                      km == null
                          ? '—'
                          : '${formatPrice(km.toDouble())} ${t.acKm}',
                      action: (car.vin ?? '').isEmpty
                          ? null
                          : Semantics(
                              button: true,
                              label: t.acMeterUpdateA11y,
                              excludeSemantics: true,
                              onTap: () => showMeterSheet(
                                context,
                                car: car,
                                initialKm: km,
                                onSaved: _carDataChanged,
                              ),
                              child: TextButton(
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(44, 44),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  foregroundColor: AppPalette.of(context).link,
                                  textStyle: TextStyle(
                                    fontFamily: kAppFontFamily,
                                    fontSize: context.rf(TypeScale.label),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                onPressed: () => showMeterSheet(
                                  context,
                                  car: car,
                                  initialKm: km,
                                  onSaved: _carDataChanged,
                                ),
                                child: Text(t.acMeterUpdate),
                              ),
                            ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: garagePrimaryButton(context),
              onPressed: () => showMaintenanceBookingSheet(context, car: car),
              icon: const Icon(Icons.calendar_today_outlined, size: 18),
              label: Text(t.acBookService),
            ),
            const SizedBox(height: 10),
            // Two equal secondary actions, one line each; stacked when a
            // label would not fit (owner 11-02: never shrink or wrap a
            // label — the shared ActionPair rule).
            ActionPair(
              primaryLabel: t.ghSvcProtection,
              secondaryLabel: t.ghSvcParts,
              labelStyle:
                  Theme.of(context).textTheme.labelLarge ?? const TextStyle(),
              // Padding, the 20 pt glyph and its gap.
              hPadding: 16 + IconSizes.m + 8,
              gap: 10,
              primaryStart: true,
              primary: OutlinedButton.icon(
                style: garageSecondaryButton(context),
                onPressed: () {
                  goFromSheet(context, Routes.protection, push: true);
                },
                icon: const HjGlyphIcon(HjGlyph.shieldCheck, size: IconSizes.m),
                label: Text(t.ghSvcProtection, textAlign: TextAlign.center),
              ),
              secondary: OutlinedButton.icon(
                style: garageSecondaryButton(context),
                onPressed: () {
                  goFromSheet(context, Routes.parts, push: true);
                },
                icon: const HjGlyphIcon(HjGlyph.parts, size: IconSizes.m),
                label: Text(t.ghSvcParts, textAlign: TextAlign.center),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/* ═══════════════════════ Rename car (nickname) ═══════════════════════ */

/// Small rename sheet — a text field prefilled with the current alias +
/// save (App_UserCar_SetAlias via the alias endpoint). Calls [onRenamed]
/// with the saved nickname on success.
/// The car's model line under the hub / rename titles (mockup CarHub,
/// CarRename: «كامري هايبرد SE 2.5», «ES 300h F SPORT»), without the brand
/// the title already implies; brand + model when the model is unknown.
String garageModelLine(GarageCar car, String lang) {
  final m = car.model(lang).trim();
  return m.isNotEmpty ? m : car.displayName(lang);
}

void showRenameCarSheet(
  BuildContext context, {
  required GarageCar car,
  void Function(String alias)? onRenamed,
}) {
  showAppModalSheet<void>(
    context,
    backgroundColor: sheetSurface(context),
    builder: (_) => _RenameCarView(car: car, onRenamed: onRenamed),
  );
}

final class _RenameCarView extends StatefulWidget {
  const _RenameCarView({required this.car, this.onRenamed});

  final GarageCar car;
  final void Function(String alias)? onRenamed;

  @override
  State<_RenameCarView> createState() => _RenameCarViewState();
}

final class _RenameCarViewState extends State<_RenameCarView> {
  late final TextEditingController _controller = TextEditingController(
    text: (widget.car.alias ?? '').trim(),
  );
  bool _busy = false;
  bool _failed = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final alias = _controller.text.trim();
    if (alias.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    final userId = sl<AuthBloc>().state.user?.userId ?? 0;
    final (ok, _) = await AccountRepository(
      sl<ApiClient>(),
    ).setCarAlias(vin: widget.car.vin ?? '', userId: userId, alias: alias);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      widget.onRenamed?.call(alias);
    } else {
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    // Mockup CarRename: title + the car, one field, help line, «حفظ».
    return GarageSheetFrame(
      title: t.alRename,
      sub: garageModelLine(
        widget.car,
        context.watch<LocaleCubit>().state.languageCode,
      ),
      footer: FilledButton(
        style: garagePrimaryButton(context),
        onPressed: _busy || _controller.text.trim().isEmpty ? null : _save,
        child: _busy
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              )
            : Text(t.alSave),
      ),
      children: [
        GarageField(
          controller: _controller,
          label: t.alNickname,
          autofocus: true,
          maxLength: 40,
          help: t.alHelp,
          helpOutside: true,
          error: _failed ? t.offersSubmitFailed : null,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _save(),
        ),
      ],
    );
  }
}

/* ═══════════════════════ Shared sheet chrome (v57 boards) ═══════════════════════ */

/// Primary sheet CTA: 52 tall, 12 radius, 17 bold (mockup .btn-p).
ButtonStyle garagePrimaryButton(BuildContext context) => FilledButton.styleFrom(
  // 48 tall, 15 pt label: a 52 / 17 pt bar read oversized on a sheet.
  minimumSize: const Size.fromHeight(48),
  padding: const EdgeInsets.symmetric(horizontal: 16),
  shape: RoundedRectangleBorder(borderRadius: Corners.media),
  textStyle: TextStyle(
    fontFamily: kAppFontFamily,
    fontSize: context.rf(TypeScale.bodyLarge),
    fontWeight: FontWeight.w700,
  ),
);

/// Secondary: white surface, hairline, ink label (mockup .btn-s).
ButtonStyle garageSecondaryButton(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return OutlinedButton.styleFrom(
    minimumSize: const Size.fromHeight(48),
    padding: const EdgeInsets.symmetric(horizontal: 12),
    // Dark: hj.css `.dark .btn-s` — --surface2 with the --line hairline.
    backgroundColor: scheme.brightness == Brightness.dark
        ? scheme.surfaceContainerHighest
        : scheme.surface,
    foregroundColor: scheme.onSurface,
    side: BorderSide(
      color: scheme.brightness == Brightness.dark
          ? AppPalette.of(context).hairline
          : scheme.outlineVariant,
    ),
    shape: RoundedRectangleBorder(borderRadius: Corners.media),
    textStyle: TextStyle(
      fontFamily: kAppFontFamily,
      fontSize: context.rf(TypeScale.body),
      fontWeight: FontWeight.w600,
    ),
  );
}

/// Mockup sheet: handle, title (22 bold) + caption, a round close at the
/// end, the body, and an optional footer above a hairline.
final class GarageSheetFrame extends StatelessWidget {
  const GarageSheetFrame({
    super.key,
    this.title,
    this.sub,
    required this.children,
    this.footer,
    this.tall = false,
  });

  /// Fills the screen to ~96px from the top, the footer pinned at its foot.
  final bool tall;

  final String? title;
  final String? sub;
  final List<Widget> children;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final h = MediaQuery.sizeOf(context).height;
    final insets = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: SafeArea(
        top: false,
        // With a footer, the footer pads itself (board: 34 under the CTA).
        bottom: footer == null,
        child: ConstrainedBox(
          constraints: tall
              ? BoxConstraints.tightFor(
                  height: (h - 96 - insets).clamp(200.0, h),
                )
              : const BoxConstraints(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                fit: tall ? FlexFit.tight : FlexFit.loose,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Board: grab 8px from the top, the title row 8px under
                      // it (SheetHandle carries 10/6 margins).
                      const Center(child: SheetHandle()),
                      if (title != null) ...[
                        Stack(
                          children: [
                            // Board: title + caption (2px apart), 6px down. The
                            // title stays clear of the close disc; the caption
                            // runs under the disc's lower edge, so a one-line
                            // board caption (AddCar_Choose) stays one line.
                            ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 44),
                              child: Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsetsDirectional.only(
                                        end: 52,
                                      ),
                                      child: Semantics(
                                        header: true,
                                        container: true,
                                        child: Text(
                                          title!,
                                          style: TextStyle(
                                            fontSize: context.rf(TypeScale.display),
                                            height: 1.35,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if ((sub ?? '').isNotEmpty)
                                      Padding(
                                        padding:
                                            const EdgeInsetsDirectional.only(
                                              top: 2,
                                              end: 36,
                                            ),
                                        child: Text(
                                          sub!,
                                          style: TextStyle(
                                            fontSize: context.rf(TypeScale.small),
                                            height: 1.5,
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            PositionedDirectional(
                              top: 0,
                              end: 0,
                              child: IconButton(
                                tooltip: MaterialLocalizations.of(
                                  context,
                                ).closeButtonTooltip,
                                // Board: a 44 disc in --surface (dark: with the
                                // .iconbtn hairline); exactly 44 wide so the
                                // caption keeps the board's line length.
                                style: IconButton.styleFrom(
                                  backgroundColor: scheme.surface,
                                  side: scheme.brightness == Brightness.dark
                                      ? BorderSide(
                                          color: AppPalette.of(context).softEdge,
                                          width: 0.5,
                                        )
                                      : null,
                                  fixedSize: const Size(44, 44),
                                  minimumSize: const Size(44, 44),
                                  padding: EdgeInsets.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: () =>
                                    Navigator.of(context).maybePop(),
                                icon: const CloseGlyph(),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                      ],
                      ...children,
                    ],
                  ),
                ),
              ),
              if (footer != null)
                Container(
                  // Board `.sheet` padding-bottom 34: the home-indicator
                  // inset, or 34 where the device reports less.
                  padding: EdgeInsets.fromLTRB(
                    16,
                    12,
                    16,
                    math.max(MediaQuery.paddingOf(context).bottom, 34),
                  ),
                  decoration: BoxDecoration(
                    // Dark: the board's --line rule (Dark_AddCar_Form).
                    border: Border(
                      top: BorderSide(color: hairlineOf(scheme)),
                    ),
                  ),
                  child: footer,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// White rounded group with hairlines between its rows.
final class GarageGroup extends StatelessWidget {
  const GarageGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      borderRadius: Corners.card,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (i, c) in children.indexed) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: hairlineOf(scheme),
              ),
            c,
          ],
        ],
      ),
    );
  }
}

/// Inline error line (icon + text — never colour alone).
final class GarageError extends StatelessWidget {
  const GarageError(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline_rounded, size: IconSizes.s, color: scheme.error),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: context.rf(TypeScale.small),
                fontWeight: FontWeight.w700,
                color: scheme.error,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Mockup field row (CarRename / CarMeter / AddCar_Form «frow»): a white
/// rounded cell holding the caption label, the value, and under it the help
/// line or the error. Focus = 2px ink ring (never red); error = 1.5px error
/// ring + message (icon + text). Optional «كم» suffix and «n/17» counter.
final class GarageField extends StatefulWidget {
  const GarageField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.help,
    this.error,
    this.suffix,
    this.maxLength,
    this.counterMax,
    this.ltr = false,
    this.caps = false,
    this.number = false,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
    this.helpOutside = false,
  });

  /// Mockup CarRename / CarMeter: the help line sits under the cell, not
  /// inside it (AddCar_Form keeps it inside, under the VIN).
  final bool helpOutside;

  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? help;
  final String? error;
  final String? suffix;
  final int? maxLength;
  final int? counterMax;
  final bool ltr;
  final bool caps;
  final bool number;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<GarageField> createState() => _GarageFieldState();
}

final class _GarageFieldState extends State<GarageField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final w = widget;
    final hasError = (w.error ?? '').isNotEmpty;
    final ring = hasError
        ? Border.all(color: scheme.error, width: 1.5)
        : _focus.hasFocus
        ? Border.all(color: scheme.onSurface, width: 2)
        : null;
    final cell = GestureDetector(
      behavior: HitTestBehavior.translucent,
      // Tapping anywhere in the cell focuses the field; the field itself
      // carries the semantics (the cell must not swallow the texts).
      excludeFromSemantics: true,
      onTap: _focus.requestFocus,
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: Corners.card,
          border: ring,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    w.label,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.small),
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                if (w.counterMax != null)
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: w.controller,
                    builder: (_, v, _) => Text(
                      '${v.text.trim().length}/${w.counterMax}',
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  // An LTR code (VIN, plate) is one unbroken run: when it is
                  // wider than the cell (2× text on 320) the value shrinks
                  // just enough to show whole, never scrolled off its start.
                  child: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: w.controller,
                    builder: (context, v, _) => LayoutBuilder(
                      builder: (context, c) {
                        final base = context.rf(TypeScale.bodyLarge);
                        var size = base;
                        if (w.ltr && v.text.isNotEmpty && c.hasBoundedWidth) {
                          final need = lineTextWidth(
                            context,
                            v.text,
                            TextStyle(
                              fontSize: base,
                              fontWeight: FontWeight.w700,
                            ),
                          ) + 4;
                          if (need > c.maxWidth) {
                            size = base * math.max(0.55, c.maxWidth / need);
                          }
                        }
                        return TextField(
                    controller: w.controller,
                    focusNode: _focus,
                    autofocus: w.autofocus,
                    maxLength: w.maxLength ?? w.counterMax,
                    textDirection: w.ltr ? TextDirection.ltr : null,
                    // VIN / plate / odometer: LTR on the start edge
                    // (right-aligned in Arabic), as on the boards.
                    textAlign: w.ltr ? ltrValueAlign(context) : TextAlign.start,
                    // Odometer: «45,120» while typing.
                    inputFormatters: w.number
                        ? const [ThousandsFormatter()]
                        : null,
                    textCapitalization: w.caps
                        ? TextCapitalization.characters
                        : TextCapitalization.none,
                    keyboardType: w.number ? TextInputType.number : null,
                    onChanged: w.onChanged,
                    onSubmitted: w.onSubmitted,
                    style: TextStyle(
                      fontSize: size,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration:
                        InputDecoration.collapsed(
                          hintText: w.hint,
                          hintStyle: TextStyle(
                            fontSize: context.rf(TypeScale.bodyLarge),
                            fontWeight: FontWeight.w400,
                            // Placeholder --ink3, lighter than a value.
                            color:
                                Theme.of(
                                  context,
                                ).inputDecorationTheme.hintStyle?.color ??
                                scheme.onSurfaceVariant,
                          ),
                        ).copyWith(
                          counterText: '',
                          isDense: true,
                          filled: false,
                          // The cell draws the ring; the theme's field borders
                          // must not add a second box inside it.
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          focusedErrorBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 4,
                          ),
                        ),
                  );
                      },
                    ),
                  ),
                ),
                if (w.suffix != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    w.suffix!,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.label),
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
            if (hasError)
              Semantics(
                liveRegion: true,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.error_outline_rounded,
                        size: 14,
                        color: scheme.error,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        w.error!,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          fontWeight: FontWeight.w700,
                          color: scheme.error,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else if ((w.help ?? '').isNotEmpty && !w.helpOutside)
              Text(
                w.help!,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.small),
                  color: scheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
    if (!w.helpOutside || hasError || (w.help ?? '').isEmpty) return cell;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        cell,
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(4, 8, 4, 0),
          child: Text(
            w.help!,
            style: TextStyle(
              fontSize: context.rf(TypeScale.small),
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

/// Mockup success block: ink check disc, title, line, primary CTA.
final class GarageSuccess extends StatelessWidget {
  const GarageSuccess({
    super.key,
    required this.title,
    required this.body,
    required this.cta,
    required this.onDone,
  });

  final String title;
  final String body;
  final String cta;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 18, 8, 4),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: scheme.onSurface,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.check_rounded, size: 32, color: scheme.surface),
          ),
          const SizedBox(height: 16),
          Semantics(
            liveRegion: true,
            header: true,
            container: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: context.rf(TypeScale.display),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: context.rf(TypeScale.label),
              height: 1.6,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: garagePrimaryButton(context),
              onPressed: onDone,
              child: Text(cta),
            ),
          ),
        ],
      ),
    );
  }
}


/// Shows the usage step once, then [done].
final class _UsageStepGate extends StatefulWidget {
  const _UsageStepGate({required this.done, required this.carId});

  final Widget done;

  /// The added car (its VIN) — the chosen profiles are switched on for it.
  final String carId;

  @override
  State<_UsageStepGate> createState() => _UsageStepGateState();
}

final class _UsageStepGateState extends State<_UsageStepGate> {
  bool _answered = false;

  @override
  Widget build(BuildContext context) => _answered
      ? widget.done
      : SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.8,
          child: AddCarUsageStep(
            // «متابعة» switches the chosen profiles on (the customer's own
            // choice = consent); «تخطَّ» passes none. No endpoint yet: the
            // repository is the only sink, and only exists in tests.
            onDone: (picked) {
              persistAddCarUsage(usageRepo(), widget.carId, picked);
              setState(() => _answered = true);
            },
          ),
        );
}
