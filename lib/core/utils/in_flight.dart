/// One tap = one order / charge / booking. Wraps a submit so a second tap
/// (double tap, tap during the network wait, a retry before the first
/// answer) never fires a second request: while [busy], [run] returns null
/// at once and does nothing.
///
/// The flag is set synchronously on the first call — before the task's
/// first `await` — so even two taps delivered in the same frame (before
/// the disabled CTA repaints) send exactly one request.
final class InFlightLock {
  bool _busy = false;

  /// A submit is running; CTAs read this (or their own busy state) to show
  /// disabled + progress.
  bool get busy => _busy;

  /// Runs [task] when idle; null when a previous run is still in flight.
  /// The lock always releases, also when [task] throws.
  Future<T?> run<T>(Future<T> Function() task) async {
    if (_busy) return null;
    _busy = true;
    try {
      return await task();
    } finally {
      _busy = false;
    }
  }
}
