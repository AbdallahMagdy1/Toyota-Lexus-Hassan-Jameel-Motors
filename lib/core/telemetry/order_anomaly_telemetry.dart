import '../../features/account/domain/order_anomalies.dart';
import '../analytics/analytics.dart';
import 'crash_reporter.dart';

/// The non-fatal sent for an [OrderAnomaly]: no VIN, plate, order number or
/// customer id — the order type, the anomaly and (for a status / kind) the
/// normalised server word only.
final class OrderAnomalyReport implements Exception {
  const OrderAnomalyReport(this.anomaly);

  final OrderAnomaly anomaly;

  @override
  String toString() =>
      'OrderAnomaly(${anomaly.kind.name}) ${anomaly.orderType}'
      '${anomaly.detail.isEmpty ? '' : ' «${anomaly.detail}»'}';
}

/// Production early warning for new server statuses and unmatched cars:
/// each [OrderAnomaly] (once per session, see OrderAnomalies) becomes a
/// Crashlytics non-fatal and an `order_anomaly` analytics event — both
/// only with the user's consent (Settings › Privacy «مشاركة بيانات
/// الاستخدام»); nothing leaves the device otherwise.
final class OrderAnomalyTelemetry implements OrderAnomalySink {
  const OrderAnomalyTelemetry({bool Function()? consented})
    : _consented = consented ?? _analyticsConsent;

  final bool Function() _consented;

  static bool _analyticsConsent() => Analytics.consented;

  /// Event name of the analytics hit.
  static const event = 'order_anomaly';

  @override
  void report(OrderAnomaly anomaly) {
    if (!_consented()) return;
    CrashReporter.recordNonFatal(
      OrderAnomalyReport(anomaly),
      reason: 'order_anomaly',
    );
    // Analytics.track applies its own flag + consent gate and PII scrub.
    Analytics.track(event, {
      'anomaly': anomaly.kind.name,
      'order_type': anomaly.orderType,
      if (anomaly.detail.isNotEmpty) 'detail': anomaly.detail,
    });
  }
}
