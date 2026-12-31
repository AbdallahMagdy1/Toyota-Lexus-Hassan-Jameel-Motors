import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../account/domain/account_models.dart';
import '../../account/domain/order_presentation.dart';
import '../data/live_tracking_repository.dart';
import '../domain/live_tracking_models.dart';
import '../../../core/analytics/analytics.dart';

enum LiveLoad { loading, ready, notFound, error }

final class LiveTrackingState extends Equatable {
  const LiveTrackingState({
    this.load = LiveLoad.loading,
    this.order,
    this.orders = const [],
    this.garage = const [],
    this.details,
    this.updatedAt,
  });

  final LiveLoad load;

  /// The tracked work order (matched by order no. or job-order GUID).
  final WorkOrder? order;

  /// Every active work order of the customer (sheet car switcher).
  final List<WorkOrder> orders;
  final List<GarageCar> garage;

  /// Planned extra payload; null while the flag is off or it failed.
  final LiveTrackingDetails? details;

  /// When the snapshot was last fetched («آخر تحديث قبل …»).
  final DateTime? updatedAt;

  /// The garage car [o] is for: its VIN (case-insensitive), else its
  /// plate; null when neither matches — never another car.
  GarageCar? carOf(WorkOrder? o) =>
      o == null ? null : presentationOf(o).car;

  /// [o] through the shared presenter with this page's garage.
  OrderPresentation presentationOf(WorkOrder o) =>
      OrderPresenter.workOrder(o, garage: garage);

  LiveTrackingState copyWith({
    LiveLoad? load,
    WorkOrder? order,
    List<WorkOrder>? orders,
    List<GarageCar>? garage,
    LiveTrackingDetails? details,
    DateTime? updatedAt,
  }) => LiveTrackingState(
    load: load ?? this.load,
    order: order ?? this.order,
    orders: orders ?? this.orders,
    garage: garage ?? this.garage,
    details: details ?? this.details,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  @override
  List<Object?> get props => [load, order, orders, garage, details, updatedAt];
}

/// Loads the customer's work orders (existing endpoint), picks the one the
/// route names, and refreshes every 30 s while the car is in the workshop.
final class LiveTrackingCubit extends Cubit<LiveTrackingState>
    with WidgetsBindingObserver {
  LiveTrackingCubit({
    required LiveTrackingSource source,
    required this.ref,
    required this.custId,
    required this.userId,
    this.detailsEnabled = false,
    DateTime Function()? clock,
    LiveTrackingState? initial,
    Duration poll = const Duration(seconds: 30),
  }) : _source = source,
       _clock = clock ?? DateTime.now,
       _poll = poll,
       super(initial ?? const LiveTrackingState()) {
    if (initial != null) return;
    load();
    _startPolling();
    // Battery / data: no polling while the app is in the background; a
    // fresh snapshot the moment it comes back.
    try {
      WidgetsBinding.instance.addObserver(this);
      _observing = true;
    } catch (_) {
      // No binding (plain unit test): polling only.
    }
  }

  final Duration _poll;
  bool _observing = false;

  /// Whether the 30 s refresh is running (paused in the background and
  /// once the tracked order has left the workshop list).
  @visibleForTesting
  bool get polling => _timer?.isActive ?? false;

  void _startPolling() {
    _timer?.cancel();
    _timer = Timer.periodic(_poll, (_) {
      if (!isClosed && state.load == LiveLoad.ready) load(silent: true);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (isClosed) return;
    switch (state) {
      case AppLifecycleState.resumed:
        // Back in the foreground: refresh at once (the view was stale),
        // then resume polling — unless the order is already gone.
        if (this.state.load == LiveLoad.notFound) return;
        load(silent: this.state.order != null);
        _startPolling();
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        _timer?.cancel();
      case AppLifecycleState.inactive:
        break;
    }
  }

  final LiveTrackingSource _source;
  final DateTime Function() _clock;
  final String ref;
  final String custId;
  final int userId;
  final bool detailsEnabled;
  Timer? _timer;

  static bool matches(WorkOrder o, String ref) {
    final r = ref.trim().toLowerCase();
    if (r.isEmpty) return false;
    return [o.orderId, o.guid].any((v) => (v ?? '').trim().toLowerCase() == r);
  }

  /// [silent] keeps the current content on screen while refreshing.
  Future<void> load({bool silent = false}) async {
    if (custId.isEmpty) {
      emit(state.copyWith(load: LiveLoad.notFound));
      return;
    }
    if (!silent) emit(state.copyWith(load: LiveLoad.loading));
    final orders = await _source.workOrders(custId);
    if (isClosed) return;
    if (orders == null) {
      // A failed background refresh keeps the last good snapshot.
      if (!silent || state.order == null) {
        emit(state.copyWith(load: LiveLoad.error));
      }
      return;
    }
    WorkOrder? order;
    for (final o in orders) {
      if (matches(o, ref)) order = o;
    }
    if (order == null) {
      // Delivered / closed: the order left the workshop list — nothing
      // more to poll for.
      _timer?.cancel();
      emit(
        LiveTrackingState(
          load: LiveLoad.notFound,
          orders: orders,
          updatedAt: _clock(),
        ),
      );
      return;
    }
    final garage = state.garage.isEmpty
        ? await _source.garage(userId)
        : state.garage;
    final details = detailsEnabled && (order.guid ?? '').isNotEmpty
        ? await _source.details(order.guid!)
        : null;
    if (isClosed) return;
    if (!silent && state.load != LiveLoad.ready) {
      Analytics.track('tracking_open', {
        'stage': order.stageIndex,
        'payable': order.payable,
      });
    }
    emit(
      LiveTrackingState(
        load: LiveLoad.ready,
        order: order,
        orders: orders,
        garage: garage,
        details: details ?? state.details,
        updatedAt: _clock(),
      ),
    );
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    if (_observing) WidgetsBinding.instance.removeObserver(this);
    return super.close();
  }
}
