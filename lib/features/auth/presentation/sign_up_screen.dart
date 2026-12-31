import '../../../core/design/data_colors.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/config/feature_flags.dart';
import '../../../core/di/injector.dart';
import '../../../core/utils/motion.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/app_dropdown.dart';
import '../../../shared/widgets/auth_text_field.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../bloc/sign_up_flow_cubit.dart';
import 'widgets/auth_bits.dart';
import 'widgets/auth_scaffold.dart';
import 'widgets/identity_why.dart';
import '../../../core/design/tokens.dart';
import '../../../core/utils/digits.dart';

/// Absher registration — the website's SignUpPanel on the reference layout:
/// dashboard-controlled banner + wave-topped surface panel.
///   Step 1 (ActionType 3): Language + Identity + Mobile + Birth date → OTP.
///   Step 2 (ActionType 2): Confirm the Absher OTP → account created.
final class SignUpScreen extends StatelessWidget {
  const SignUpScreen({super.key, this.prefillMobile, this.notFound = false});

  final String? prefillMobile;
  final bool notFound;

  @override
  Widget build(BuildContext context) {
    final uiLang = context.read<LocaleCubit>().state.languageCode;
    return BlocProvider(
      create: (_) =>
          SignUpFlowCubit(sl(), uiLang: uiLang, prefillMobile: prefillMobile),
      child: _SignUpView(notFound: notFound),
    );
  }
}

final class _SignUpView extends StatelessWidget {
  const _SignUpView({required this.notFound});

  final bool notFound;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return BlocListener<SignUpFlowCubit, SignUpFlowState>(
      listenWhen: (prev, next) =>
          prev.registeredMobile != next.registeredMobile,
      listener: (context, state) {
        if (state.registeredMobile != null) {
          // Website behavior: switch to sign-in with the registered mobile
          // prefilled + a success notice.
          context.go(
            '${Routes.signIn}?mobile=${state.registeredMobile}&notice=registered',
          );
        }
      },
      child: BlocBuilder<SignUpFlowCubit, SignUpFlowState>(
        builder: (context, state) {
          final cubit = context.read<SignUpFlowCubit>();
          final scheme = Theme.of(context).colorScheme;
          return AuthScaffold(
            placement: 'sign_up',
            barTitle: t.signUpBarTitle,
            showLogo: false,
            compactSubtitle: true,
            // Mockup SignUp: grey page, the CTA in a white sticky bar.
            formPage: state.step == SignUpStep.register,
            // Mockup SignUp: one form ("create your account in one step")
            // then the code. The backend's Absher contract is unchanged —
            // register (ActionType 3) sends the code, confirm (ActionType 2)
            // creates the account — so the code entry stays its own page.
            title: state.step == SignUpStep.register
                ? t.signUpOneStepTitle
                : t.signUpCodeTitle,
            onBack: () => context.go(Routes.signIn),
            subtitle: state.step == SignUpStep.register
                ? t.signUpOneStepSubtitle
                : t.absherOtpSent,
            // Mockup SignUp: «أرسل رمز التحقق» (+ Apple) pinned at the
            // bottom like the board's sticky bar.
            footer: state.step == SignUpStep.register
                ? _registerFooter(context, cubit, state, t)
                : null,
            child:
                Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (notFound) ...[
                          NoticeBanner(
                            text: t.authNotFoundNotice,
                            color: scheme.primary,
                          ),
                          SizedBox(height: context.rs(12)),
                        ],
                        ..._buildStep(context, cubit, state, t),
                        SizedBox(height: context.rs(24)),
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
                      curve: Curves.easeOutCubic,
                    ),
          );
        },
      ),
    );
  }

  Widget _registerFooter(
    BuildContext context,
    SignUpFlowCubit cubit,
    SignUpFlowState state,
    AppLocalizations t,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            textStyle: TextStyle(
              fontFamily: kAppFontFamily,
              fontSize: context.rf(TypeScale.title),
              fontWeight: FontWeight.w700,
            ),
          ),
          onPressed: state.busy ? null : cubit.register,
          child: state.busy
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.4),
                )
              : Text(t.signUpSendCode),
        ),
        if (FeatureFlags.signInWithApple) ...[
          SizedBox(height: context.rs(8)),
          AppleSignUpButton(label: t.signUpWithApple),
        ],
      ],
    );
  }

  List<Widget> _buildStep(
    BuildContext context,
    SignUpFlowCubit cubit,
    SignUpFlowState state,
    AppLocalizations t,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;

    // Prefer the SP's verbatim message (the website surfaces it as-is).
    String? errorText() {
      if (state.serverError != null &&
          state.serverError!.isNotEmpty &&
          state.serverError != 'network' &&
          state.serverError != 'absher_send_failed') {
        return state.serverError;
      }
      return switch (state.error) {
        SignUpError.invalidIdentity => t.absherInvalidIdentity,
        SignUpError.invalidMobile => t.absherInvalidMobile,
        SignUpError.invalidBirthdate => t.absherInvalidBirthdate,
        SignUpError.failed => t.absherFailed,
        SignUpError.invalidOtp => t.absherOtpInvalid,
        SignUpError.session => t.absherSessionExpired,
        null => null,
      };
    }

    Widget primaryButton({
      required VoidCallback onPressed,
      required String label,
    }) => FilledButton(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(44)),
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

    if (state.step == SignUpStep.register) {
      return [
        // Mockup «الاسم الكامل» — collected only when the register API
        // takes a name (flag off: hidden; the payload is unchanged).
        if (FeatureFlags.signUpFullName) ...[
          AuthTextField(
            label: t.signUpFullName,
            hint: t.signUpFullNameHint,
            controller: cubit.fullName,
            autofillHints: const [AutofillHints.name],
          ),
          SizedBox(height: context.rs(16)),
        ],
        // Mobile with the fixed +966 prefix, exactly like the website.
        // Mockup: a 13px bold field label.
        Text(
          t.absherMobile,
          style: TextStyle(
            fontSize: context.rf(TypeScale.label),
            height: 1.9,
            fontWeight: FontWeight.w700,
            color: muted,
          ),
        ),
        SizedBox(height: context.rs(6)),
        // Mockup: +966 inside the field, a hairline, then the number.
        Directionality(
          textDirection: TextDirection.ltr,
          child: TextField(
            autofillHints: const [AutofillHints.telephoneNumber],
            controller: cubit.mobile,
            keyboardType: TextInputType.number,
            inputFormatters: [
              const LatinDigitsFormatter(),
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(9),
            ],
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
        SizedBox(height: context.rs(16)),
        AuthTextField(
          label: t.signUpIdentityLabel,
          hint: t.signUpIdentityHint,
          controller: cubit.identity,
          keyboardType: TextInputType.number,
          textDirection: TextDirection.ltr,
        ),
        // Why the ID is needed + the privacy policy, at this very step.
        const IdentityWhy(),
        SizedBox(height: context.rs(8)),
        AuthTextField(
          label: t.absherBirthdate,
          hint: t.absherBirthdateHint,
          controller: cubit.birthdate,
          keyboardType: TextInputType.datetime,
          textDirection: TextDirection.ltr,
          textInputAction: TextInputAction.next,
        ),
        SizedBox(height: context.rs(16)),
        // Language — the Absher record language, like the website's select.
        AppDropdown<String>(
          label: t.absherLanguage,
          value: state.lang,
          items: [
            AppDropdownItem(value: 'ar', label: t.absherArabic),
            AppDropdownItem(value: 'en', label: t.absherEnglish),
          ],
          onChanged: (v) => cubit.setLang(v),
        ),
        SizedBox(height: context.rs(10)),
        if (error != null) ...[
          ErrorBanner(text: error),
          SizedBox(height: context.rs(10)),
        ],
        Text(
          t.signUpTerms,
          style: TextStyle(fontSize: context.rf(TypeScale.small), color: muted),
        ),
        // The buttons are pinned at the bottom (see [_registerFooter]).
      ];
    }

    // OTP step (the "code sent" note is the page subtitle).
    return [
      OtpField(
        controller: cubit.otp,
        // Board Otp: the active box rings in the brand colour.
        focusColor: scheme.primary,
        // Auto-verifies on the 4th digit; the field's success / wrong
        // choreography follows the EXISTING Absher confirm result.
        onVerify: (_) async {
          await cubit.confirm();
          return cubit.state.error == null;
        },
      ),
      SizedBox(height: context.rs(10)),
      if (error != null) ...[
        ErrorBanner(text: error),
        SizedBox(height: context.rs(10)),
      ],
      primaryButton(onPressed: cubit.confirm, label: t.absherConfirm),
      SizedBox(height: context.rs(6)),
      // Absher code validity countdown (display only — Absher has no
      // resend action in this flow).
      OtpTimerResend(
        validForLabel: (time) => t.otpValidFor(time),
        expiredLabel: t.otpExpired,
      ),
      TextButton(onPressed: cubit.back, child: Text(t.authBack)),
    ];
  }
}

/// Mockup «التسجيل باستخدام Apple»: a black 52px button. Behind
/// [FeatureFlags.signInWithApple]; wiring it needs the `sign_in_with_apple`
/// package, the Sign in with Apple entitlement and a backend endpoint that
/// exchanges the Apple identity token for a session (see
/// docs/integration/account_auth.md). Until then [onPressed] is null
/// and the button only renders when the flag is turned on for review.
final class AppleSignUpButton extends StatelessWidget {
  const AppleSignUpButton({super.key, required this.label, this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: DataColors.appleBlack,
        foregroundColor: DataColors.appleWhite,
        disabledBackgroundColor: DataColors.appleBlack,
        disabledForegroundColor: DataColors.appleWhite,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: Corners.control),
        textStyle: const TextStyle(
          fontFamily: kAppFontFamily,
          fontSize: TypeScale.title,
          fontWeight: FontWeight.w700,
        ),
      ),
      onPressed: onPressed,
      icon: const Icon(Icons.apple, size: 22, color: DataColors.appleWhite),
      label: Text(label, style: const TextStyle(color: DataColors.appleWhite)),
    );
  }
}
