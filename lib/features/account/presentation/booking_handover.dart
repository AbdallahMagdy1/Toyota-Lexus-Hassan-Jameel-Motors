import 'package:flutter/material.dart';

import '../../../shared/motion/motion_tokens.dart';

/// MOTION_V49 #16 — the hand-over from a confirmed booking to the Home
/// reminder card.
///
/// The booking flow is a modal bottom sheet, so a `Hero` cannot fly from it
/// to the Home card (heroes only fly between page routes, and the reminder
/// card only exists once Home has refetched the upcoming booking). The
/// calm fallback from the spec is used instead: the sheet crossfades to the
/// confirmation in place, and when the user leaves it, [notifyConfirmed]
/// asks Home to refetch; the reminder card then fades in over 250 ms
/// ([ReminderFadeIn]).
abstract final class BookingHandover {
  /// Bumped once per confirmed booking, when its sheet closes.
  static final ValueNotifier<int> confirmed = ValueNotifier<int>(0);

  /// Called by the booking sheet after a confirmed booking is dismissed.
  static void notifyConfirmed() => confirmed.value++;
}

/// Fades its child in once, when it is first mounted: 250 ms (Lexus 300 ms)
/// on `ease.decelerate`. Reduced motion: the child shows at once. Key it by
/// the card's identity so a new reminder replays the fade and a rebuild of
/// the same card never does.
final class ReminderFadeIn extends StatefulWidget {
  const ReminderFadeIn({super.key, required this.child});

  final Widget child;

  @override
  State<ReminderFadeIn> createState() => _ReminderFadeInState();
}

final class _ReminderFadeInState extends State<ReminderFadeIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this);
  CurvedAnimation? _curve;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final m = MotionTheme.of(context);
    _curve = CurvedAnimation(parent: _c, curve: m.decelerate);
    final d = m.ms(250);
    if (d == Duration.zero) {
      _c.value = 1;
    } else {
      _c
        ..duration = d
        ..forward();
    }
  }

  @override
  void dispose() {
    _curve?.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: _curve ?? _c, child: widget.child);
}
