import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import '../../../core/utils/bidi.dart' show ltrRun;
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/di/injector.dart';
import '../../../core/utils/phone_mask.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/auth_text_field.dart';
import '../../../core/utils/motion.dart';
import '../../settings/bloc/theme_cubit.dart';
import '../bloc/forgot_flow_cubit.dart';
import 'sign_in_screen.dart' show AuthPhoneField;
import 'widgets/auth_bits.dart';
import 'widgets/auth_scaffold.dart';
import '../../../core/design/tokens.dart';

/// Forgot password — the website's ForgotPanel: phone → OTP → new password.
final class ForgotPasswordScreen extends StatelessWidget {
  const ForgotPasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ForgotFlowCubit(sl()),
      child: const _ForgotView(),
    );
  }
}

final class _ForgotView extends StatelessWidget {
  const _ForgotView();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = context.watch<ThemeCubit>().state;
    final brandColor = theme.brand.colorFor(Theme.of(context).brightness);

    return BlocListener<ForgotFlowCubit, ForgotFlowState>(
      listenWhen: (prev, next) => prev.done != next.done,
      listener: (context, state) {
        if (state.done) context.go('${Routes.signIn}?notice=reset');
      },
      // Mockup ForgotPassword: the shared auth layout with the
      // «استعادة الدخول» bar title; no logo, no step bar.
      child: BlocBuilder<ForgotFlowCubit, ForgotFlowState>(
        builder: (context, state) {
          final cubit = context.read<ForgotFlowCubit>();
          return AuthScaffold(
            placement: 'forgot',
            barTitle: t.forgotBarTitle,
            showLogo: false,
            onBack: () => context.go(Routes.signIn),
            title: switch (state.step) {
              ForgotStep.phone => t.forgotPhoneTitle,
              ForgotStep.otp => t.authOtpTitle,
              ForgotStep.password => t.forgotNewTitle,
            },
            subtitle: switch (state.step) {
              ForgotStep.phone => t.forgotSubtitle,
              ForgotStep.otp =>
                '${t.authOtpSentTo} ${ltrRun(formatMaskedPhone(state.maskedPhone))}',
              ForgotStep.password => t.forgotNewSubtitle(6),
            },
            compactSubtitle: state.step == ForgotStep.phone,
            // Mockup ForgotPassword: grey page, «أرسل الرمز» in a white
            // sticky bar.
            formPage: state.step == ForgotStep.phone,
            footer: state.step == ForgotStep.phone
                ? _brandButton(
                    context,
                    busy: state.busy,
                    brandColor: brandColor,
                    onBrand: theme.brand.foregroundFor(
                      Theme.of(context).brightness,
                    ),
                    onPressed: cubit.sendOtp,
                    label: t.forgotSendCode,
                  )
                : null,
            // Mockup ForgotNewPassword: «الخطوة 3 من 3» above the title.
            header: state.step == ForgotStep.password
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      StepProgress(
                        step: 3,
                        total: 3,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        t.forgotStepOf(3, 3, t.forgotNewPassword),
                        style: TextStyle(
                          fontSize: TypeScale.small,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 22),
                    ],
                  )
                : null,
            child:
                Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ..._buildStep(
                          context,
                          cubit,
                          state,
                          t,
                          theme,
                          brandColor,
                        ),
                      ],
                    )
                    .animate(key: ValueKey(state.step))
                    .fadeIn(
                      duration: context.reduceMotion ? 0.ms : 300.ms,
                      curve: Curves.easeOut,
                    ),
          );
        },
      ),
    );
  }

  /// The 52px brand CTA (spinner while busy).
  static Widget _brandButton(
    BuildContext context, {
    required bool busy,
    required Color brandColor,
    required Color onBrand,
    required VoidCallback onPressed,
    required String label,
  }) => FilledButton(
    style: FilledButton.styleFrom(
      backgroundColor: brandColor,
      foregroundColor: onBrand,
      minimumSize: const Size.fromHeight(52),
      textStyle: const TextStyle(
        fontFamily: kAppFontFamily,
        fontSize: TypeScale.title,
        fontWeight: FontWeight.w700,
      ),
    ),
    onPressed: busy ? null : onPressed,
    child: busy
        ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: Theme.of(context).colorScheme.onPrimary,
            ),
          )
        : Text(label),
  );

  List<Widget> _buildStep(
    BuildContext context,
    ForgotFlowCubit cubit,
    ForgotFlowState state,
    AppLocalizations t,
    dynamic theme,
    Color brandColor,
  ) {
    final onBrand =
        theme.brand.foregroundFor(Theme.of(context).brightness) as Color;

    String? errorText() => switch (state.error) {
      ForgotError.invalidPhone => t.authInvalidPhone,
      ForgotError.otpSendFailed => t.forgotSendFailed,
      ForgotError.invalidOtp => t.authOtpInvalid,
      ForgotError.passwordTooShort => t.authPasswordTooShort,
      ForgotError.mismatch => t.authPasswordsDontMatch,
      ForgotError.failed => t.forgotFailed,
      null => null,
    };

    Widget primaryButton({
      required VoidCallback onPressed,
      required String label,
    }) => _brandButton(
      context,
      busy: state.busy,
      brandColor: brandColor,
      onBrand: onBrand,
      onPressed: onPressed,
      label: label,
    );

    final error = errorText();

    switch (state.step) {
      case ForgotStep.phone:
        // Mockup ForgotPassword: the SignIn phone field (+966 segment,
        // «5X XXX XXXX»); 9 or 10 digits normalise the same way, so the
        // request is unchanged. The CTA sits in the sticky footer.
        final invalidPhone = state.error == ForgotError.invalidPhone;
        return [
          AuthPhoneField(
            label: t.forgotPhone,
            controller: cubit.phone,
            autofocus: true,
            errorText: invalidPhone ? error : null,
            onSubmitted: cubit.sendOtp,
          ),
          if (error != null && !invalidPhone) ...[
            const SizedBox(height: 12),
            ErrorBanner(text: error),
          ],
        ];

      case ForgotStep.otp:
        return [
          OtpField(
            controller: cubit.otp,
            // Board Otp: the active box rings in the brand colour.
            focusColor: Theme.of(context).colorScheme.primary,
            // Advances to the new-password step; the server validates the
            // code together with the new password, exactly as before.
            onVerify: (_) async {
              cubit.submitOtp();
              return cubit.state.error != ForgotError.invalidOtp;
            },
          ),
          if (kDebugMode && state.devOtp != null) ...[
            const SizedBox(height: 8),
            Text(
              t.authDevOtpHint(state.devOtp!),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 11.5,
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (error != null) ...[
            ErrorBanner(text: error),
            const SizedBox(height: 12),
          ],
          primaryButton(onPressed: cubit.submitOtp, label: t.authContinue),
          const SizedBox(height: 6),
          // Code-validity countdown; resend re-uses the existing sendOtp.
          OtpTimerResend(
            validForLabel: (time) => t.otpValidFor(time),
            expiredLabel: t.otpExpired,
            onResend: cubit.sendOtp,
            resendLabel: t.authOtpResend,
            busy: state.busy,
          ),
        ];

      case ForgotStep.password:
        // Mockup ForgotNewPassword(+Short/+Error): the problem shows under
        // the field it belongs to; anything else in the banner.
        final shortErr = state.error == ForgotError.passwordTooShort;
        final mismatch = state.error == ForgotError.mismatch;
        return [
          AuthTextField(
            autofillHints: const [AutofillHints.newPassword],
            label: t.forgotNewPassword,
            // Board ForgotNewPasswordShort: an empty field stays blank —
            // placeholder dots read like an entered password.
            controller: cubit.password,
            obscure: true,
            errorText: shortErr ? t.authPasswordTooShort : null,
            prefixIcon: Icons.lock_outline_rounded,
            textDirection: TextDirection.ltr,
          ),
          const SizedBox(height: 16),
          AuthTextField(
            autofillHints: const [AutofillHints.newPassword],
            label: t.forgotConfirmPassword,
            controller: cubit.confirm,
            obscure: true,
            errorText: mismatch ? t.authPasswordsDontMatch : null,
            prefixIcon: Icons.lock_outline_rounded,
            textDirection: TextDirection.ltr,
            textInputAction: TextInputAction.done,
          ),
          if (error != null && !shortErr && !mismatch) ...[
            const SizedBox(height: 12),
            ErrorBanner(text: error),
          ],
          const SizedBox(height: 24),
          primaryButton(onPressed: cubit.savePassword, label: t.forgotSave),
          const SizedBox(height: 4),
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
              textStyle: const TextStyle(
                fontFamily: kAppFontFamily,
                fontSize: TypeScale.title,
              ),
            ),
            onPressed: () => context.go(Routes.signIn),
            child: Text(t.authBack),
          ),
        ];
    }
  }
}
