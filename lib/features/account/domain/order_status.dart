import 'package:equatable/equatable.dart';

/// THE status vocabulary of every order the app shows (docs/
/// ORDER_PRESENTATION.md). Server statuses are parsed HERE only — a surface
/// never compares a status string itself (test/policy/order_presentation_
/// policy_test.dart fails the build if one does).
///
/// Parsing is normalised ([orderStatusKey]: case, spaces, «_» and «-» are
/// ignored) and exhaustive: every vocabulary below maps each status it knows
/// to a concrete [OrderPhase] and everything else to [OrderUnknown], which
/// every surface words «قيد المعالجة» — never a concrete stage the order
/// may not be in.

/// [s] with case, spaces, «_» and «-» removed: «Sent For Payment»,
/// «sent_for_payment» and «SENTFORPAYMENT » are all `sentforpayment`.
String orderStatusKey(Object? s) {
  final raw = s?.toString() ?? '';
  if (raw.trim() == 'null') return '';
  return raw.toLowerCase().replaceAll(RegExp(r'[\s_\-]+'), '');
}

/// Which «in progress» step an [OrderInProgress] is on, for the vocabularies
/// that name it (the workshop's final check, the bank's review…).
enum OrderWorkStep {
  /// The work itself (workshop: «قيد الإصلاح», a parts / protection order
  /// being prepared).
  work,

  /// The workshop's final check (ERP «Under Test»).
  qualityCheck,

  /// The service journey's repair agreement (journey stage 2).
  agreement,

  /// The finance team contacting the customer.
  contacting,

  /// The application is with the bank.
  atBank,
}

/// Where an order is. Sealed: every `switch` over it is exhaustive, so a new
/// phase cannot be added without every vocabulary and surface handling it.
sealed class OrderPhase extends Equatable {
  const OrderPhase();

  /// Stable id (tests, telemetry): `received`, `in_progress`, …
  String get id;

  /// Still open for the customer: listed under «الحالية» (an order awaiting
  /// payment is open even when the server's ladder calls it finished).
  bool get isOpen => switch (this) {
    OrderCompleted() || OrderCancelled() => false,
    _ => true,
  };

  @override
  List<Object?> get props => [id];
}

/// Received / booked (the first stage).
final class OrderReceived extends OrderPhase {
  const OrderReceived({this.booked = false});

  /// A booking not yet received at the branch (journey stage 0, an upcoming
  /// service booking).
  final bool booked;

  @override
  String get id => booked ? 'booked' : 'received';
}

final class OrderInProgress extends OrderPhase {
  const OrderInProgress([this.step = OrderWorkStep.work]);

  final OrderWorkStep step;

  @override
  String get id => 'in_progress:${step.name}';
}

/// Ready (workshop: Ready to Release — the bill is known but not payable
/// yet; finance: approved).
final class OrderReady extends OrderPhase {
  const OrderReady();

  @override
  String get id => 'ready';
}

/// Waiting for the customer's payment — the ONLY phase with a pay action.
final class OrderAwaitingPayment extends OrderPhase {
  const OrderAwaitingPayment();

  @override
  String get id => 'awaiting_payment';
}

/// Waiting for a document from the customer (behind its feature flag).
final class OrderAwaitingDocuments extends OrderPhase {
  const OrderAwaitingDocuments();

  @override
  String get id => 'awaiting_documents';
}

final class OrderCompleted extends OrderPhase {
  const OrderCompleted();

  @override
  String get id => 'completed';
}

/// Cancelled (and a rejected finance application).
final class OrderCancelled extends OrderPhase {
  const OrderCancelled();

  @override
  String get id => 'cancelled';
}

/// A status the app does not know — «قيد المعالجة». [raw] is the
/// normalised server value (reported once per session, see
/// OrderAnomalies).
final class OrderUnknown extends OrderPhase {
  const OrderUnknown(this.raw);

  final String raw;

  @override
  String get id => 'unknown';

  @override
  List<Object?> get props => [id, raw];
}

/* ───────────────────── The server vocabularies ───────────────────── */

/// ERP work-order statuses (App_User_ActiveWorkOrders), verified on real
/// data: Open → InProcess → Under Test → Ready to Release → SentForPayment
/// (→ Closed | Canceled).
const Map<String, OrderPhase> kWorkOrderStatuses = {
  'open': OrderReceived(),
  'inprocess': OrderInProgress(),
  'undertest': OrderInProgress(OrderWorkStep.qualityCheck),
  'readytorelease': OrderReady(),
  'sentforpayment': OrderAwaitingPayment(),
  'closed': OrderCompleted(),
  'canceled': OrderCancelled(),
  'cancelled': OrderCancelled(),
};

/// Finance applications (Site_FinanceRequests_ForCustomer): Received →
/// Contacting → SentToBank → Approved (Rejected = the off-ramp).
const Map<String, OrderPhase> kFinanceStatuses = {
  'received': OrderReceived(),
  'contacting': OrderInProgress(OrderWorkStep.contacting),
  'senttobank': OrderInProgress(OrderWorkStep.atBank),
  'approved': OrderReady(),
  'rejected': OrderCancelled(),
};

/// Maintenance bookings (App_ServiceRequest*: a booking the customer can
/// still change is `Created`). No status = an upcoming booking.
const Map<String, OrderPhase> kBookingStatuses = {
  '': OrderReceived(booked: true),
  'created': OrderReceived(booked: true),
  'new': OrderReceived(booked: true),
  'confirmed': OrderReceived(booked: true),
  'received': OrderReceived(),
  'completed': OrderCompleted(),
  'closed': OrderCompleted(),
  'canceled': OrderCancelled(),
  'cancelled': OrderCancelled(),
  'deleted': OrderCancelled(),
};

/// «My orders» rows of GET /api/app/account/orders (car deposits, Sadad /
/// pending payments — UserOrderRow.statusEn). The closed words are the
/// ones the server's home-state ladder uses.
const Map<String, OrderPhase> kUserOrderStatuses = {
  'pendingpayment': OrderAwaitingPayment(),
  'awaitingpayment': OrderAwaitingPayment(),
  'pending': OrderAwaitingPayment(),
  'unpaid': OrderAwaitingPayment(),
  'new': OrderReceived(),
  'received': OrderReceived(),
  'paid': OrderInProgress(),
  'confirmed': OrderInProgress(),
  'processing': OrderInProgress(),
  'inprogress': OrderInProgress(),
  'delivered': OrderCompleted(),
  'completed': OrderCompleted(),
  'closed': OrderCompleted(),
  'canceled': OrderCancelled(),
  'cancelled': OrderCancelled(),
  'rejected': OrderCancelled(),
  'expired': OrderCancelled(),
};

/// [status] in [vocabulary] (normalised), else [OrderUnknown]. An absent
/// status is unknown too unless the vocabulary names `''`.
OrderPhase parseOrderStatus(
  Map<String, OrderPhase> vocabulary,
  Object? status,
) {
  final k = orderStatusKey(status);
  return vocabulary[k] ?? OrderUnknown(k);
}

/* ───────────────────────── Stage tracks ───────────────────────── */

/// The five segments of a work order's stage bar, in order (the ERP's
/// five open statuses).
const List<OrderPhase> kWorkOrderTrack = [
  OrderReceived(),
  OrderInProgress(),
  OrderInProgress(OrderWorkStep.qualityCheck),
  OrderReady(),
  OrderAwaitingPayment(),
];

/// The service journey's seven stages (App_ServiceJourney_View StageIndex).
const List<OrderPhase> kJourneyTrack = [
  OrderReceived(booked: true),
  OrderReceived(),
  OrderInProgress(OrderWorkStep.agreement),
  OrderInProgress(),
  OrderInProgress(OrderWorkStep.qualityCheck),
  OrderReady(),
  OrderCompleted(),
];

/// The finance tracker's four nodes (the last is approved or rejected).
const List<OrderPhase> kFinanceTrack = [
  OrderReceived(),
  OrderInProgress(OrderWorkStep.contacting),
  OrderInProgress(OrderWorkStep.atBank),
  OrderReady(),
];

/// 0-based position of [phase] on [track]: its own segment when it is one,
/// the last one for a finished order, the first for an unknown status (the
/// title still says «قيد المعالجة»).
int trackIndexOf(List<OrderPhase> track, OrderPhase phase) {
  final i = track.indexOf(phase);
  if (i >= 0) return i;
  return switch (phase) {
    OrderCompleted() || OrderAwaitingPayment() => track.length - 1,
    // Rejected finance stays on its last node (the off-ramp).
    OrderCancelled() when identical(track, kFinanceTrack) => track.length - 1,
    _ => 0,
  };
}
