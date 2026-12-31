import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/analytics/analytics.dart';
import '../../core/design/tokens.dart';
import '../../core/remote_config/remote_config.dart';
import '../../core/remote_config/remote_config_cubit.dart';
import '../../core/remote_config/remote_config_rules.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../widgets/app_media.dart';
import 'remote_popups.dart';
import 'remote_slots.dart';

/// The occasion moments of a theme pack (REMOTE_CONFIG_SPEC §3.7): the
/// in-app splash (first open of the day during the occasion, skippable)
/// and the greeting sheet (once per occasion) with optional confetti.
/// Nothing is drawn or stored without an active pack that defines them.

/// "Seen" records on the device.
abstract final class OccasionSeen {
  static String _splashKey(String id) => 'hj_rc_splash:$id';
  static String _greetKey(String id) => 'hj_rc_greet:$id';

  static Future<bool> splashSeenToday(String id, DateTime now) async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_splashKey(id)) == riyadhDay(now);
  }

  static Future<void> markSplash(String id, DateTime now) async =>
      (await SharedPreferences.getInstance()).setString(
        _splashKey(id),
        riyadhDay(now),
      );

  static Future<bool> greetingSeen(String id) async =>
      (await SharedPreferences.getInstance()).getBool(_greetKey(id)) ?? false;

  static Future<void> markGreeting(String id) async =>
      (await SharedPreferences.getInstance()).setBool(_greetKey(id), true);
}

/// Over the app (under the lock): the occasion splash once per Riyadh day.
/// Skippable; it closes by itself after [hold]. Reduced motion: no fade.
final class OccasionSplashGate extends StatefulWidget {
  const OccasionSplashGate({super.key, required this.child});

  final Widget child;

  /// How long the splash stays when not skipped.
  static Duration hold = const Duration(milliseconds: 2600);

  @override
  State<OccasionSplashGate> createState() => _OccasionSplashGateState();
}

final class _OccasionSplashGateState extends State<OccasionSplashGate> {
  SeasonalTheme? _showing;
  String? _checked;
  Timer? _timer;

  void _maybe(SeasonalTheme? pack) {
    if (pack == null || pack.splash == null || _checked == pack.id) return;
    _checked = pack.id;
    final cubit = RemoteConfigCubit.instance;
    if (cubit == null) return;
    final now = cubit.clock();
    unawaited(
      OccasionSeen.splashSeenToday(pack.id, now).then((seen) async {
        if (seen || !mounted) return;
        await OccasionSeen.markSplash(pack.id, now);
        if (!mounted) return;
        setState(() => _showing = pack);
        Analytics.track('occasion_splash_shown', {'theme_id': pack.id});
        _timer = Timer(OccasionSplashGate.hold, _close);
      }),
    );
  }

  void _close() {
    _timer?.cancel();
    if (mounted && _showing != null) setState(() => _showing = null);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RemoteConfigBuilder(
    builder: (context, s) {
      final pack = activeThemePack(s, brand: brandOf(context));
      if (pack != null) _maybe(pack);
      final showing = _showing;
      return Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          if (showing != null) _SplashPage(pack: showing, onSkip: _close),
        ],
      );
    },
  );
}

final class _SplashPage extends StatelessWidget {
  const _SplashPage({required this.pack, required this.onSkip});

  final SeasonalTheme pack;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final lang = Localizations.localeOf(context).languageCode;
    final m = pack.splash!;
    final img = m.image?.forMode(dark: dark);
    final title = m.title?.of(lang) ?? pack.greeting?.of(lang);
    final page = Material(
      key: const ValueKey('occasion-splash'),
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (img != null)
            ExcludeSemantics(
              child: AppMedia(kind: MediaKind.backdrop, url: img),
            ),
          SafeArea(
            child: Column(
              children: [
                Align(
                  alignment: AlignmentDirectional.topEnd,
                  child: Padding(
                    padding: EdgeInsets.all(context.rs(Space.s)),
                    child: TextButton(
                      key: const ValueKey('occasion-splash-skip'),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(TapTarget.min, TapTarget.min),
                        backgroundColor: scheme.surface.withValues(alpha: .8),
                        foregroundColor: scheme.onSurface,
                      ),
                      onPressed: onSkip,
                      child: Text(t.rcSplashSkip),
                    ),
                  ),
                ),
                const Spacer(),
                if (title != null)
                  Padding(
                    padding: EdgeInsets.all(context.rs(Space.xxl)),
                    child: Semantics(
                      header: true,
                      liveRegion: true,
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.hero),
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                if (m.body != null)
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.rs(Space.xxl),
                    ),
                    child: Text(
                      m.body!.of(lang),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.body),
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                SizedBox(height: context.rs(Space.xxxl * 2)),
              ],
            ),
          ),
        ],
      ),
    );
    if (MediaQuery.disableAnimationsOf(context)) return page;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Motion.base,
      builder: (context, v, child) => Opacity(opacity: v, child: child),
      child: page,
    );
  }
}

/// On Home: the occasion greeting sheet, once per occasion, through the
/// popup presenter's guards (never over payment / OTP / a sheet).
final class OccasionGreetingSlot extends StatefulWidget {
  const OccasionGreetingSlot({super.key, required this.pack});

  final SeasonalTheme pack;

  @override
  State<OccasionGreetingSlot> createState() => _OccasionGreetingSlotState();
}

final class _OccasionGreetingSlotState extends State<OccasionGreetingSlot> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(PopupSlot.settle, () => unawaited(_check()));
  }

  Future<void> _check() async {
    final pack = widget.pack;
    if (!mounted || await OccasionSeen.greetingSeen(pack.id) || !mounted) {
      return;
    }
    if (PopupPresenter.instance.blockedReason(context, 'home') != null) return;
    await OccasionSeen.markGreeting(pack.id);
    if (!mounted) return;
    Analytics.track('occasion_greeting_shown', {'theme_id': pack.id});
    if (pack.confetti && !MediaQuery.disableAnimationsOf(context)) {
      ConfettiBurst.show(context);
    }
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => OccasionGreetingCard(pack: pack),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

final class OccasionGreetingCard extends StatelessWidget {
  const OccasionGreetingCard({super.key, required this.pack});

  final SeasonalTheme pack;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final lang = Localizations.localeOf(context).languageCode;
    final m = pack.greetingSheet!;
    final img = m.image?.forMode(dark: dark);
    final title = m.title?.of(lang) ?? pack.greeting?.of(lang) ?? '';
    return ConstrainedBox(
      key: const ValueKey('occasion-greeting'),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .85,
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          context.rs(Space.l),
          0,
          context.rs(Space.l),
          context.rs(Space.l),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (img != null)
              ExcludeSemantics(
                child: AppMedia(
                  kind: MediaKind.contentCover,
                  url: img,
                  framed: true,
                ),
              ),
            SizedBox(height: context.rs(Space.l)),
            Semantics(
              header: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.display),
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ),
            if (m.body != null) ...[
              SizedBox(height: context.rs(Space.s)),
              Text(
                m.body!.of(lang),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.body),
                  height: 1.5,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            SizedBox(height: context.rs(Space.xl)),
            FilledButton(
              key: const ValueKey('occasion-greeting-ok'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(ControlHeights.button),
              ),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(t.rcGreetingThanks),
            ),
            // Owner: back to the customer's usual appearance (their own
            // system / light / dark choice), the same as picking it in
            // Settings › المظهر; with Undo.
            TextButton(
              key: const ValueKey('occasion-greeting-off'),
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(TapTarget.min),
              ),
              onPressed: () {
                final cubit = RemoteConfigCubit.instance;
                final messenger = ScaffoldMessenger.maybeOf(context);
                Navigator.of(context).pop();
                if (cubit == null) return;
                unawaited(cubit.setPackSelected(pack.id, false));
                messenger?.showSnackBar(
                  SnackBar(
                    content: Text(t.rcUsualLookDone),
                    action: SnackBarAction(
                      label: t.usUndo,
                      onPressed: () =>
                          unawaited(cubit.setPackSelected(pack.id, true)),
                    ),
                  ),
                );
              },
              child: Text(t.rcUsualLook, textAlign: TextAlign.center),
            ),
          ],
        ),
      ),
    );
  }
}

/// Celebratory confetti: plays once for [duration], never loops, never
/// takes a touch (IgnorePointer), removed when done. Callers skip it under
/// reduced motion.
abstract final class ConfettiBurst {
  static Duration duration = const Duration(milliseconds: 1600);

  static void show(BuildContext context) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    final colors = [
      Theme.of(context).colorScheme.primary,
      Theme.of(context).colorScheme.secondary,
      Theme.of(context).colorScheme.onSurface,
    ];
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => IgnorePointer(
        child: ExcludeSemantics(
          child: TweenAnimationBuilder<double>(
            key: const ValueKey('confetti'),
            tween: Tween(begin: 0, end: 1),
            duration: duration,
            onEnd: () => entry.remove(),
            builder: (_, t, _) => CustomPaint(
              size: Size.infinite,
              painter: _ConfettiPainter(t, colors),
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
  }
}

final class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t, this.colors);

  final double t;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(7);
    final paint = Paint();
    for (var i = 0; i < 48; i++) {
      final x0 = rnd.nextDouble() * size.width;
      final speed = .6 + rnd.nextDouble() * .6;
      final y = -20 + t * speed * size.height * .9;
      final x = x0 + math.sin(t * 6 + i) * 18;
      paint.color = colors[i % colors.length].withValues(
        alpha: (1 - t).clamp(0, 1),
      );
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(t * 8 + i);
      canvas.drawRect(const Rect.fromLTWH(-4, -2, 8, 4), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
