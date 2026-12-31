import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/workshop_decisions_repository.dart';
import '../domain/workshop_decision_models.dart';

enum DecisionLoad { loading, ready, error }

final class WorkshopDecisionState extends Equatable {
  const WorkshopDecisionState({
    this.load = DecisionLoad.loading,
    this.data,
    this.submitting = false,
    this.decided,
    this.failure,
  });

  final DecisionLoad load;
  final WorkshopDecisions? data;

  /// A decision / undo call is in flight (buttons disabled).
  final bool submitting;

  /// The item the customer just decided on in this session — drives the
  /// TrackApproved / TrackRejected result state and its undo.
  final AdditionalItem? decided;

  /// The last call's failure (load or decision), null when fine.
  final DecisionFailure? failure;

  AdditionalItem? get pending => data?.pending;

  WorkshopDecisionState copyWith({
    DecisionLoad? load,
    WorkshopDecisions? data,
    bool? submitting,
    AdditionalItem? decided,
    bool clearDecided = false,
    DecisionFailure? failure,
    bool clearFailure = false,
  }) => WorkshopDecisionState(
    load: load ?? this.load,
    data: data ?? this.data,
    submitting: submitting ?? this.submitting,
    decided: clearDecided ? null : (decided ?? this.decided),
    failure: clearFailure ? null : (failure ?? this.failure),
  );

  @override
  List<Object?> get props => [load, data, submitting, decided, failure];
}

/// Loads the job order's extra items and posts approve / decline / undo.
/// The server snapshot returned by each call is the single source of the
/// totals — the app never recomputes prices.
final class WorkshopDecisionCubit extends Cubit<WorkshopDecisionState> {
  WorkshopDecisionCubit(
    this._source,
    this.jobOrderGuid, {
    WorkshopDecisionState? initial,
  }) : super(initial ?? const WorkshopDecisionState()) {
    if (initial == null) load();
  }

  final WorkshopDecisionsSource _source;
  final String jobOrderGuid;

  Future<void> load() async {
    emit(state.copyWith(load: DecisionLoad.loading, clearFailure: true));
    final r = await _source.load(jobOrderGuid);
    if (isClosed) return;
    if (r.data == null) {
      emit(state.copyWith(load: DecisionLoad.error, failure: r.failure));
      return;
    }
    emit(state.copyWith(load: DecisionLoad.ready, data: r.data));
  }

  Future<bool> approve(AdditionalItem item) =>
      _decide(item, ItemDecision.approved);

  Future<bool> reject(AdditionalItem item) =>
      _decide(item, ItemDecision.rejected);

  /// Puts the last decided item back to pending (TrackRejected «تراجع»).
  Future<bool> undo() async {
    final item = state.decided;
    if (item == null) return false;
    final ok = await _decide(item, ItemDecision.pending);
    if (ok && !isClosed) emit(state.copyWith(clearDecided: true));
    return ok;
  }

  Future<bool> _decide(AdditionalItem item, ItemDecision d) async {
    if (state.submitting) return false;
    emit(state.copyWith(submitting: true, clearFailure: true));
    final r = await _source.decide(
      jobOrderGuid: jobOrderGuid,
      itemId: item.id,
      decision: d,
    );
    if (isClosed) return false;
    if (r.data == null) {
      emit(state.copyWith(submitting: false, failure: r.failure));
      return false;
    }
    emit(
      state.copyWith(
        submitting: false,
        data: r.data,
        load: DecisionLoad.ready,
        decided: d == ItemDecision.pending ? null : item.withDecision(d),
        clearDecided: d == ItemDecision.pending,
      ),
    );
    return true;
  }
}
