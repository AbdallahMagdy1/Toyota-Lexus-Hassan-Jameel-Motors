import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show FlutterView;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../../../../core/design/tokens.dart'
    show Corners, IconSizes, Radii, Space, TypeScale;
import '../../../../core/platform/haptics.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/app_localizations_ar.dart';
import '../../../../shared/motion/check_draw.dart';
import '../../../../shared/motion/motion_tokens.dart';
import '../../../../shared/widgets/auth_text_field.dart' show authLineStrong;
import '../../../../shared/remote/sensitive_flow.dart';

/// The app's strings; Arabic (the app default) when a bare host has no
/// localizations installed.
AppLocalizations _l10n(BuildContext context) =>
    Localizations.of<AppLocalizations>(context, AppLocalizations) ??
    AppLocalizationsAr();

/// Where the code entry is in its short life.
enum OtpPhase {
  /// Typing (or waiting for the first digit).
  idle,

  /// All digits in: the flow's verification is running.
  verifying,

  /// The flow accepted the code.
  success,

  /// The flow rejected the code: the row shook once and was cleared; the
  /// rings stay red until the next digit.
  wrong,
}

/// The calm code entry (boards Otp, Otp_Verifying, Otp_Wrong, Otp_Success,
/// Otp_Resend, Otp_SignUp, Otp_Forgot, Otp_ChangePw, Otp_Contract and
/// Motion_Brand; option A) — replaces the old «spinning digits» package.
///
/// * Each digit lands with a soft scale-in (0.82 → 1, 120 ms).
/// * The last digit submits by itself: the row settles into one quiet
///   «جارٍ التحقق…» state (digits dim, a brief shimmer runs along the
///   rings, a thin line under the row) — no spinning numbers.
/// * Accepted: one check draws next to «تم التحقق» and ONE light haptic
///   fires, then [onVerified].
/// * Rejected: one short horizontal shake (250 ms, Lexus 300 ms), the
///   code clears, the rings stay red until the next digit — the screen's
///   own error text explains; a mistake is never punished.
///
/// Reduced motion: every state shows its end frame at once (no pop, no
/// shimmer, no shake, the check already drawn). The haptic is a separate
/// channel and still fires.
///
/// One real, focusable [TextField] owns the keyboard: digits only, the
/// oneTimeCode autofill hint (iOS «From Messages», Android SMS code) with
/// suggestions on, paste of a whole code. Screen readers hear the field's
/// state («رمز التحقق من 4 أرقام», «جارٍ التحقق…», «تم التحقق»,
/// «الرمز غير صحيح») and the status line is a live region.
///
/// The typed code is mirrored into [controller] on every keystroke, so the
/// cubits keep reading `cubit.otp.text` unchanged; [onVerify] runs the
/// flow's EXISTING verification.
final class OtpField extends StatefulWidget {
  const OtpField({
    super.key,
    required this.controller,
    required this.focusColor,
    required this.onVerify,
    this.onVerified,
    this.length = 4,
    this.hasError = false,
    this.onChanged,
  });

  final TextEditingController controller;

  /// The active box's ring and caret (board Otp: the brand colour).
  final Color focusColor;

  /// The flow's real verification (cubit call): true → success, false →
  /// wrong. A thrown error counts as false.
  final Future<bool> Function(String code) onVerify;

  /// Fired once, after the success moment.
  final VoidCallback? onVerified;

  final int length;

  /// Mockup AbsherOtpError: every box keeps a 1.5px --err ring while the
  /// flow shows a wrong-code message.
  final bool hasError;

  /// Every edit of the code (after the flow's controller is updated).
  final ValueChanged<String>? onChanged;

  /// Box width for a 4-digit row (Otp: 4 × 64); 6-digit rows use 46.
  static const double wideBox = 64;

  /// Box width for longer codes (Otp boards: 6 × 46).
  static const double narrowBox = 46;

  /// Box height (all boards).
  static const double boxHeight = 56;

  /// Gap between boxes.
  static const double gap = Space.s;

  /// The wrong-code shake (Toyota; Lexus ×1.2 = 300 ms, the cap).
  static const int shakeMs = 250;

  @override
  State<OtpField> createState() => OtpFieldState();
}

/// Public so tests can read [phase].
final class OtpFieldState extends State<OtpField>
    with TickerProviderStateMixin {
  final TextEditingController _input = TextEditingController();
  final FocusNode _focus = FocusNode(debugLabel: 'OtpField');

  late final AnimationController _shake;
  late final AnimationController _shimmer;

  OtpPhase _phase = OtpPhase.idle;
  OtpPhase get phase => _phase;

  /// Whether the shake or the verifying shimmer is running (tests).
  bool get animating => _shake.isAnimating || _shimmer.isAnimating;

  /// Guards the success haptic and [OtpField.onVerified] to once.
  bool _succeeded = false;

  /// Bumps per verification so a late answer for an older code is ignored.
  int _attempt = 0;

  @override
  void initState() {
    super.initState();
    _shake = AnimationController(vsync: this);
    _shimmer = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _input.text = _digits(widget.controller.text);
    widget.controller.addListener(_fromFlow);
    _focus.addListener(_redraw);
  }

  @override
  void didUpdateWidget(OtpField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_fromFlow);
      widget.controller.addListener(_fromFlow);
      _fromFlow();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_fromFlow);
    _shake.dispose();
    _shimmer.dispose();
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  String _digits(String s) {
    final d = s.replaceAll(RegExp(r'[^0-9]'), '');
    return d.length > widget.length ? d.substring(0, widget.length) : d;
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  /// The flow changed its controller (resend / back clears it).
  void _fromFlow() {
    final code = _digits(widget.controller.text);
    if (code == _input.text) return;
    _input.value = TextEditingValue(
      text: code,
      selection: TextSelection.collapsed(offset: code.length),
    );
    _redraw();
  }

  void _onTyped(String raw) {
    final code = _digits(raw);
    if (_phase == OtpPhase.wrong) _phase = OtpPhase.idle;
    if (widget.controller.text != code) widget.controller.text = code;
    widget.onChanged?.call(code);
    _redraw();
    if (code.length == widget.length) unawaited(_verify());
  }

  Future<void> _verify() async {
    final code = _digits(_input.text);
    if (code.length != widget.length) return;
    if (_phase == OtpPhase.verifying || _phase == OtpPhase.success) return;
    final attempt = ++_attempt;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final view = View.maybeOf(context);
    final dir = Directionality.of(context);
    final wrongText = _l10n(context).otpIncorrectTitle;
    setState(() => _phase = OtpPhase.verifying);
    if (!reduce) unawaited(_shimmer.repeat());
    widget.controller.text = code;
    bool ok;
    try {
      ok = await widget.onVerify(code);
    } catch (_) {
      ok = false;
    }
    if (!mounted || attempt != _attempt) return;
    _shimmer
      ..stop()
      ..value = 0;
    if (ok) {
      _succeed();
    } else {
      _wrong(view, dir, wrongText);
    }
  }

  void _succeed() {
    setState(() => _phase = OtpPhase.success);
    if (_succeeded) return;
    _succeeded = true;
    // One light pulse, on the commit frame — never per animation frame.
    Haptics.light();
    _focus.unfocus();
    widget.onVerified?.call();
  }

  void _wrong(FlutterView? view, TextDirection dir, String text) {
    Haptics.error();
    final m = MotionTheme.of(context);
    final shake = m.ms(OtpField.shakeMs);
    setState(() {
      _phase = OtpPhase.wrong;
      // Board Otp_Wrong: the code clears, the caret is back in box one.
      _input.clear();
    });
    if (widget.controller.text.isNotEmpty) widget.controller.clear();
    if (shake > Duration.zero) {
      _shake
        ..duration = shake
        ..forward(from: 0);
    } else {
      _shake.value = 0;
    }
    if (!_focus.hasFocus) _focus.requestFocus();
    if (view != null) {
      unawaited(SemanticsService.sendAnnouncement(view, text, dir));
    }
  }

  /// One horizontal shake: ±6 px, twice, back to rest (board p5shake).
  static double shakeOffset(double t) {
    if (t <= 0 || t >= 1) return 0;
    return 6 * math.sin(t * 4 * math.pi) * (1 - t * 0.2);
  }

  /// A payment / OTP / purchase step: no remote popup covers it.
  @override
  Widget build(BuildContext context) =>
      SensitiveFlowScope(child: _buildContent(context));

  Widget _buildContent(BuildContext context) {
    final t = _l10n(context);
    final scheme = Theme.of(context).colorScheme;
    final m = MotionTheme.of(context);
    final errInk =
        Theme.of(context).inputDecorationTheme.errorBorder?.borderSide.color ??
        scheme.error;
    final red = widget.hasError || _phase == OtpPhase.wrong;
    final code = _input.text;
    final busy = _phase == OtpPhase.verifying || _phase == OtpPhase.success;
    final label = switch (_phase) {
      OtpPhase.verifying => t.otpVerifying,
      OtpPhase.success => t.otpVerifiedShort,
      OtpPhase.wrong => t.otpIncorrectTitle,
      OtpPhase.idle =>
        red ? t.otpIncorrectTitle : t.otpCodeLabel(widget.length),
    };

    final row = LayoutBuilder(
      builder: (context, c) {
        final box = widget.length <= 4 ? OtpField.wideBox : OtpField.narrowBox;
        final natural =
            widget.length * box + (widget.length - 1) * OtpField.gap;
        final fit = c.maxWidth.isFinite && c.maxWidth < natural
            ? c.maxWidth / natural
            : 1.0;
        return AnimatedBuilder(
          animation: Listenable.merge([_shake, _shimmer]),
          builder: (context, _) => Transform.translate(
            offset: Offset(shakeOffset(_shake.value), 0),
            child: Row(
              key: const ValueKey('otp-row'),
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < widget.length; i++) ...[
                  if (i > 0) SizedBox(width: OtpField.gap * fit),
                  _OtpBox(
                    key: ValueKey('otp-box-$i'),
                    width: box * fit,
                    height: OtpField.boxHeight,
                    radius: Radii.control * fit,
                    digit: i < code.length ? code[i] : null,
                    active:
                        !busy &&
                        _focus.hasFocus &&
                        i == math.min(code.length, widget.length - 1) &&
                        code.length < widget.length,
                    phase: _phase,
                    red: red,
                    errInk: errInk,
                    focusColor: widget.focusColor,
                    shimmer: _phase == OtpPhase.verifying
                        ? _wave(_shimmer.value, i)
                        : 0,
                    pop: m.ms(120),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Directionality(
            // Digits always read left to right, also in the Arabic UI.
            textDirection: TextDirection.ltr,
            child: Stack(
              children: [
                ExcludeSemantics(child: row),
                Positioned.fill(
                  child: Semantics(
                    label: label,
                    child: _OtpInput(
                      controller: _input,
                      focusNode: _focus,
                      length: widget.length,
                      readOnly: busy,
                      onChanged: _onTyped,
                      onSubmitted: () => unawaited(_verify()),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        _MaybeAnimatedSize(
          duration: m.quick,
          curve: m.standard,
          child: busy
              ? _OtpStatus(
                  key: ValueKey(_phase),
                  phase: _phase,
                  shimmer: _shimmer,
                  reduced: m.reduced,
                  check: m.ms(240),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  /// The verifying shimmer: a soft pulse that travels along the rings
  /// (80 ms apart per box, like the board's staggered `p5seq`).
  double _wave(double t, int i) {
    final phase = (t - i * 0.08) % 1.0;
    return 0.5 - 0.5 * math.cos(phase * 2 * math.pi);
  }
}

/// [AnimatedSize] that is a plain box under reduced motion (a zero
/// duration AnimatedSize re-dirties itself during layout).
final class _MaybeAnimatedSize extends StatelessWidget {
  const _MaybeAnimatedSize({
    required this.duration,
    required this.curve,
    required this.child,
  });

  final Duration duration;
  final Curve curve;
  final Widget child;

  @override
  Widget build(BuildContext context) => duration == Duration.zero
      ? child
      : AnimatedSize(
          duration: duration,
          curve: curve,
          alignment: Alignment.topCenter,
          child: child,
        );
}

/// One code box (46/64 × 56, 12 radius).
final class _OtpBox extends StatelessWidget {
  const _OtpBox({
    super.key,
    required this.width,
    required this.height,
    required this.radius,
    required this.digit,
    required this.active,
    required this.phase,
    required this.red,
    required this.errInk,
    required this.focusColor,
    required this.shimmer,
    required this.pop,
  });

  final double width, height, radius;
  final String? digit;
  final bool active;
  final OtpPhase phase;
  final bool red;
  final Color errInk;
  final Color focusColor;
  final double shimmer;
  final Duration pop;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final filled = digit != null;
    final strong = authLineStrong(context);
    // Board rings: empty = 1px line on surface2, filled = 1px line-strong,
    // active = 1.5px focus ink, success = 1.5px ink, wrong = 1.5px --err.
    final (Color ring, double ringWidth) = switch (phase) {
      _ when red => (errInk, 1.5),
      OtpPhase.success => (scheme.onSurface, 1.5),
      OtpPhase.verifying => (Color.lerp(strong, focusColor, shimmer)!, 1.5),
      _ when active => (focusColor, 1.5),
      _ when filled => (strong, 1.0),
      _ => (scheme.outlineVariant, 1.0),
    };
    final fill = filled || active || red || phase != OtpPhase.idle
        ? scheme.surface
        : scheme.surfaceContainerHighest;
    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.all(Radius.circular(radius)),
        border: Border.all(color: ring, width: ringWidth),
      ),
      child: filled
          ? TweenAnimationBuilder<double>(
              // Keyed by the digit: a new digit pops in once.
              key: ValueKey('d$digit'),
              tween: Tween(begin: pop == Duration.zero ? 1 : 0.82, end: 1),
              duration: pop,
              curve: Curves.easeOut,
              builder: (context, s, child) => Opacity(
                opacity:
                    ((s - 0.82) / 0.18).clamp(0.0, 1.0) *
                    (phase == OtpPhase.verifying ? 0.55 : 1),
                child: Transform.scale(scale: s, child: child),
              ),
              child: Text(
                digit!,
                style: TextStyle(
                  fontSize: TypeScale.display,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            )
          : active
          ? Container(
              key: const ValueKey('otp-caret'),
              width: 2,
              height: height * 0.46,
              decoration: BoxDecoration(
                color: focusColor,
                borderRadius: Corners.badge,
              ),
            )
          : null,
    );
  }
}

/// The line under the row while verifying / after success (min 48 pt,
/// 12 pt below the boxes). A live region: screen readers hear it.
final class _OtpStatus extends StatelessWidget {
  const _OtpStatus({
    super.key,
    required this.phase,
    required this.shimmer,
    required this.reduced,
    required this.check,
  });

  final OtpPhase phase;
  final Animation<double> shimmer;
  final bool reduced;
  final Duration check;

  @override
  Widget build(BuildContext context) {
    final t = _l10n(context);
    final scheme = Theme.of(context).colorScheme;
    final labelStyle = TextStyle(
      fontSize: TypeScale.label,
      fontWeight: FontWeight.w700,
      color: scheme.onSurface,
    );
    final Widget body = phase == OtpPhase.success
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CheckDraw(
                key: const ValueKey('otp-check'),
                size: IconSizes.m,
                fill: scheme.onSurface,
                color: scheme.surface,
                haptic: false,
                duration: check,
              ),
              const SizedBox(width: Space.s),
              Text(t.otpVerifiedShort, style: labelStyle),
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 316),
                child: ClipRRect(
                  borderRadius: Corners.badge,
                  child: SizedBox(
                    height: 2,
                    child: AnimatedBuilder(
                      animation: shimmer,
                      builder: (context, _) => LinearProgressIndicator(
                        key: const ValueKey('otp-verifying-line'),
                        // Reduced motion: a still line (board: 62%).
                        value: reduced ? 0.62 : shimmer.value,
                        minHeight: 2,
                        backgroundColor: scheme.outlineVariant,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: Space.s + Space.xxs),
              Text(t.otpVerifying, style: labelStyle),
            ],
          );
    return Semantics(
      liveRegion: true,
      container: true,
      child: Padding(
        padding: const EdgeInsets.only(top: Space.m),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(child: body),
        ),
      ),
    );
  }
}

/// The OTP keyboard owner: a real, focusable, full-size [TextField] whose
/// text and caret are transparent (the boxes draw the digits). Number pad,
/// the oneTimeCode hint (iOS «From Messages»; Android SMS OTP autofill),
/// suggestions on, inside its own [AutofillGroup]; a pasted code fills
/// every box at once.
final class _OtpInput extends StatelessWidget {
  const _OtpInput({
    required this.controller,
    required this.focusNode,
    required this.length,
    required this.readOnly,
    required this.onChanged,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final int length;

  /// true while verifying / after success: input is locked.
  final bool readOnly;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    const clear = Colors.transparent;
    return AutofillGroup(
      child: TextField(
        key: const ValueKey('otp-input'),
        controller: controller,
        focusNode: focusNode,
        autofocus: true,
        readOnly: readOnly,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.done,
        // Flutter maps oneTimeCode to Android's smsOTPCode hint.
        autofillHints: const [AutofillHints.oneTimeCode],
        enableSuggestions: true,
        // iOS hides the QuickType bar (where «From Messages» offers the
        // code) when autocorrection is off; digits only, so autocorrect
        // can never change the code.
        autocorrect: true,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(length),
        ],
        onChanged: onChanged,
        onSubmitted: (_) => onSubmitted(),
        showCursor: false,
        enableInteractiveSelection: true,
        cursorColor: clear,
        style: const TextStyle(color: clear, fontSize: TypeScale.subtitle),
        decoration: const InputDecoration(
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          filled: false,
          isCollapsed: true,
          counterText: '',
          semanticCounterText: '',
        ),
      ),
    );
  }
}
