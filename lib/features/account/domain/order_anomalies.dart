import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show immutable, visibleForTesting;

/// What the presenter could not present faithfully.
enum OrderAnomalyKind {
  /// A server status none of the vocabularies knows (shown «قيد المعالجة»).
  unknownStatus,

  /// An order that names a car (or should) but matches none in the
  /// customer's garage — shown without a car, never under another one.
  carUnresolved,

  /// An order awaiting payment with nothing to pay it by (no job card
  /// GUID, payment link, Sadad number or order number).
  payWithoutTarget,

  /// A tracked-order `kind` the app does not know.
  unknownKind,
}

/// One anomaly. Carries NO personal data: the order type, the anomaly, and
/// for a status the normalised server word («waitingparts») — never a VIN,
/// plate, order number or customer id.
@immutable
final class OrderAnomaly extends Equatable {
  const OrderAnomaly(this.kind, {required this.orderType, this.detail = ''});

  final OrderAnomalyKind kind;

  /// [OrderType.name] of the order.
  final String orderType;

  /// The normalised unknown status / kind, else ''.
  final String detail;

  /// De-duplication key: one report per session per anomaly.
  String get key => '${kind.name}|$orderType|$detail';

  @override
  List<Object?> get props => [kind, orderType, detail];

  @override
  String toString() => 'OrderAnomaly(${kind.name}, $orderType, $detail)';
}

/// Where anomalies go: the app wires the crash / analytics wrapper
/// (lib/core/telemetry/order_anomaly_telemetry.dart); tests record them.
abstract interface class OrderAnomalySink {
  void report(OrderAnomaly anomaly);
}

final class _NoSink implements OrderAnomalySink {
  const _NoSink();

  @override
  void report(OrderAnomaly anomaly) {}
}

/// The presenter's only side effect: «I met something I can't present». The
/// presenter stays a pure mapper otherwise (same input → same output); the
/// sink decides what leaves the device (consent).
abstract final class OrderAnomalies {
  static OrderAnomalySink sink = const _NoSink();
  static final Set<String> _seen = {};

  /// Sends [a] to [sink] once per session (surfaces rebuild often).
  static void report(OrderAnomaly a) {
    if (!_seen.add(a.key)) return;
    try {
      sink.report(a);
    } catch (_) {
      // Reporting must never break a screen.
    }
  }

  @visibleForTesting
  static void reset() {
    _seen.clear();
    sink = const _NoSink();
  }
}
