import 'dart:math' as math;

import '../../../shared/layout/text_lines.dart';
import '../../../core/config/feature_flags.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/theme_reveal.dart';
import 'package:flutter/foundation.dart';

import 'package:app_settings/app_settings.dart';
import 'package:animated_theme_switcher/animated_theme_switcher.dart'
    show ThemeSwitcher, ThemeSwitcherState;
import 'package:flutter/material.dart';
import '../../../core/theme/theme_factory.dart'
    show kAppFontFamily, kDarkHairline10, lineStrongOf;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/router/routes.dart';
import '../../../core/config/feature_switches.dart';
import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/swr_cache.dart';
import '../../../core/platform/haptics.dart';
import '../../../core/security/app_lock.dart';
import '../../../core/telemetry/analytics_consent.dart';
import '../../../core/security/biometric_sign_in.dart';
import '../../../core/storage/local_store.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/navigation/sheet_routes.dart' show SheetHandle;
import '../../../shared/layout/wide_split.dart';
import '../../../shared/widgets/app_media.dart' show MediaCache;
import '../../../shared/widgets/app_dropdown.dart'
    show AppDropdownItem, showAppPicker;
import '../../../shared/widgets/back_header.dart';
import '../../../shared/widgets/face_id_glyph.dart';
import '../../../shared/widgets/hj_car_icon.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../notifications/notifications.dart' show PushService;
import '../../profile/bloc/profile_cubit.dart';
import '../../profile/data/profile_repository.dart';
import '../../profile/presentation/sheets/delete_account_sheet.dart';
import '../bloc/locale_cubit.dart';
import '../bloc/store_links_cubit.dart';
import '../data/store_links_repository.dart';
import '../bloc/theme_cubit.dart';
import '../../welcome/presentation/whats_new_screen.dart' show showWhatsNew;
import 'app_feedback.dart';
import '../data/app_preferences.dart';
import '../../../core/design/tokens.dart';
import '../../../shared/icons/hj_icons.dart';
import '../../../core/remote_config/remote_config.dart' show SeasonalTheme;
import '../../../core/remote_config/remote_config_cubit.dart';
import '../../../shared/remote/remote_slots.dart'
    show RemoteConfigBuilder, RemoteContentValues, offeredThemePack;

/// Settings — one grouped list in the iOS Settings idiom: plain rows on
/// grouped surfaces, adaptive switches (Cupertino on iOS, Material 3 on
/// Android), section titles in sentence case, a footnote under a group only
/// where a switch needs explaining. Every change applies immediately; there
/// is no Save button.
/// The settings groups: one list (phones, the iPad account detail pane),
/// or two panes on a wide window ([WideSplit]) — the first [split] groups
/// at the start, the rest beside them.
final class _SettingsBody extends StatelessWidget {
  const _SettingsBody({
    required this.embedded,
    required this.split,
    required this.children,
  });

  final bool embedded;
  final int split;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (embedded) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
        children: children,
      );
    }
    final at = split.clamp(0, children.length);
    return WideSplit(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
      start: children.sublist(0, at),
      end: children.sublist(at),
    );
  }
}

final class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.embedded = false});

  /// Shown as the detail pane beside the account list (iPad): no back.
  final bool embedded;

  static const _privacyUrl = 'https://hassanjameel.com.sa/privacy';
  static const _termsUrl = 'https://hassanjameel.com.sa/website-policy';

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final signedIn = context.select(
      (AuthBloc b) => b.state.status == AuthStatus.authenticated,
    );

    return BlocBuilder<AppPreferences, AppPreferencesState>(
      bloc: sl<AppPreferences>(),
      builder: (context, prefs) {
        return Column(
          children: [
            // iPad detail pane (mockup iPad_Account): a start-aligned page
            // title inside the card instead of the centred back bar.
            // Duo_Land_Account (a short landscape window): no pane title —
            // the account list's selected «الإعدادات» row names it.
            if (embedded && MediaQuery.sizeOf(context).height < 720)
              const SizedBox(height: 8)
            else if (embedded)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(24, 22, 24, 4),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Semantics(
                    header: true,
                    child: Text(
                      t.drawerSettings,
                      style: const TextStyle(
                        fontSize: TypeScale.display,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              )
            else
              SafeArea(
                bottom: false,
                child: BackHeader(title: t.drawerSettings),
              ),
            Expanded(
              child: _EmbeddedScope(
                embedded: embedded,
                child: _SettingsBody(
                  embedded: embedded,
                  // Wide windows (not the account detail pane): the
                  // first four groups in the start pane, the rest beside.
                  split: (signedIn ? 1 : 0) + 2 + (signedIn ? 1 : 0),
                  children: [
                    // Mockup Settings board order: security & privacy,
                    // notifications, appearance & language, delete account.
                    // The rest (feedback, widgets, privacy, about) follows.
                    if (signedIn) _SecurityGroup(prefs: prefs),
                    _NotificationsGroup(prefs: prefs, signedIn: signedIn),
                    const _AppearanceGroup(),
                    // The iPad account list beside this pane has its own delete.
                    if (signedIn && !embedded)
                      _Group(
                        children: [
                          _NavRow(
                            icon: Icons
                                .person_outline_rounded, // Settings board: a person glyph
                            label: t.stDeleteAccount,
                            destructive: true,
                            onTap: () => _deleteAccount(context),
                          ),
                        ],
                      ),
                    _Group(
                      title: t.stFeedback,
                      footer: t.stHapticsFooter,
                      children: [
                        _SwitchRow(
                          icon: Icons.vibration_rounded,
                          label: t.stHaptics,
                          value: prefs.haptics,
                          onChanged: (v) {
                            sl<AppPreferences>().setHaptics(v);
                            if (v) Haptics.light();
                          },
                        ),
                      ],
                    ),
                    _Group(
                      title: t.stWidgets,
                      children: [
                        _NavRow(
                          icon: Icons.widgets_outlined,
                          label: t.stAddWidget,
                          onTap: () => _showWidgetHowTo(context),
                        ),
                      ],
                    ),
                    _Group(
                      title: t.stPrivacy,
                      children: [
                        _NavRow(
                          icon: Icons.privacy_tip_outlined,
                          label: t.stPrivacyPolicy,
                          external: true,
                          // The control panel may set the URL
                          // (REMOTE_CONFIG_SPEC §3.6); else today's page.
                          onTap: () => launchUrl(
                            Uri.parse(
                              RemoteContentValues.privacyUrl(
                                Localizations.localeOf(context).languageCode,
                                _privacyUrl,
                              ),
                            ),
                            mode: LaunchMode.inAppBrowserView,
                          ),
                        ),
                        // PDPL: usage analytics only with consent; the
                        // one-time card and this switch write the same
                        // answer (AnalyticsConsentCubit).
                        if (sl.isRegistered<AnalyticsConsentCubit>())
                          BlocBuilder<
                            AnalyticsConsentCubit,
                            AnalyticsConsentState
                          >(
                            bloc: sl<AnalyticsConsentCubit>(),
                            builder: (context, consent) => _SwitchRow(
                              icon: Icons.insights_outlined,
                              label: t.stShareUsage,
                              caption: t.stShareUsageCaption,
                              value: consent.granted,
                              onChanged: (v) {
                                Haptics.light();
                                sl<AnalyticsConsentCubit>().choose(v);
                              },
                            ),
                          ),
                        _NavRow(
                          icon: Icons.cleaning_services_outlined,
                          label: t.stClearCache,
                          onTap: () => _clearCache(context),
                        ),
                      ],
                    ),
                    _AboutGroup(termsUrl: _termsUrl),
                    // Staff preview (REMOTE_CONFIG_SPEC §8.7): only while a
                    // preview token is set.
                    RemoteConfigBuilder(
                      builder: (context, rc) => rc?.previewMode != true
                          ? const SizedBox.shrink()
                          : _Group(
                              title: t.rcPreviewBadge,
                              children: [
                                _NavRow(
                                  key: const ValueKey('end-preview'),
                                  icon: Icons.visibility_off_outlined,
                                  label: t.rcPreviewExit,
                                  value: t.rcPreviewExitCaption,
                                  chevron: false,
                                  onTap: () =>
                                      RemoteConfigCubit.instance?.exitPreview(),
                                ),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  static Future<void> _clearCache(BuildContext context) async {
    final t = AppLocalizations.of(context);
    await SwrCacheInterceptor.clear(await SharedPreferences.getInstance());
    // Images: memory AND the disk cache behind AppMedia.
    await MediaCache.clear();
    Haptics.success();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t.stCacheCleared)));
  }

  static void _deleteAccount(BuildContext context) {
    final cubit = ProfileCubit(
      ProfileRepository(sl<ApiClient>(), sl<LocalStore>()),
      sl<AuthBloc>(),
    )..load();
    showDeleteAccountSheet(context, cubit);
  }

  /// Mockup Set_WidgetIOS / Set_WidgetAndroid (+ Dark_ / L_ twins): grab
  /// 36×5, title + platform caption beside a 44px grey close disc, intro,
  /// numbered steps (28px grey discs), «فهمت» (52px, radius 12).
  static void _showWidgetHowTo(BuildContext context) {
    final t = AppLocalizations.of(context);
    final ios = defaultTargetPlatform == TargetPlatform.iOS;
    final steps = ios
        ? [t.stWidgetIos1, t.stWidgetIos2, t.stWidgetIos3, t.stWidgetIos4]
        : [t.stWidgetAndroid1, t.stWidgetAndroid2, t.stWidgetAndroid3];
    final dark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      // Board tokens: sheet = surface (dark #1F232A), scrim .32 / .56.
      backgroundColor: Theme.of(context).colorScheme.surface,
      barrierColor: MediaInk.scrim.withValues(alpha: dark ? 0.56 : 0.32),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final scheme = Theme.of(context).colorScheme;
        final ink = scheme.onSurface;
        final muted = dark
            ? scheme.onSurface.withValues(alpha: 0.72)
            : scheme.onSurfaceVariant;
        final disc = scheme.surfaceContainerHighest;
        // The board's 34px bottom inset; on a device with a home indicator
        // the system inset takes its place.
        final bottom = MediaQuery.viewPaddingOf(context).bottom;
        const base = TextStyle(fontFamily: kAppFontFamily, letterSpacing: 0);
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 8, 20, bottom > 34 ? bottom : 34),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppPalette.of(context).grabber,
                    borderRadius: Corners.pill,
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            t.stAddWidget,
                            style: base.copyWith(
                              fontSize: TypeScale.title,
                              height: 1.45,
                              fontWeight: FontWeight.w700,
                              color: ink,
                            ),
                          ),
                        ),
                        Text(
                          ios ? t.stWidgetOnIphone : t.stWidgetOnAndroid,
                          style: base.copyWith(
                            fontSize: TypeScale.small,
                            height: 1.5,
                            color: muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
                    child: Material(
                      color: disc,
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => Navigator.pop(context),
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Icon(
                            Icons.close_rounded,
                            size: IconSizes.l,
                            color: ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                t.stWidgetIntro,
                style: base.copyWith(
                  fontSize: TypeScale.label,
                  height: 1.65,
                  color: muted,
                ),
              ),
              const SizedBox(height: 18),
              for (var i = 0; i < steps.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeSemantics(
                        child: Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: disc,
                          ),
                          child: Text(
                            '${i + 1}',
                            style: base.copyWith(
                              fontSize: TypeScale.body,
                              height: 1,
                              fontWeight: FontWeight.w700,
                              color: ink,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Text(
                            steps[i],
                            style: base.copyWith(
                              fontSize: TypeScale.bodyLarge,
                              height: 1.6,
                              color: ink,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(borderRadius: Corners.control),
                  textStyle: base.copyWith(
                    fontSize: TypeScale.title,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                child: Text(t.stGotIt),
              ),
            ],
          ),
        );
      },
    );
  }
}

/* ───────────────────────── Groups ───────────────────────── */

final class _SecurityGroup extends StatefulWidget {
  const _SecurityGroup({required this.prefs});

  final AppPreferencesState prefs;

  @override
  State<_SecurityGroup> createState() => _SecurityGroupState();
}

/// Board `.radio` diameter (the Material radio is 16 at scale 1).
const double _boardRadio = 22;

/// Board `--line`: the inset hairline between grouped rows. In dark mode
/// the theme's border colour equals the grouped surface, so the board's
/// white 10% line is used instead.
@visibleForTesting
Color settingsHairline(ColorScheme scheme) =>
    scheme.brightness == Brightness.dark
    ? kDarkHairline10
    : scheme.outline.withValues(alpha: 0.6);

final class _SecurityGroupState extends State<_SecurityGroup> {
  UnlockMethod _method = UnlockMethod.none;

  @override
  void initState() {
    super.initState();
    sl<AppLockCubit>().method().then((m) {
      if (mounted) setState(() => _method = m);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final prefs = widget.prefs;
    final embedded = _EmbeddedScope.of(context);
    final available = _method != UnlockMethod.none;
    // Unavailable: the row keeps the short «قفل التطبيق» label and says why
    // in its caption (one 60px row, like the board).
    final label = available ? t.stLockWith(_method.label(t)) : t.stLockShort;

    String timeoutLabel(LockTimeout v) => switch (v) {
      LockTimeout.immediately => t.stLockImmediately,
      LockTimeout.oneMinute => t.stLockAfterMinutes(1),
      LockTimeout.fiveMinutes => t.stLockAfterMinutes(5),
      LockTimeout.fifteenMinutes => t.stLockAfterMinutes(15),
    };

    Future<void> pickTimeout() async {
      final method = _method.label(t);
      // The caption names the method as it is NOW (the row's [label] may be
      // from a build before the method resolved): «قفل التطبيق بـ Face ID».
      final caption = _method != UnlockMethod.none
          ? t.stLockWith(method)
          : t.stLockShort;
      // Mockup Set_LockTimeout: title + the lock row as caption, a close
      // button, the four choices as 56px radio rows on a grey group, and
      // the footnote.
      final picked = await showModalBottomSheet<LockTimeout>(
        context: context,
        useRootNavigator: true,
        // Board `.grab`: the app's 36×5 handle, not the M3 48px one.
        showDragHandle: false,
        isScrollControlled: true,
        builder: (context) {
          final scheme = Theme.of(context).colorScheme;
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: SheetHandle()),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.stLockAfter,
                              style: const TextStyle(
                                fontSize: TypeScale.title,
                                height: 1.45,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              caption,
                              style: TextStyle(
                                fontSize: TypeScale.small,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Board: a 44px grey (surface2) close disc, ink X.
                      IconButton(
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).closeButtonTooltip,
                        style: IconButton.styleFrom(
                          minimumSize: const Size(44, 44),
                          backgroundColor: scheme.surfaceContainerHighest,
                          foregroundColor: scheme.onSurface,
                        ),
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(
                          Icons.close_rounded,
                          size: IconSizes.m,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Material(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: Corners.card,
                    clipBehavior: Clip.antiAlias,
                    child: RadioGroup<LockTimeout>(
                      groupValue: prefs.lockTimeout,
                      onChanged: (v) => Navigator.pop(context, v),
                      child: Column(
                        children: [
                          for (final (i, v) in LockTimeout.values.indexed) ...[
                            if (i > 0)
                              Divider(
                                height: 1,
                                indent: 16,
                                endIndent: 16,
                                color: settingsHairline(scheme),
                              ),
                            RadioListTile<LockTimeout>.adaptive(
                              value: v,
                              controlAffinity: ListTileControlAffinity.trailing,
                              // Board `.radio`: a 22 pt ring (2 pt
                              // --line-strong); selected, a 7 pt brand ring
                              // round an open centre — no separate dot.
                              radioScaleFactor: _boardRadio / 16,
                              radioInnerRadius: const WidgetStatePropertyAll(0),
                              radioBackgroundColor:
                                  const WidgetStatePropertyAll(
                                    Colors.transparent,
                                  ),
                              radioSide: WidgetStateBorderSide.resolveWith(
                                (states) =>
                                    states.contains(WidgetState.selected)
                                    ? BorderSide(
                                        color: scheme.primary,
                                        width: 7 / (_boardRadio / 16),
                                      )
                                    : BorderSide(
                                        color: lineStrongOf(scheme),
                                        width: 2 / (_boardRadio / 16),
                                      ),
                              ),
                              // Board: 56px radio rows.
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              title: Text(
                                timeoutLabel(v),
                                style: const TextStyle(
                                  fontSize: TypeScale.bodyLarge,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (method.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        t.stLockTimeoutFooter(method),
                        style: TextStyle(
                          fontSize: TypeScale.small,
                          height: 1.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      );
      if (picked != null) {
        Haptics.selection();
        sl<AppPreferences>().setLockTimeout(picked);
      }
    }

    // Mockup: one switch row; its caption says when the lock asks again
    // (tap the caption to change it).
    return _Group(
      title: t.stSecurity,
      children: [
        // Off while a previous on/off is still running (BiometricSignIn
        // serializes them), so the switch can't race itself; its value is
        // always the saved lock state.
        ValueListenableBuilder<bool>(
          valueListenable: sl<BiometricSignIn>().busy,
          builder: (context, busy, _) => _SwitchRow(
            // Board: Face ID = the face-scan frame (Material's is a smiley).
            icon: _method == UnlockMethod.faceId
                ? const FaceIdGlyph()
                : _method.icon,
            label: label,
            caption: !available
                ? t.stLockNotHere
                : prefs.lockEnabled && !embedded
                ? t.stLockRequired(timeoutLabel(prefs.lockTimeout))
                : null,
            onCaptionTap: prefs.lockEnabled && !embedded ? pickTimeout : null,
            value: prefs.lockEnabled,
            onChanged: !available || busy
                ? null
                : (v) async {
                    if (v) {
                      final messenger = ScaffoldMessenger.of(context);
                      final failed = t.secSignInSetupFailed;
                      // The same prompt confirms the lock and sets up
                      // signing back in with Face ID / fingerprint.
                      try {
                        if (await sl<AppLockCubit>().enable(
                          t.secEnableReason,
                        )) {
                          final user = sl<AuthBloc>().state.user;
                          if (user != null &&
                              !await sl<BiometricSignIn>().enroll(user)) {
                            messenger.showSnackBar(
                              SnackBar(content: Text(failed)),
                            );
                          }
                        }
                      } catch (_) {
                        messenger.showSnackBar(SnackBar(content: Text(failed)));
                      }
                    } else {
                      Haptics.light();
                      sl<AppLockCubit>().disable();
                      try {
                        await sl<BiometricSignIn>().disable();
                      } catch (_) {
                        // Best effort: the key is forgotten locally anyway.
                      }
                    }
                  },
          ),
        ),
        // iPad_Account: the timeout is its own row («اطلب الفتح · بعد
        // دقيقة ›») under the lock switch instead of a caption.
        if (embedded && available && prefs.lockEnabled)
          _NavRow(
            icon: Icons.timer_outlined,
            label: t.stLockAfter,
            value: timeoutLabel(prefs.lockTimeout),
            onTap: pickTimeout,
          ),
        _SwitchRow(
          // Board: «إخفاء المحتوى» carries a lock.
          icon: Icons.lock_outline_rounded,
          label: t.stPrivacyShield,
          value: prefs.privacyShield,
          onChanged: (v) {
            Haptics.light();
            sl<AppPreferences>().setPrivacyShield(v);
          },
        ),
      ],
    );
  }
}

final class _NotificationsGroup extends StatefulWidget {
  const _NotificationsGroup({required this.prefs, required this.signedIn});

  final AppPreferencesState prefs;
  final bool signedIn;

  @override
  State<_NotificationsGroup> createState() => _NotificationsGroupState();
}

final class _NotificationsGroupState extends State<_NotificationsGroup>
    with WidgetsBindingObserver {
  bool? _systemOff;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Coming back from the phone's settings: show the new permission.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final off =
        await PushService.permissionUndetermined() ||
        !(await PushService.systemAllowed());
    if (mounted) setState(() => _systemOff = off);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final prefs = widget.prefs;

    String label(NotificationCategory c) => switch (c) {
      NotificationCategory.service => t.stNotifService,
      NotificationCategory.payments => t.stNotifPayments,
      NotificationCategory.orders => t.stNotifOrders,
      NotificationCategory.marketing => t.stNotifMarketing,
    };
    Object icon(NotificationCategory c) => switch (c) {
      // Board Settings: car · file-text · clipboard-list · tag (Tabler).
      NotificationCategory.service => const HjCarIcon(),
      NotificationCategory.payments => HjGlyph.document,
      NotificationCategory.orders => HjGlyph.orders,
      NotificationCategory.marketing => HjGlyph.tag,
    };

    return _Group(
      title: t.stNotifications,
      // FeatureFlags.recalls: safety recalls ride «الصيانة وحالة سيارتي»
      // but are never muted (PushService.mutedBySettings).
      footer: FeatureSwitches.recalls ? t.stNotifFooter : null,
      children: [
        if (_systemOff == true)
          _NavRow(
            icon: Icons.notifications_off_outlined,
            label: t.stNotifSystemOff,
            value: t.stTurnOn,
            onTap: () async {
              final granted = await PushService.permissionUndetermined()
                  ? await PushService.requestPermission()
                  : false;
              if (!granted) {
                await AppSettings.openAppSettings(
                  type: AppSettingsType.notification,
                );
              }
              _refresh();
            },
          ),
        for (final c in NotificationCategory.values) ...[
          _SwitchRow(
            icon: icon(c),
            label: label(c),
            value: prefs.isOn(c),
            onChanged: (v) {
              Haptics.light();
              sl<AppPreferences>().setCategory(c, v);
              PushService.applyPreferences();
            },
          ),
          // Usage profiles (AS_NotifPrefs): «تذكيرات الموسم» under the
          // maintenance category; behind the feature flag.
          if (FeatureFlags.usageProfiles &&
              c == NotificationCategory.service &&
              prefs.isOn(c))
            _SwitchRow(
              key: const ValueKey('season-reminders'),
              icon: HjGlyph.calendar,
              label: t.usReminders,
              value: prefs.seasonReminders,
              onChanged: (v) {
                Haptics.light();
                sl<AppPreferences>().setSeasonReminders(v);
              },
            ),
        ],
        if (widget.signedIn)
          _SwitchRow(
            icon: Icons.bolt_outlined,
            label: (defaultTargetPlatform == TargetPlatform.iOS)
                ? t.stLiveActivity
                : t.stLiveProgress,
            value: prefs.liveActivities,
            onChanged: (v) {
              Haptics.light();
              sl<AppPreferences>().setLiveActivities(v);
            },
          ),
      ],
    );
  }
}

final class _AppearanceGroup extends StatelessWidget {
  const _AppearanceGroup();

  // Rebuilds when an occasion pack goes live / ends (its option shows in
  // the theme picker only then) or the customer picks / leaves it.
  @override
  Widget build(BuildContext context) => RemoteConfigBuilder(
    builder: (context, _) => ValueListenableBuilder<bool>(
      valueListenable: context.read<LocaleCubit>().followsSystem,
      builder: (context, follows, _) => _build(context, follows),
    ),
  );

  Widget _build(BuildContext context, bool follows) {
    final t = AppLocalizations.of(context);
    String themeLabel(ThemeMode m) => switch (m) {
      ThemeMode.system => t.stThemeSystem,
      ThemeMode.light => t.stThemeLight,
      ThemeMode.dark => t.stThemeDark,
    };

    final mode = context.select((ThemeCubit c) => c.state.mode);
    // REMOTE_CONFIG_SPEC §3.7.8: while an occasion pack is live the theme
    // picker gains one option, the occasion itself (its name from the
    // config). Picked = the pack, following the device's light / dark;
    // system / light / dark = the standard look in that mode, pack off
    // (remembered per pack id). Selected by default when a pack starts.
    final brandKey = context.select((ThemeCubit c) => c.state.brandKey);
    final rc = RemoteConfigCubit.instance;
    final pack = rc == null || rc.isClosed
        ? null
        : offeredThemePack(rc.state, brand: brandKey);
    final lookValue = pack != null && rc!.state.packAllowed(pack.id)
        ? _Look.occasion
        : _Look.of(mode);
    final lookOptions = [
      for (final m in [ThemeMode.system, ThemeMode.light, ThemeMode.dark])
        (_Look.of(m), themeLabel(m)),
      if (pack != null)
        (
          _Look.occasion,
          pack.name?.of(Localizations.localeOf(context).languageCode) ??
              t.rcOccasionLook,
        ),
    ];
    // The pick plays the circular reveal (animated_theme_switcher) from
    // the tapped option: dark spreads out of the finger, light pulls the
    // dark back into it. Nothing to reveal (e.g. «حسب النظام» while the
    // device already shows that brightness) = the plain switch.
    void pickLook(_Look l, ThemeSwitcherState switcher) {
      Haptics.selection();
      final cubit = context.read<ThemeCubit>();
      final m = l.mode;
      final fromDark = Theme.of(context).brightness == Brightness.dark;
      // The occasion follows the device's light / dark, like «system».
      final toDark = switch (m) {
        ThemeMode.dark => true,
        ThemeMode.light => false,
        _ => MediaQuery.platformBrightnessOf(context) == Brightness.dark,
      };
      final packFlips =
          pack != null &&
          (l == _Look.occasion) != (lookValue == _Look.occasion);
      ThemeReveal.run(
        switcher,
        toDark: toDark,
        visible: toDark != fromDark || packFlips,
        apply: () {
          if (pack != null) {
            rc!.setPackSelected(pack.id, l == _Look.occasion);
          }
          if (m != null) cubit.setMode(m);
        },
      );
    }

    final locale = context.read<LocaleCubit>();
    final lang = context.select((LocaleCubit c) => c.state.languageCode);
    final langValue = follows ? LocaleCubit.kSystem : lang;

    // «حسب النظام» first: the language follows the device until the user
    // picks one explicitly.
    final langOptions = [
      (LocaleCubit.kSystem, t.stLangSystem),
      ('ar', 'العربية'),
      ('en', 'English'),
    ];
    void pickLang(String l) =>
        l == LocaleCubit.kSystem ? locale.followSystem() : locale.set(l);

    // Duo_Inner_Account: «المظهر واللغة» then theme (3 parts) and language
    // (3 parts: system/ar/en) as two equal bare segmented controls on one
    // row, no card.
    if (_EmbeddedScope.inlineOf(context)) {
      final scheme = Theme.of(context).colorScheme;
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 4, bottom: 6),
              child: Semantics(
                container: true,
                child: Text(
                  t.stAppearance,
                  style: TextStyle(
                    fontSize: TypeScale.small,
                    height: 1.5,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ),
            // Four theme options (an occasion is live): the two controls
            // stack so each keeps a readable width.
            Flex(
              direction: pack != null ? Axis.vertical : Axis.horizontal,
              crossAxisAlignment: pack != null
                  ? CrossAxisAlignment.stretch
                  : CrossAxisAlignment.start,
              children: [
                _ExpandIf(
                  pack == null,
                  child: Semantics(
                    label: t.stTheme,
                    container: true,
                    child: ThemeSwitcher.switcher(
                      builder: (context, switcher) => _Seg<_Look>(
                        key: const ValueKey('appearance-theme'),
                        label: t.stTheme,
                        value: lookValue,
                        maxWidth: double.infinity,
                        options: lookOptions,
                        onChanged: (l) => pickLook(l, switcher),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12, height: 12),
                _ExpandIf(
                  pack == null,
                  child: Semantics(
                    label: t.stLanguage,
                    container: true,
                    child: _Seg<String>(
                      label: t.stLanguage,
                      value: langValue,
                      maxWidth: double.infinity,
                      options: langOptions,
                      onChanged: (l) {
                        Haptics.selection();
                        pickLang(l);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }
    if (_EmbeddedScope.of(context)) {
      final muted = Theme.of(context).colorScheme.onSurfaceVariant;
      Widget labeled(String label, Widget seg) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: TypeScale.small, color: muted),
          ),
          const SizedBox(height: 6),
          seg,
        ],
      );
      // iPad_Account: «المظهر» and «اللغة» as two segmented controls.
      return _Group(
        title: t.stAppearance,
        children: [
          // Narrow pane (iPad portrait): the two controls stack.
          LayoutBuilder(
            builder: (context, box) {
              final theme = labeled(
                t.stTheme,
                ThemeSwitcher.switcher(
                  builder: (context, switcher) => _Seg<_Look>(
                    key: const ValueKey('appearance-theme'),
                    label: t.stTheme,
                    value: lookValue,
                    maxWidth: double.infinity,
                    options: lookOptions,
                    onChanged: (l) => pickLook(l, switcher),
                  ),
                ),
              );
              final language = labeled(
                t.stLanguage,
                _Seg<String>(
                  label: t.stLanguage,
                  value: langValue,
                  maxWidth: double.infinity,
                  options: langOptions,
                  onChanged: (l) {
                    Haptics.selection();
                    pickLang(l);
                  },
                ),
              );
              return Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 8),
                // iPad_Account landscape pane (~500 wide): side by side;
                // the portrait pane (~320) stacks them.
                // Four theme options (an occasion is live): stacked too.
                child: box.maxWidth < 400 || pack != null
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [theme, const SizedBox(height: 16), language],
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 1, child: theme),
                          const SizedBox(width: 12),
                          Expanded(flex: 1, child: language),
                        ],
                      ),
              );
            },
          ),
        ],
      );
    }
    return _Group(
      title: t.stAppearance,
      children: [
        // Mockup: «شريط التنقل» with a 200px Liquid glass | Classic
        // segmented control on the same row.
        BlocBuilder<AppPreferences, AppPreferencesState>(
          bloc: sl<AppPreferences>(),
          builder: (context, prefs) {
            // The pills never clip («Liquid gl…» in English): when the two
            // labels need more than the 176 pt control, it drops under the
            // label at full width.
            final need = _segNeed(context, [t.stGlass, t.stClassic]);
            final roomy = need <= 176;
            return _InlineRow(
            icon: Icons.home_outlined,
            label: t.stNavStyle,
            stackWhenNarrow: true,
            forceStack: !roomy,
            trailing: _Seg<bool>(
              maxWidth: roomy ? 176 : double.infinity,
              label: t.stNavStyle,
              value: prefs.glassNav,
              options: [(true, t.stGlass), (false, t.stClassic)],
              onChanged: (v) {
                Haptics.selection();
                sl<AppPreferences>().setGlassNav(v);
              },
            ),
          );
          },
        ),
        ThemeSwitcher.switcher(
          builder: (context, switcher) => _MenuRow<_Look>(
            key: const ValueKey('appearance-theme'),
            icon: Icons.contrast_rounded,
            label: t.stTheme,
            value: lookValue,
            options: lookOptions,
            optionIcon: (l) => switch (l) {
              _Look.system => Icons.brightness_auto_outlined,
              _Look.light => Icons.light_mode_outlined,
              _Look.dark => Icons.dark_mode_outlined,
              _Look.occasion => null,
            },
            optionIconWidget: (l) => l == _Look.occasion && pack != null
                ? _PackSwatch(pack: pack)
                : null,
            onChanged: (l) => pickLook(l, switcher),
          ),
        ),
        _MenuRow<String>(
          icon: Icons.language_rounded,
          label: t.stLanguage,
          value: langValue,
          options: langOptions,
          optionIcon: (l) => l == LocaleCubit.kSystem
              ? Icons.phone_android_outlined
              : Icons.translate_rounded,
          onChanged: (l) {
            Haptics.selection();
            pickLang(l);
          },
        ),
      ],
    );
  }
}

final class _AboutGroup extends StatefulWidget {
  const _AboutGroup({required this.termsUrl});

  final String termsUrl;

  @override
  State<_AboutGroup> createState() => _AboutGroupState();
}

final class _AboutGroupState extends State<_AboutGroup> {
  // Customers see one «الإصدار» line (no build number); the full string
  // only goes into the feedback e-mail for support.
  String _version = '';
  String _fullVersion = '';

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((p) {
      if (!mounted) return;
      setState(() {
        _version = p.version;
        _fullVersion = '${p.version} (${p.buildNumber})';
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final group = _Group(
      title: t.stAbout,
      children: [
        _NavRow(
          icon: Icons.star_outline_rounded,
          label: t.stRateApp,
          // Opens this app's store page on its review form: a tap must do
          // something (requestReview is quota-limited and often shows
          // nothing; Apple asks for it never to be wired to a button).
          onTap: () => rateThisApp(
            sl.isRegistered<StoreLinksCubit>()
                ? sl<StoreLinksCubit>().state
                : null,
          ),
        ),
        _NavRow(
          icon: Icons.support_agent_outlined,
          label: t.stContactUs,
          onTap: () => context.push(Routes.contact),
        ),
        // What's new in this version (the same page shown once after an
        // update) — reachable again any time.
        _NavRow(
          icon: HjGlyph.news,
          label: t.hWhatsNew,
          onTap: () => showWhatsNew(context),
        ),
        if (AppFeedback.enabled)
          _NavRow(
            icon: Icons.rate_review_outlined,
            label: t.hSendFeedback,
            external: true,
            onTap: () {
              final lang = Localizations.localeOf(context).languageCode;
              launchUrl(
                AppFeedback.mailUri(
                  to: AppFeedback.email,
                  subject: t.hFeedbackSubject,
                  intro: t.hFeedbackIntro,
                  version: _fullVersion,
                  platform: AppFeedback.platformLabel(),
                  brand: appBrand,
                  lang: lang,
                ),
              );
            },
          ),
        _NavRow(
          icon: Icons.description_outlined,
          label: t.stTerms,
          external: true,
          onTap: () => launchUrl(
            Uri.parse(
              RemoteContentValues.termsUrl(
                Localizations.localeOf(context).languageCode,
                widget.termsUrl,
              ),
            ),
            mode: LaunchMode.inAppBrowserView,
          ),
        ),
        _NavRow(
          icon: Icons.info_outline_rounded,
          label: t.stVersion,
          value: _version,
          chevron: false,
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        group,
        // Open-source licences: one small text link, not a settings row.
        Center(
          child: TextButton(
            onPressed: () =>
                showLicensePage(context: context, applicationVersion: _version),
            style: TextButton.styleFrom(
              minimumSize: const Size(TapTarget.min, TapTarget.min),
              foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            child: Text(
              t.stOpenSourceLicenses,
              style: TextStyle(fontSize: TypeScale.small),
            ),
          ),
        ),
      ],
    );
  }
}

/* ───────────────────────── Rows ───────────────────────── */

/// A grouped section (mockup `.sec` + `.group`): a 13px muted title,
/// rows on one 20-radius surface separated by inset hairlines, optional
/// footnote below.
final class _Group extends StatelessWidget {
  const _Group({this.title, this.footer, required this.children});

  final String? title;
  final String? footer;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        rows.add(
          // Mockup: a hairline drawn over the rows (no extra height), so
          // every row keeps the board's 52px pitch.
          Divider(
            height: 0,
            thickness: 1,
            indent: 52,
            color: settingsHairline(scheme),
          ),
        );
      }
      rows.add(children[i]);
    }
    // iPad detail pane (iPad_Account): flat rows on the pane, no cards,
    // and bold ink section titles.
    final embedded = _EmbeddedScope.of(context);
    if (embedded) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Semantics(
                  container: true,
                  child: Text(
                    title!,
                    style: TextStyle(
                      fontSize: TypeScale.label,
                      height: 1.75,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ),
            for (final (i, c) in children.indexed) ...[
              if (i > 0)
                Divider(
                  height: 0,
                  thickness: 1,
                  color: settingsHairline(scheme),
                ),
              c,
            ],
          ],
        ),
      );
    }
    // Duo_Inner_Account: a bold 12px ink caption 4px in, 6px above the card.
    final inline = _EmbeddedScope.inlineOf(context);
    return Padding(
      padding: EdgeInsets.only(top: inline ? 16 : 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Padding(
              padding: EdgeInsetsDirectional.only(
                start: inline ? 4 : 16,
                bottom: 6,
              ),
              // Its own node, so it isn't folded into a neighbour's label.
              child: Semantics(
                container: true,
                child: Text(
                  title!,
                  // Board `.sec` line box (~23px at 13px).
                  style: inline
                      ? TextStyle(
                          fontSize: TypeScale.small,
                          height: 1.5,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        )
                      : TextStyle(
                          fontSize: 12.5,
                          height: 1.6,
                          fontWeight: FontWeight.w500,
                          color: scheme.onSurfaceVariant,
                        ),
                ),
              ),
            ),
          Material(
            color: scheme.surface,
            borderRadius: Corners.card,
            clipBehavior: Clip.antiAlias,
            child: Column(children: rows),
          ),
          if (footer != null)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0),
              child: Text(
                footer!,
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.45,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Mockup `.li`: 22px muted icon, 12px gap, 14px label, 16px side padding,
/// at least 50px tall (15px / 1.65 line rows read oversized).
/// The segment pills' label size (shared with [_segNeed]).
const double _kSegFont = 12.5;

/// The width the segment control needs for [labels] (12.5 bold, 8 pt
/// sides, the 3 pt track) at the current text scale: the pills share the
/// width equally, so it is the widest pill times their count.
double _segNeed(BuildContext context, List<String> labels) {
  final scaler = MediaQuery.textScalerOf(context);
  var widest = 0.0;
  for (final l in labels) {
    final tp = TextPainter(
      text: TextSpan(
        text: l,
        style: const TextStyle(
          fontFamily: kAppFontFamily,
          fontSize: _kSegFont,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: Directionality.of(context),
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    widest = math.max(widest, math.max(56, tp.width + 16));
    tp.dispose();
  }
  return 6 + widest * labels.length;
}

/// Below this row width (× the text scale) an inline control stacks under
/// its label.
const double _kInlineStackWidth = 330;

final class _InlineRow extends StatelessWidget {
  const _InlineRow({
    required this.icon,
    required this.label,
    this.caption,
    this.onCaptionTap,
    this.labelColor,
    this.trailing,
    this.minHeight = 50,
    this.stackWhenNarrow = false,
    this.forceStack = false,
  });

  /// Always put [trailing] under the label (it needs the full width).
  final bool forceStack;

  /// A wide [trailing] control (segmented) that drops under the label in a
  /// narrow row.
  final bool stackWhenNarrow;

  /// An [IconData] or a glyph widget such as [HjCarIcon].
  final Object icon;
  final String label;
  final String? caption;
  final VoidCallback? onCaptionTap;
  final Color? labelColor;
  final Widget? trailing;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget cap = Text(
      caption ?? '',
      style: TextStyle(
        fontSize: 11.5,
        height: 1.4,
        color: scheme.onSurfaceVariant,
      ),
    );
    if (onCaptionTap != null) {
      cap = Semantics(
        button: true,
        child: InkWell(
          onTap: onCaptionTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 24),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: cap,
            ),
          ),
        ),
      );
    }
    final labelRow = Row(
      children: [
        if (!_EmbeddedScope.of(context) &&
            !_EmbeddedScope.inlineOf(context)) ...[
          iconGlyph(icon, size: 22, color: scheme.onSurfaceVariant),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: TypeScale.body,
                  height: 1.4,
                  color: labelColor ?? scheme.onSurface,
                ),
              ),
              if (caption != null) cap,
            ],
          ),
        ),
      ],
    );
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: _EmbeddedScope.of(context) ? 4 : 16,
          vertical: 6,
        ),
        child: trailing == null
            ? labelRow
            : LayoutBuilder(
                builder: (context, box) {
                  // A wide control (the segmented nav-bar style) leaves the
                  // label too little room on a narrow phone or at large
                  // text — «شريط التنقل» broke letter by letter at 320 pt.
                  // There the control drops under the label instead.
                  final stack = forceStack ||
                      stackWhenNarrow &&
                      box.maxWidth <
                      _kInlineStackWidth *
                          MediaQuery.textScalerOf(context).scale(1);
                  if (stack) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        labelRow,
                        const SizedBox(height: 8),
                        if (forceStack)
                          trailing!
                        else
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: trailing,
                          ),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: labelRow),
                      const SizedBox(width: 12),
                      trailing!,
                    ],
                  );
                },
              ),
      ),
    );
  }
}

final class _NavRow extends StatelessWidget {
  const _NavRow({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
    this.value,
    this.destructive = false,
    this.chevron = true,
    this.external = false,
  });

  final Object icon;
  final String label;
  final VoidCallback? onTap;
  final String? value;
  final bool destructive;
  final bool chevron;
  final bool external;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: onTap != null,
      child: InkWell(
        onTap: onTap == null
            ? null
            : () {
                Haptics.selection();
                onTap!();
              },
        child: _InlineRow(
          icon: icon,
          label: label,
          // Mockup: «حذف الحساب» in brand ink; the icon stays muted.
          // Board: «حذف الحساب» in brand ink (red Toyota, ink Lexus).
          // Dark: the readable brand ink (≥ 4.5:1; the fill red was not).
          // Destructive: the error token, the same red in both brands
          // (Toyota's brand red read as a link; Lexus showed ink).
          labelColor: destructive ? scheme.error : null,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (value != null && value!.isNotEmpty)
                Text(
                  value!,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              if (chevron) ...[
                const SizedBox(width: 4),
                Icon(
                  external
                      ? Icons.open_in_new_rounded
                      : Icons.chevron_right_rounded,
                  size: external ? 17 : 20,
                  color: scheme.onSurfaceVariant,
                  // RTL flips the chevron so it always points "forward".
                  textDirection: Directionality.of(context),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// [Expanded] in a row; as is in a column.
final class _ExpandIf extends StatelessWidget {
  const _ExpandIf(this.expand, {required this.child});

  final bool expand;
  final Widget child;

  @override
  Widget build(BuildContext context) => expand ? Expanded(child: child) : child;
}

/// The theme picker's values: the three modes, plus the live occasion.
enum _Look {
  system,
  light,
  dark,
  occasion;

  static _Look of(ThemeMode m) => switch (m) {
    ThemeMode.system => system,
    ThemeMode.light => light,
    ThemeMode.dark => dark,
  };

  ThemeMode? get mode => switch (this) {
    system => ThemeMode.system,
    light => ThemeMode.light,
    dark => ThemeMode.dark,
    occasion => null,
  };
}

/// The occasion option's preview in the picker sheet: a small swatch of
/// the pack's own primary / secondary for the current light / dark (the
/// colours come from the config), drawn in the sheet's icon slot.
final class _PackSwatch extends StatelessWidget {
  const _PackSwatch({required this.pack});

  final SeasonalTheme pack;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final roles = dark ? pack.dark : pack.light;
    final scheme = Theme.of(context).colorScheme;
    final a = roles['primary'] == null
        ? scheme.primary
        : Color(roles['primary']!);
    final b = roles['secondary'] == null ? a : Color(roles['secondary']!);
    return ExcludeSemantics(
      child: Container(
        key: const ValueKey('occasion-swatch'),
        width: IconSizes.m,
        height: IconSizes.m,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [a, a, b, b],
            stops: const [0, .5, .5, 1],
          ),
          border: Border.all(color: scheme.outlineVariant),
        ),
      ),
    );
  }
}

final class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
    this.caption,
    this.onCaptionTap,
  });

  final Object icon;
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? caption;
  final VoidCallback? onCaptionTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return MergeSemantics(
      child: InkWell(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: _InlineRow(
          icon: icon,
          label: label,
          caption: caption,
          onCaptionTap: onCaptionTap,
          minHeight: caption == null ? 50 : 58,
          // Board Settings `.toggle`: the full iOS-size switch (51×31); the
          // widget's transparent padding overflows the slot so labels keep
          // their width.
          trailing: SizedBox(
            width: 52,
            height: 32,
            child: OverflowBox(
              maxWidth: 64,
              maxHeight: 48,
              // Board `.toggle`: the knob rests at the physical right when
              // on, in Arabic too (the row's semantics carry the state).
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Transform.scale(
                  scale: 1,
                  child: Switch.adaptive(
                    // Mockup: brand-coloured track when on (iOS default is
                    // green).
                    activeTrackColor: scheme.primary,
                    // The whole row is the 50px+ target; the switch itself
                    // keeps a compact footprint so labels don't wrap early.
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    value: value,
                    onChanged: onChanged,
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

/// Mockup `.seg`: a grey pill track with the selected option raised.
final class _Seg<T> extends StatelessWidget {
  const _Seg({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.maxWidth = 176,
  });

  final double maxWidth;

  final String label;
  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // The row's own label names this control; the group stays a container
    // so its two options read as a set.
    // An option label that would not fit its share of the width
    // («Automatic», «English» at 2×) lays the options one per row instead
    // of cutting it («Autom…») or breaking it mid-word.
    final need = options
            .map((o) => widestWordWidth(context, o.$2,
                const TextStyle(fontSize: _kSegFont, fontWeight: FontWeight.w700)))
            .fold<double>(0, math.max) +
        16 + 2;
    final fullNeed = options
            .map((o) => o.$2)
            .map((l) {
              final tp = TextPainter(
                text: TextSpan(
                  text: l,
                  style: DefaultTextStyle.of(context).style.merge(
                    const TextStyle(
                        fontSize: _kSegFont, fontWeight: FontWeight.w700),
                  ),
                ),
                textDirection: Directionality.of(context),
                textScaler: MediaQuery.textScalerOf(context),
                maxLines: 1,
              )..layout();
              final w = tp.width;
              tp.dispose();
              return w;
            })
            .fold<double>(0, math.max) +
        16 + 2;
    return LayoutBuilder(builder: (context, box) {
      final avail = math.min(box.maxWidth, maxWidth) - 6;
      final share = avail / options.length;
      if (avail.isFinite && (fullNeed > share || need > share)) {
        return Semantics(
          container: true,
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: AppPalette.of(context).systemFill,
              borderRadius: Corners.thumb,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (v, text) in options)
                  Semantics(
                    selected: v == value,
                    button: true,
                    inMutuallyExclusiveGroup: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(v),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 44),
                        alignment: AlignmentDirectional.centerStart,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: v == value
                            ? BoxDecoration(
                                color: scheme.surface,
                                borderRadius: Corners.badge,
                              )
                            : null,
                        child: WordSafeText(
                          text,
                          style: TextStyle(
                            fontSize: _kSegFont,
                            fontWeight: v == value
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      }
      return _row(context, scheme);
    });
  }

  Widget _row(BuildContext context, ColorScheme scheme) {
    return Semantics(
      container: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: AppPalette.of(context).systemFill,
            borderRadius: Corners.thumb,
          ),
          child: IntrinsicHeight(
            child: Row(
              mainAxisSize: maxWidth.isInfinite
                  ? MainAxisSize.max
                  : MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (v, text) in options)
                  Flexible(
                    fit: maxWidth.isInfinite ? FlexFit.tight : FlexFit.loose,
                    child: Semantics(
                      selected: v == value,
                      button: true,
                      inMutuallyExclusiveGroup: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onChanged(v),
                        child: Container(
                          constraints: const BoxConstraints(
                            minHeight: 36,
                            minWidth: 56,
                          ),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: v == value
                              ? BoxDecoration(
                                  color: scheme.surface,
                                  borderRadius: Corners.badge,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppPalette.of(context).shadow,
                                      blurRadius: 2,
                                      offset: Offset(0, 1),
                                    ),
                                  ],
                                )
                              : null,
                          child: Text(
                            text,
                            textAlign: TextAlign.center,
                            maxLines: context.lines(1),
                            overflow: context.clip,
                            style: TextStyle(
                              fontSize: _kSegFont,
                              fontWeight: v == value
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: scheme.onSurface,
                            ),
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
    );
  }
}

/// Menu row: label, the current value muted and a chevron; tapping opens a
/// small picker sheet (title, one row per option with its icon, a check on
/// the current one) — not a popup menu.
final class _MenuRow<T> extends StatelessWidget {
  const _MenuRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.optionIcon,
    this.optionIconWidget,
  });

  final IconData icon;
  final String label;
  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;

  /// The icon beside each option in the sheet (none when null).
  final IconData? Function(T value)? optionIcon;

  /// A glyph widget in the icon slot (wins over [optionIcon]).
  final Widget? Function(T value)? optionIconWidget;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final current = options
        .firstWhere((o) => o.$1 == value, orElse: () => options.first)
        .$2;
    Future<void> open() async {
      final picked = await showAppPicker<T>(
        context,
        title: label,
        selected: value,
        searchable: false,
        items: [
          for (final (v, text) in options)
            AppDropdownItem<T>(
              value: v,
              label: text,
              icon: optionIcon?.call(v),
              iconWidget: optionIconWidget?.call(v),
            ),
        ],
      );
      if (picked != null && picked != value) onChanged(picked);
    }

    Widget valueText(TextAlign? align) => Text(
      current,
      textAlign: align,
      style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
    );

    // The value (with its chevron) takes at most half the row, so a long
    // value at large text (an occasion's name, «حسب النظام» at 2x on a
    // 320 pt phone) wraps instead of overflowing the row; values that fit
    // lay out exactly as before.
    return LayoutBuilder(
      builder: (context, box) => Semantics(
        button: true,
        child: InkWell(
          onTap: open,
          child: _InlineRow(
            icon: icon,
            label: label,
            trailing: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth * .5),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: valueText(TextAlign.end)),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: IconSizes.m,
                    color: scheme.onSurfaceVariant,
                    // RTL flips the chevron so it always points "forward".
                    textDirection: Directionality.of(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Marks the Settings list as the iPad detail pane (flat layout).
final class _EmbeddedScope extends InheritedWidget {
  const _EmbeddedScope({
    required this.embedded,
    this.inline = false,
    required super.child,
  });

  final bool embedded;

  /// Duo_Inner_Account: the groups in place on the account page — bold ink
  /// section titles, rows without icons, theme + language as two segmented
  /// controls side by side.
  final bool inline;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_EmbeddedScope>()?.embedded ??
      false;

  static bool inlineOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_EmbeddedScope>()?.inline ??
      false;

  @override
  bool updateShouldNotify(_EmbeddedScope old) =>
      old.embedded != embedded || old.inline != inline;
}

/// The notification toggles and «المظهر واللغة» as inline groups — for a
/// page that shows them in place (Duo_Inner_Account) instead of behind
/// the Settings row. Same preferences and cubits as Settings.
final class SettingsInlineGroups extends StatelessWidget {
  const SettingsInlineGroups({super.key});

  @override
  Widget build(BuildContext context) {
    final signedIn = context.select(
      (AuthBloc b) => b.state.status == AuthStatus.authenticated,
    );
    return BlocBuilder<AppPreferences, AppPreferencesState>(
      bloc: sl<AppPreferences>(),
      builder: (context, prefs) => _EmbeddedScope(
        embedded: false,
        inline: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _NotificationsGroup(prefs: prefs, signedIn: signedIn),
            const _AppearanceGroup(),
          ],
        ),
      ),
    );
  }
}

/// The store page to review this app on: the dashboard's own-brand store
/// URL (App Settings → store links), with Apple's `action=write-review` on
/// iOS so the review sheet opens directly. Null when not configured.
@visibleForTesting
Uri? rateAppUri(StoreLinks? links, String brandKey, {required bool isIos}) {
  final raw = links?.urlFor(brandKey, isIos: isIos);
  final u = raw == null ? null : Uri.tryParse(raw);
  if (u == null || !u.hasScheme) return null;
  if (!isIos) return u;
  return u.replace(
    queryParameters: {...u.queryParameters, 'action': 'write-review'},
  );
}

/// «قيّم التطبيق»: the store listing's review form; without a configured
/// URL, the platform listing (Android) or the in-app prompt as a last
/// resort.
Future<void> rateThisApp(StoreLinks? links) async {
  final isIos = defaultTargetPlatform == TargetPlatform.iOS;
  final uri = rateAppUri(links, appBrand, isIos: isIos);
  if (uri != null &&
      await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    return;
  }
  final review = InAppReview.instance;
  try {
    if (!isIos) {
      await review.openStoreListing();
    } else if (await review.isAvailable()) {
      await review.requestReview();
    }
  } catch (_) {}
}
