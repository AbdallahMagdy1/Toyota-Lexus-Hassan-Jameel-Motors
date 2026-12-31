import 'package:flutter/foundation.dart' show kDebugMode;
import '../../../shared/layout/text_lines.dart';
import '../../../core/theme/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:hj_mobile/shared/widgets/action_pair.dart';
import '../../../core/utils/bidi.dart' show ltrRun;
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/di/injector.dart';
import '../../../core/utils/motion.dart';
import '../../../core/utils/phone_mask.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/auth_text_field.dart';
import 'package:flutter/services.dart';
import '../../settings/bloc/theme_cubit.dart';
import '../../onboarding/data/onboarding_repository.dart';
import '../../onboarding/domain/onboarding_slide.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/sign_in_flow_cubit.dart';
import 'widgets/auth_bits.dart';
import 'widgets/biometric_quick_sign_in.dart';
import 'widgets/auth_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/utils/digits.dart';

/// Sign-in — the website AuthPopup's state machine on the reference layout:
/// dashboard-controlled banner (image/video) + wave-topped surface panel.
final class SignInScreen extends StatelessWidget {
  const SignInScreen({super.key, this.prefillMobile, this.notice});

  final String? prefillMobile;
  final String? notice;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SignInFlowCubit(
        sl(),
        // Nine digits: fits the phone-only field (+966 shown apart) and
        // still detects as a phone number.
        prefillAccess: prefillMobile == null || prefillMobile!.isEmpty
            ? null
            : prefillMobile,
      ),
      // Face ID prompts on its own unless the user came from the lock
      // screen's «use the code instead» (prefilled mobile).
      child: _SignInView(
        notice: notice,
        autoBiometric: prefillMobile == null || prefillMobile!.isEmpty,
      ),
    );
  }
}

final class _SignInView extends StatelessWidget {
  const _SignInView({this.notice, this.autoBiometric = false});

  final String? notice;
  final bool autoBiometric;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = context.watch<ThemeCubit>().state;
    final scheme = Theme.of(context).colorScheme;
    final brandColor = scheme.primary;

    return BlocListener<SignInFlowCubit, SignInFlowState>(
      listenWhen: (prev, next) =>
          prev.signedIn != next.signedIn ||
          prev.goSignUpMobile != next.goSignUpMobile,
      listener: (context, state) {
        if (state.signedIn) {
          // Offer to save the password just used (Keychain / Google).
          if (state.step == SignInStep.password) {
            TextInput.finishAutofillContext();
          }
          // Visual grace period: let the OTP boxes finish morphing into the
          // ✓ pill before the auth refresh triggers the router redirect —
          // same event, same navigation, just deferred ~1s.
          final auth = context.read<AuthBloc>();
          final router = GoRouter.of(context);
          // Read the origin now: the 1s grace lets NavHistory move on.
          final landing = signInLanding(NavHistory.authOrigin);
          Future.delayed(const Duration(milliseconds: 1000), () async {
            auth.add(const AuthSessionRefreshed());
            // Never rely on the redirect alone: when the refresh emits no
            // new state (the Absher sign-up → OTP path), the router never
            // re-runs and the user stayed on /sign-in. Navigate once the
            // bloc is authenticated, if we are still on an auth page.
            // The refresh handler is synchronous: one event-loop turn
            // later the bloc state is settled.
            await Future<void>.delayed(Duration.zero);
            if (auth.state.status != AuthStatus.authenticated) return;
            final here = router.routerDelegate.currentConfiguration.uri.path;
            if (isAuthPage(here)) router.go(landing);
          });
        } else if (state.goSignUpMobile != null) {
          context.go(
            '${Routes.signUp}?mobile=${state.goSignUpMobile}&notFound=1',
          );
        }
      },
      child: BlocBuilder<SignInFlowCubit, SignInFlowState>(
        builder: (context, state) {
          final cubit = context.read<SignInFlowCubit>();
          return AuthScaffold(
            placement: 'sign_in',
            title: state.step == SignInStep.otp ? t.authOtpTitle : t.authSignIn,
            // Mockup: the wordmark only on the first SignIn step.
            showLogo: state.step != SignInStep.otp,
            // Mockup SignIn: a muted helper line under the title. The
            // backend accepts email OR phone (the mockup shows phone only),
            // so the copy names both.
            subtitle: switch (state.step) {
              SignInStep.input =>
                state.passwordMode
                    ? t.authSignInSubtitle
                    : t.authSignInPhoneSubtitle,
              SignInStep.password => t.authPasswordSubtitle,
              SignInStep.otp =>
                '${t.authOtpSentTo} ${ltrRun(formatMaskedPhone(state.maskedPhone))}',
            },
            onBack: state.step == SignInStep.input
                ? () => authBack(context)
                : cubit.back,
            footer: state.step == SignInStep.input
                ? _SignInFooter(busy: state.busy)
                : null,
            child:
                Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (notice == 'registered') ...[
                          NoticeBanner(
                            text: t.authRegisteredNotice,
                            color: brandColor,
                          ),
                          SizedBox(height: context.rs(14)),
                        ] else if (notice == 'expired') ...[
                          NoticeBanner(
                            text: t.authSessionExpired,
                            color: brandColor,
                          ),
                          SizedBox(height: context.rs(14)),
                        ] else if (notice == 'reset') ...[
                          NoticeBanner(
                            text: t.forgotDoneNotice,
                            color: brandColor,
                          ),
                          SizedBox(height: context.rs(14)),
                        ],
                        ..._step(context, state, t, theme.brandKey),
                      ],
                    )
                    .animate(key: ValueKey(state.step))
                    .fadeIn(
                      duration: context.reduceMotion ? 0.ms : 300.ms,
                      curve: Curves.easeOut,
                    )
                    .slideY(
                      begin: context.reduceMotion ? 0 : 0.03,
                      end: 0,
                      duration: context.reduceMotion ? 0.ms : 300.ms,
                    ),
          );
        },
      ),
    );
  }

  List<Widget> _step(
    BuildContext context,
    SignInFlowState state,
    AppLocalizations t,
    String brandKey,
  ) {
    final cubit = context.read<SignInFlowCubit>();
    final scheme = Theme.of(context).colorScheme;

    String? fieldError(String? key) => switch (key) {
      'required' => t.authRequiredField,
      'invalidEmail' => t.authInvalidEmail,
      'invalidPhone' => t.authInvalidPhone,
      _ => null,
    };
    String? errorText() => switch (state.error) {
      SignInError.invalidAccess => t.authInvalidAccess,
      SignInError.invalidCredentials => t.authInvalidCredentials,
      SignInError.invalidOtp => t.authOtpInvalid,
      SignInError.network => t.authNetworkError,
      null => null,
    };

    Widget primaryButton({
      required VoidCallback onPressed,
      required String label,
    }) => FilledButton(
      // Mockup `.btn`: 52px, 17px bold.
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        textStyle: TextStyle(
          fontFamily: kAppFontFamily,
          fontSize: context.rf(TypeScale.title),
          fontWeight: FontWeight.w700,
        ),
      ),
      onPressed: state.busy ? null : onPressed,
      child: state.busy
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4),
            )
          : Text(label),
    );

    final error = errorText();

    switch (state.step) {
      case SignInStep.input:
        final muted = scheme.onSurfaceVariant;
        // Mockup SignIn: «الدخول بكلمة المرور» (brand ink) at the start,
        // «نسيت كلمة المرور؟» (muted) at the end, both 14px links.
        Widget link(String label, Color color, VoidCallback onTap) =>
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                padding: EdgeInsets.zero,
                foregroundColor: color,
                textStyle: TextStyle(
                  fontFamily: kAppFontFamily,
                  fontSize: context.rf(TypeScale.body),
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: onTap,
              child: Text(label),
            );
        return [
          // Passkey-style: «الدخول باستخدام Face ID» for the account set up
          // on this phone (nothing when there is none).
          // Kept mounted (hidden) in password mode so switching back never
          // prompts again.
          Visibility(
            visible: !state.passwordMode,
            maintainState: true,
            child: BiometricQuickSignIn(autoPrompt: autoBiometric),
          ),
          if (state.passwordMode)
            AuthTextField(
              autofillHints: const [AutofillHints.username],
              label: t.authEmailOrPhone,
              hint: t.authEmailOrPhoneHint,
              controller: cubit.identifier,
              errorText: fieldError(
                state.error == SignInError.invalidAccess ? 'required' : null,
              ),
              keyboardType: TextInputType.emailAddress,
              prefixIcon: Icons.mail_outline_rounded,
              textDirection: TextDirection.ltr,
              textInputAction: TextInputAction.done,
            )
          else
            AuthPhoneField(
              label: t.absherMobile,
              controller: cubit.identifier,
              errorText: state.error == SignInError.invalidAccess
                  ? t.authInvalidPhone
                  : null,
              onSubmitted: state.busy ? null : cubit.continueFromInput,
            ),
          SizedBox(height: context.rs(20)),
          // Phone mode shows a bad number on the field itself.
          if (error != null &&
              (state.passwordMode ||
                  state.error != SignInError.invalidAccess)) ...[
            ErrorBanner(text: error),
            SizedBox(height: context.rs(10)),
          ],
          primaryButton(
            onPressed: cubit.continueFromInput,
            label: state.passwordMode ? t.authContinue : t.forgotSendCode,
          ),
          SizedBox(height: context.rs(8)),
          // Two link buttons: side by side when both fit on one line,
          // stacked otherwise (2× text on 320 wrapped each to two lines;
          // buttons never wrap).
          ActionPair(
            primaryStart: true,
            primary: link(
              state.passwordMode
                  ? t.authSignInWithCode
                  : t.authSignInWithPassword,
              AppPalette.of(context).link,
              () => cubit.setPasswordMode(!state.passwordMode),
            ),
            secondary: link(
              t.authForgotPassword,
              muted,
              () => context.go(Routes.forgot),
            ),
            primaryLabel: state.passwordMode
                ? t.authSignInWithCode
                : t.authSignInWithPassword,
            secondaryLabel: t.authForgotPassword,
            labelStyle: TextStyle(
              fontSize: context.rf(TypeScale.body),
              fontWeight: FontWeight.w700,
            ),
            hPadding: 0,
          ),
        ];

      case SignInStep.password:
        return [
          // Mockup SignInPassword: who is signing in, with «تغيير».
          Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: Corners.card,
              boxShadow: [
                BoxShadow(
                  color: AppPalette.of(context).shadow,
                  blurRadius: 16,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Icon(
                  Icons.person_outline_rounded,
                  size: 22,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.authSigningInAs,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      // Board: an LTR value aligned to the reading start.
                      SizedBox(
                        width: double.infinity,
                        // An e-mail breaks only after «@» or «.» (2× text).
                        child: EmailText(
                        cubit.identifier.text,
                        // SignInPassword board: the e-mail / phone reads
                        // as an LTR line from the left edge.
                        textAlign: TextAlign.left,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.label),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    foregroundColor: scheme.onSurface,
                    textStyle: TextStyle(
                      fontFamily: kAppFontFamily,
                      fontSize: context.rf(TypeScale.body),
                    ),
                  ),
                  onPressed: cubit.back,
                  child: Text(t.authChange),
                ),
              ],
            ),
          ),
          SizedBox(height: context.rs(18)),
          // Keychain / Google Password Manager: the account (hidden) and the
          // password in one autofill group, saved on a successful sign-in.
          SignInPasswordAutofill(
            username: state.access,
            builder: (obscure, eye) => AuthTextField(
            autofillHints: const [AutofillHints.password],
            label: t.authPassword,
            hint: '••••••••',
            // SignInPassword board: the password step opens focused.
            autofocus: true,
            controller: cubit.password,
            obscure: obscure,
            suffix: eye,
            // SignInPasswordError: the field turns red with the banner.
            invalid: error != null,
            textInputAction: TextInputAction.done,
            prefixIcon: Icons.lock_outline_rounded,
            textDirection: TextDirection.ltr,
            trailingLabel: Semantics(
              button: true,
              child: InkWell(
                onTap: () => context.go(Routes.forgot),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Align(
                    widthFactor: 1,
                    child: Text(
                      t.authForgotPassword,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.label),
                        fontWeight: FontWeight.w700,
                        color: AppPalette.of(context).link,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          ),
          if (error != null) ...[
            SizedBox(height: context.rs(12)),
            ErrorBanner(text: error, icon: Icons.lock_outline_rounded),
          ],
          SizedBox(height: context.rs(20)),
          primaryButton(onPressed: cubit.submitPassword, label: t.authSignIn),
          SizedBox(height: context.rs(4)),
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              foregroundColor: scheme.onSurface,
              textStyle: TextStyle(
                fontFamily: kAppFontFamily,
                fontSize: context.rf(TypeScale.title),
              ),
            ),
            onPressed: cubit.back,
            child: Text(t.authBack),
          ),
        ];

      case SignInStep.otp:
        return [
          // Dashboard-controlled OTP slide (placement 'otp').
          FutureBuilder<List<OnboardingSlide>>(
            future: sl<OnboardingRepository>().fetch(
              sl<ThemeCubit>().state.brandKey,
              placement: 'otp',
            ),
            builder: (context, snap) => OtpSlidePanel(
              slides: snap.data ?? const [],
              lang: sl<LocaleCubit>().state.languageCode,
              brandKey: sl<ThemeCubit>().state.brandKey,
            ),
          ),
          OtpField(
            controller: cubit.otp,
            // Board Otp: the active box rings in the brand colour.
            focusColor: scheme.primary,
            // The field auto-verifies when the last digit lands and plays
            // its calm success / wrong states off this bool; the router
            // redirect follows the signed-in state as before.
            onVerify: (_) async {
              await cubit.submitOtp();
              return cubit.state.signedIn;
            },
          ),
          if (kDebugMode && state.devOtp != null) ...[
            SizedBox(height: context.rs(6)),
            Text(
              t.authDevOtpHint(state.devOtp!),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: context.rf(TypeScale.caption),
              ),
            ),
          ],
          SizedBox(height: context.rs(10)),
          // Board Otp_Wrong: the message sits inline under the boxes in
          // the error ink (no boxed banner), announced as an alert.
          if (error != null) ...[
            Semantics(
              liveRegion: true,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: IconSizes.s,
                    color: scheme.error,
                  ),
                  SizedBox(width: context.rs(6)),
                  Flexible(
                    child: Text(
                      state.error == SignInError.invalidOtp
                          ? t.otpWrongRetry
                          : error,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: scheme.error,
                        fontSize: context.rf(TypeScale.label),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: context.rs(10)),
          ],
          // Mockup Otp: countdown/resend and "change number" sit between
          // the code boxes and the verify button.
          OtpTimerResend(
            validForLabel: (time) => t.otpValidFor(time),
            expiredLabel: t.otpExpired,
            onResend: cubit.resendOtp,
            resendLabel: t.authOtpResend,
            // Mockup Otp: resend cooldown line.
            resendInLabel: (time) => t.authOtpResendIn(time),
            busy: state.busy,
          ),
          SizedBox(height: context.rs(6)),
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(44, 44),
              foregroundColor: scheme.onSurfaceVariant,
              // Board Otp: «تغيير رقم الجوال» 14px regular in --ink2.
              textStyle: TextStyle(
                fontFamily: kAppFontFamily,
                fontSize: context.rf(TypeScale.body),
                fontWeight: FontWeight.w400,
              ),
            ),
            onPressed: state.busy ? null : cubit.back,
            child: Text(t.authOtpChangeNumber),
          ),
          // Board Otp: no verify button — OtpField submits by itself when
          // the last digit lands (typed, pasted or autofilled).
        ];
    }
  }
}

/// Bottom of the SignIn board: "No account?", an outlined "Create account"
/// and a plain "Browse as guest" text action.
final class _SignInFooter extends StatelessWidget {
  const _SignInFooter({required this.busy});

  final bool busy;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.authNoAccount,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: scheme.onSurfaceVariant,
            // Mockup `.t-body`: 15px.
            fontSize: context.rf(TypeScale.bodyLarge),
          ),
        ),
        SizedBox(height: context.rs(8)),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            // Mockup `.btn.btn-s`: 52px, 17px bold, 1px line border.
            minimumSize: const Size.fromHeight(52),
            side: BorderSide(color: scheme.outlineVariant),
            foregroundColor: scheme.onSurface,
            textStyle: TextStyle(
              fontFamily: kAppFontFamily,
              fontSize: context.rf(TypeScale.title),
              fontWeight: FontWeight.w700,
            ),
          ),
          onPressed: () => context.go(Routes.signUp),
          child: Text(t.authCreateAccountCta),
        ),
        SizedBox(height: context.rs(4)),
        TextButton(
          style: TextButton.styleFrom(
            // Mockup: a plain 52px `.btn`, 17px regular.
            minimumSize: const Size.fromHeight(52),
            foregroundColor: scheme.onSurface,
            textStyle: TextStyle(
              fontFamily: kAppFontFamily,
              fontSize: context.rf(TypeScale.title),
              fontWeight: FontWeight.w400,
            ),
          ),
          onPressed: busy
              ? null
              : () {
                  // Enter as guest — the redirect only bounces
                  // AUTHENTICATED users off auth pages, so guests must
                  // navigate home themselves.
                  context.read<AuthBloc>().add(const AuthGuestRequested());
                  context.go(Routes.home);
                },
          child: Text(t.authBrowseAsGuest),
        ),
      ],
    );
  }
}

/// Mockup SignIn phone field: «رقم الجوال» label, then one 52px input with
/// a muted «+966» segment and a hairline before the LTR number.
/// Also ForgotPassword's field (same board field).
final class AuthPhoneField extends StatelessWidget {
  const AuthPhoneField({
    super.key,
    required this.label,
    required this.controller,
    this.errorText,
    this.onSubmitted,
    this.autofocus = false,
  });

  final String label;
  final TextEditingController controller;
  final String? errorText;
  final VoidCallback? onSubmitted;

  /// ForgotPassword board: the phone field opens focused.
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: context.rf(TypeScale.label),
            height: 1.9,
            fontWeight: FontWeight.w700,
            color: muted,
          ),
        ),
        const SizedBox(height: 6),
        Directionality(
          textDirection: TextDirection.ltr,
          child: TextField(
            controller: controller,
            autofocus: autofocus,
            autofillHints: const [AutofillHints.telephoneNumber],
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            onSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
            inputFormatters: [
              const LatinDigitsFormatter(),
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            style: TextStyle(fontSize: context.rf(TypeScale.title)),
            decoration: InputDecoration(
              // The number pattern shrinks to fit beside «+966» (2× text
              // on 320 showed «5X XXX XX…»); it never wraps or ends in «…».
              hint: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  '5X XXX XXXX',
                  maxLines: 1,
                  softWrap: false,
                  textDirection: TextDirection.ltr,
                  style: Theme.of(context).inputDecorationTheme.hintStyle,
                ),
              ),
              error: errorText == null ? null : const SizedBox.shrink(),
              constraints: const BoxConstraints(minHeight: 52),
              enabledBorder: authLineStrongBorder(context),
              prefixIcon: Padding(
                padding: const EdgeInsetsDirectional.only(start: 14, end: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '+966',
                      style: TextStyle(color: muted, fontSize: context.rf(TypeScale.title)),
                    ),
                    const SizedBox(width: 10),
                    Container(width: 1, height: 24, color: scheme.outline),
                  ],
                ),
              ),
              prefixIconConstraints: const BoxConstraints(minHeight: 44),
            ),
          ),
        ),
        if (errorText != null)
          Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.error_outline_rounded,
                      size: IconSizes.s,
                      color: authErrInk(context),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      errorText!,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.label),
                        height: 1.45,
                        fontWeight: FontWeight.w700,
                        color: authErrInk(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// The password step's autofill scope: a hidden username field carrying
/// the account being signed in (so iOS / Android save the pair, not a bare
/// password), and the show / hide eye for the password field it builds.
final class SignInPasswordAutofill extends StatefulWidget {
  const SignInPasswordAutofill({
    super.key,
    required this.username,
    required this.builder,
  });

  final String username;

  /// Builds the password field with its obscure flag and eye button.
  final Widget Function(bool obscure, Widget eye) builder;

  @override
  State<SignInPasswordAutofill> createState() => _SignInPasswordAutofillState();
}

final class _SignInPasswordAutofillState extends State<SignInPasswordAutofill> {
  late final _user = TextEditingController(text: widget.username);
  bool _shown = false;

  @override
  void didUpdateWidget(SignInPasswordAutofill old) {
    super.didUpdateWidget(old);
    if (old.username != widget.username) _user.text = widget.username;
  }

  @override
  void dispose() {
    _user.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final eye = IconButton(
      tooltip: _shown ? t.a11yHidePassword : t.a11yShowPassword,
      style: IconButton.styleFrom(
        minimumSize: const Size(TapTarget.min, TapTarget.min),
      ),
      onPressed: () => setState(() => _shown = !_shown),
      icon: Icon(
        _shown ? Icons.visibility_off_outlined : Icons.visibility_outlined,
        size: IconSizes.m,
      ),
    );
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Not shown, not focusable, not read out: only the autofill
          // service sees it.
          ExcludeSemantics(
            child: Offstage(
              child: TextField(
                controller: _user,
                autofillHints: const [AutofillHints.username],
                enableInteractiveSelection: false,
                canRequestFocus: false,
              ),
            ),
          ),
          widget.builder(!_shown, eye),
        ],
      ),
    );
  }
}
