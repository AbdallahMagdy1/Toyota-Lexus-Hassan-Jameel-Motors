import 'package:flutter/foundation.dart';

/// App-wide signal that a job card was just paid in the app.
///
/// The pay sheet can be opened from the home (every layout), «طلباتي», the
/// live tracking page and the service history, and none of those refetched
/// after a payment: the home kept «ادفع الآن», «طلباتي» kept «بانتظار الدفع»
/// and the Live Activity stayed at the payment stage. Everything that shows
/// a work order listens here and refetches (same pattern as
/// `BookingHandover.confirmed`).
abstract final class JobCardEvents {
  /// Bumped once per confirmed payment.
  static final ValueNotifier<int> paid = ValueNotifier<int>(0);

  /// Called by the job-card sheet when the gateway confirms the payment.
  static void notifyPaid() => paid.value++;
}
