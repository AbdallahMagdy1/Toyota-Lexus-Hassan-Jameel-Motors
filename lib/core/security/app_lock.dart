import 'dart:async';
import 'dart:io' show Platform;

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import '../theme/theme_factory.dart' show kAppFontFamily;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:local_auth/local_auth.dart';

import '../../features/auth/bloc/auth_bloc.dart';
import '../../features/settings/bloc/theme_cubit.dart';
import '../theme/brand_states.dart';
import '../../features/notifications/notifications.dart' show PushService;
import '../../features/settings/data/app_preferences.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/face_id_glyph.dart';
import '../di/injector.dart';
import '../platform/haptics.dart';
import '../telemetry/analytics_consent.dart' show AnalyticsConsentCubit;
import '../ui/prompt_gate.dart';
import 'biometric_sign_in.dart';
import '../design/tokens.dart';

/// What the device can unlock with, for labels and icons.
enum UnlockMethod { faceId, touchId, fingerprint, passcode, none }

extension UnlockMethodLabel on UnlockMethod {
  String label(AppLocalizations t) => switch (this) {
    UnlockMethod.faceId => 'Face ID',
    UnlockMethod.touchId => 'Touch ID',
    UnlockMethod.fingerprint => t.secFingerprint,
    UnlockMethod.passcode => t.secDevicePasscode,
    UnlockMethod.none => '',
  };

  IconData get icon => switch (this) {
    UnlockMethod.faceId => Icons.face_retouching_natural_outlined,
    UnlockMethod.touchId || UnlockMethod.fingerprint => Icons.fingerprint,
    _ => Icons.lock_outline_rounded,
  };

  /// The unlock glyph: the boards' face-scan line art for Face ID (Material
  /// has none), otherwise [icon]. Size and colour come from the ambient
  /// [IconTheme], like [Icon].
  Widget get glyph =>
      this == UnlockMethod.faceId ? const FaceIdGlyph() : Icon(icon);
}

final class AppLockState extends Equatable {
  const AppLockState({this.locked = false, this.obscured = false});

  /// Face ID required before anything is shown.
  final bool locked;

  /// App switcher / inactive: cover the content with the brand screen.
  final bool obscured;

  AppLockState copyWith({bool? locked, bool? obscured}) => AppLockState(
    locked: locked ?? this.locked,
    obscured: obscured ?? this.obscured,
  );

  @override
  List<Object?> get props => [locked, obscured];
}

/// Biometric app lock + app-switcher privacy cover.
///
/// The lock only applies to a signed-in user who turned it on in Settings.
/// The session itself now lives in the Keychain / Keystore (LocalStore), so
/// the lock guards what is on screen; once the backend issues refresh
/// tokens, [unlock] is also the place to release the biometric-bound token.
final class AppLockCubit extends Cubit<AppLockState> {
  AppLockCubit(this._prefs, this._auth)
    : super(
        AppLockState(
          locked:
              _prefs.state.lockEnabled &&
              _auth.state.status == AuthStatus.authenticated,
        ),
      ) {
    _lifecycle = AppLifecycleListener(onStateChange: _onLifecycle);
  }

  final AppPreferences _prefs;
  final AuthBloc _auth;
  final LocalAuthentication _local = LocalAuthentication();
  late final AppLifecycleListener _lifecycle;
  DateTime? _backgroundedAt;
  bool _prompting = false;

  bool get _signedIn => _auth.state.status == AuthStatus.authenticated;

  void _onLifecycle(AppLifecycleState s) {
    switch (s) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        // The Face ID sheet itself makes the app inactive: never cover the
        // screen while our own prompt is up.
        if (_prefs.state.privacyShield && _signedIn && !_prompting) {
          emit(state.copyWith(obscured: true));
        }
      case AppLifecycleState.paused:
        _backgroundedAt ??= DateTime.now();
      case AppLifecycleState.resumed:
        final away = _backgroundedAt == null
            ? Duration.zero
            : DateTime.now().difference(_backgroundedAt!);
        _backgroundedAt = null;
        final relock =
            _prefs.state.lockEnabled &&
            _signedIn &&
            away >= _prefs.state.lockTimeout.duration &&
            away > Duration.zero;
        emit(AppLockState(locked: state.locked || relock, obscured: false));
      case AppLifecycleState.detached:
        break;
    }
  }

  Future<UnlockMethod> method() async {
    try {
      if (!await _local.isDeviceSupported()) return UnlockMethod.none;
      final types = await _local.getAvailableBiometrics();
      if (types.contains(BiometricType.face)) return UnlockMethod.faceId;
      if (types.contains(BiometricType.fingerprint) ||
          types.contains(BiometricType.strong) ||
          types.contains(BiometricType.weak)) {
        return Platform.isIOS ? UnlockMethod.touchId : UnlockMethod.fingerprint;
      }
      return UnlockMethod.passcode;
    } catch (_) {
      return UnlockMethod.none;
    }
  }

  /// Shows the system biometric sheet (falls back to the device passcode).
  Future<bool> authenticate(String reason) async {
    if (_prompting) return false;
    _prompting = true;
    try {
      final ok = await _local.authenticate(
        localizedReason: reason,
        // Face ID / fingerprint first, device passcode as the fallback.
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
      ok ? Haptics.success() : Haptics.warning();
      return ok;
    } catch (_) {
      Haptics.error();
      return false;
    } finally {
      _prompting = false;
    }
  }

  Future<void> unlock(String reason) async {
    if (await authenticate(reason)) {
      emit(const AppLockState());
    }
  }

  /// Settings switch: confirm with Face ID before turning the lock on, so
  /// nobody enables a lock they cannot open.
  Future<bool> enable(String reason) async {
    final ok = await authenticate(reason);
    if (ok) _prefs.setLockEnabled(true);
    return ok;
  }

  void disable() => _prefs.setLockEnabled(false);

  /// Sign-out from the lock screen.
  void releaseForSignOut() => emit(const AppLockState());

  @override
  Future<void> close() {
    _lifecycle.dispose();
    return super.close();
  }
}

/// Sits in MaterialApp.builder above every route: the lock screen and the
/// privacy cover paint over whatever is open, and the one-time post-sign-in
/// setup (the notification primer) starts from here.
final class AppLockGate extends StatelessWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      bloc: sl<AuthBloc>(),
      listenWhen: (a, b) =>
          a.status != AuthStatus.authenticated &&
          b.status == AuthStatus.authenticated,
      listener: (_, s) {
        // Never in the way of signing in: a missing registration or a
        // Keychain error here must not break the post-sign-in flow.
        final user = s.user;
        if (user != null && sl.isRegistered<BiometricSignIn>()) {
          sl<BiometricSignIn>().onSignedIn(user).catchError((Object _) {});
        }
        _PostSignInSetup.run();
      },
      child: BlocBuilder<AppLockCubit, AppLockState>(
        bloc: sl<AppLockCubit>(),
        builder: (context, lock) => Stack(
          children: [
            child,
            if (lock.obscured && !lock.locked) const _PrivacyCover(),
            if (lock.locked) const _LockScreen(),
          ],
        ),
      ),
    );
  }
}

final class _PrivacyCover extends StatelessWidget {
  const _PrivacyCover();

  @override
  Widget build(BuildContext context) {
    // Mockup PrivacyCover: the brand roundel | the HJ dealer logo (the
    // header lockup, larger), centred on the page background.
    final theme = Theme.of(context);
    return Positioned.fill(
      child: ColoredBox(
        color: theme.scaffoldBackgroundColor,
        child: Center(
          child: Semantics(
            image: true,
            label: AppLocalizations.of(context).appTitle,
            child: const ExcludeSemantics(child: _DealerLockup()),
          ),
        ),
      ),
    );
  }
}

/// The brand roundel | the HJ dealer logo: the boards' PrivacyCover
/// lockup (44 | 44) and, with a 34px divider and a 46px dealer logo, the
/// AppLock one.
final class _DealerLockup extends StatelessWidget {
  const _DealerLockup({
    this.dealerHeight = 44,
    this.dividerHeight = 40,
    this.gap = 10,
  });

  final double dealerHeight;
  final double dividerHeight;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final brandKey = sl<ThemeCubit>().state.brandKey;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          brandKey == 'lexus'
              ? 'assets/logos/lexus-ico.png'
              : 'assets/logos/toyota-ico.png',
          height: 44,
          fit: BoxFit.contain,
          color: BrandStates.markTint(brandKey, onDark: isDark),
        ),
        Container(
          margin: EdgeInsets.symmetric(horizontal: gap),
          width: 1,
          height: dividerHeight,
          color: theme.colorScheme.outline,
        ),
        Image.asset(
          'assets/logos/logo-${isRtl ? 'right' : 'left'}-${isDark ? 'white' : 'black'}.png',
          height: dealerHeight,
          fit: BoxFit.contain,
        ),
      ],
    );
  }
}

final class _LockScreen extends StatefulWidget {
  const _LockScreen();

  @override
  State<_LockScreen> createState() => _LockScreenState();
}

final class _LockScreenState extends State<_LockScreen> {
  UnlockMethod _method = UnlockMethod.none;

  @override
  void initState() {
    super.initState();
    sl<AppLockCubit>().method().then((m) {
      if (mounted) setState(() => _method = m);
    });
    // Ask straight away, like Apple's own apps: no extra tap to start.
    WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
  }

  void _unlock() {
    final t = AppLocalizations.of(context);
    sl<AppLockCubit>().unlock(t.secUnlockReason);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final label = _method.label(t);

    final unlockLabel = label.isEmpty ? t.secLockTitle : t.secUnlockWith(label);

    // Mockup AppLock: logo, «التطبيق مقفل» + a muted line, then at the
    // bottom an 84px brand button, its label, the OTP fallback and sign out.
    return Positioned.fill(
      child: Material(
        color: scheme.surface,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 60),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        SizedBox(height: box.maxHeight * 0.236),
                        // Mockup AppLock: the brand roundel | HJ lockup.
                        Semantics(
                          image: true,
                          label: t.appTitle,
                          child: const ExcludeSemantics(
                            child: _DealerLockup(
                              dealerHeight: 46,
                              dividerHeight: 34,
                              gap: 14,
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),
                        Text(
                          t.secLockTitle,
                          style: const TextStyle(
                            fontSize: TypeScale.display,
                            height: 1.35,
                            fontWeight: FontWeight.w700,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        if (label.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            t.secLockSubtitle(label),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: TypeScale.bodyLarge,
                              height: 1.65,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        const Spacer(),
                        Semantics(
                          button: true,
                          label: unlockLabel,
                          excludeSemantics: true,
                          child: Material(
                            color: scheme.primary,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: _unlock,
                              child: SizedBox(
                                width: 84,
                                height: 84,
                                child: IconTheme(
                                  data: IconThemeData(
                                    size: 40,
                                    color: scheme.onPrimary,
                                  ),
                                  child: Center(child: _method.glyph),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (label.isNotEmpty)
                          Text(
                            unlockLabel,
                            style: TextStyle(
                              fontSize: TypeScale.label,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        const SizedBox(height: 20),
                        // Fallback when Face ID fails: sign in again with
                        // the existing OTP flow (mobile prefilled).
                        // Mockup: both links 15px bold (OTP in the brand
                        // colour, sign out muted).
                        TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(44, 44),
                            textStyle: const TextStyle(
                              fontFamily: kAppFontFamily,
                              fontSize: TypeScale.bodyLarge,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onPressed: _otpFallback,
                          child: Text(t.secOtpFallback),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(44, 44),
                            foregroundColor: scheme.onSurfaceVariant,
                            textStyle: const TextStyle(
                              fontFamily: kAppFontFamily,
                              fontSize: TypeScale.bodyLarge,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onPressed: () {
                            sl<AppLockCubit>().releaseForSignOut();
                            sl<AuthBloc>().add(const AuthSignOutRequested());
                          },
                          child: Text(t.homeSignOut),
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

  /// «الدخول برمز التحقق»: drop the locked session and open the regular
  /// OTP sign-in with this user's mobile prefilled. The sign-in API and
  /// its payload are unchanged; a successful code signs the user back in.
  void _otpFallback() {
    final mobile = otpFallbackMobile(sl<AuthBloc>().state.user?.phone);
    sl<AppLockCubit>().releaseForSignOut();
    sl<AuthBloc>().add(const AuthSignOutRequested());
    // Let the sign-out redirect settle, then land on sign-in.
    Future<void>.delayed(const Duration(milliseconds: 50), () {
      sl<GoRouter>().go(
        mobile == null ? '/sign-in' : '/sign-in?mobile=$mobile',
      );
    });
  }
}

/// The 9-digit Saudi mobile (5XXXXXXXX) the sign-in screen prefills, or
/// null when [phone] is not one.
String? otpFallbackMobile(String? phone) {
  var d = (phone ?? '').replaceAll(RegExp(r'\D'), '');
  if (d.startsWith('966')) d = d.substring(3);
  if (d.startsWith('0')) d = d.substring(1);
  return RegExp(r'^5\d{8}$').hasMatch(d) ? d : null;
}

abstract final class _PostSignInSetup {
  static bool _running = false;

  static Future<void> run() async {
    if (_running) return;
    _running = true;
    try {
      // Let the home screen settle under the sheet.
      await Future<void>.delayed(const Duration(milliseconds: 700));
      final prefs = sl<AppPreferences>();

      // Owner: the Face ID / fingerprint lock stays OFF until the user turns
      // it on in Settings — no post-sign-in offer to enable it.

      if (!prefs.state.pushPrimerShown &&
          await PushService.permissionUndetermined()) {
        // One prompt at a time: the analytics consent card first (it sat
        // over this sheet's «ليس الآن»), then this sheet.
        await _consentAnswered();
        if (prefs.state.pushPrimerShown) return;
        final ctx = _context();
        if (ctx == null || !ctx.mounted) return;
        final yes = await _offer(
          ctx,
          icon: const Icon(Icons.notifications_active_outlined),
          title: (t) => t.pushPrimerTitle,
          body: (t) => t.pushPrimerBody,
          accept: (t) => t.pushPrimerAllow,
        );
        prefs.markPushPrimerShown();
        if (yes == true) await PushService.requestPermission();
      }
    } finally {
      _running = false;
    }
  }

  static BuildContext? _context() {
    try {
      return sl<GoRouter>().routerDelegate.navigatorKey.currentContext;
    } catch (_) {
      return null;
    }
  }

  /// Resolves once the analytics consent card is not on screen (answered,
  /// or never due), plus its exit animation.
  static Future<void> _consentAnswered() async {
    if (!sl.isRegistered<AnalyticsConsentCubit>()) return;
    final consent = sl<AnalyticsConsentCubit>();
    if (!consent.state.showCard) return;
    await consent.stream.firstWhere((s) => !s.showCard);
    await Future<void>.delayed(const Duration(milliseconds: 450));
  }

  static Future<bool?> _offer(
    BuildContext context, {
    required Widget icon,
    required String Function(AppLocalizations) title,
    required String Function(AppLocalizations) body,
    required String Function(AppLocalizations) accept,
  }) async {
    // The consent card stays hidden while this sheet is open (PromptGate).
    PromptGate.sheetOpen.value = true;
    try {
      return await _sheet(context, icon: icon, title: title, body: body, accept: accept);
    } finally {
      PromptGate.sheetOpen.value = false;
    }
  }

  static Future<bool?> _sheet(
    BuildContext context, {
    required Widget icon,
    required String Function(AppLocalizations) title,
    required String Function(AppLocalizations) body,
    required String Function(AppLocalizations) accept,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (context) {
        final t = AppLocalizations.of(context);
        final scheme = Theme.of(context).colorScheme;
        return SafeArea(
          // Clear of the bottom edge even where the system reports no inset
          // (iPhone Duo folded): the home-gesture zone ate taps on «ليس الآن».
          minimum: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Mockup FaceIdOffer / NotifPrimer: 64px brand icon, 22px
                // bold title, 15px muted body, 52px primary + a quiet
                // full-width «ليس الآن».
                IconTheme(
                  data: IconThemeData(size: 64, color: scheme.primary),
                  child: icon,
                ),
                const SizedBox(height: 16),
                Text(
                  title(t),
                  style: const TextStyle(
                    fontSize: TypeScale.display,
                    height: 1.35,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  body(t),
                  style: TextStyle(
                    fontSize: TypeScale.bodyLarge,
                    color: scheme.onSurfaceVariant,
                    height: 1.65,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      textStyle: const TextStyle(
                        fontFamily: kAppFontFamily,
                        fontSize: TypeScale.title,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(true),
                    child: Text(accept(t)),
                  ),
                ),
                const SizedBox(height: 4),
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    foregroundColor: scheme.onSurface,
                    textStyle: const TextStyle(
                      fontFamily: kAppFontFamily,
                      fontSize: TypeScale.title,
                    ),
                  ),
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(t.secPromptLater),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
