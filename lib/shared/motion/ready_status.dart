import '../layout/text_lines.dart';
import 'package:flutter/material.dart';

import 'check_draw.dart';
import 'motion_tokens.dart';

/// MOTION_V49 #9 — «سيارتك جاهزة», calm version (owner revision: no key
/// turn, rings or engine pulse).
///
/// The first time an order is seen ready in this session, the status line
/// crossfades from [inService] to [ready] with a small check drawing
/// (~450 ms on `ease.standard`). No haptic: the push notification already
/// alerted, and a haptic answers only the user's own action. The progress
/// line beside it fills to the end on its own. [seen] prevents replays for
/// that order. It never blocks input. Reduced motion: the ready state with
/// its check appears at once.
final class ReadyStatus extends StatefulWidget {
  const ReadyStatus({
    super.key,
    required this.orderId,
    required this.isReady,
    required this.inService,
    required this.ready,
    required this.style,
    required this.checkColor,
  });

  final String orderId;
  final bool isReady;
  final String inService;
  final String ready;
  final TextStyle style;
  final Color checkColor;

  /// Orders whose ready moment already played this session.
  static final Set<String> seen = {};

  /// Crossfade length (Toyota ms).
  static const crossfadeMs = 450;

  @override
  State<ReadyStatus> createState() => _ReadyStatusState();
}

final class _ReadyStatusState extends State<ReadyStatus> {
  /// What is shown now; starts on "in service" when the moment should play.
  late bool _showReady;
  bool _animate = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  void _init() {
    final play = widget.isReady && !ReadyStatus.seen.contains(widget.orderId);
    _showReady = widget.isReady && !play;
    if (play) _play();
  }

  void _play() {
    ReadyStatus.seen.add(widget.orderId);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // The state flips once; no haptic (MOTION_V49 #9).
      setState(() {
        _animate = true;
        _showReady = true;
      });
    });
  }

  @override
  void didUpdateWidget(ReadyStatus old) {
    super.didUpdateWidget(old);
    if (old.orderId != widget.orderId || old.isReady != widget.isReady) {
      _animate = false;
      _init();
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = MotionTheme.of(context);
    final d = _animate ? m.ms(ReadyStatus.crossfadeMs) : Duration.zero;
    final h = (widget.style.fontSize ?? 12) + 2;
    final Widget child = _showReady
        ? Row(
            key: const ValueKey('ready'),
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: h,
                height: h,
                child: CheckDraw(
                  size: h,
                  color: widget.checkColor,
                  haptic: false,
                  duration: _animate ? m.ms(ReadyStatus.crossfadeMs) : Duration.zero,
                ),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  widget.ready,
                  maxLines: context.lines(1),
                  overflow: context.clip,
                  style: widget.style,
                ),
              ),
            ],
          )
        : Text(
            widget.inService,
            key: const ValueKey('service'),
            maxLines: context.lines(1),
            overflow: context.clip,
            style: widget.style,
          );
    return Semantics(
      liveRegion: _animate,
      child: AnimatedSwitcher(
        duration: d,
        switchInCurve: m.standard,
        switchOutCurve: m.standard,
        layoutBuilder: (current, previous) => Stack(
          alignment: AlignmentDirectional.centerStart,
          children: [...previous, ?current],
        ),
        child: child,
      ),
    );
  }
}
