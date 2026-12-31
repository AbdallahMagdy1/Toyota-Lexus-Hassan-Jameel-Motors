import '../../core/platform/haptics.dart';

/// MOTION_V49 #19 — the haptic map (calm revision).
///
/// Three patterns only: [HapticSlot.selection], [HapticSlot.confirm] and
/// [HapticSlot.error]. A haptic answers the user's own action and never a
/// state the app reaches by itself, so tabs, swipes, scroll, loading and
/// "car ready" are declared silences (`null`). All slots go through
/// [Haptics], which owns the single Settings toggle and coalesces
/// `selection` to at most one per 60 ms. Haptics stay on under reduced
/// motion (a separate channel).
enum HapticSlot { selection, confirm, error }

/// Moments that can fire a haptic (or are declared silent).
enum MotionEvent {
  // User actions that fire.
  paintSwatch,
  trimOrTerm,
  downPaymentStep,
  addToCart,
  paySuccess,
  payFailure,
  bookingConfirm,
  // Declared silences.
  tabChange,
  carSwitch,
  scroll,
  loading,
  carReady,
  launch,
  liveActivity,
}

abstract final class HapticTheme {
  /// Event → slot. `null` = deliberate silence.
  static const Map<MotionEvent, HapticSlot?> map = {
    MotionEvent.paintSwatch: HapticSlot.selection,
    MotionEvent.trimOrTerm: HapticSlot.selection,
    MotionEvent.downPaymentStep: HapticSlot.selection,
    MotionEvent.addToCart: HapticSlot.selection,
    MotionEvent.paySuccess: HapticSlot.confirm,
    MotionEvent.payFailure: HapticSlot.error,
    MotionEvent.bookingConfirm: HapticSlot.confirm,
    MotionEvent.tabChange: null,
    MotionEvent.carSwitch: null,
    MotionEvent.scroll: null,
    MotionEvent.loading: null,
    MotionEvent.carReady: null,
    MotionEvent.launch: null,
    MotionEvent.liveActivity: null,
  };

  /// Fires [event]'s slot once. Call on the commit frame only.
  static void fire(MotionEvent event) => fireSlot(map[event]);

  static void fireSlot(HapticSlot? slot) => switch (slot) {
    HapticSlot.selection => Haptics.selection(),
    HapticSlot.confirm => Haptics.confirm(),
    HapticSlot.error => Haptics.error(),
    null => null,
  };
}
