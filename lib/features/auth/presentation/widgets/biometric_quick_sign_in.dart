import '../../../../shared/layout/text_lines.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/platform/haptics.dart';
import '../../../../core/security/app_lock.dart';
import '../../../../core/security/biometric_sign_in.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../settings/bloc/locale_cubit.dart';
import '../../../settings/data/app_preferences.dart';
import '../../bloc/auth_bloc.dart';
import '../../../../core/design/tokens.dart';

/// Passkey-style «تسجيل الدخول باستخدام Face ID»: shown on sign-in only
/// when this phone has an account set up for Face ID / fingerprint sign-in
/// (Settings switch) and the device can still check it. One tap (or the
/// automatic prompt when the screen opens) signs straight in — no OTP.
final class BiometricQuickSignIn extends StatefulWidget {
  const BiometricQuickSignIn({super.key, this.autoPrompt = false});

  /// Ask right away when the screen opens (not after «use the code
  /// instead» from the lock screen, where Face ID just failed).
  final bool autoPrompt;

  @override
  State<BiometricQuickSignIn> createState() => _BiometricQuickSignInState();
}

final class _BiometricQuickSignInState extends State<BiometricQuickSignIn> {
  final _bio = sl<BiometricSignIn>();
  UnlockMethod _method = UnlockMethod.none;
  bool _ready = false;
  bool _busy = false;
  BiometricSignInError? _error;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  Future<void> _prepare() async {
    final results = await Future.wait<Object?>([
      _bio.load(),
      _bio.supported(),
      sl<AppLockCubit>().method(),
    ]);
    if (!mounted) return;
    final ready = results[0] != null && results[1] == true;
    setState(() {
      _method = results[2] as UnlockMethod;
      _ready = ready;
    });
    if (ready && widget.autoPrompt) {
      // After the first frame so the screen is up under the system sheet.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _signIn();
      });
    }
  }

  Future<void> _signIn() async {
    if (_busy) return;
    final t = AppLocalizations.of(context);
    final auth = context.read<AuthBloc>();
    setState(() {
      _busy = true;
      _error = null;
    });
    var signedIn = false;
    try {
      final (user, error) = await _bio.signIn(t.bioReason);
      if (!mounted) return;
      if (user != null) {
        signedIn = true;
        Haptics.success();
        // The switch was on for this account before signing out: keep it on.
        sl<AppPreferences>().setLockEnabled(true);
        auth.add(const AuthSessionRefreshed());
        return;
      }
      setState(() {
        // A cancelled prompt is not an error; it just stays one tap away.
        _error = error == BiometricSignInError.cancelled ? null : error;
        if (error == BiometricSignInError.revoked ||
            error == BiometricSignInError.notEnrolled) {
          _ready = false;
        }
      });
    } finally {
      // Signed in: the screen is leaving, keep the spinner until it does.
      if (mounted && !signedIn) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = context.watch<LocaleCubit>().state.languageCode;

    // Revoked on the server: say so once, then the regular sign-in.
    if (!_ready) {
      return _error == BiometricSignInError.revoked
          ? Padding(
              padding: EdgeInsets.only(bottom: context.rs(16)),
              child: Text(
                t.bioRevoked,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.label),
                  height: 1.5,
                  color: scheme.error,
                ),
              ),
            )
          : const SizedBox.shrink();
    }

    return ValueListenableBuilder<BiometricAccount?>(
      valueListenable: _bio.account,
      builder: (context, acc, _) {
        if (acc == null) return const SizedBox.shrink();
        final method = _method.label(t);
        final name = acc.name(lang);
        final phone = _maskPhone(acc.phone);
        final who = [if (name.isNotEmpty) name, ?phone].join(' · ');
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              button: true,
              label: t.bioSignInWith(method.isEmpty ? 'Face ID' : method),
              hint: who.isEmpty ? null : t.bioContinueAs(who),
              excludeSemantics: true,
              child: Material(
                color: scheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(color: scheme.primary.withValues(alpha: 0.4)),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: _busy ? null : _signIn,
                  child: Padding(
                    padding: EdgeInsets.all(context.rs(14)),
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: scheme.primary,
                            shape: BoxShape.circle,
                          ),
                          child: _busy
                              ? Padding(
                                  padding: const EdgeInsets.all(15),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                    color: scheme.onPrimary,
                                  ),
                                )
                              : IconTheme(
                                  data: IconThemeData(
                                    size: 28,
                                    color: scheme.onPrimary,
                                  ),
                                  child: Center(child: _method.glyph),
                                ),
                        ),
                        SizedBox(width: context.rs(14)),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t.bioSignInWith(
                                  method.isEmpty ? 'Face ID' : method,
                                ),
                                style: TextStyle(
                                  fontSize: context.rf(15.5),
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              if (who.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  t.bioContinueAs(who),
                                  maxLines: context.lines(1),
                                  overflow: context.clip,
                                  style: TextStyle(
                                    fontSize: context.rf(12.5),
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (_error == BiometricSignInError.network) ...[
              SizedBox(height: context.rs(8)),
              Text(
                t.authNetworkError,
                style: TextStyle(fontSize: context.rf(12.5), color: scheme.error),
              ),
            ],
            SizedBox(height: context.rs(18)),
            Row(
              children: [
                Expanded(child: Divider(color: scheme.outlineVariant)),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: context.rs(10)),
                  child: Text(
                    t.bioOrCode,
                    style: TextStyle(
                      fontSize: context.rf(12.5),
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Expanded(child: Divider(color: scheme.outlineVariant)),
              ],
            ),
            SizedBox(height: context.rs(18)),
          ],
        );
      },
    );
  }

  /// «•••• 261» — enough to recognise the account, never the number.
  static String? _maskPhone(String? phone) {
    final d = (phone ?? '').replaceAll(RegExp(r'\D'), '');
    if (d.length < 4) return null;
    return '\u2066•••• ${d.substring(d.length - 3)}\u2069';
  }
}
