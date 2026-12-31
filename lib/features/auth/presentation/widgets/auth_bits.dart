import '../../../../shared/layout/text_lines.dart';
import '../../../../core/theme/app_palette.dart' show MediaInk;
import '../../../../core/utils/motion.dart';
import 'dart:async' show Timer;

import 'package:flutter/material.dart';

import '../../../../shared/widgets/slide_media.dart';
import '../../../../core/design/tokens.dart';

export 'otp_field.dart' show OtpField, OtpPhase;

/// Small shared pieces for the auth flows (all render on the dark backdrop).

/// Brand-tinted success/info banner — the website's notice pill.
final class NoticeBanner extends StatelessWidget {
  const NoticeBanner({super.key, required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: Corners.media,
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle_rounded, size: IconSizes.s, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: color,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

final class ErrorBanner extends StatelessWidget {
  const ErrorBanner({
    super.key,
    required this.text,
    this.icon = Icons.error_outline_rounded,
  });

  final String text;

  /// Mockup SignInPasswordError: a padlock for a wrong password.
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    // Mockup SignInPasswordError: surface card, 1.5px brand-ink outline,
    // alert icon + bold 13px brand-ink text (not colour alone: icon + text).
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: Corners.media,
          border: Border.all(color: scheme.error, width: 1.5),
        ),
        child: Row(
          children: [
            Icon(icon, size: IconSizes.m, color: scheme.error),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: scheme.error,
                  fontSize: TypeScale.label,
                  height: 1.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The website SignUpPanel's 2-step progress bar.
final class StepProgress extends StatelessWidget {
  const StepProgress({
    super.key,
    required this.step,
    required this.color,
    this.total = 2,
  });

  final int step; // 1-based
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 1; i <= total; i++) ...[
          Expanded(
            child: AnimatedContainer(
              duration: context.motion(const Duration(milliseconds: 300)),
              height: 4,
              decoration: BoxDecoration(
                color: i <= step
                    ? color
                    : Theme.of(
                        context,
                      ).colorScheme.outline.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          if (i < total) const SizedBox(width: 6),
        ],
      ],
    );
  }
}

/// OTP validity countdown (+ optional resend that restarts it). Pure UI —
/// the resend tap calls the screen's EXISTING cubit method; the timer is
/// only a visual indicator of the code's validity window.
final class OtpTimerResend extends StatefulWidget {
  const OtpTimerResend({
    super.key,
    required this.validForLabel,
    required this.expiredLabel,
    this.duration = const Duration(minutes: 2),
    this.onResend,
    this.resendLabel,
    this.busy = false,
    this.resendInLabel,
    this.cooldown = const Duration(seconds: 60),
  });

  /// Mockup Otp: "يمكنك إعادة الإرسال بعد {m:ss}" — a client-side resend
  /// cooldown shown instead of the validity line; the resend action
  /// appears when it reaches zero. Null keeps the validity countdown.
  final String Function(String time)? resendInLabel;
  final Duration cooldown;

  /// Builds "الرمز صالح لمدة {mm:ss}" from the remaining time.
  final String Function(String time) validForLabel;
  final String expiredLabel;
  final Duration duration;

  /// The EXISTING resend action (e.g. cubit.resendOtp); tapping it also
  /// restarts the countdown. Null hides the button (timer only).
  final VoidCallback? onResend;
  final String? resendLabel;
  final bool busy;

  @override
  State<OtpTimerResend> createState() => _OtpTimerResendState();
}

final class _OtpTimerResendState extends State<OtpTimerResend> {
  Timer? _tick;
  late int _left = widget.duration.inSeconds;
  late int _cool = widget.cooldown.inSeconds;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _tick?.cancel();
    _left = widget.duration.inSeconds;
    _cool = widget.cooldown.inSeconds;
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _left = (_left - 1).clamp(0, 1 << 20);
        _cool = (_cool - 1).clamp(0, 1 << 20);
      });
      if (_left == 0) _tick?.cancel();
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final expired = _left == 0;
    final mm = (_left ~/ 60).toString().padLeft(2, '0');
    final ss = (_left % 60).toString().padLeft(2, '0');

    final resendIn = widget.resendInLabel;
    if (resendIn != null && widget.onResend != null) {
      final cooling = _cool > 0 && !expired;
      final time = '${_cool ~/ 60}:${(_cool % 60).toString().padLeft(2, '0')}';
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (expired)
            Text(
              widget.expiredLabel,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: TypeScale.small, color: scheme.error),
            ),
          if (cooling)
            Semantics(
              liveRegion: false,
              child: Text(
                resendIn(time),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: TypeScale.small,
                  height: 1.5,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: scheme.onSurfaceVariant,
                ),
              ),
            )
          else
            TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
              onPressed: widget.busy
                  ? null
                  : () {
                      widget.onResend!();
                      _start();
                    },
              child: Text(widget.resendLabel ?? ''),
            ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              expired ? Icons.timer_off_outlined : Icons.timer_outlined,
              size: 14,
              color: expired ? scheme.error : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 5),
            Text(
              expired ? widget.expiredLabel : widget.validForLabel('$mm:$ss'),
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: expired ? scheme.error : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        if (widget.onResend != null)
          TextButton(
            onPressed: widget.busy
                ? null
                : () {
                    widget.onResend!();
                    _start();
                  },
            child: Text(widget.resendLabel ?? ''),
          ),
      ],
    );
  }
}

/// Dashboard-controlled OTP slides (placement = 'otp'): the reference's top
/// panel — a REAL swipeable PageView now: each slide renders its dashboard
/// media (image or auto-playing video via [SlideMedia]) behind a brand
/// scrim, dots track the page, and it auto-advances every 6s.
final class OtpSlidePanel extends StatefulWidget {
  const OtpSlidePanel({
    super.key,
    required this.slides,
    required this.lang,
    this.brandKey = 'toyota',
  });

  final List<dynamic> slides; // OnboardingSlide list (title/subtitle per lang)
  final String lang;
  final String brandKey;

  @override
  State<OtpSlidePanel> createState() => _OtpSlidePanelState();
}

final class _OtpSlidePanelState extends State<OtpSlidePanel> {
  final PageController _controller = PageController();
  Timer? _auto;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _startAuto();
  }

  void _startAuto() {
    _auto?.cancel();
    if (widget.slides.length < 2) return;
    _auto = Timer.periodic(const Duration(seconds: 6), (_) {
      if (!mounted || !_controller.hasClients) return;
      _controller.animateToPage(
        (_page + 1) % widget.slides.length,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _auto?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final slides = widget.slides;
    if (slides.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.elliptical(220, 90),
          ),
          child: SizedBox(
            height: 190,
            width: double.infinity,
            child: PageView.builder(
              controller: _controller,
              itemCount: slides.length,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (context, i) {
                final slide = slides[i];
                final mediaUrl = (slide.mediaUrl ?? '') as String;
                final mediaType = (slide.mediaType ?? '') as String;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    // Dashboard media (image or auto-playing muted video);
                    // solid brand panel when the slide has none.
                    if (mediaUrl.isNotEmpty)
                      SlideMedia(
                        mediaType: mediaType,
                        mediaUrl: mediaUrl,
                        fit: BoxFit.cover,
                      )
                    else
                      ColoredBox(color: scheme.primary),
                    // Brand scrim keeps the copy legible over any artwork.
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(
                          alpha: mediaUrl.isEmpty ? 0 : 0.55,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 22, 24, 40),
                      child: Column(
                        children: [
                          Icon(
                            Icons.sms_outlined,
                            size: 30,
                            color: scheme.onPrimary.withValues(alpha: 0.9),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            slide.title(widget.lang) as String,
                            textAlign: TextAlign.center,
                            maxLines: context.lines(2),
                            overflow: context.clip,
                            style: TextStyle(
                              color: scheme.onPrimary,
                              fontSize: TypeScale.title,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            slide.subtitle(widget.lang) as String,
                            textAlign: TextAlign.center,
                            maxLines: context.lines(2),
                            overflow: context.clip,
                            style: TextStyle(
                              color: scheme.onPrimary.withValues(alpha: 0.85),
                              fontSize: 11.5,
                              height: 1.4,
                            ),
                          ),
                          const Spacer(),
                          // Live dots — follow the swipe.
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              for (
                                var i2 = 0;
                                i2 < slides.length.clamp(1, 5);
                                i2++
                              )
                                AnimatedContainer(
                                  duration: context.motion(
                                    const Duration(milliseconds: 250),
                                  ),
                                  width: i2 == _page ? 16 : 6,
                                  height: 6,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 2.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.onPrimary.withValues(
                                      alpha: i2 == _page ? 0.95 : 0.4,
                                    ),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        // Overlapping circular brand badge, like the reference.
        Transform.translate(
          offset: const Offset(0, -26),
          child: Container(
            width: 52,
            height: 52,
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: MediaInk.onMedia,
              shape: BoxShape.circle,
            ),
            child: Image.asset(
              widget.brandKey == 'lexus'
                  ? 'assets/logos/lexus-ico.png'
                  : 'assets/logos/toyota-ico.png',
              fit: BoxFit.contain,
            ),
          ),
        ),
      ],
    );
  }
}
