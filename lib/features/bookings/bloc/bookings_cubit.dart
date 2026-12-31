import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/load_failure.dart';
import '../data/bookings_repository.dart';
import '../domain/booking.dart';

/// Bumped when a booking changed in the app (a cancel), so an open
/// «حجوزاتي» list refreshes when the user comes back to it.
final ValueNotifier<int> bookingsChanged = ValueNotifier(0);

/* ───────────────────────────── «حجوزاتي» list ───────────────────────────── */

sealed class BookingsState extends Equatable {
  const BookingsState();
  @override
  List<Object?> get props => const [];
}

final class BookingsLoading extends BookingsState {
  const BookingsLoading();
}

/// Could not load (≠ «no bookings»): error + retry.
final class BookingsError extends BookingsState {
  const BookingsError(this.kind);
  final LoadFailureKind kind;
  @override
  List<Object?> get props => [kind];
}

/// Loaded; [items] may be empty (→ empty state).
final class BookingsLoaded extends BookingsState {
  const BookingsLoaded(this.items);
  final List<Booking> items;
  @override
  List<Object?> get props => [items];
}

final class BookingsCubit extends Cubit<BookingsState> {
  BookingsCubit(this._repo, {required this.userId, this.custId})
    : super(const BookingsLoading()) {
    bookingsChanged.addListener(_onChanged);
    load();
  }

  final BookingsRepository _repo;
  final int? userId;
  final String? custId;

  /// [quiet] (pull to refresh, a change elsewhere): the list stays on
  /// screen while it reloads, and a failed reload keeps it.
  Future<void> load({bool quiet = false}) async {
    if (!quiet || state is! BookingsLoaded) emit(const BookingsLoading());
    try {
      final items = await _repo.mine(
        userId: userId,
        custId: custId,
        strict: true,
      );
      if (!isClosed) emit(BookingsLoaded(items));
    } on LoadFailure catch (f) {
      if (isClosed) return;
      if (quiet && state is BookingsLoaded) return;
      emit(BookingsError(f.kind));
    }
  }

  Future<void> refresh() => load(quiet: true);

  void _onChanged() {
    if (!isClosed) refresh();
  }

  @override
  Future<void> close() {
    bookingsChanged.removeListener(_onChanged);
    return super.close();
  }
}

/* ───────────────────────────── one booking ───────────────────────────── */

final class BookingDetailState extends Equatable {
  const BookingDetailState({
    this.loading = true,
    this.detail,
    this.failure,
    this.cancelling = false,
  });

  final bool loading;
  final BookingDetail? detail;

  /// Why the booking could not be shown (null while loading / loaded).
  final LoadFailureKind? failure;
  final bool cancelling;

  BookingDetailState copyWith({
    bool? loading,
    BookingDetail? detail,
    LoadFailureKind? Function()? failure,
    bool? cancelling,
  }) => BookingDetailState(
    loading: loading ?? this.loading,
    detail: detail ?? this.detail,
    failure: failure == null ? this.failure : failure(),
    cancelling: cancelling ?? this.cancelling,
  );

  @override
  List<Object?> get props => [loading, detail, failure, cancelling];
}

final class BookingDetailCubit extends Cubit<BookingDetailState> {
  BookingDetailCubit(this._repo, {required this.guid})
    : super(const BookingDetailState()) {
    load();
  }

  final BookingsRepository _repo;
  final String guid;

  /// [quiet]: the booking stays on screen while it reloads (pull to
  /// refresh, after a cancel); a failed quiet reload keeps it.
  Future<void> load({bool quiet = false}) async {
    if (!quiet || state.detail == null) {
      emit(BookingDetailState(detail: state.detail));
    }
    try {
      final d = await _repo.track(guid);
      if (!isClosed) {
        emit(state.copyWith(loading: false, detail: d, failure: () => null));
      }
    } on LoadFailure catch (f) {
      if (isClosed) return;
      if (quiet && state.detail != null) {
        emit(state.copyWith(loading: false));
        return;
      }
      emit(BookingDetailState(loading: false, failure: f.kind));
    }
  }

  Future<void> refresh() => load(quiet: true);

  /// Cancels the booking; on success the booking reloads and an open
  /// «حجوزاتي» list refreshes. One request at a time.
  Future<BookingCancelResult> cancel({String? reason}) async {
    if (state.cancelling) return const BookingCancelResult(ok: false);
    emit(state.copyWith(cancelling: true));
    final r = await _repo.cancel(guid, reason: reason);
    if (isClosed) return r;
    emit(state.copyWith(cancelling: false));
    if (r.ok) {
      bookingsChanged.value++;
      await load(quiet: true);
    }
    return r;
  }
}
