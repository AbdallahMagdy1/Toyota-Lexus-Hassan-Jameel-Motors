import 'dart:async';

import '../../../core/config/feature_switches.dart';
import 'account_models.dart';

/// BookingCar (guest / another car, FeatureFlags.guestDueService): the
/// typed odometer + the picked model's code name the due service via the
/// planned estimate endpoint. Debounced; one request per (model, km) pair;
/// never requests while the flag is off. Contract:
/// docs/integration/guest_odometer.md.
final class GuestDueEstimator {
  GuestDueEstimator(
    this._fetch, {
    this.delay = const Duration(milliseconds: 600),
  });

  final Future<NextPm?> Function(String modelCode, int km) _fetch;
  final Duration delay;

  Timer? _timer;
  String? _lastKey;
  int _seq = 0;

  /// The odometer field's digits as km; null when empty or implausible.
  static int? parseKm(String text) {
    final d = text.replaceAll(RegExp(r'[^0-9]'), '');
    final km = int.tryParse(d);
    return km == null || km <= 0 || km > 2000000 ? null : km;
  }

  /// Schedules an estimate; [onResult] gets the answer (null on failure).
  void update(
    String? modelCode,
    String odometerText,
    void Function(NextPm? pm) onResult,
  ) {
    if (!FeatureSwitches.guestDueService) return;
    final code = (modelCode ?? '').trim();
    final km = parseKm(odometerText);
    _timer?.cancel();
    if (code.isEmpty || km == null) return;
    final key = '$code@$km';
    if (key == _lastKey) return;
    _timer = Timer(delay, () async {
      _lastKey = key;
      final seq = ++_seq;
      final pm = await _fetch(code, km);
      // A newer request superseded this one.
      if (seq == _seq) onResult(pm?.nextPmkm == null ? null : pm);
    });
  }

  void dispose() => _timer?.cancel();
}
