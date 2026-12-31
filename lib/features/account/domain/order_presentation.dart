import 'package:equatable/equatable.dart';

import '../../../core/config/feature_flags.dart';
import '../../../l10n/app_localizations.dart';
import '../../online_store/domain/pending_car_order.dart' show UserOrderRow;
import 'account_models.dart';
import 'finance_request.dart';
import 'order_anomalies.dart';
import 'order_stage_titles.dart';

export 'order_anomalies.dart' show OrderAnomaly, OrderAnomalyKind;
export 'order_stage_titles.dart';
export 'order_status.dart';

/// Every kind of order the app presents (docs/ORDER_PRESENTATION.md).
enum OrderType {
  /// A workshop job order (App_User_ActiveWorkOrders, home-state
  /// `workOrder`).
  workOrder,

  /// A maintenance booking / the merged service journey (home-state
  /// `booking`, orders-tracking `kind: maintenance`).
  serviceBooking,

  /// A spare-parts order (orders-tracking `kind: parts`).
  partsOrder,

  /// Protection & tint (orders-tracking `kind: protection`).
  protection,

  /// A car purchase / deposit (orders-tracking `kind: order`).
  carDeposit,

  /// A finance application (finance-requests).
  financeApplication,

  /// A pending (Sadad / gateway) payment row of /account/orders.
  pendingPayment,

  /// An orders-tracking `kind` the app does not know yet (reported).
  other;

  /// Orders that are about one of the customer's own cars: an unmatched car
  /// is reported (never replaced by another car).
  bool get carriesGarageCar => switch (this) {
    workOrder || serviceBooking || protection => true,
    _ => false,
  };

  /// The «طلباتي» kind filter / deep-link `kind` for this type.
  String get trackingKind => switch (this) {
    workOrder || serviceBooking => 'maintenance',
    partsOrder => 'parts',
    protection => 'protection',
    carDeposit || pendingPayment => 'order',
    financeApplication => 'finance',
    other => '',
  };
}

/// What «ادفع الآن» pays through.
sealed class PayTarget extends Equatable {
  const PayTarget();
}

/// The job-card pay sheet (full amount / Tabby / Tamara / Sadad), by GUID.
final class JobCardPayTarget extends PayTarget {
  const JobCardPayTarget(this.guid);

  final String guid;

  @override
  List<Object?> get props => [guid];
}

/// The order's own payment link (opened outside the app).
final class PaymentLinkTarget extends PayTarget {
  const PaymentLinkTarget(this.url);

  final Uri url;

  @override
  List<Object?> get props => [url];
}

/// A Sadad bill: paid in the customer's bank app by its number.
final class SadadPayTarget extends PayTarget {
  const SadadPayTarget(this.number);

  final String number;

  @override
  List<Object?> get props => [number];
}

/// The live tracking page by work-order number (it pays in place).
final class TrackingPayTarget extends PayTarget {
  const TrackingPayTarget(this.ref);

  final String ref;

  @override
  List<Object?> get props => [ref];
}

/// The ONE thing the customer should do next with an order.
sealed class OrderAction extends Equatable {
  const OrderAction();

  @override
  List<Object?> get props => [];
}

/// Awaiting payment: «ادفع الآن» through [target].
final class PayOrderAction extends OrderAction {
  const PayOrderAction(this.target);

  final PayTarget target;

  @override
  List<Object?> get props => [target];
}

/// A document is waiting on the customer: [route] takes the upload.
final class UploadOrderAction extends OrderAction {
  const UploadOrderAction(this.route);

  final String route;

  @override
  List<Object?> get props => [route];
}

/// Open: follow it at [route] (the card's own tap on most surfaces).
final class TrackOrderAction extends OrderAction {
  const TrackOrderAction(this.route);

  final String route;

  @override
  List<Object?> get props => [route];
}

/// Nothing to do (finished, cancelled).
final class NoOrderAction extends OrderAction {
  const NoOrderAction();
}

/// The app's order paths (the same strings as app/router/routes.dart —
/// pinned by test/policy/order_presentation_policy_test.dart).
abstract final class OrderRoutes {
  static const tracking = '/tracking';
  static const financeRequests = '/finance-requests';

  /// The live workshop page of one job (LiveTrackingScreen).
  static String live(String ref, {bool decide = false}) =>
      '$tracking/${Uri.encodeComponent(ref)}${decide ? '?decide=1' : ''}';

  /// «طلباتي» on [kind]'s chip, scrolled to [ref] when given.
  static String hub(String kind, {String? ref}) {
    final k = kind.trim();
    final r = (ref ?? '').trim();
    if (k.isEmpty) return tracking;
    return r.isEmpty
        ? '$tracking?kind=$k'
        : '$tracking?kind=$k&ref=${Uri.encodeQueryComponent(r)}';
  }
}

/// One order, presented. Immutable; built ONLY by [OrderPresenter]. Every
/// surface reads its car, phase, title, amount, plate, action, tab and
/// route from here — none derives them itself.
final class OrderPresentation extends Equatable {
  const OrderPresentation({
    required this.type,
    required this.phase,
    required this.track,
    required this.stageIndex,
    required this.primaryAction,
    required this.listedActive,
    this.car,
    this.amountDue,
    this.maskedPlate = '',
    this.sadadNumber = '',
    this.reference = '',
    this.notificationRoute,
  });

  final OrderType type;
  final OrderPhase phase;

  /// The stage bar's phases (e.g. the five ERP stages of a work order).
  final List<OrderPhase> track;

  /// The current segment on [track].
  final int stageIndex;

  int get stageCount => track.length;

  /// The garage car the order is for (its VIN, else its plate) — or none.
  /// Never the active or first garage car.
  final GarageCar? car;

  /// What is owed, as the server sent it (work order: `remaining`, else
  /// `grandTotal`; other orders: `total`); null when none was sent or it is
  /// not positive. Never computed or invented.
  final double? amountDue;

  /// The order's own plate, partly hidden («ABC 12••»); '' when it has none
  /// (see [plate] for the car's plate as the fallback).
  final String maskedPlate;

  /// The Sadad bill number when the server sent one; ''.
  final String sadadNumber;

  /// The order number the customer quotes (job order, reference…); ''.
  final String reference;

  final OrderAction primaryAction;

  /// Listed under «طلباتي · الحالية» (else «المكتملة»). An order awaiting
  /// payment is always active.
  final bool listedActive;

  /// Where a push / inbox row about this order opens.
  final String? notificationRoute;

  bool get awaitingPayment => phase is OrderAwaitingPayment;

  /// Ready To Release (board AS_TrackReady): the car waits at the branch;
  /// with a known bill it is paid now or at pickup.
  bool get readyForPickup => phase is OrderReady;

  /// The pay action, when there is one.
  PayTarget? get payTarget => switch (primaryAction) {
    PayOrderAction(target: final t) => t,
    _ => null,
  };

  /// [phase]'s title in [v] — the only way a surface words a stage.
  String title(AppLocalizations t, StageVocabulary v) =>
      orderStageTitle(t, phase, v);

  /// The stage bar's labels in [v]; a cancelled order's last node is worded
  /// as cancelled («تعذّر القبول» for a rejected application).
  List<String> trackLabels(AppLocalizations t, StageVocabulary v) {
    final labels = orderTrackLabels(t, track, v);
    if (phase is OrderCancelled && labels.isNotEmpty) {
      labels[labels.length - 1] = title(t, v);
    }
    return labels;
  }

  /// The words for the current segment of the stage bar («الخطوة n من 4:
  /// …»): [title], except that a document request keeps the step it was
  /// raised on. An unknown status is «قيد المعالجة».
  String stepTitle(AppLocalizations t, StageVocabulary v) => switch (phase) {
    OrderAwaitingDocuments() => trackLabels(t, v)[stageIndex],
    _ => title(t, v),
  };

  /// The plate to show: the order's own, else its car's — always masked.
  String plate(String lang) =>
      maskedPlate.isNotEmpty ? maskedPlate : (car?.maskedPlate(lang) ?? '');

  /// The car's short name («كامري», a nickname when set); null without a
  /// car.
  String? carShortName(String lang) {
    final c = car;
    if (c == null) return null;
    if (c.hasAlias) return c.carTitle(lang);
    final group = ((lang == 'ar' ? c.groupAr : c.groupEn) ?? '').trim();
    return group.isNotEmpty ? group : c.displayName(lang).trim();
  }

  /// «نيمو · كامري 2024» for a nicknamed car, else «كامري 2024»; '' without
  /// a car.
  String carHeadline(String lang) {
    final c = car;
    if (c == null) return '';
    if (c.hasAlias) return c.carLine(lang);
    final short = carShortName(lang) ?? '';
    final year = (c.year ?? '').trim();
    return [short, if (short.isNotEmpty && year.isNotEmpty) year].join(' ');
  }

  @override
  List<Object?> get props => [
    type,
    phase,
    stageIndex,
    car,
    amountDue,
    maskedPlate,
    sadadNumber,
    reference,
    primaryAction,
    listedActive,
    notificationRoute,
  ];
}

/// THE mapper: order rows (as the repositories parse them) →
/// [OrderPresentation]. Pure apart from [OrderAnomalies.report] (an unknown
/// status, an unmatched car, a payment with no way to pay) — the early
/// warning for new server values.
abstract final class OrderPresenter {
  /* ───────────────────────── Work orders ───────────────────────── */

  static OrderPresentation workOrder(
    WorkOrder o, {
    List<GarageCar> garage = const [],
  }) {
    const type = OrderType.workOrder;
    final phase = o.phase;
    _checkStatus(type, phase);
    final car = _car(type, garage, o.vin, o.plateNo);
    final ref = _first([o.orderId, o.guid]);
    final liveRef = _first([o.guid, o.orderId]);
    final readyTarget = phase is OrderReady && o.amountDue != null
        ? _workOrderPayTarget(o)
        : null;
    final OrderAction action = switch (phase) {
      OrderAwaitingPayment() => _pay(type, _workOrderPayTarget(o)),
      // Ready To Release with the bill known (board AS_TrackReady): pay
      // now, or at pickup — the same pay action on every surface.
      OrderReady() when readyTarget != null => PayOrderAction(readyTarget),
      OrderCompleted() || OrderCancelled() => const NoOrderAction(),
      _ =>
        liveRef.isEmpty
            ? const NoOrderAction()
            : TrackOrderAction(OrderRoutes.live(liveRef)),
    };
    return OrderPresentation(
      type: type,
      phase: phase,
      track: kWorkOrderTrack,
      stageIndex: trackIndexOf(kWorkOrderTrack, phase),
      car: car,
      amountDue: o.amountDue,
      maskedPlate: maskPlate(o.plateNo),
      sadadNumber: (o.sadadNumber ?? '').trim(),
      reference: ref,
      primaryAction: action,
      // The proc returns open ERP statuses only: every row is active until
      // it is closed or cancelled.
      listedActive: phase.isOpen,
      notificationRoute: OrderRoutes.hub(type.trackingKind, ref: ref),
    );
  }

  /// The home's work order with the home's cars (the active car first:
  /// garage VINs can repeat).
  static OrderPresentation homeWorkOrder(HomeState home, WorkOrder o) =>
      workOrder(o, garage: homeCars(home));

  /// The home's cars to match an order against: the active car, then the
  /// garage.
  static List<GarageCar> homeCars(HomeState home) => [
    ?home.car,
    ...home.garage,
  ];

  static PayTarget? _workOrderPayTarget(WorkOrder o) {
    final guid = (o.guid ?? '').trim();
    if (guid.isNotEmpty) return JobCardPayTarget(guid);
    final link = _link(o.urlPayment);
    if (link != null) return PaymentLinkTarget(link);
    final ref = (o.orderId ?? '').trim();
    if (ref.isNotEmpty) return TrackingPayTarget(ref);
    final sadad = (o.sadadNumber ?? '').trim();
    if (sadad.isNotEmpty) return SadadPayTarget(sadad);
    return null;
  }

  /* ───────────────────────── Bookings ───────────────────────── */

  static OrderPresentation booking(
    UpcomingBooking b, {
    List<GarageCar> garage = const [],
  }) {
    const type = OrderType.serviceBooking;
    final phase = parseOrderStatus(kBookingStatuses, b.orderStatusId);
    _checkStatus(type, phase);
    final ref = _first([b.receptionId, b.guid]);
    final route = OrderRoutes.hub(type.trackingKind, ref: ref);
    return OrderPresentation(
      type: type,
      phase: phase,
      track: kJourneyTrack,
      stageIndex: trackIndexOf(kJourneyTrack, phase),
      // A booking carries the chassis only (no plate).
      car: _car(type, garage, b.chassis, null),
      reference: ref,
      primaryAction: phase.isOpen
          ? TrackOrderAction(route)
          : const NoOrderAction(),
      listedActive: phase.isOpen,
      notificationRoute: route,
    );
  }

  /* ─────────────── Orders tracking (journey, parts, …) ─────────────── */

  static OrderType typeOfTrackedKind(String kind) =>
      switch (orderStatusKey(kind)) {
        'maintenance' => OrderType.serviceBooking,
        'parts' => OrderType.partsOrder,
        'protection' => OrderType.protection,
        'order' => OrderType.carDeposit,
        _ => OrderType.other,
      };

  static OrderPresentation tracked(
    TrackedOrder o, {
    List<GarageCar> garage = const [],
  }) {
    final type = typeOfTrackedKind(o.kind);
    if (type == OrderType.other) {
      OrderAnomalies.report(
        OrderAnomaly(
          OrderAnomalyKind.unknownKind,
          orderType: type.name,
          detail: orderStatusKey(o.kind),
        ),
      );
    }
    final journey = o.isJourney;
    final phase = journey ? _journeyPhase(o) : _trackedPhase(o);
    _checkStatus(type, phase);
    final ref = _first([o.refNo, o.jobOrderNo, o.receptionNo, o.reservationNo]);
    final route = OrderRoutes.hub(type.trackingKind, ref: ref);
    final liveGuid = (o.jobOrderGuid ?? '').trim();
    final OrderAction action = switch (phase) {
      OrderAwaitingPayment() => _pay(type, _trackedPayTarget(o)),
      OrderCompleted() || OrderCancelled() => const NoOrderAction(),
      _ when type == OrderType.serviceBooking && liveGuid.isNotEmpty =>
        TrackOrderAction(OrderRoutes.live(liveGuid)),
      _ => TrackOrderAction(route),
    };
    final List<OrderPhase> track = journey
        ? kJourneyTrack
        : [
            for (var i = 0; i < (o.stageCount < 1 ? 1 : o.stageCount); i++)
              i == 0 ? const OrderReceived() : const OrderInProgress(),
          ];
    final total = o.total;
    return OrderPresentation(
      type: type,
      phase: phase,
      track: track,
      stageIndex: journey
          ? (phase is OrderUnknown ? 0 : o.stageIndex.clamp(0, 6))
          : o.stageIndex.clamp(0, track.length - 1),
      car: _car(type, garage, o.vin, o.plateNo),
      amountDue: total != null && total > 0 ? total : null,
      maskedPlate: maskPlate(o.plateNo),
      sadadNumber: (o.sadadNumber ?? '').trim(),
      reference: ref,
      primaryAction: action,
      // Not finished, or finished on the server's ladder while its payment
      // is still due (an unpaid order is never «مكتمل»); a cancelled one is
      // never kept active for a payment.
      listedActive: !o.isTerminal || (o.needsPayment && !o.isCanceled),
      notificationRoute: route,
    );
  }

  /// The seven journey stages (App_ServiceJourney_View), the flags first:
  /// cancelled, then a payment due (never «التسليم» while unpaid).
  static OrderPhase _journeyPhase(TrackedOrder o) {
    if (o.isCanceled) return const OrderCancelled();
    if (o.needsPayment) return const OrderAwaitingPayment();
    final i = o.stageIndex;
    if (i < 0 || i >= kJourneyTrack.length) return OrderUnknown('stage$i');
    return kJourneyTrack[i];
  }

  /// A parts / protection / purchase order: the server's flags and ladder.
  static OrderPhase _trackedPhase(TrackedOrder o) {
    if (o.isCanceled) return const OrderCancelled();
    if (o.needsPayment) return const OrderAwaitingPayment();
    if (o.isTerminal) return const OrderCompleted();
    if (o.stageIndex <= 0) return const OrderReceived();
    if (o.stageCount > 1 && o.stageIndex >= o.stageCount - 1) {
      return const OrderReady();
    }
    return const OrderInProgress();
  }

  static PayTarget? _trackedPayTarget(TrackedOrder o) {
    // The workshop cycle is paid on the job card (the ERP never fills a
    // payment link on a job order).
    final guid = (o.jobOrderGuid ?? '').trim();
    if (guid.isNotEmpty) return JobCardPayTarget(guid);
    final link = _link(o.paymentUrl);
    if (link != null) return PaymentLinkTarget(link);
    final sadad = (o.sadadNumber ?? '').trim();
    if (sadad.isNotEmpty) return SadadPayTarget(sadad);
    final job = (o.jobOrderNo ?? '').trim();
    if (job.isNotEmpty) return TrackingPayTarget(job);
    return null;
  }

  /* ───────────────────────── Finance ───────────────────────── */

  static OrderPresentation finance(
    FinanceRequest r, {
    bool documentRequests = FeatureFlags.financeDocRequest,
  }) {
    const type = OrderType.financeApplication;
    var phase = r.phase;
    _checkStatus(type, phase);
    // The bank asked for a document (behind its flag: off → never shown).
    final waitingDoc =
        documentRequests &&
        (r.requestedDocType ?? '').isNotEmpty &&
        phase.isOpen &&
        phase is! OrderReady;
    if (waitingDoc) phase = const OrderAwaitingDocuments();
    const route = OrderRoutes.financeRequests;
    return OrderPresentation(
      type: type,
      phase: phase,
      track: kFinanceTrack,
      stageIndex: r.stageIndex,
      reference: r.orderId == null ? '' : '${r.orderId}',
      primaryAction: switch (phase) {
        OrderAwaitingDocuments() => const UploadOrderAction(route),
        OrderCompleted() || OrderCancelled() => const NoOrderAction(),
        _ => const TrackOrderAction(route),
      },
      listedActive: phase.isOpen,
      notificationRoute: route,
    );
  }

  /* ─────────────── Pending payments (/account/orders) ─────────────── */

  static OrderPresentation userOrder(
    UserOrderRow r, {
    List<GarageCar> garage = const [],
  }) {
    const type = OrderType.pendingPayment;
    var phase = parseOrderStatus(kUserOrderStatuses, r.statusEn);
    // An issued invoice settles the order whatever the status text says.
    if ((r.salesInvoiceGuid ?? '').trim().isNotEmpty && phase.isOpen) {
      phase = const OrderCompleted();
    }
    _checkStatus(type, phase);
    final ref = _first([r.cartId, r.guid]);
    final route = OrderRoutes.hub(type.trackingKind, ref: _first([r.guid]));
    PayTarget? target() {
      final link = _link(r.urlPayment);
      if (link != null) return PaymentLinkTarget(link);
      final sadad = (r.sadadNumber ?? '').trim();
      return sadad.isEmpty ? null : SadadPayTarget(sadad);
    }

    final total = r.total;
    return OrderPresentation(
      type: type,
      phase: phase,
      track: const [OrderReceived(), OrderAwaitingPayment()],
      stageIndex: phase is OrderAwaitingPayment ? 1 : 0,
      amountDue: total != null && total > 0 ? total : null,
      sadadNumber: (r.sadadNumber ?? '').trim(),
      reference: ref,
      primaryAction: switch (phase) {
        OrderAwaitingPayment() => _pay(type, target()),
        OrderCompleted() || OrderCancelled() => const NoOrderAction(),
        _ => TrackOrderAction(route),
      },
      listedActive: phase.isOpen,
      notificationRoute: route,
    );
  }

  /* ───────────────────────── Notifications ───────────────────────── */

  /// The screen a route-less push opens, from its `type`: a workshop
  /// stage / job card → its order (by work-order number when sent), an
  /// invoice or payment → «طلباتي», a finance update → the finance
  /// requests. Null for anything that is not about an order.
  static String? routeForPushType(Map<String, dynamic> data) {
    final type = orderStatusKey(data['type']);
    if (type.isEmpty) return null;
    String q(String k) => data[k]?.toString().trim() ?? '';
    if (type.startsWith('workshop') || type == 'maintenancetracking') {
      final ref = _first([q('orderId'), q('maintenanceOrderId'), q('refNo')]);
      return OrderRoutes.hub(OrderType.workOrder.trackingKind, ref: ref);
    }
    if (type.startsWith('invoice') ||
        type.startsWith('payment') ||
        type.startsWith('sadad')) {
      return OrderRoutes.tracking;
    }
    if (type.startsWith('finance')) return OrderRoutes.financeRequests;
    return null;
  }

  /* ───────────────────────── Shared rules ───────────────────────── */

  /// The garage car for [vin], else [plate] — or null (reported when the
  /// order is about a car of the customer's and the garage is loaded).
  static GarageCar? _car(
    OrderType type,
    List<GarageCar> garage,
    String? vin,
    String? plate,
  ) {
    final car = garageCarForOrder(garage, vin, plate);
    if (car == null && type.carriesGarageCar && garage.isNotEmpty) {
      OrderAnomalies.report(
        OrderAnomaly(OrderAnomalyKind.carUnresolved, orderType: type.name),
      );
    }
    return car;
  }

  static void _checkStatus(OrderType type, OrderPhase phase) {
    if (phase case OrderUnknown(raw: final raw)) {
      OrderAnomalies.report(
        OrderAnomaly(
          OrderAnomalyKind.unknownStatus,
          orderType: type.name,
          detail: raw.length > 40 ? raw.substring(0, 40) : raw,
        ),
      );
    }
  }

  static OrderAction _pay(OrderType type, PayTarget? target) {
    if (target != null) return PayOrderAction(target);
    OrderAnomalies.report(
      OrderAnomaly(OrderAnomalyKind.payWithoutTarget, orderType: type.name),
    );
    return const NoOrderAction();
  }

  static Uri? _link(String? url) {
    final u = (url ?? '').trim();
    final uri = Uri.tryParse(u);
    return u.isNotEmpty && uri != null && uri.hasScheme ? uri : null;
  }

  static String _first(List<Object?> values) {
    for (final v in values) {
      final s = (v?.toString() ?? '').trim();
      if (s.isNotEmpty && s != 'null') return s;
    }
    return '';
  }
}
