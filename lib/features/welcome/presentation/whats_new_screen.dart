import 'package:flutter/material.dart';

import '../../../shared/widgets/bolt_outline_icon.dart';
import '../../../shared/widgets/face_id_glyph.dart';
import '../../../shared/widgets/sedan_illustration.dart';
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/utils/motion.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/widgets/auth_scaffold.dart' show DarkDualLogo;
import '../../../shared/widgets/stage_ink.dart';
import '../../../shared/layout/fold_layout.dart' show wideLayoutAt;
import '../../../core/design/tokens.dart';

/// Decides when «الجديد في هذا التحديث» shows: once per app version, only
/// after an UPDATE (a fresh install records its version silently — the
/// onboarding slides are its introduction).
abstract final class WhatsNewPolicy {
  static const prefsKey = 'hj_whats_new_seen_version';

  /// Pure rule (unit-testable): show when a different version was seen
  /// before. Null [seen] = first install → don't show.
  static bool shouldShow({required String? seen, required String current}) =>
      seen != null && seen.isNotEmpty && seen != current;

  /// Reads the stored version, records [current] and returns whether the
  /// screen should open now.
  static Future<bool> checkAndRecord() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final current = (await PackageInfo.fromPlatform()).version;
      final seen = prefs.getString(prefsKey);
      if (seen != current) await prefs.setString(prefsKey, current);
      return shouldShow(seen: seen, current: current);
    } catch (_) {
      return false;
    }
  }
}

/// Wrap the first screen with this: after the first frame it opens the
/// What's-new screen when [WhatsNewPolicy] says so.
final class WhatsNewLauncher extends StatefulWidget {
  const WhatsNewLauncher({super.key, required this.child});

  final Widget child;

  @override
  State<WhatsNewLauncher> createState() => _WhatsNewLauncherState();
}

final class _WhatsNewLauncherState extends State<WhatsNewLauncher> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final show = await WhatsNewPolicy.checkAndRecord();
      if (!show || !mounted) return;
      showWhatsNew(context);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Opens the full-screen What's-new page over the current route.
Future<void> showWhatsNew(BuildContext context) =>
    Navigator.of(context, rootNavigator: true).push<void>(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: context.motion(const Duration(milliseconds: 280)),
        pageBuilder: (_, _, _) => const WhatsNewScreen(),
        transitionsBuilder: (_, a, _, child) =>
            FadeTransition(opacity: a, child: child),
      ),
    );

/// Mockup Welcome: brand logo + «تخطَّ», «الجديد في هذا التحديث» with three
/// highlights, and «ابدأ». Static copy (l10n). Owner rule 2026-10-31: the
/// light page in the light theme (board Welcome), the dark stage in dark.
final class WhatsNewScreen extends StatelessWidget {
  const WhatsNewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final ink = StageInk.of(context);
    void close() => Navigator.of(context).maybePop();
    final items = [
      // Mockup Welcome: the outline bolt and the face-scan glyph (Material
      // has neither), then a check.
      (
        BoltOutlineIcon(size: 22, color: ink.fg),
        t.wnItemLockScreen,
      ),
      (FaceIdGlyph(size: 22, color: ink.fg), t.wnItemFaceId),
      (
        Icon(Icons.check_rounded, size: 22, color: ink.fg),
        t.wnItemApprove,
      ),
    ];
    final details = [
      t.wnItemLockScreenSub,
      t.wnItemFaceIdSub,
      t.wnItemApproveSub,
    ];
    return Theme(
      data: ink.light
          ? Theme.of(context)
          : Theme.of(context).copyWith(brightness: Brightness.dark),
      child: Material(
        color: ink.bg,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => wideLayoutAt(context, box.maxWidth)
                ? _WideWhatsNew(items: items, details: details, onClose: close)
                : SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: box.maxHeight),
                      child: IntrinsicHeight(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 56, 24, 34),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  DarkDualLogo(onLight: ink.light),
                                  const Spacer(),
                                  TextButton(
                                    style: TextButton.styleFrom(
                                      minimumSize: const Size(44, 44),
                                      foregroundColor: ink.fg,
                                      textStyle: const TextStyle(
                                        fontFamily: kAppFontFamily,
                                        fontSize: TypeScale.bodyLarge,
                                      ),
                                    ),
                                    onPressed: close,
                                    child: Text(t.wnSkip),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 70),
                              // Mockup: the sedan illustration under the header.
                              const SedanIllustration(),
                              const SizedBox(height: 40),
                              Text(
                                t.wnTitle,
                                style: TextStyle(
                                  color: ink.fg,
                                  fontSize: TypeScale.hero,
                                  height: 1.35,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 18),
                              for (final (i, (icon, text))
                                  in items.indexed) ...[
                                if (i > 0) const SizedBox(height: 20),
                                Row(
                                  children: [
                                    icon,
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        text,
                                        style: TextStyle(
                                          color: ink.fg,
                                          fontSize: TypeScale.bodyLarge,
                                          height: 1.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              const Spacer(),
                              const SizedBox(height: 24),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: ink.buttonBg,
                                  foregroundColor: ink.buttonFg,
                                  side: ink.buttonSide,
                                  minimumSize: const Size.fromHeight(52),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: Corners.control,
                                  ),
                                  textStyle: const TextStyle(
                                    fontFamily: kAppFontFamily,
                                    fontSize: TypeScale.title,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                onPressed: close,
                                child: Text(t.wnStart),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// Mockup iPad_Welcome / Fold_Welcome: logo + «تخطَّ» across the top, a
/// 440px column at the start — version, 40px title, three items with a
/// 44px icon tile and a one-line detail — and a 320px «ابدأ».
final class _WideWhatsNew extends StatefulWidget {
  const _WideWhatsNew({
    required this.items,
    required this.details,
    required this.onClose,
  });

  final List<(Widget, String)> items;
  final List<String> details;
  final VoidCallback onClose;

  @override
  State<_WideWhatsNew> createState() => _WideWhatsNewState();
}

final class _WideWhatsNewState extends State<_WideWhatsNew> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((p) {
      if (mounted) setState(() => _version = p.version);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final ink = StageInk.of(context);
    final muted = ink.muted;
    return LayoutBuilder(
      builder: (context, box) {
        // iPad: 72px start inset, 440px column. Open foldable: the right
        // (start) half, 20px inset, «ابدأ» pinned at the bottom of that half.
        final fold = box.maxWidth < 1000;
        final colW = fold ? box.maxWidth / 2 - 40 : 440.0;
        return Stack(
          children: [
            // iPad board: the sedan beside the column (end side, 520px).
            if (!fold)
              const PositionedDirectional(
                end: 56,
                top: 238,
                child: SedanIllustration(width: 520),
              ),
            // Fold board: the end half is a soft radial stage with the sedan and
            // «تخطَّ» at its top; the start half holds logos, list and «ابدأ».
            if (fold)
              PositionedDirectional(
                end: 0,
                top: 0,
                bottom: 0,
                width: box.maxWidth / 2,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0, 0.1),
                      radius: 0.9,
                      colors: [ink.light ? ink.tile : ink.bgTop, ink.bg],
                    ),
                  ),
                  child: Stack(
                    children: [
                      const Center(
                        child: FractionallySizedBox(
                          widthFactor: 0.8,
                          child: SedanIllustration(),
                        ),
                      ),
                      PositionedDirectional(
                        top: 56,
                        end: 18,
                        child: TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(44, 44),
                            foregroundColor: ink.fg,
                            textStyle: const TextStyle(
                              fontFamily: kAppFontFamily,
                              fontSize: TypeScale.bodyLarge,
                            ),
                          ),
                          onPressed: widget.onClose,
                          child: Text(t.wnSkip),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            SizedBox(
              width: fold ? box.maxWidth / 2 : box.maxWidth,
              child: SingleChildScrollView(
                padding: EdgeInsetsDirectional.fromSTEB(
                  fold ? 20 : 40,
                  fold ? 50 : 12,
                  fold ? 20 : 40,
                  32,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: box.maxHeight - (fold ? 82 : 44),
                  ),
                  // Only the fold half needs the column to fill its height
                  // (Spacer above «ابدأ»); on iPad the IntrinsicHeight pass
                  // under-measured the list at large text (470 pt overflow).
                  child: _MaybeIntrinsic(
                    enabled: fold,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            DarkDualLogo(onLight: ink.light),
                            const Spacer(),
                            if (!fold)
                              TextButton(
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(44, 44),
                                  foregroundColor: ink.fg,
                                  textStyle: const TextStyle(
                                    fontFamily: kAppFontFamily,
                                    fontSize: TypeScale.bodyLarge,
                                  ),
                                ),
                                onPressed: widget.onClose,
                                child: Text(t.wnSkip),
                              ),
                          ],
                        ),
                        SizedBox(height: fold ? 76 : 76),
                        // Fold: the column fills the remaining height so «ابدأ» can sit
                        // at the bottom of the half (Spacer below).
                        _MaybeExpanded(
                          enabled: fold,
                          child: Padding(
                            padding: EdgeInsetsDirectional.only(
                              start: fold ? 0 : 32,
                            ),
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: ConstrainedBox(
                                constraints: BoxConstraints(maxWidth: colW),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (_version.isNotEmpty)
                                      Text(
                                        t.wnVersion(_version),
                                        style: TextStyle(
                                          fontSize: TypeScale.bodyLarge,
                                          height: 1.9,
                                          color: muted,
                                        ),
                                      ),
                                    Text(
                                      t.wnTitle,
                                      style: TextStyle(
                                        color: ink.fg,
                                        fontSize: fold ? 30 : 40,
                                        height: fold ? 1.6 : 1.9,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 24),
                                    for (final (i, (icon, text))
                                        in widget.items.indexed) ...[
                                      if (i > 0) const SizedBox(height: 22),
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            width: 44,
                                            height: 44,
                                            decoration: BoxDecoration(
                                              color: ink.tile,
                                              borderRadius:
                                                  Corners.media,
                                            ),
                                            child: Center(child: icon),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                const SizedBox(height: 2),
                                                Text(
                                                  text,
                                                  style: TextStyle(
                                                    color: ink.fg,
                                                    fontSize: fold ? 15 : 18,
                                                    height: 1.9,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  widget.details[i],
                                                  style: TextStyle(
                                                    fontSize: fold ? 12 : 15,
                                                    height: 1.9,
                                                    color: muted,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                    if (fold)
                                      const Spacer()
                                    else
                                      const SizedBox(height: 48),
                                    SizedBox(
                                      width: fold ? colW : 320,
                                      child: FilledButton(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: ink.buttonBg,
                                          foregroundColor: ink.buttonFg,
                                          side: ink.buttonSide,
                                          minimumSize: const Size.fromHeight(
                                            52,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          textStyle: const TextStyle(
                                            fontFamily: kAppFontFamily,
                                            fontSize: TypeScale.title,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        onPressed: widget.onClose,
                                        child: Text(t.wnStart),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

final class _MaybeIntrinsic extends StatelessWidget {
  const _MaybeIntrinsic({required this.enabled, required this.child});

  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      enabled ? IntrinsicHeight(child: child) : child;
}

/// Expanded in the fold half (fills to the pinned «ابدأ»), plain on iPad
/// (an unbounded scroll column cannot hold a flex child).
final class _MaybeExpanded extends StatelessWidget {
  const _MaybeExpanded({required this.enabled, required this.child});

  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      enabled ? Expanded(child: child) : child;
}
