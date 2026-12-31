import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

/// One place for every bit of tactile feedback in the app.
///
/// Screens never call [HapticFeedback] directly: they say what happened
/// (`Haptics.success()` after a payment, `Haptics.selection()` on a chip) and
/// this class maps it to the platform's native pattern. iOS gets the real
/// UINotificationFeedbackGenerator success / warning / error patterns and
/// Android the CONFIRM / REJECT constants through the `hj/haptics` channel
/// (AppDelegate.swift / MainActivity.kt); both fall back to impacts.
///
/// The user can switch all of it off in Settings → General → Haptics.
abstract final class Haptics {
  static const _channel = MethodChannel('hj/haptics');

  /// Mirrors the Settings toggle (AppPreferences.haptics), set at startup.
  static bool enabled = true;

  static bool get _native => !kIsWeb && (Platform.isIOS || Platform.isAndroid);

  /// Tab change, chip / filter / colour swatch, segmented control, stepper.
  ///
  /// MOTION_V49 `selection` slot: one light pulse, coalesced to at most one
  /// per [selectionGap] so a fast drag across slider detents never rattles.
  static void selection({DateTime? now}) {
    if (!enabled) return;
    final t = now ?? DateTime.now();
    final last = _lastSelection;
    if (last != null && t.difference(last) < selectionGap) return;
    _lastSelection = t;
    HapticFeedback.selectionClick();
  }

  static DateTime? _lastSelection;

  /// Minimum spacing between two [selection] pulses.
  static const selectionGap = Duration(milliseconds: 60);

  /// Small confirmations: add to favourites, add to cart, toggle a switch.
  static void light() {
    if (enabled) HapticFeedback.lightImpact();
  }

  /// A sheet snapping to a detent, pull-to-refresh crossing its trigger,
  /// a swipe action crossing its threshold.
  static void medium() {
    if (enabled) HapticFeedback.mediumImpact();
  }

  /// Long-press that opens a context menu, destructive confirmation.
  static void heavy() {
    if (enabled) HapticFeedback.heavyImpact();
  }

  /// Payment succeeded, booking confirmed, OTP accepted, car ready.
  static void success() => _notify('success', HapticFeedback.mediumImpact);

  /// Something needs attention but nothing failed (slot almost full,
  /// invoice waiting for payment).
  static void warning() => _notify('warning', HapticFeedback.mediumImpact);

  /// Payment failed, wrong OTP, form submitted with errors.
  ///
  /// MOTION_V49 `error` slot: two light pulses 110 ms apart — always weaker
  /// than [confirm], never `heavyImpact` (a mistake is acknowledged, not
  /// punished).
  static void error() {
    if (!enabled) return;
    HapticFeedback.lightImpact();
    _schedule(const [Duration(milliseconds: 110)], HapticFeedback.lightImpact);
  }

  // ── MOTION_V49 slots (see shared/motion/haptic_theme.dart): selection,
  // confirm, error.

  /// `confirm`: one medium pulse — money and appointments only (paid,
  /// booking confirmed).
  static void confirm() {
    if (enabled) HapticFeedback.mediumImpact();
  }

  static final List<Timer> _pending = [];

  /// Cancels any queued pulse of a running [error] sequence.
  static void cancelPending() {
    for (final t in _pending) {
      t.cancel();
    }
    _pending.clear();
  }

  /// Whether a timed sequence still has pulses queued (tests).
  static bool get hasPending => _pending.any((t) => t.isActive);

  static void _schedule(List<Duration> at, Future<void> Function() call) {
    for (final d in at) {
      _pending.add(Timer(d, () {
        if (enabled) call();
      }));
    }
  }


  static void _notify(String type, Future<void> Function() fallback) {
    if (!enabled) return;
    if (!_native) {
      fallback();
      return;
    }
    _channel.invokeMethod<void>('notify', type).catchError((Object _) {
      fallback();
    });
  }
}
