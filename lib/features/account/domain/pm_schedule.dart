/// The car's periodic-maintenance schedule (GET /api/app/account/pm-schedule,
/// 27_App_PmSchedule): the server's NextPM summary plus every step of the
/// model's plan, and the pure step logic the schedule screen draws from.
library;

import 'package:equatable/equatable.dart';

import 'account_models.dart';

/// One step of the model's plan («45,000 km»). Steps are labelled by [km]:
/// the ERP names are not reliable (one «36,000 Km» row is the 12,000 step).
final class PmStep extends Equatable {
  const PmStep({required this.km, this.serviceId});

  final int km;
  final String? serviceId;

  factory PmStep.fromJson(Map<String, dynamic> j) => PmStep(
    km: j['km'] is num
        ? (j['km'] as num).toInt()
        : int.tryParse('${j['km']}') ?? 0,
    serviceId: j['serviceId']?.toString(),
  );

  @override
  List<Object?> get props => [km, serviceId];
}

final class PmSchedule extends Equatable {
  const PmSchedule({required this.summary, this.steps = const []});

  final NextPm summary;

  /// Ascending by km, one per km.
  final List<PmStep> steps;

  factory PmSchedule.fromJson(Map<String, dynamic> j) {
    final raw = j['summary'];
    final seen = <int>{};
    final steps = [
      for (final s in (j['steps'] as List? ?? const []))
        if (s is Map<String, dynamic>) PmStep.fromJson(s),
    ].where((s) => s.km > 0 && seen.add(s.km)).toList()
      ..sort((a, b) => a.km.compareTo(b.km));
    return PmSchedule(
      summary: raw is Map<String, dynamic>
          ? NextPm.fromJson(raw)
          : const NextPm(),
      steps: steps,
    );
  }

  @override
  List<Object?> get props => [summary, steps];
}

/// How the next service is worked out — saved per car on the server
/// (App_UserCarPmPrefs) and applied by App_Vehicle_NextPM everywhere.
enum PmBasis {
  /// The step after the last periodic service done with us.
  lastService('last_service'),

  /// The first step at/above the odometer not already done with us.
  odometer('odometer');

  const PmBasis(this.wire);

  final String wire;

  static PmBasis? fromWire(String? v) => switch (v) {
    'last_service' => PmBasis.lastService,
    'odometer' => PmBasis.odometer,
    _ => null,
  };
}

enum PmStepState {
  /// The last periodic service done with us.
  doneWithUs,

  /// Below the reference point: before the last service with us, or a
  /// mileage the odometer has passed (no service on record).
  passed,

  /// Passed on the odometer after the last service with us, with no
  /// record of it here (it may have been done elsewhere).
  notRecorded,

  /// The due step.
  next,

  upcoming,
}

/// Everything the schedule screen shows for one basis.
final class PmPlanView {
  const PmPlanView({
    required this.basis,
    required this.steps,
    required this.pastPlan,
    this.next,
    this.fromKm,
    this.odometer,
    this.remainingKm,
  });

  /// The basis applied (the asked one when it can be, else the other);
  /// null when neither can (no service on record and no reading).
  final PmBasis? basis;
  final List<(PmStep, PmStepState)> steps;

  /// Beyond the top of the published plan — the branch advises.
  final bool pastPlan;
  final PmStep? next;

  /// Where the progress to [next] starts.
  final int? fromKm;
  final int? odometer;

  /// [next] − [odometer]; negative = overdue.
  final int? remainingKm;

  bool get overdue => (remainingKm ?? 0) < 0;

  /// 0–1 from [fromKm] to [next] at [odometer]; null when unknown.
  double? get progress {
    final n = next, from = fromKm, left = remainingKm;
    if (n == null || from == null || left == null) return null;
    if (left < 0) return 1;
    if (n.km <= from) return null;
    return (1 - left / (n.km - from)).clamp(0.0, 1.0);
  }
}

/// The plan seen through [basis] (null = the server's effective basis).
/// Mirrors App_Vehicle_NextPM step 4–5 exactly, so switching the basis on
/// the screen shows what the server will answer once the choice is saved.
PmPlanView computePmPlan(PmSchedule s, {PmBasis? basis}) {
  final pm = s.summary;
  final last = pm.lastPmkm;
  final odo = pm.currentOdometer;

  var b = basis ?? PmBasis.fromWire(pm.basis);
  if (b == PmBasis.lastService && last == null) b = null;
  if (b == PmBasis.odometer && odo == null) b = null;
  b ??= last != null
      ? PmBasis.lastService
      : (odo != null ? PmBasis.odometer : null);

  // A last service outside the published steps (an older plan) still
  // shows on the timeline.
  final steps = [...s.steps];
  if (last != null && last > 0 && !steps.any((x) => x.km == last)) {
    steps
      ..add(PmStep(km: last))
      ..sort((a, c) => a.km.compareTo(c.km));
  }

  PmStep? next;
  int? from;
  if (b == PmBasis.lastService) {
    next = steps.where((x) => x.km > last!).firstOrNull;
    from = last;
  } else if (b == PmBasis.odometer) {
    next = steps
        .where((x) => x.km >= odo! && (last == null || x.km > last))
        .firstOrNull;
    final n = next;
    from = n == null
        ? null
        : steps
              .where((x) => x.km < n.km)
              .fold<int>(0, (m, x) => x.km > m ? x.km : m);
  }

  final pastPlan = b != null && next == null && steps.isNotEmpty;

  PmStepState stateOf(int km) {
    if (last != null && km == last) return PmStepState.doneWithUs;
    final n = next;
    if (n != null && km == n.km) return PmStepState.next;
    // Below the due step (or, past the plan, everything).
    final below = n != null ? km < n.km : pastPlan;
    if (!below) return PmStepState.upcoming;
    if (last != null && km > last) return PmStepState.notRecorded;
    return PmStepState.passed;
  }

  final due = next;
  return PmPlanView(
    basis: b,
    steps: [for (final x in steps) (x, stateOf(x.km))],
    pastPlan: pastPlan,
    next: due,
    fromKm: from,
    odometer: odo,
    remainingKm: due != null && odo != null ? due.km - odo : null,
  );
}
