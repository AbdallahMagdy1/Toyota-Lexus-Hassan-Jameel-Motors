import '../../../shared/layout/text_lines.dart';
import 'package:hj_mobile/core/theme/theme_factory.dart' show kAppFontFamily;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/theme_factory.dart' show hairlineOf;
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/navigation/sheet_routes.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/segment_style.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../home/presentation/widgets/home_bits.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../data/account_repository.dart';
import '../domain/account_models.dart';
import '../domain/pm_schedule.dart';
import 'garage_sheets.dart' show garagePrimaryButton, showMeterSheet;
import 'maintenance_booking_sheet.dart';
import '../../../core/format/app_dates.dart';
import '../../../core/design/tokens.dart';
import '../../../shared/icons/hj_icons.dart';
import '../../../core/theme/app_palette.dart';
import '../../../shared/widgets/hj_car_icon.dart' show iconGlyph;

/* ═══════════════════════ Maintenance schedule ═══════════════════════ */

/// The car's periodic-maintenance schedule: the due service and how far it
/// is, how it is worked out (last service with us ↔ odometer, saved per car
/// and applied on every screen), the last service done with us, and every
/// step of the model's plan with the car's place on it.
/// [onChanged] fires once the sheet closes if a reading or the basis
/// changed, so the caller refreshes its own next-service line.
Future<void> showPmScheduleSheet(
  BuildContext context, {
  required GarageCar car,
  VoidCallback? onChanged,
}) async {
  var changed = false;
  await showHeroBottomSheet<void>(
    context,
    heightFactor: 0.92,
    builder: (_) => _PmScheduleView(car: car, onChanged: () => changed = true),
  );
  if (changed) onChanged?.call();
}

String _km(int v) => formatPrice(v.toDouble());

String _date(DateTime d, String lang) =>
    formatDate(d, DatePatterns.yMMMd, lang);

final class _PmScheduleView extends StatefulWidget {
  const _PmScheduleView({required this.car, required this.onChanged});

  final GarageCar car;
  final VoidCallback onChanged;

  @override
  State<_PmScheduleView> createState() => _PmScheduleViewState();
}

final class _PmScheduleViewState extends State<_PmScheduleView> {
  final _repo = AccountRepository(sl<ApiClient>());
  PmSchedule? _data;
  bool _loading = true;

  /// The basis picked on this screen; null = the server's effective one.
  PmBasis? _basis;

  int? get _userId => sl<AuthBloc>().state.user?.userId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final car = widget.car;
    final vin = (car.vin ?? '').trim();
    final data = vin.isEmpty
        ? null
        : await _repo.pmSchedule(
            vin: vin,
            modelCode: (car.modelCode ?? '').trim(),
            userId: _userId,
          );
    if (!mounted) return;
    setState(() {
      _data = data;
      _loading = false;
    });
  }

  void _reload() {
    setState(() => _loading = true);
    _load();
  }

  /// Recomputed on the spot; saved in the background (the server applies
  /// it to the home and car cards from the next load).
  void _pickBasis(PmBasis b) {
    setState(() => _basis = b);
    final vin = (widget.car.vin ?? '').trim();
    final uid = _userId;
    if (vin.isEmpty || uid == null) return;
    widget.onChanged();
    _repo.setPmBasis(vin: vin, userId: uid, basis: b);
  }

  void _updateMeter() {
    showMeterSheet(
      context,
      car: widget.car,
      initialKm: _data?.summary.currentOdometer,
      onSaved: () {
        widget.onChanged();
        if (mounted) _reload();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;
    final car = widget.car;
    final data = _data;
    final view = data == null ? null : computePmPlan(data, basis: _basis);

    final Widget body;
    if (_loading) {
      body = SkeletonList(itemCount: 5, itemHeight: context.rs(72));
    } else if (data == null || view == null) {
      body = Center(
        child: AppErrorState(
          title: t.svcPlanLoadFailed,
          retryLabel: t.stateRetry,
          onRetry: _reload,
          compact: true,
        ),
      );
    } else {
      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        children: [
          _Summary(
            view: view,
            pm: data.summary,
            hasPlan: data.steps.isNotEmpty,
            lang: lang,
            onUpdateMeter: _updateMeter,
          ),
          if (data.steps.isNotEmpty && view.basis != null) ...[
            const SizedBox(height: 18),
            _BasisPicker(view: view, pm: data.summary, onPick: _pickBasis),
          ],
          const SizedBox(height: 18),
          _LastService(pm: data.summary, lang: lang),
          if (view.steps.isNotEmpty) ...[
            const SizedBox(height: 22),
            Semantics(
              header: true,
              child: Text(
                t.svcPlanStepsTitle,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.subtitle),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              t.svcPlanStepsSub,
              style: TextStyle(
                fontSize: context.rf(TypeScale.small),
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            _Timeline(view: view, pm: data.summary, lang: lang),
          ],
        ],
      );
    }

    final next = view?.next;
    return Material(
      color: sheetSurface(context),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            const SizedBox(height: 8),
            const Center(child: SheetHandle()),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            t.svcPlanTitle,
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.headline),
                              height: 1.3,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          car.carTitle(lang),
                          maxLines: context.lines(1),
                          overflow: context.clip,
                          style: TextStyle(
                            fontSize: context.rf(12.5),
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(child: body),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: FilledButton.icon(
                style: garagePrimaryButton(context),
                onPressed: () => showMaintenanceBookingSheet(context, car: car),
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: ButtonText(
                  next != null ? t.svcPlanBook(_km(next.km)) : t.acBookService,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The due service, how far it is (bar from the previous step), and the
/// odometer with where it came from + «تحديث».
final class _Summary extends StatelessWidget {
  const _Summary({
    required this.view,
    required this.pm,
    required this.hasPlan,
    required this.lang,
    required this.onUpdateMeter,
  });

  final PmPlanView view;
  final NextPm pm;
  final bool hasPlan;
  final String lang;
  final VoidCallback onUpdateMeter;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final next = view.next;
    final left = view.remainingKm;
    final progress = view.progress;
    final from = view.fromKm;

    final String title;
    String? body;
    if (next != null) {
      title = t.acNextServiceKm(_km(next.km));
      if (left == null) body = t.svcPlanNeedsReading;
    } else if (view.pastPlan) {
      title = t.svcPlanPastPlanTitle;
      body = t.svcPlanPastPlanBody;
    } else {
      title = t.acNextService;
      body = hasPlan ? t.acPmNeedsReading : t.svcPlanNoPlan;
    }

    final String? status = next == null || left == null
        ? null
        : left < 0
        ? t.acKmOverdue(_km(-left))
        : left == 0
        ? t.svcPlanDueNow
        : t.acKmLeft(_km(left));
    final statusColor = left != null && left <= 0
        ? scheme.error
        : scheme.onSurfaceVariant;

    final odo = pm.currentOdometer;
    final odoDate = pm.odometerDate;
    final odoCaption = odo == null
        ? t.svcPlanOdometerNone
        : odoDate == null
        ? null
        : pm.odometerSource == 'customer'
        ? t.svcPlanOdometerByYou(_date(odoDate, lang))
        : pm.odometerSource == 'last_service'
        ? t.svcPlanOdometerByService(_date(odoDate, lang))
        : t.svcPlanOdometerByBranch(_date(odoDate, lang));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: softCardDecoration(context, radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.12),
                  borderRadius: Corners.media,
                ),
                child: iconGlyph(
                  view.pastPlan
                      ? Icons.task_alt_rounded
                      : HjGlyph.tool,
                  size: 22,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (next != null)
                      Text(
                        t.acNextService,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: context.rf(next != null ? 19 : 16),
                        height: 1.35,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (status != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          status,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.label),
                            fontWeight: FontWeight.w700,
                            color: statusColor,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (next != null && progress != null && from != null) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: Corners.pill,
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                color: view.overdue ? scheme.error : scheme.primary,
                backgroundColor: scheme.outlineVariant,
                semanticsLabel: t.svcPlanProgressA11y,
                semanticsValue: '${(progress * 100).round()}%',
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  '${_km(from)} ${t.acKm}',
                  style: TextStyle(
                    fontSize: context.rf(11.5),
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                Text(
                  '${_km(next.km)} ${t.acKm}',
                  style: TextStyle(
                    fontSize: context.rf(11.5),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
          if (body != null) ...[
            const SizedBox(height: 10),
            Text(
              body,
              style: TextStyle(
                fontSize: context.rf(TypeScale.label),
                height: 1.5,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Divider(height: 1, color: hairlineOf(scheme)),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(Icons.speed_rounded, size: IconSizes.m, color: scheme.onSurfaceVariant),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      odo == null ? t.acMeter : '${t.acMeter} · ${_km(odo)} ${t.acKm}',
                      style: TextStyle(
                        fontSize: context.rf(13.5),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (odoCaption != null)
                      Text(
                        odoCaption,
                        style: TextStyle(
                          fontSize: context.rf(11.5),
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  foregroundColor: AppPalette.of(context).link,
                  textStyle: TextStyle(fontFamily: kAppFontFamily, 
                    fontSize: context.rf(TypeScale.label),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: onUpdateMeter,
                child: Text(odo == null ? t.svcPlanAddReading : t.acMeterUpdate),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// «احسب صيانتي القادمة حسب»: last service with us ↔ odometer. An option
/// the car's data can't support is shown disabled, never hidden.
final class _BasisPicker extends StatelessWidget {
  const _BasisPicker({
    required this.view,
    required this.pm,
    required this.onPick,
  });

  final PmPlanView view;
  final NextPm pm;
  final ValueChanged<PmBasis> onPick;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final last = pm.lastPmkm;
    final odo = pm.currentOdometer;
    final hint = switch (view.basis) {
      PmBasis.lastService when last != null => t.svcPlanBasisLastHint(_km(last)),
      PmBasis.odometer when last == null => t.svcPlanBasisNoLast,
      PmBasis.odometer when odo != null => t.svcPlanBasisOdoHint(_km(odo)),
      _ => null,
    };
    final options = [
      (PmBasis.lastService, t.svcPlanBasisLast, last != null),
      (PmBasis.odometer, t.svcPlanBasisOdo, odo != null),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.svcPlanBasisTitle,
          style: TextStyle(
            fontSize: context.rf(13.5),
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        // The shared segmented control: systemFill track, raised thumb +
        // check + bold label, `selected` semantics.
        SegmentTrack(
          labels: [for (final (_, label, _) in options) label],
          selected: options.indexWhere((o) => o.$1 == view.basis),
          enabled: [for (final (_, _, enabled) in options) enabled],
          radius: Corners.tile,
          optionRadius: Corners.control,
          fontSize: context.rf(13.5),
          hPadding: 8,
          onSelected: (i) => onPick(options[i].$1),
        ),
        if (hint != null) ...[
          const SizedBox(height: 8),
          Text(
            hint,
            style: TextStyle(
              fontSize: context.rf(TypeScale.small),
              height: 1.5,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

/// «آخر صيانة لدينا»: the step, the visit date, the branch and the
/// odometer at that visit — or a plain line when there is none on record.
final class _LastService extends StatelessWidget {
  const _LastService({required this.pm, required this.lang});

  final NextPm pm;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final last = pm.lastPmkm;
    final date = pm.lastPmDate;
    final branch = pm.lastServiceBranch(lang);
    final odo = pm.lastServiceOdometer;
    final details = [
      if (date != null) _date(date, lang),
      if (branch.isNotEmpty) branch,
      if (odo != null) t.svcPlanLastAtKm(_km(odo)),
    ].join(' · ');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: softCardDecoration(context, radius: 20),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: Corners.control,
            ),
            child: Icon(
              Icons.history_rounded,
              size: IconSizes.m,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.svcPlanLastTitle,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (last != null) ...[
                  Text(
                    t.acNextServiceKm(_km(last)),
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.bodyLarge),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (details.isNotEmpty)
                    Text(
                      details,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        height: 1.45,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ] else
                  Text(
                    t.svcPlanLastNone,
                    style: TextStyle(fontSize: context.rf(TypeScale.label), height: 1.45),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Every plan step on a vertical rail: reached steps in ink, the due one
/// in the brand colour (soft-tinted row), upcoming ones hollow. Static
/// widgets only — at most ~22 rows, no per-frame work.
final class _Timeline extends StatelessWidget {
  const _Timeline({required this.view, required this.pm, required this.lang});

  final PmPlanView view;
  final NextPm pm;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final steps = view.steps;
    bool reached(PmStepState s) => s != PmStepState.upcoming;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: softCardDecoration(context, radius: 20),
      child: Column(
        children: [
          for (final (i, (step, state)) in steps.indexed)
            _StepRow(
              step: step,
              state: state,
              view: view,
              pm: pm,
              lang: lang,
              topLine: i == 0 ? null : reached(state),
              bottomLine: i == steps.length - 1
                  ? null
                  : reached(steps[i + 1].$2),
            ),
        ],
      ),
    );
  }
}

final class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.step,
    required this.state,
    required this.view,
    required this.pm,
    required this.lang,
    required this.topLine,
    required this.bottomLine,
  });

  final PmStep step;
  final PmStepState state;
  final PmPlanView view;
  final NextPm pm;
  final String lang;

  /// Rail segment above / below the node: null = none (first / last row),
  /// true = reached (ink), false = still ahead.
  final bool? topLine;
  final bool? bottomLine;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final isNext = state == PmStepState.next;
    final odo = view.odometer;
    final left = view.remainingKm;

    final caption = switch (state) {
      PmStepState.doneWithUs => pm.lastPmDate == null
          ? t.svcPlanStepDone
          : t.svcPlanStepDoneWithUs(_date(pm.lastPmDate!, lang)),
      PmStepState.passed => t.svcPlanStepPassed,
      PmStepState.notRecorded => t.svcPlanStepNotRecorded,
      PmStepState.next => left == null
          ? t.svcPlanStepNext
          : left < 0
          ? t.acKmOverdue(_km(-left))
          : left == 0
          ? t.svcPlanDueNow
          : t.acKmLeft(_km(left)),
      PmStepState.upcoming =>
        odo != null && step.km > odo ? t.svcPlanStepIn(_km(step.km - odo)) : null,
    };

    Color line(bool? reached) => reached == null
        ? Colors.transparent
        : reached
        ? scheme.onSurface.withValues(alpha: 0.55)
        : scheme.outlineVariant;

    final Widget node = switch (state) {
      PmStepState.doneWithUs => _Node(
        fill: scheme.onSurface,
        child: Icon(Icons.check_rounded, size: 15, color: scheme.surface),
      ),
      PmStepState.passed => _Node(
        fill: scheme.onSurface.withValues(alpha: 0.12),
        child: Icon(
          Icons.check_rounded,
          size: 14,
          color: scheme.onSurfaceVariant,
        ),
      ),
      PmStepState.notRecorded => _Node(
        border: scheme.onSurfaceVariant,
        child: Icon(
          Icons.remove_rounded,
          size: 14,
          color: scheme.onSurfaceVariant,
        ),
      ),
      PmStepState.next => _Node(
        fill: view.overdue ? scheme.error : scheme.primary,
        halo: (view.overdue ? scheme.error : scheme.primary).withValues(
          alpha: 0.18,
        ),
        child: Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: scheme.onPrimary,
            shape: BoxShape.circle,
          ),
        ),
      ),
      PmStepState.upcoming => _Node(border: scheme.outlineVariant),
    };

    final kmText = '${_km(step.km)} ${t.acKm}';
    return Semantics(
      container: true,
      label: [kmText, ?caption].join(', '),
      excludeSemantics: true,
      child: Container(
        decoration: isNext
            ? BoxDecoration(
                color: (view.overdue ? scheme.error : scheme.primary)
                    .withValues(alpha: 0.07),
                borderRadius: Corners.media,
              )
            : null,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                // The due step's halo is 32 wide.
                width: 32,
                child: Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: Container(width: 2, color: line(topLine)),
                      ),
                    ),
                    node,
                    Expanded(
                      child: Center(
                        child: Container(width: 2, color: line(bottomLine)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        kmText,
                        style: TextStyle(
                          fontSize: context.rf(isNext ? 15.5 : 14.5),
                          fontWeight: isNext ? FontWeight.w800 : FontWeight.w700,
                          color: state == PmStepState.upcoming ||
                                  state == PmStepState.passed
                              ? scheme.onSurface.withValues(alpha: 0.8)
                              : scheme.onSurface,
                        ),
                      ),
                      if (caption != null)
                        Text(
                          caption,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            fontWeight: isNext ? FontWeight.w700 : null,
                            color: isNext && (left ?? 1) <= 0
                                ? scheme.error
                                : isNext
                                ? scheme.primary
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (isNext)
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: view.overdue ? scheme.error : scheme.primary,
                      borderRadius: Corners.pill,
                    ),
                    child: Text(
                      t.svcPlanStepNext,
                      style: TextStyle(
                        fontSize: context.rf(11.5),
                        fontWeight: FontWeight.w700,
                        color: scheme.onPrimary,
                      ),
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

/// A 24 pt rail node: filled, ringed or hollow; [halo] marks the due step.
final class _Node extends StatelessWidget {
  const _Node({this.fill, this.border, this.halo, this.child});

  final Color? fill;
  final Color? border;
  final Color? halo;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final dot = Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill ?? Theme.of(context).colorScheme.surface,
        shape: BoxShape.circle,
        border: border == null ? null : Border.all(color: border!, width: 2),
      ),
      child: child,
    );
    if (halo == null) return dot;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: halo, shape: BoxShape.circle),
      child: dot,
    );
  }
}
