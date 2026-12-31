import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../core/di/injector.dart';
import '../../../../core/security/biometric_sign_in.dart';
import '../../../../core/theme/theme_factory.dart' show kAppFontFamily;
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/back_header.dart';
import '../../../auth/bloc/auth_bloc.dart';
import '../../../home/presentation/widgets/home_bits.dart'
    show softCardDecoration;
import '../../../protection/presentation/widgets/top_down_car.dart'
    show protBrandInk;
import '../../bloc/profile_cubit.dart';
import '../../../../core/design/tokens.dart';

/// Mockup DeleteAccount («حذف الحساب») as a full page, opened from the
/// DeleteConfirm dialog: what happens to the account (three points), the
/// retention note, a consent checkbox, and a sticky «احذف حسابي نهائيًا»
/// (outlined in brand ink) over a plain «تراجع». The delete call is the
/// same `deleteAccount(guid)` as before; on success sign out → welcome.
///
/// The name is kept for the existing call sites.
void showDeleteAccountSheet(BuildContext context, ProfileCubit cubit) {
  Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute<void>(
      builder: (_) =>
          BlocProvider.value(value: cubit, child: const DeleteAccountPage()),
    ),
  );
}

/// The delete, then — only when the server confirmed it — Face ID /
/// fingerprint sign-in is forgotten on this phone (best effort: the server
/// drops its copy with the account). A failed delete keeps everything: the
/// account, its session and its biometric sign-in. True when deleted.
@visibleForTesting
Future<bool> deleteAccountThenRevoke({
  required Future<bool> Function() delete,
  required Future<void> Function() revokeBiometrics,
}) async {
  if (!await delete()) return false;
  try {
    await revokeBiometrics();
  } catch (_) {}
  return true;
}

final class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({
    super.key,
    this.initiallyAgreed = false,
    this.revokeBiometrics,
  });

  /// Pre-ticks the consent (tests / previews of the board's ticked state).
  final bool initiallyAgreed;

  /// Turns off Face ID / fingerprint sign-in on this phone. Defaults to
  /// [BiometricSignIn.disable]; tests pass a spy.
  final Future<void> Function()? revokeBiometrics;

  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

final class _DeleteAccountPageState extends State<DeleteAccountPage> {
  late bool _agreed = widget.initiallyAgreed;
  bool _busy = false;

  Future<void> _delete() async {
    final t = AppLocalizations.of(context);
    final cubit = context.read<ProfileCubit>();
    final guid = cubit.state.user?.guid;
    if (guid == null || !_agreed || _busy) return; // one tap = one delete

    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final router = GoRouter.of(context);
    final ok = await deleteAccountThenRevoke(
      delete: () => cubit.repo.deleteAccount(guid),
      revokeBiometrics:
          widget.revokeBiometrics ?? sl<BiometricSignIn>().disable,
    );
    if (!ok) {
      // Nothing was deleted: the account, its session and its Face ID
      // sign-in all stay exactly as they were.
      if (!mounted) return;
      setState(() => _busy = false);
      messenger.showSnackBar(SnackBar(content: Text(t.pfSaveFailed)));
      return;
    }
    // The account is gone: sign out even if the page was closed meanwhile.
    if (mounted) navigator.pop();
    sl<AuthBloc>().add(const AuthSignOutRequested());
    router.go(Routes.welcome);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final ink = protBrandInk(context);
    final muted = scheme.onSurfaceVariant;

    Widget point(String text) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Board: a 6px ink2 dot, 9px down, 12px gap.
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: muted, shape: BoxShape.circle),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(text, style: const TextStyle(fontSize: TypeScale.label, height: 1.5)),
        ),
      ],
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BackHeader(
              title: t.pfDeleteAccount,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                children: [
                  Semantics(
                    header: true,
                    container: true,
                    child: Text(
                      t.pfDelBeforeTitle,
                      style: const TextStyle(
                        fontSize: TypeScale.display,
                        height: 1.35,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: softCardDecoration(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        point(t.pfDelPoint1),
                        const SizedBox(height: 12),
                        point(t.pfDelPoint2),
                        const SizedBox(height: 12),
                        point(t.pfDelPoint3),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      t.pfDelRetention,
                      style: TextStyle(fontSize: TypeScale.small, height: 1.5, color: muted),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _ConsentCard(
                    label: t.pfDelConsent,
                    value: _agreed,
                    onChanged: _busy
                        ? null
                        : (v) => setState(() => _agreed = v),
                  ),
                ],
              ),
            ),
            // Board `.sticky`: translucent surface, hairline top border.
            DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.surface.withValues(alpha: 0.86),
                border: Border(top: BorderSide(color: scheme.outline)),
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  12 + MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        backgroundColor: scheme.surface,
                        foregroundColor: ink,
                        disabledForegroundColor: ink.withValues(alpha: 0.45),
                        side: BorderSide(
                          color: _agreed ? ink : ink.withValues(alpha: 0.38),
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: Corners.control,
                        ),
                        textStyle: const TextStyle(
                          fontFamily: kAppFontFamily,
                          fontSize: TypeScale.title,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed: (_agreed && !_busy) ? _delete : null,
                      child: _busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                              ),
                            )
                          : Text(t.pfDelForever),
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        foregroundColor: scheme.onSurface,
                        textStyle: const TextStyle(
                          fontFamily: kAppFontFamily,
                          fontSize: TypeScale.bodyLarge,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed: _busy
                          ? null
                          : () => Navigator.of(context).maybePop(),
                      child: Text(t.pfDelBack),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Board consent row: a card with a 24px rounded ink checkbox (surface
/// tick) and the 15px statement; the whole card toggles. Unticked shows an
/// outlined box, so the state never rests on colour alone.
final class _ConsentCard extends StatelessWidget {
  const _ConsentCard({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    void toggle() => onChanged?.call(!value);
    return Semantics(
      checked: value,
      enabled: onChanged != null,
      label: label,
      excludeSemantics: true,
      onTap: onChanged == null ? null : toggle,
      child: DecoratedBox(
        decoration: softCardDecoration(context),
        child: Material(
          color: Colors.transparent,
          borderRadius: Corners.card,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onChanged == null ? null : toggle,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: value ? ink : Colors.transparent,
                        borderRadius: BorderRadius.circular(6),
                        border: value
                            ? null
                            : Border.all(
                                color: scheme.onSurfaceVariant,
                                width: 1.5,
                              ),
                      ),
                      child: value
                          ? Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: scheme.surface,
                            )
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        label,
                        style: const TextStyle(fontSize: TypeScale.bodyLarge, height: 1.65),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
