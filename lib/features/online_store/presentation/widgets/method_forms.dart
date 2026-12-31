import 'dart:async' show unawaited;

import '../../../../shared/widgets/board_checkbox.dart';
import '../../../../shared/widgets/segment_style.dart';
import '../../../../shared/widgets/field_focus.dart';
import '../car_sheet.dart' show TermsText;
import '../../domain/national_id_mask.dart';
import '../../../../shared/layout/text_lines.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/motion.dart';
import '../../../../core/analytics/funnel_events.dart';
import 'package:flutter/material.dart';
import '../../../../core/utils/bidi.dart'
    show BidiText, bidiValue, formatSaudiPhone, isLatinValue;
import '../../../../shared/widgets/form_draft_scope.dart';
import '../../../../shared/layout/fold_layout.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../car_sheet.dart' show openCarSheet;
import '../../../../core/config/feature_flags.dart';
import '../../../../core/di/injector.dart';
import '../../../../core/network/api_client.dart';
import '../../data/online_store_repository.dart';
import '../../../../core/storage/local_store.dart';
import '../../../../shared/navigation/sheet_routes.dart'
    show SheetCloseButton, SheetHandle, showAppModalSheet;
import '../../../../core/utils/responsive.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/app_dropdown.dart';
import '../../../../shared/widgets/auth_text_field.dart' show authErrInk;
import '../../../../shared/widgets/ltr_input.dart' show ltrValueAlign;
import '../../../auth/bloc/auth_bloc.dart';
import '../../../finance/presentation/finance_lead_sheet.dart'
    show AbsherAutofillButton;
import '../../../home/domain/home_models.dart';
import '../../../home/presentation/widgets/home_bits.dart';
import '../../../settings/bloc/locale_cubit.dart';
import '../../bloc/car_sheet_cubit.dart';
import '../../bloc/method_form_cubits.dart';
import '../../domain/online_store_models.dart';
import '../purchase_complete_screen.dart';
import 'bank_cards.dart';
import 'buy_parts.dart';
import 'order_summary_card.dart';
import '../../../../shared/motion/check_draw.dart';
import '../../../../shared/payments/pay_models.dart';
import '../../../../shared/payments/pay_widgets.dart';
import '../../../../shared/payments/payment_callbacks.dart';
import 'masked_id_input.dart';
import 'pending_pay_banner.dart';
import '../../../../shared/widgets/copyable_value.dart';
import '../../../../core/design/tokens.dart';
import '../../../../shared/data/lowest_monthly.dart' show FinanceCarKey;
import '../../../../shared/widgets/price_pair.dart' show InstalmentPrompt;
import '../../../../core/utils/digits.dart';
import '../../../../shared/remote/sensitive_flow.dart';

/* ───────────────────────── Method picker card ───────────────────────── */

final class MethodCard extends StatelessWidget {
  const MethodCard({
    super.key,
    required this.method,
    required this.selected,
    required this.title,
    required this.price,
    required this.bullets,
    required this.onTap,
    this.badge,
    this.authBadge,
  });

  final PurchaseMethod method;
  final bool selected;
  final String title;
  final Widget price;
  final List<String> bullets;
  final VoidCallback onTap;
  final String? badge;
  final String? authBadge;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final motion = context.motion(const Duration(milliseconds: 180));
    // CarHowToBuy board: white card, 2px brand outline when chosen; a
    // filled brand radio with a check (shape + colour, not colour alone);
    // title, then the badges on one row; price at the end; bullets aligned
    // under the title.
    return Padding(
      padding: EdgeInsets.only(bottom: context.rs(12)),
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: selected,
        button: true,
        child: Material(
          color: scheme.surface,
          borderRadius: Corners.card,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: AnimatedContainer(
              duration: motion,
              padding: EdgeInsets.all(context.rs(16)),
              decoration: BoxDecoration(
                borderRadius: Corners.card,
                border: Border.all(
                  color: selected ? scheme.primary : Colors.transparent,
                  width: 2,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedContainer(
                    duration: motion,
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected ? scheme.primary : Colors.transparent,
                      border: Border.all(
                        color: selected
                            ? scheme.primary
                            : buyLineStrong(scheme),
                        width: 1.5,
                      ),
                    ),
                    child: selected
                        ? Icon(Icons.check_rounded,
                            size: IconSizes.s, color: scheme.onPrimary)
                        : null,
                  ),
                  SizedBox(width: context.rs(12)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: TextStyle(
                                        fontSize: context.rf(TypeScale.subtitle),
                                        fontWeight: FontWeight.w700),
                                  ),
                                  if (badge != null || authBadge != null) ...[
                                    SizedBox(height: context.rs(6)),
                                    Wrap(
                                      spacing: context.rs(6),
                                      runSpacing: context.rs(4),
                                      children: [
                                        if (badge != null)
                                          _Chip(
                                              text: badge!,
                                              color: scheme.onSurface,
                                              filled: true),
                                        if (authBadge != null)
                                          _Chip(
                                              text: authBadge!,
                                              color: scheme.onSurface),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            SizedBox(width: context.rs(8)),
                            DefaultTextStyle.merge(
                              style: TextStyle(
                                fontSize: context.rf(11.5),
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurface,
                              ),
                              child: price,
                            ),
                          ],
                        ),
                        SizedBox(height: context.rs(10)),
                        for (final b in bullets)
                          Padding(
                            padding: EdgeInsets.only(bottom: context.rs(6)),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Icon(Icons.check_rounded,
                                      size: IconSizes.s,
                                      color: scheme.onSurfaceVariant),
                                ),
                                SizedBox(width: context.rs(8)),
                                Expanded(
                                  child: Text(
                                    b,
                                    style: TextStyle(
                                      fontSize: context.rf(TypeScale.label),
                                      height: 1.5,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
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

final class _Chip extends StatelessWidget {
  const _Chip({required this.text, required this.color, this.filled = false});

  final String text;
  final Color color;

  /// Ink-filled pill (the "best choice" badge) vs the soft tinted one.
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: filled ? color : color.withValues(alpha: 0.08),
        borderRadius: Corners.pill,
      ),
      child: Text(
        text,
        style: TextStyle(
            fontSize: context.rf(10.5),
            fontWeight: FontWeight.w700,
            color: filled ? scheme.surface : color),
      ),
    );
  }
}

/* ───────────────────────── Form page dispatcher ───────────────────────── */

final class MethodFormPage extends StatelessWidget {
  const MethodFormPage({super.key, required this.vehicle});

  final OnlineVehicle vehicle;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final sheet = context.watch<CarSheetCubit>();
    final state = sheet.state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final auth = context.watch<AuthBloc>().state;

    final title = switch (state.method) {
      PurchaseMethod.reserve => t.csReserveTitle,
      PurchaseMethod.finance => t.methodFinanceTitle,
      PurchaseMethod.contact => t.csNextCallback,
    };

    // Quick reservation requires sign-in — the website's SignInPrompt gate.
    // FeatureFlags.guestReservation: guests reserve with the Absher form.
    if (state.method == PurchaseMethod.reserve &&
        auth.user == null &&
        !FeatureFlags.guestReservation) {
      return _SignInGate(title: t.methodReserveTitle, vehicle: vehicle);
    }

    final body = switch (state.method) {
      PurchaseMethod.contact => BlocProvider(
          create: (_) => ContactFormCubit(sl(), vehicle, state.formSettings,
              lang: lang, user: auth.user, color: state.color),
          child: _LateSettingsSync(
            form: (c) => c.read<ContactFormCubit>(),
            child: const ContactForm(),
          ),
        ),
      PurchaseMethod.reserve => _LateSettingsSync(
          form: (c) => c.read<ReserveFormCubit>(),
          child: const ReserveForm(),
        ),
      PurchaseMethod.finance => BlocProvider(
          create: (_) => FinanceFormCubit(sl(), vehicle, state.formSettings,
              lang: lang,
              user: auth.user,
              color: state.color,
              initialBankId: state.selectedBankId),
          child: _LateSettingsSync(
            form: (c) => c.read<FinanceFormCubit>(),
            child: FinanceForm(banks: state.banks),
          ),
        ),
    };

    final carCard = SheetCarCard(vehicle: vehicle, color: state.color);

    Widget page(String title, VoidCallback onBack, {int? step}) => Column(
      children: [
        _FormHeader(title: title, onBack: onBack),
        if (step != null)
          WizardStepper(
            step: step,
            label: step == 3 ? t.wzStepPay : t.wzStepDetails,
          ),
        // Wide sheets (iPad / unfolded): a readable form column.
        Expanded(
          child: Center(
            child: ConstrainedBox(
              // Unfolded fold: the form uses the full width.
              constraints: BoxConstraints(
                maxWidth: isFoldOpen(context) ? double.infinity : 640,
              ),
              child: Column(children: [
                if (state.method != PurchaseMethod.finance) carCard,
                Expanded(child: body),
              ]),
            ),
          ),
        ),
      ],
    );

    if (state.method != PurchaseMethod.reserve) {
      return page(title, sheet.backToMethods);
    }
    // BuyReserve → BuyDeposit: the reserve cubit sits above the header so
    // the header follows the step (title + back returns to the details).
    return BlocProvider(
      create: (_) => ReserveFormCubit(sl(), vehicle, state.formSettings,
          lang: lang,
          downPayment: sheet.downPayment,
          sn: state.detail?.sn,
          // Live: the stock detail (with the VIN) may land after this opens.
          snOf: () => sheet.state.detail?.sn,
          user: auth.user,
          color: state.color,
          // The terms (step 2) gate every payment path in the cubit.
          termsAccepted: () => sheet.state.accepted),
      child: Builder(
        builder: (context) {
          final cubit = context.read<ReserveFormCubit>();
          return ValueListenableBuilder<bool>(
            valueListenable: cubit.paying,
            builder: (context, paying, _) => page(
              paying ? t.wzStepPay : title,
              paying
                  ? () => cubit.paying.value = false
                  : sheet.backToMethods,
              // BuyCar_Details (2/4) → BuyCar_Pay (3/4).
              step: paying ? 3 : 2,
            ),
          );
        },
      ),
    );
  }
}

/// Keeps an open purchase form in step with the sheet's purchase settings.
///
/// The sheet loads the cities / buyer types in the background; a form
/// opened before they landed showed empty «المدينة» and «أفراد / شركات»
/// pickers until the customer went back and re-entered (2026-11-14). Now
/// the settings are handed to the open form the moment they arrive and the
/// form redraws ([LateFormSettings.settingsVersion]; the typed fields live
/// in the cubit, so nothing is lost). The city then defaults to the one
/// nearest the phone, as on the website — never over the customer's pick.
final class _LateSettingsSync extends StatefulWidget {
  const _LateSettingsSync({required this.form, required this.child});

  final LateFormSettings Function(BuildContext) form;
  final Widget child;

  @override
  State<_LateSettingsSync> createState() => _LateSettingsSyncState();
}

final class _LateSettingsSyncState extends State<_LateSettingsSync> {
  void _sync(BuildContext context, FormSettings s) {
    final form = widget.form(context);
    form.useSettings(s);
    if (s.cities.isNotEmpty) {
      unawaited(form.suggestCity(context.read<CarSheetCubit>().brandKey));
    }
  }

  @override
  void initState() {
    super.initState();
    // Settings that landed between the cubit's creation and this frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sync(context, context.read<CarSheetCubit>().state.formSettings);
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<CarSheetCubit, CarSheetState>(
      listenWhen: (a, b) => a.formSettings != b.formSettings,
      listener: (context, s) => _sync(context, s.formSettings),
      child: ValueListenableBuilder<int>(
        valueListenable: widget.form(context).settingsVersion,
        builder: (context, version, _) =>
            KeyedSubtree(key: ValueKey(version), child: widget.child),
      ),
    );
  }
}

final class _FormHeader extends StatelessWidget {
  const _FormHeader({required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) =>
      // Buy boards: round back + centred title + round «call us».
      BuyHeader(title: title, onBack: onBack);
}

final class _SignInGate extends StatelessWidget {
  const _SignInGate({required this.title, required this.vehicle});

  final String title;
  final OnlineVehicle vehicle;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final sheet = context.read<CarSheetCubit>();
    final scheme = Theme.of(context).colorScheme;
    // ReserveSignIn board: car card, soft lock circle, title + body, the
    // sign-in CTA and a quiet way back to the other purchase methods.
    return Column(
      children: [
        _FormHeader(title: title, onBack: sheet.backToMethods),
        SheetCarCard(vehicle: vehicle, color: sheet.state.color),
        // ReserveSignIn board: the block starts ~120pt under the car.
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(context.rs(16), context.rs(112),
                  context.rs(16), context.rs(16)),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          color: scheme.onSurface.withValues(alpha: 0.05),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.lock_outline_rounded,
                            size: 30, color: scheme.onSurface),
                      ),
                    ),
                    SizedBox(height: context.rs(18)),
                    Semantics(
                      container: true,
                      header: true,
                      child: Text(t.reserveSignInTitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: context.rf(TypeScale.title),
                              fontWeight: FontWeight.w700)),
                    ),
                    SizedBox(height: context.rs(8)),
                    Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: context.rs(40)),
                      child: Text(t.reserveSignInBody,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: context.rf(TypeScale.label),
                              height: 1.6,
                              color: scheme.onSurfaceVariant)),
                    ),
                    SizedBox(height: context.rs(20)),
                    FilledButton(
                      onPressed: () {
                        // After sign-in the user lands back on the list and this car's
                        // sheet reopens.
                        AfterSignIn.set((ctx) => openCarSheet(ctx, vehicle));
                        Navigator.of(context).maybePop();
                        context.go(Routes.signIn);
                      },
                      style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52)),
                      child: Text(t.authSignIn),
                    ),
                    SizedBox(height: context.rs(8)),
                    TextButton(
                      onPressed: sheet.backToMethods,
                      style: TextButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          foregroundColor: scheme.onSurface),
                      child: Text(t.reserveOtherMethods,
                          style: TextStyle(
                              fontSize: context.rf(TypeScale.bodyLarge),
                              fontWeight: FontWeight.w500)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The chosen car under a sheet title (thumb, name + trim, colour · year)
/// — BuyReserve, BuyCallback, ReserveSignIn and CarHowToBuy boards.
final class SheetCarCard extends StatelessWidget {
  const SheetCarCard(
      {super.key,
      required this.vehicle,
      this.color,
      this.margin,
      this.inShowroom = false});

  final OnlineVehicle vehicle;
  final CarColor? color;

  /// CarHowToBuyContact: «في المعرض · 2025» for a car sold in the showroom
  /// only.
  final bool inShowroom;

  /// Defaults to the 16pt page gutter (pages that pad the list pass zero).
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final trim = vehicle.subtitle(lang).trim();
    return Container(
      margin: margin ??
          EdgeInsets.fromLTRB(
              context.rs(16), context.rs(4), context.rs(16), context.rs(8)),
      // Board `.card` car row: 10pt top/bottom, 12pt sides.
      padding: EdgeInsets.symmetric(
          horizontal: context.rs(12), vertical: context.rs(10)),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: Corners.card,
      ),
      child: Row(children: [
        // `CarColor.image` is the 42×42 paint swatch, not a car photo
        // (cropped to a blank white tile here); the thumb is the car.
        BuyCarThumb(url: vehicle.image),
        SizedBox(width: context.rs(12)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  [vehicle.name(lang), trim]
                      .where((x) => x.isNotEmpty)
                      .join(' '),
                  maxLines: context.lines(2),
                  overflow: context.clip,
                  style: TextStyle(
                      fontSize: context.rf(TypeScale.body), fontWeight: FontWeight.w800)),
              Text(
                [
                  if (inShowroom) AppLocalizations.of(context).carInShowroom,
                  if (color != null) color!.name(lang),
                  (vehicle.year ?? '').trim(),
                ].where((x) => x.isNotEmpty).join(' · '),
                style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ]),
    );
  }
}

/* ───────────────────────── Shared form widgets ───────────────────────── */

final class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.top = 18, this.need});

  final String text;

  /// BUYER_TYPES_SPEC: true → «مطلوب», false → «اختياري», null → no mark.
  final bool? need;

  /// Space above the label (buy boards: 18pt between field groups).
  final double top;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: context.rs(top), bottom: context.rs(8)),
      child: Text.rich(
        TextSpan(
          text: text,
          children: [
            if (need != null)
              TextSpan(
                // A quiet mark after the label (not a colour-only cue).
                text: ' · ${need! ? AppLocalizations.of(context).fieldRequired : AppLocalizations.of(context).fieldOptional}',
                style: const TextStyle(fontWeight: FontWeight.w400),
              ),
          ],
        ),
        style: TextStyle(
          fontSize: context.rf(TypeScale.label),
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

final class FormInput extends StatelessWidget {
  const FormInput({
    super.key,
    required this.controller,
    this.hint,
    this.error,
    this.keyboardType,
    this.digitsOnly = false,
    this.maxLength,
    this.ltr = false,
    this.prefix,
  });

  final TextEditingController controller;
  final String? hint;
  final String? error;
  final TextInputType? keyboardType;
  final bool digitsOnly;
  final int? maxLength;
  final bool ltr;
  final Widget? prefix;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      textDirection: ltr ? TextDirection.ltr : null,
      // LTR values (ID, e-mail, English name) sit on the start edge.
      textAlign: ltr ? ltrValueAlign(context) : TextAlign.start,
      inputFormatters: [
        const LatinDigitsFormatter(),
        if (digitsOnly) FilteringTextInputFormatter.digitsOnly,
        if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
      ],
      decoration: boardInputDecoration(context,
          hint: hint, error: error, prefix: prefix),
    );
  }
}

/// Buy-form field look (BuyReserve / BuyCallback boards): white, 14pt
/// radius, 1px outline; focus = 2px ink (never brand red); errors = the
/// theme error colour + message.
InputDecoration boardInputDecoration(BuildContext context,
    {String? hint, String? error, Widget? prefix}) {
  final scheme = Theme.of(context).colorScheme;
  OutlineInputBorder b(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: Corners.media,
      borderSide: BorderSide(color: c, width: w));
  return InputDecoration(
    hintText: hint,
    errorText: error,
    prefix: prefix,
    filled: true,
    fillColor: scheme.surface,
    hintMaxLines: 2,
    errorMaxLines: 3,
    // Board `.input`: 52pt tall as a floor only — large text grows the
    // field instead of clipping the value or the hint.
    constraints: const BoxConstraints(minHeight: 52),
    contentPadding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    border: b(buyLineStrong(scheme)),
    enabledBorder: b(buyLineStrong(scheme)),
    focusedBorder: b(scheme.onSurface, 2),
    // Board `.input.err`: 1px --err (#D7263D / #FF6B78).
    errorBorder: b(authErrInk(context)),
    focusedErrorBorder: b(authErrInk(context), 2),
  );
}

/// +966-prefixed 9-digit phone field — the website's PhoneField. Board
/// style: ONE field, «+966» and a hairline divider on the left (digits
/// read left-to-right in both languages), error text under the field.
final class PhoneInput extends StatelessWidget {
  const PhoneInput({super.key, required this.controller, this.error});

  final TextEditingController controller;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.phone,
        autofillHints: const [AutofillHints.telephoneNumberNational],
        inputFormatters: [
          const LatinDigitsFormatter(),
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(9),
        ],
        textAlign: TextAlign.end,
        decoration: boardInputDecoration(
          context,
          hint: '5xxxxxxxx',
          error: error,
        ).copyWith(
          prefixIcon: IntrinsicHeight(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(width: context.rs(14)),
              Text('+966',
                  style: TextStyle(
                      fontSize: context.rf(TypeScale.bodyLarge),
                      color: scheme.onSurfaceVariant)),
              SizedBox(width: context.rs(10)),
              VerticalDivider(
                  width: 1, thickness: 1, color: scheme.outlineVariant),
              SizedBox(width: context.rs(10)),
            ]),
          ),
        ),
      ),
    );
  }
}

final class PickerField<T> extends StatelessWidget {
  const PickerField({
    this.need = true,
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.labelOf,
    required this.onChanged,
    this.error,
    this.hint,
  });

  final String label;

  /// «مطلوب» / «اختياري» mark (BUYER_TYPES_SPEC).
  final bool? need;
  final T? value;
  final List<T> items;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;
  final String? error;
  final String? hint;

  Future<void> _open(BuildContext context) async {
    final picked = await showAppPicker<T>(
      context,
      title: label,
      items: [
        for (final i in items) AppDropdownItem(value: i, label: labelOf(i)),
      ],
      selected: value,
    );
    if (picked != null) onChanged(picked);
  }

  /// Buy-board picker: the same label + outlined field as the text inputs
  /// (BuyCallback «المدينة»), the value at the start and a forward chevron;
  /// tapping opens the app's picker sheet. Tapped / open it rings like a
  /// focused text field (the theme's focused border).
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final v = value;
    final text = v == null ? (hint ?? '') : labelOf(v);
    final enabled = items.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(child: FieldLabel(label, need: need)),
        FieldFocus(
          builder: (context, active, activate) => Semantics(
            container: true,
            button: true,
            enabled: enabled,
            label: label,
            value: text,
            excludeSemantics: true,
            onTap: enabled ? () => activate(() => _open(context)) : null,
            child: InkWell(
              borderRadius: Corners.media,
              onTap: enabled ? () => activate(() => _open(context)) : null,
              child: InputDecorator(
                decoration: boardInputDecoration(context, error: error),
                isEmpty: false,
                isFocused: active,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        text,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.subtitle),
                          // The chosen value in bold ink, the hint muted.
                          fontWeight: v == null
                              ? FontWeight.w400
                              : FontWeight.w700,
                          color: v == null
                              ? scheme.onSurfaceVariant
                              : scheme.onSurface,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 22,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

final class Segmented extends StatelessWidget {
  const Segmented({
    super.key,
    required this.options,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> options;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    // Board `.seg`: the iOS grey track rgba(118,118,128,.12) (.24 dark),
    // 10px corners, 3px inset; the selected option a white 8px-corner
    // thumb with a 1px shadow.
    return FieldFocus(
      builder: (context, active, activate) => Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: AppPalette.of(context).systemFill,
          borderRadius: Corners.thumb,
        ),
        // Tapped / focused: the text fields' focus ring.
        foregroundDecoration: fieldRingDecoration(
          context,
          active: active,
          radius: Corners.thumb,
        ),
        // The shared option (raised thumb + check + bold, `selected`);
        // one per row when a label would wrap in its share.
        child: LayoutBuilder(
          builder: (context, c) {
            final stacked = segmentsStack(context, options, c.maxWidth + 6);
            return Flex(
              direction: stacked ? Axis.vertical : Axis.horizontal,
              crossAxisAlignment: stacked
                  ? CrossAxisAlignment.stretch
                  : CrossAxisAlignment.center,
              children: [
                for (var i = 0; i < options.length; i++)
                  expandedUnless(
                    stacked,
                    SegmentOption(
                      label: options[i],
                      selected: i == selectedIndex,
                      onTap: () {
                        activate();
                        onSelected(i);
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

String? _errText(BuildContext context, String? code) {
  final t = AppLocalizations.of(context);
  return switch (code) {
    null => null,
    'phone' => t.errPhone9,
    'email' => t.authInvalidEmail,
    'identity' => t.errIdentity,
    'tooBig' => t.errDocTooBig,
    _ => t.authRequiredField,
  };
}

Widget _submitBar(BuildContext context,
    {required bool busy, required VoidCallback onSubmit, String? label}) {
  final t = AppLocalizations.of(context);
  return Padding(
    padding: EdgeInsets.fromLTRB(0, context.rs(18), 0, context.rs(24)),
    child: FilledButton(
      onPressed: busy ? null : onSubmit,
      child: busy
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4))
          : Text(label ?? t.formSend),
    ),
  );
}

Widget _serverError(BuildContext context, String? error) {
  if (error == null) return const SizedBox.shrink();
  final t = AppLocalizations.of(context);
  final text = error == 'failed' || error == 'network' ? t.authGenericError : error;
  return Container(
    margin: EdgeInsets.only(top: context.rs(12)),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppPalette.of(context).danger.withValues(alpha: 0.1),
      borderRadius: Corners.control,
    ),
    child: Text(text,
        style: TextStyle(color: AppPalette.of(context).danger, fontSize: 12.5)),
  );
}

/* ───────────────────────── Contact (callback) form ───────────────────────── */

final class ContactForm extends StatelessWidget {
  const ContactForm({super.key, this.onSuccess});

  /// Host override for the success handling — when null (hosted inside the
  /// car sheet) the sheet's success page shows; model-sheet hosts pass
  /// their own close+snackbar.
  final void Function(String? reference)? onSuccess;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<ContactFormCubit>();
    final state = context.watch<ContactFormCubit>().state;
    final lang = context.watch<LocaleCubit>().state.languageCode;

    Future<void> submit(BuildContext inner) async {
      final res = await cubit.submit();
      if (res == null || !context.mounted) return;
      // r31 #34: sent — the local draft goes.
      if (inner.mounted) await FormDraftScope.sent(inner);
      if (!context.mounted) return;
      if (onSuccess != null) {
        onSuccess!(res.reference);
      } else {
        context.read<CarSheetCubit>().showSuccess(res.reference);
      }
    }

    final scheme = Theme.of(context).colorScheme;
    // BuyCallback board: one line of what happens next, the applicant
    // fields, then a pinned bar with the request button (and a hint when
    // a field needs fixing).
    return FormDraftScope(
      form: 'quote:${cubit.vehicle.slug ?? cubit.vehicle.groupEn ?? ''}',
      fields: () => {
        'name': cubit.name,
        'phone': cubit.phone,
        'email': cubit.email,
        'identity': cubit.identity,
        'note': cubit.note,
      },
      child: Builder(builder: (context) => Column(children: [
      Expanded(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              context.rs(16), context.rs(4), context.rs(16), context.rs(24)),
          children: [
            // r31 #34: «تابع من حيث توقفت» for an unsent request.
            DraftResumeSlot(
              padding: EdgeInsets.only(bottom: context.rs(Space.s)),
            ),
            Text(t.callbackIntro,
                style: TextStyle(
                    fontSize: context.rf(12.5),
                    height: 1.6,
                    color: scheme.onSurfaceVariant)),
            // BuyCallback board: no Absher strip here (a callback needs no
            // verified identity).
            CustGroupField(
              groups: cubit.settings.custGroups,
              selectedId: cubit.custGroup?.id,
              lang: lang,
              onChanged: (g) => cubit.setCustGroup(g.id ?? 'G4'),
            ),
            FieldLabel(t.formName, need: true),
            FormInput(
                controller: cubit.name,
                error: _errText(context, state.errors['name'])),
            FieldLabel(t.formPhone, need: true),
            PhoneInput(
                controller: cubit.phone,
                error: _errText(context, state.errors['phone'])),
            FieldLabel(cubit.needIdentity ? t.formIdentityOrIqama : t.formCN, need: true),
            FormInput(
                controller: cubit.identity,
                error: _errText(context, state.errors['identity']),
                keyboardType: TextInputType.number,
                digitsOnly: true,
                maxLength: 10,
                ltr: true),
            if (!cubit.emailFromProfile || state.errors['email'] != null) ...[
              FieldLabel(t.formEmail, need: true),
              FormInput(
                  controller: cubit.email,
                  error: _errText(context, state.errors['email']),
                  keyboardType: TextInputType.emailAddress,
                  ltr: true),
            ],
            PickerField<City>(
              label: t.formCity,
              value: cubit.settings.cities
                  .where((c) => c.id == state.cityId)
                  .firstOrNull,
              items: cubit.settings.cities,
              labelOf: (c) => c.name(lang),
              onChanged: (c) => cubit.setCity(c.id),
              error: _errText(context, state.errors['city']),
            ),
            FieldLabel(t.formCarsCount, need: true),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Container(
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: Corners.pill,
                  border: Border.all(color: scheme.outline),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                    tooltip: t.a11yIncrease,
                    onPressed: () => cubit.setQuantity(state.quantity + 1),
                    icon: const Icon(Icons.add_rounded, size: IconSizes.m),
                  ),
                  Semantics(
                    liveRegion: true,
                    label: t.formCarsCount,
                    value: '${state.quantity}',
                    child: Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: context.rs(10)),
                      child: Text('${state.quantity}',
                          style: TextStyle(
                              fontSize: context.rf(TypeScale.subtitle),
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                  IconButton(
                    tooltip: t.a11yDecrease,
                    onPressed: state.quantity > 1
                        ? () => cubit.setQuantity(state.quantity - 1)
                        : null,
                    icon: const Icon(Icons.remove_rounded, size: IconSizes.m),
                  ),
                ]),
              ),
            ),
            FieldLabel(t.formNote, need: false),
            FormInput(controller: cubit.note),
            _serverError(context, state.serverError),
          ],
        ),
      ),
      BuyBottomBar(children: [
        if (state.errors.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(bottom: context.rs(8)),
            child: Text(t.callbackFixErrors,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    color: scheme.onSurfaceVariant)),
          ),
        FilledButton(
          onPressed: state.busy ? null : () => submit(context),
          style:
              FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          child: state.busy
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.4))
              : Text(t.callbackSubmit),
        ),
      ]),
    ]).animate().fadeIn(duration: 220.ms)),
    );
  }
}

/* ───────────────────────── Quick reservation form ───────────────────────── */

/// The last deposit payment did not complete (PayFailed): shown inline
/// above the pay button until the next attempt.
final ValueNotifier<bool> depositPayFailed = ValueNotifier(false);

final class ReserveForm extends StatelessWidget {
  const ReserveForm({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<ReserveFormCubit>();
    final state = context.watch<ReserveFormCubit>().state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final sheet = context.read<CarSheetCubit>();
    // Redraw when the stock VIN lands (pay-now vs request is decided by it).
    context.select<CarSheetCubit, String?>((c) => c.state.detail?.sn);
    final scheme = Theme.of(context).colorScheme;

    /// The stock detail (with the VIN) may still be on its way: wait for it
    /// (max 15 s) instead of deciding without it. True = a VIN is known.
    Future<bool> haveVin() async {
      if ((cubit.sn ?? '').isEmpty && sheet.state.loading) {
        try {
          // The VIN itself (published as soon as the stock detail lands),
          // not the whole load — the bank offers can take ~20 s.
          await sheet.stream
              .firstWhere((s) =>
                  (s.detail?.sn ?? '').trim().isNotEmpty || !s.loading)
              .timeout(const Duration(seconds: 15));
        } catch (_) {
          // Timed out / sheet closed: decide with what we have.
        }
      }
      return (cubit.sn ?? '').isNotEmpty;
    }

    Future<void> submit() async {
      depositPayFailed.value = false;
      // Every path (CTA, pending-order banner, deposit step) needs the
      // terms; the cubit enforces it too — this only explains why.
      if (!sheet.state.accepted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(t.methodsAcceptHint)),
        );
        return;
      }
      await haveVin();
      if (!context.mounted) return;
      // Quick reservation = pay the deposit through the gateway
      // (Site_Reservation_Car_Payment), EXACTLY like the website's
      // OnlineConfirm: it needs the stock car's VIN. Without one the website
      // refuses («هذه السيارة غير متاحة للحجز الإلكتروني») — it never files
      // a no-payment request. The app used to fall back to one
      // (Site_Online_CreateReservation) and showed «تم استلام طلبك» with no
      // deposit taken (2026-11-14).
      if ((cubit.sn ?? '').isEmpty) {
        cubit.failWith(t.reserveNotOnline);
        return;
      }
      // Orders_PendingPay: an unpaid earlier order for this same car is
      // resumed (same payment link / Sadad bill); a new order is created
      // only when none is pending.
      final res = await cubit.resumeOrPay();
      if (res == null || !context.mounted) return;
      final url = '${res['urlPayment'] ?? ''}';
      final sadad = '${res['sadadNumber'] ?? ''}';
      final orderId = '${res['orderId'] ?? ''}';
      final draftGuid = '${res['orderGuid'] ?? ''}';

      // Opens the post-deposit "complete purchase" continuation (the
      // website's /car/complete/{orderGuid}) over the sheet and remembers it
      // so the flow stays reachable after the app is closed.
      Future<void> rememberPending(String guid) =>
          sl<LocalStore>().setPendingCarPurchase(
              guid: guid, carName: cubit.vehicle.name(lang));

      // TEST-MODE parity with the website: cars in the 'test' product group
      // skip the deposit gateway — the draft exists, go straight to the
      // purchase continuation.
      final isTest =
          '${cubit.vehicle.groupEn ?? ''} ${cubit.vehicle.shortDescriptionEn ?? ''}'
              .toLowerCase()
              .contains('test');
      if (isTest && draftGuid.isNotEmpty && draftGuid != 'null') {
        // BuyReserved: the success page offers «أكمل الشراء» / «لاحقًا».
        await rememberPending(draftGuid);
        sheet.showSuccess(orderId == 'null' ? '' : orderId,
            orderGuid: draftGuid);
        return;
      }

      if (url.isNotEmpty && url != 'null') {
        // iPad: a modal sheet over the page; Fold: summary + gateway.
        final gate = await pushPayGateway<(bool, String?)>(
          context,
          (_) => _OnlineGatewayPage(
            url: url,
            amount: cubit.downPayment,
            purpose: t.gatewayDepositPurpose,
            itemLine: [
              cubit.vehicle.name(lang),
              cubit.vehicle.year ?? '',
              cubit.vehicle.subtitle(lang),
            ].where((x) => x.trim().isNotEmpty).join(' · '),
          ),
        );
        if (!context.mounted) return;
        final outcome = gate == null || !gate.$1
            ? DepositOutcome.failed
            : await verifyDeposit(
                gate.$2,
                OnlineStoreRepository(sl<ApiClient>()).carsoPaymentStatus,
              );
        if (!context.mounted) return;
        if (outcome == DepositOutcome.pending) {
          // Back from the gateway, not confirmed yet: never «paid», never
          // «pay again».
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(t.payPending),
              behavior: SnackBarBehavior.floating));
          return;
        }
        if (outcome == DepositOutcome.paid) {
          final guid = (gate?.$2 ?? '').trim();
          FunnelEvents.depositPaid(
            value: cubit.downPayment,
            orderId: orderId == 'null' || orderId.isEmpty ? guid : orderId,
            model: cubit.vehicle.groupEn,
            year: cubit.vehicle.year,
          );
          // Paid → BuyReserved; «أكمل الشراء» continues (protection &
          // shading + next steps), the pending banner keeps it reachable.
          if (guid.isNotEmpty) await rememberPending(guid);
          sheet.showSuccess(orderId == 'null' || orderId.isEmpty ? guid : orderId,
              orderGuid: guid.isEmpty ? null : guid);
        } else {
          if (!context.mounted) return;
          // PayFailed: said inline above the pay button (a floating
          // snackbar covered the payment methods and the instalments).
          depositPayFailed.value = true;
        }
        return;
      }
      if (sadad.isNotEmpty && sadad != 'null') {
        // SadadRef board: the bill number with copy + steps.
        await showSadadRef(context,
            number: sadad,
            purpose: t.sadadAmountDeposit,
            amount: cubit.downPayment);
        if (context.mounted) {
          sheet.showSuccess(orderId == 'null' || orderId.isEmpty ? sadad : orderId);
        }
        return;
      }
      sheet.showSuccess(orderId == 'null' ? '' : orderId);
    }

    final payNow = (cubit.sn ?? '').isNotEmpty;

    // BuyReserve / BuyReserveUser: the buyer's details, then the pinned
    // «العربون اليوم» bar with «متابعة إلى الدفع». BuyDeposit: the price
    // breakdown, the payment methods and the pay button.
    return ValueListenableBuilder<bool>(
      valueListenable: cubit.paying,
      builder: (context, paying, _) {
        if (paying && payNow) {
          return DepositStep(
              vehicle: cubit.vehicle,
              // A resumed order pays its own deposit amount.
              total: state.pendingOrder?.total ?? cubit.downPayment,
              busy: state.busy,
              serverError: state.serverError,
              onPay: submit);
        }
        return Column(children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                  context.rs(16), context.rs(4), context.rs(16), context.rs(24)),
              children: [
                if (state.pendingOrder != null)
                  PendingPayBanner(
                    order: state.pendingOrder!,
                    carName: cubit.vehicle.name(lang),
                    busy: state.busy,
                    onResume: submit,
                  ),
                // BuyReserve: a guest fills the form from Absher;
                // BuyReserveUser: the fields come from the account.
                if (cubit.isGuest)
                  AbsherAutofillButton(onFilled: cubit.applyAbsher)
                else
                  Text(t.reservePrefilled,
                      style: TextStyle(
                          fontSize: context.rf(12.5),
                          color: scheme.onSurfaceVariant)),
                CustGroupField(
                  groups: cubit.settings.custGroups,
                  selectedId: state.custGroupId,
                  lang: lang,
                  onChanged: (g) => cubit.setCustGroup(g.id ?? 'G4'),
                ),
                // BuyCar_Details: a signed-in buyer with complete account
                // data sees it read-only («بياناتك · تعديل»); «تعديل» or a
                // validation error opens the fields (same controllers).
                _ReadOnlyOr(
                  readOnly: !cubit.isGuest &&
                      cubit.name.text.trim().length >= 2 &&
                      cubit.phone.text.trim().isNotEmpty &&
                      cubit.identity.text.trim().isNotEmpty &&
                      !state.errors.containsKey('name') &&
                      !state.errors.containsKey('phone') &&
                      !state.errors.containsKey('identity'),
                  summary: (onEdit) => _YourDataCard(
                    onEdit: onEdit,
                    rows: [
                      (t.formName, cubit.name.text.trim()),
                      // «+966 50 000 0000», isolated, never wrapping.
                      (
                        t.formPhone,
                        formatSaudiPhone(
                          cubit.phone.text,
                        ).replaceAll(' ', '\u00A0'),
                      ),
                      (
                        cubit.needIdentity ? t.formIdentityOrIqama : t.formCN,
                        maskNationalId(cubit.identity.text.trim()),
                      ),
                      if (cubit.email.text.trim().isNotEmpty)
                        (t.formEmail, cubit.email.text.trim()),
                    ],
                  ),
                  fields: [
                  FieldLabel(t.formName, need: true),
                  FormInput(
                      controller: cubit.name,
                      error: _errText(context, state.errors['name'])),
                  FieldLabel(t.formPhone, need: true),
                  PhoneInput(
                      controller: cubit.phone,
                      error: _errText(context, state.errors['phone'])),
                  FieldLabel(cubit.needIdentity ? t.formIdentityOrIqama : t.formCN, need: true),
                  // BuyReserveUser: the ID from the account shows masked
                  // (privacy); a guest types it in the plain field.
                  if (cubit.isGuest)
                    FormInput(
                        controller: cubit.identity,
                        error: _errText(context, state.errors['identity']),
                        keyboardType: TextInputType.number,
                        digitsOnly: true,
                        maxLength: 10,
                        ltr: true)
                  else
                    MaskedIdInput(
                        controller: cubit.identity,
                        label: cubit.needIdentity
                            ? t.formIdentityOrIqama
                            : t.formCN,
                        error: _errText(context, state.errors['identity'])),
                  FieldLabel(t.formEmail, need: false),
                  FormInput(
                      controller: cubit.email,
                      keyboardType: TextInputType.emailAddress,
                      ltr: true),
                  ],
                ),
                // BuyCar_Details: «الاستلام» — where the car is handed over.
                Padding(
                  padding: EdgeInsets.only(top: context.rs(18)),
                  child: Semantics(
                    header: true,
                    child: Text(
                    t.wzPickup,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.bodyLarge),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  ),
                ),
                PickerField<City>(
                  label: t.formCity,
                  value: cubit.settings.cities
                      .where((c) => c.id == state.cityId)
                      .firstOrNull,
                  items: cubit.settings.cities,
                  labelOf: (c) => c.name(lang),
                  onChanged: (c) => cubit.setCity(c.id),
                  error: _errText(context, state.errors['city']),
                ),
                _serverError(context, state.serverError),
              ],
            ),
          ),
          BuyBottomBar(children: [
            DepositTodayRow(amount: cubit.downPayment),
            SizedBox(height: context.rs(4)),
            Text(t.reserveDepositNote,
                style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    height: 1.5,
                    color: scheme.onSurfaceVariant)),
            // BuyCar_Details: the terms are accepted here (step 2).
            BlocBuilder<CarSheetCubit, CarSheetState>(
              buildWhen: (a, b) => a.accepted != b.accepted,
              builder: (context, sheetState) => Row(
                children: [
                  // Same label as step 1: the box carries the whole sentence
                  // for screen readers (the links stay focusable).
                  Semantics(
                    container: true,
                    label:
                        '${t.termsPrefix}${t.linkTerms}${t.termsJoin}${t.linkPrivacy}${t.termsSuffix}',
                    child: SizedBox(
                      width: 36,
                      height: 44,
                      child: BoardCheckbox(
                        key: const ValueKey('wizard-terms'),
                        value: sheetState.accepted,
                        onChanged: (v) => sheet.toggleAccepted(v ?? false),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () => sheet.toggleAccepted(!sheetState.accepted),
                      child: const TermsText(),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: context.rs(6)),
            FilledButton(
              onPressed: state.busy || !context.watch<CarSheetCubit>().state.accepted
                  ? null
                  : () async {
                      // Website flow: details → pay the deposit. The VIN may
                      // still be loading: wait, then go to the deposit step;
                      // a car with no VIN can't be reserved online.
                      if (!cubit.validate()) return;
                      // Never a dead button: spin while the VIN arrives.
                      cubit.setWaiting(true);
                      final vin = await haveVin();
                      if (!context.mounted || cubit.isClosed) return;
                      cubit.setWaiting(false);
                      if (!vin) {
                        cubit.failWith(t.reserveNotOnline);
                        return;
                      }
                      cubit.paying.value = true;
                    },
              style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52)),
              child: state.busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.4))
                  // Always the deposit path now (website parity).
                  : Text(t.reserveContinueToPay),
            ),
            // The disabled CTA explains itself (same hint as step 1).
            if (!context.watch<CarSheetCubit>().state.accepted)
              Padding(
                padding: EdgeInsets.only(top: context.rs(6)),
                child: Text(
                  t.methodsAcceptHint,
                  key: const ValueKey('wizard-terms-hint'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
          ]),
        ]);
      },
    ).animate().fadeIn(duration: 220.ms);
  }
}

/// One name per applicant type everywhere: the API ids G4 (individual)
/// and G3 (company / establishment) map to the app's own labels; any
/// other group the API sends keeps its server name. Payload ids unchanged.
String custGroupLabel(AppLocalizations t, CustGroup g, String lang) =>
    switch (g.id) {
      'G4' => t.fwIndividual,
      'G3' => t.fwCompany,
      _ => g.name(lang),
    };

/// «نوع العميل»: a two/three-way segmented control (BuyReserve,
/// BuyCallback boards); a picker when the API sends more groups.
/// Shows [summary] until the user taps «تعديل», then the [fields].
final class _ReadOnlyOr extends StatefulWidget {
  const _ReadOnlyOr({
    required this.readOnly,
    required this.summary,
    required this.fields,
  });

  final bool readOnly;
  final Widget Function(VoidCallback onEdit) summary;
  final List<Widget> fields;

  @override
  State<_ReadOnlyOr> createState() => _ReadOnlyOrState();
}

final class _ReadOnlyOrState extends State<_ReadOnlyOr> {
  bool _editing = false;

  @override
  Widget build(BuildContext context) => widget.readOnly && !_editing
      ? widget.summary(() => setState(() => _editing = true))
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: widget.fields,
        );
}

/// «بياناتك» (board BuyCar_Details): the account's data, label → value
/// rows, «تعديل» at the end of the title.
final class _YourDataCard extends StatelessWidget {
  const _YourDataCard({required this.rows, required this.onEdit});

  final List<(String, String)> rows;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: const ValueKey('wizard-your-data'),
      margin: EdgeInsets.only(top: context.rs(14)),
      padding: EdgeInsets.all(context.rs(16)),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: Corners.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  t.wzYourData,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.bodyLarge),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton(
                onPressed: onEdit,
                style: TextButton.styleFrom(
                  minimumSize: const Size(TapTarget.min, TapTarget.min),
                ),
                child: Text(t.wzEdit),
              ),
            ],
          ),
          Text(
            t.wzYourDataSub,
            style: TextStyle(
              fontSize: context.rf(TypeScale.small),
              color: scheme.onSurfaceVariant,
            ),
          ),
          for (final (label, value) in rows)
            Padding(
              padding: EdgeInsets.only(top: context.rs(10)),
              // Large text: the label over its value (beside a long label
              // the phone and the masked ID broke between digits).
              child: Flex(
                direction:
                    context.largeText ? Axis.vertical : Axis.horizontal,
                crossAxisAlignment: context.largeText
                    ? CrossAxisAlignment.stretch
                    : CrossAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.small),
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  SizedBox(width: context.rs(12)),
                  expandedUnless(
                    context.largeText,
                    // IDs, e-mails, masked numbers keep their order: an
                    // all-Latin value («10•• ••• •42») is its own LTR
                    // paragraph — the bullets never flip to «10•• ••• 42•»
                    // (isolate marks alone are ignored by some engines).
                    BidiText(
                      isLatinValue(value) ? value.trim() : bidiValue(value),
                      textAlign: context.largeText
                          ? TextAlign.start
                          : TextAlign.end,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.body),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// «الخطوة n من 4 · …» with four segments (boards BuyCar_*): the cash
/// purchase as one 4-step flow (car & method → your data → payment → done).
final class WizardStepper extends StatelessWidget {
  const WizardStepper({super.key, required this.step, required this.label});

  final int step;
  final String label;

  static const total = 4;

  /// The purchase wizard: no remote popup covers it.
  @override
  Widget build(BuildContext context) =>
      SensitiveFlowScope(child: _buildContent(context));

  Widget _buildContent(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      key: const ValueKey('wizard-stepper'),
      container: true,
      label: '${t.wzStepOf(step, total)} · $label',
      excludeSemantics: true,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          context.rs(16),
          context.rs(4),
          context.rs(16),
          context.rs(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                for (var i = 1; i <= total; i++) ...[
                  if (i > 1) SizedBox(width: context.rs(4)),
                  Expanded(
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: i <= step
                            ? scheme.onSurface
                            : scheme.surfaceContainerHighest,
                        borderRadius: Corners.pill,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            SizedBox(height: context.rs(8)),
            Text(
              '${t.wzStepOf(step, total)} · $label',
              style: TextStyle(
                fontSize: context.rf(TypeScale.small),
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class CustGroupField extends StatelessWidget {
  const CustGroupField({
    super.key,
    required this.groups,
    required this.selectedId,
    required this.lang,
    required this.onChanged,
  });

  final List<CustGroup> groups;
  final String? selectedId;
  final String lang;
  final ValueChanged<CustGroup> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final selected = groups.where((g) => g.id == selectedId).firstOrNull;
    if (groups.length > 3 || groups.isEmpty) {
      return PickerField<CustGroup>(
        label: t.formApplicant,
        need: null,
        value: selected,
        items: groups,
        labelOf: (g) => custGroupLabel(t, g, lang),
        onChanged: onChanged,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The buyer type is always chosen (a segment): no mark.
        FieldLabel(t.formApplicant, top: 16),
        // Tapped / focused, the field rings like a focused text field
        // (owner: no highlight showed which field you were on).
        FieldFocus(
          builder: (context, active, activate) => LayoutBuilder(
            builder: (context, c) {
              final labels = [for (final g in groups) custGroupLabel(t, g, lang)];
              // One option per row when a label would not keep one line in
              // its share of the track (2× text: «شركة / مؤسسة»).
              final stacked = segmentsStack(context, labels, c.maxWidth);
              return Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  // The iOS fill every segmented track uses (board `.seg`).
                  color: AppPalette.of(context).systemFill,
                  borderRadius: Corners.media,
                ),
                foregroundDecoration: fieldRingDecoration(
                  context,
                  active: active,
                  radius: Corners.media,
                ),
                child: Flex(
                  direction: stacked ? Axis.vertical : Axis.horizontal,
                  crossAxisAlignment: stacked
                      ? CrossAxisAlignment.stretch
                      : CrossAxisAlignment.center,
                  children: [
                    for (final (i, g) in groups.indexed)
                      expandedUnless(
                        stacked,
                        // The shared choice option: raised thumb, check,
                        // bold label, `selected` semantics.
                        SegmentOption(
                          label: labels[i],
                          selected: g.id == selectedId,
                          onTap: () {
                            activate();
                            onChanged(g);
                          },
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// BuyDeposit: price breakdown, refund note, payment methods and the
/// pinned «العربون اليوم» pay button. Every method opens the same deposit
/// gateway (Site_Reservation_Car_Payment → MyFatoorah).
final class DepositStep extends StatefulWidget {
  const DepositStep({
    super.key,
    required this.vehicle,
    required this.total,
    required this.busy,
    required this.serverError,
    required this.onPay,
  });

  final OnlineVehicle vehicle;
  final double total;
  final bool busy;
  final String? serverError;
  final VoidCallback onPay;

  @override
  State<DepositStep> createState() => DepositStepState();
}

final class DepositStepState extends State<DepositStep> {
  PaySelection _sel =
      PaySelection.initial(PayContext.deposit, ios: payIsApple);

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final price = widget.vehicle.minPrice;
    Widget row(String label, double? v, {bool strong = false}) => Padding(
          padding: EdgeInsets.symmetric(
              horizontal: context.rs(16), vertical: context.rs(14)),
          child: Row(children: [
            Expanded(
              child: Text(label,
                  style: TextStyle(
                      fontSize: context.rf(strong ? 15 : 14),
                      fontWeight: strong ? FontWeight.w700 : FontWeight.w400)),
            ),
            PriceText(
              price: v,
              currency: t.currency,
              contactForPrice: '',
              fontSize: context.rf(strong ? 18 : 13),
            ),
          ]),
        );
    return Column(children: [
      Expanded(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              context.rs(16), context.rs(4), context.rs(16), context.rs(24)),
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: Corners.card,
              ),
              child: Column(children: [
                if ((price ?? 0) > 0) ...[
                  row(t.depCarPrice, price),
                  Divider(height: 1, color: scheme.outlineVariant),
                ],
                row(t.pmDepositToday, widget.total, strong: true),
                if ((price ?? 0) > widget.total) ...[
                  Divider(height: 1, color: scheme.outlineVariant),
                  row(t.depRemaining, price! - widget.total),
                ],
              ]),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                  context.rs(4), context.rs(10), context.rs(4), context.rs(16)),
              child: Text(t.depNote,
                  style: TextStyle(
                      fontSize: context.rf(TypeScale.small),
                      height: 1.6,
                      color: scheme.onSurfaceVariant)),
            ),
            // «تفضّل التقسيط؟ من Y/شهرياً · N بنوك» before paying (the
            // LowestMonthly calculator; hidden when no bank lists the car).
            Padding(
              padding: EdgeInsets.only(bottom: context.rs(16)),
              child: InstalmentPrompt(
                  car: FinanceCarKey.online(widget.vehicle)),
            ),
            PayMethodsSection(
              payContext: PayContext.deposit,
              total: widget.total,
              selection: _sel,
              enabled: !widget.busy,
              onChanged: (v) => setState(() => _sel = v),
            ),
            _serverError(context, widget.serverError),
          ],
        ),
      ),
      BuyBottomBar(children: [
        ValueListenableBuilder<bool>(
          valueListenable: depositPayFailed,
          builder: (context, failed, _) => !failed
              ? const SizedBox.shrink()
              : Semantics(
                  liveRegion: true,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: context.rs(8)),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline_rounded,
                            size: IconSizes.s,
                            color: Theme.of(context).colorScheme.error),
                        SizedBox(width: context.rs(6)),
                        Expanded(
                          child: Text(
                            t.pcPayFailed,
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.small),
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
        PayCta(
          total: widget.total,
          selection: _sel,
          busy: widget.busy,
          label: t.pmDepositToday,
          onPay: widget.onPay,
        ),
      ]),
    ]);
  }
}

/* ───────────────────────── Finance form (3 steps) ───────────────────────── */

final class FinanceForm extends StatelessWidget {
  const FinanceForm({super.key, required this.banks});

  final List<BankOffer> banks;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<FinanceFormCubit>();
    final state = context.watch<FinanceFormCubit>().state;
    final scheme = Theme.of(context).colorScheme;

    final steps = [t.stepPersonal, t.stepWork, t.stepDocuments];

    return Column(
      children: [
        // Mockup: a white progress card — segments + "Step X of 3 · name".
        Padding(
          padding: EdgeInsets.fromLTRB(
              context.rs(20), context.rs(6), context.rs(20), 0),
          child: Container(
            padding: EdgeInsets.all(context.rs(14)),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: Corners.card,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  for (var i = 0; i < steps.length; i++) ...[
                    if (i > 0) SizedBox(width: context.rs(6)),
                    Expanded(
                      child: Semantics(button: true, child: GestureDetector(
                        onTap: i < state.step ? () => cubit.goToStep(i) : null,
                        child: AnimatedContainer(
                          duration: context.motion(const Duration(milliseconds: 250)),
                          height: 4,
                          decoration: BoxDecoration(
                            color: i <= state.step
                                ? scheme.onSurface
                                : scheme.outlineVariant,
                            borderRadius: Corners.pill,
                          ),
                        ),
                      )),
                    ),
                  ],
                ]),
                SizedBox(height: context.rs(10)),
                Text(
                  '${t.mbStepOfTotal(state.step + 1, steps.length)} · ${steps[state.step.clamp(0, steps.length - 1)]}',
                  style: TextStyle(
                      fontSize: context.rf(TypeScale.small), color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
        // Financing requirements — a quiet link row (mockup).
        Padding(
          padding: EdgeInsets.fromLTRB(
              context.rs(20), context.rs(10), context.rs(20), 0),
          child: InkWell(
            borderRadius: Corners.control,
            onTap: () => showFinanceRequirementsSheet(context),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: context.rs(6)),
              child: Row(
                children: [
                  Icon(Icons.description_outlined,
                      size: 18, color: scheme.onSurface),
                  SizedBox(width: context.rs(8)),
                  Expanded(
                    child: Text(t.finReqLearnTitle,
                        style: TextStyle(
                            fontSize: context.rf(TypeScale.label),
                            fontWeight: FontWeight.w600)),
                  ),
                  Text(t.finReqLearnMore,
                      style: TextStyle(
                          fontSize: context.rf(TypeScale.label),
                          fontWeight: FontWeight.w700,
                          color: scheme.primary)),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: context.motion(const Duration(milliseconds: 220)),
            child: switch (state.step) {
              0 => _FinancePersonal(key: const ValueKey(0)),
              1 => _FinanceWork(key: const ValueKey(1)),
              _ => _FinanceDocs(key: const ValueKey(2), banks: banks),
            },
          ),
        ),
      ],
    );
  }
}

/// Financing requirements & required documents — the website's
/// FinanceRequirementsDialog (Saudi / Resident tabs) as a bottom sheet.
void showFinanceRequirementsSheet(BuildContext context) {
  showAppModalSheet<void>(
    context,
    // FinRequirements board: a WHITE sheet, grey list groups, grey close.
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (_) => const _FinanceRequirementsSheet(),
  );
}

final class _FinanceRequirementsSheet extends StatefulWidget {
  const _FinanceRequirementsSheet();

  @override
  State<_FinanceRequirementsSheet> createState() =>
      _FinanceRequirementsSheetState();
}

final class _FinanceRequirementsSheetState
    extends State<_FinanceRequirementsSheet> {
  int _tab = 0; // 0 Saudi | 1 Resident

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;

    final requirements = [
      t.finReqAge,
      t.finReqWorkDuration,
      _tab == 0 ? t.finReqSalarySaudi : t.finReqSalaryResident,
    ];
    final documents = [
      t.finReqDoc1,
      t.finReqDoc2,
      t.finReqDoc3,
      t.finReqDoc4,
      t.finReqDoc5,
    ];

    // FinRequirements board: title + close, Saudi/Resident segment, then
    // two hairline-separated lists (check / document icons) and «تم».
    Widget item(IconData icon, String text, bool last) => Container(
          padding: EdgeInsets.symmetric(
              horizontal: context.rs(16), vertical: context.rs(13)),
          decoration: BoxDecoration(
            border: last
                ? null
                : Border(bottom: BorderSide(color: scheme.outlineVariant)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: IconSizes.m, color: scheme.onSurfaceVariant),
              SizedBox(width: context.rs(12)),
              Expanded(
                child: Text(text,
                    style: TextStyle(fontSize: context.rf(TypeScale.body), height: 1.5)),
              ),
            ],
          ),
        );
    Widget card(List<Widget> children) => Container(
          margin: EdgeInsets.only(top: context.rs(8)),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: Corners.card,
          ),
          child: Column(children: children),
        );
    Widget section(String title) => Padding(
          padding: EdgeInsets.only(top: context.rs(18), bottom: context.rs(2)),
          child: Semantics(
            container: true,
            header: true,
            child: Text(title,
                style: TextStyle(
                    fontSize: context.rf(TypeScale.label),
                    color: scheme.onSurfaceVariant)),
          ),
        );

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          context.rs(20), context.rs(10), context.rs(20), context.rs(24)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: SheetHandle()),
          SizedBox(height: context.rs(8)),
          Row(children: [
            Expanded(
              child: Semantics(
                container: true,
                header: true,
                child: Text(t.finReqLearnTitle,
                    style: TextStyle(
                        fontSize: context.rf(18), fontWeight: FontWeight.w700)),
              ),
            ),
            const SheetCloseButton(iconSize: 24),
          ]),
          SizedBox(height: context.rs(8)),
          Segmented(
            options: [t.finReqSaudi, t.finReqResident],
            selectedIndex: _tab,
            onSelected: (i) => setState(() => _tab = i),
          ),
          // FinRequirements board: each list sits on a grey group.
          section(t.finReqDialogReqs),
          card([
            for (var i = 0; i < requirements.length; i++)
              item(Icons.check_rounded, requirements[i],
                  i == requirements.length - 1),
          ]),
          section(t.finReqDialogDocs),
          card([
            for (var i = 0; i < documents.length; i++)
              item(Icons.description_outlined, documents[i],
                  i == documents.length - 1),
          ]),
          SizedBox(height: context.rs(16)),
          FilledButton(
            onPressed: () => Navigator.of(context).maybePop(),
            style:
                FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            child: Text(t.commonDone),
          ),
        ],
      ),
    );
  }
}

final class _FinancePersonal extends StatelessWidget {
  const _FinancePersonal({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<FinanceFormCubit>();
    final state = context.watch<FinanceFormCubit>().state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final sheet = context.read<CarSheetCubit>();

    return ListView(
      padding: EdgeInsets.fromLTRB(
          context.rs(20), context.rs(12), context.rs(20), context.rs(28)),
      children: [
        // Compact collapsible order summary — the website's "Order details".
        OrderSummaryCard(
          vehicle: cubit.vehicle,
          color: sheet.state.color,
          downPayment: sheet.downPayment,
        ),
        SizedBox(height: context.rs(4)),
        // "Autofill from Absher" — website AbsherAutofill on the personal step.
        AbsherAutofillButton(onFilled: cubit.applyAbsher),
        CustGroupField(
          groups: cubit.settings.custGroups,
          selectedId: state.custGroupId,
          lang: lang,
          onChanged: (g) => cubit.setCustGroup(g.id ?? 'G4'),
        ),
        FieldLabel(t.formNameAr, need: true),
        FormInput(
            controller: cubit.fullNameAr,
            error: _errText(context, state.errors['fullName'])),
        FieldLabel(t.formNameEn, need: true),
        FormInput(
            controller: cubit.fullNameEn,
            error: _errText(context, state.errors['fullName']),
            ltr: true),
        FieldLabel(t.formPhone, need: true),
        PhoneInput(controller: cubit.phone, error: _errText(context, state.errors['phone'])),
        FieldLabel(t.formEmail, need: false),
        FormInput(
            controller: cubit.email,
            keyboardType: TextInputType.emailAddress,
            ltr: true),
        PickerField<City>(
          label: t.formCity,
          value: cubit.settings.cities
              .where((c) => c.id == state.cityId)
              .firstOrNull,
          items: cubit.settings.cities,
          labelOf: (c) => c.name(lang),
          onChanged: (c) => cubit.setCity(c.id),
          error: _errText(context, state.errors['city']),
        ),
        FieldLabel(cubit.needIdentity ? t.formIdentity : t.formCN, need: true),
        FormInput(
            controller: cubit.identity,
            error: _errText(context, state.errors['identity']),
            keyboardType: TextInputType.number,
            digitsOnly: true,
            maxLength: 10,
            ltr: true),
        FieldLabel(t.formGender, need: true),
        Segmented(
          options: [t.genderMale, t.genderFemale],
          selectedIndex: state.gender - 1,
          onSelected: (i) => cubit.setGender(i + 1),
        ),
        SizedBox(height: context.rs(12)),
        SwitchListTile(
          value: state.whatsapp,
          onChanged: cubit.setWhatsapp,
          contentPadding: EdgeInsets.zero,
          title: Text(t.formWhatsapp, style: TextStyle(fontSize: context.rf(TypeScale.label))),
        ),
        _submitBar(context, busy: false, onSubmit: cubit.next, label: '${t.formNext}: ${t.stepWork}'),
      ],
    ).animate().fadeIn(duration: 200.ms);
  }
}

final class _FinanceWork extends StatelessWidget {
  const _FinanceWork({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<FinanceFormCubit>();
    final state = context.watch<FinanceFormCubit>().state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final sheet = context.read<CarSheetCubit>();

    Widget yesNo(String question, int value, ValueChanged<int> onChanged) {
      return Padding(
        padding: EdgeInsets.only(top: context.rs(12)),
        child: Row(
          children: [
            Expanded(
                child:
                    Text(question, style: TextStyle(fontSize: context.rf(12.5)))),
            SizedBox(
              width: context.rs(140),
              child: Segmented(
                options: [t.answerYes, t.answerNo],
                selectedIndex: value == 1 ? 0 : (value == 0 ? 1 : -1),
                onSelected: (i) => onChanged(i == 0 ? 1 : 0),
              ),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(
          context.rs(20), context.rs(12), context.rs(20), context.rs(28)),
      children: [
        FieldLabel(t.formJob, need: true),
        FormInput(controller: cubit.job, error: _errText(context, state.errors['job'])),
        FieldLabel(t.formIncome, need: true),
        FormInput(
            controller: cubit.income,
            error: _errText(context, state.errors['income']),
            keyboardType: TextInputType.number,
            digitsOnly: true,
            ltr: true),
        FieldLabel(t.formFirstPayment, need: false),
        FormInput(
            controller: cubit.firstPayment,
            keyboardType: TextInputType.number,
            digitsOnly: true,
            ltr: true),
        FieldLabel(t.formMonthlyAmount, need: false),
        FormInput(
            controller: cubit.monthlyAmount,
            keyboardType: TextInputType.number,
            digitsOnly: true,
            ltr: true),
        FieldLabel(t.formPeriod, need: false),
        FormInput(
            controller: cubit.period,
            keyboardType: TextInputType.number,
            digitsOnly: true,
            maxLength: 2,
            ltr: true),
        FieldLabel(t.formWorkType, need: true),
        Segmented(
          options: [t.workPrivate, t.workGovernmental],
          selectedIndex: switch (state.workType) {
            'private' => 0,
            'governmental' => 1,
            _ => -1,
          },
          onSelected: (i) => cubit.setWorkType(i == 0 ? 'private' : 'governmental'),
        ),
        if (state.errors['workType'] != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(t.authRequiredField,
                style: TextStyle(color: AppPalette.of(context).danger, fontSize: 11.5)),
          ),
        PickerField<BankOffer>(
          label: t.formSalaryBank,
          value: sheet.state.banks
              .where((b) => b.bankId == state.salaryBankId)
              .firstOrNull,
          items: sheet.state.banks,
          labelOf: (b) => b.name(lang),
          onChanged: (b) => cubit.setSalaryBank(b.bankId),
          error: _errText(context, state.errors['salaryBank']),
        ),
        yesNo(t.financeQ1, state.q1, (v) => cubit.setQuestion(1, v)),
        yesNo(t.financeQ2, state.q2, (v) => cubit.setQuestion(2, v)),
        if (state.q2 == 1) ...[
          FieldLabel(t.formViolationsAmount, need: true),
          FormInput(
              controller: cubit.violations,
              keyboardType: TextInputType.number,
              digitsOnly: true,
              ltr: true),
        ],
        yesNo(t.financeQ3, state.q3, (v) => cubit.setQuestion(3, v)),
        yesNo(t.financeQ4, state.q4, (v) => cubit.setQuestion(4, v)),
        if (state.q4 == 1) ...[
          FieldLabel(t.formObligationsAmount, need: true),
          FormInput(
              controller: cubit.obligations,
              keyboardType: TextInputType.number,
              digitsOnly: true,
              ltr: true),
        ],
        if (state.errors['questions'] != null)
          Padding(
            padding: EdgeInsets.only(top: context.rs(8)),
            child: Text(t.errAnswerAll,
                style: TextStyle(color: AppPalette.of(context).danger, fontSize: 11.5)),
          ),
        _submitBar(context, busy: false, onSubmit: cubit.next, label: '${t.formNext}: ${t.stepDocuments}'),
      ],
    ).animate().fadeIn(duration: 200.ms);
  }
}

final class _FinanceDocs extends StatelessWidget {
  const _FinanceDocs({super.key, required this.banks});

  final List<BankOffer> banks;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<FinanceFormCubit>();
    final state = context.watch<FinanceFormCubit>().state;
    final sheet = context.read<CarSheetCubit>();

    Future<void> submit() async {
      final res = await cubit.submit();
      if (res != null && context.mounted) sheet.showSuccess(res.reference);
    }

    final docLabels = {
      'identityImage': t.docIdentity,
      'license': t.docLicense,
      'insurance': t.docInsurance,
      'accountStatement': t.docAccount,
      'salaryDefinitionLetter': t.docSalary,
    };

    return ListView(
      padding: EdgeInsets.fromLTRB(
          context.rs(20), context.rs(12), context.rs(20), context.rs(28)),
      children: [
        // Financing entity — the "Pick a bank" cards, not a dropdown.
        // Optional, like the website (bankID may be omitted).
        FieldLabel(t.formFinanceBank, need: false),
        BankCardList(
          banks: banks,
          selectedBankId: state.financeBankId,
          onSelect: cubit.setFinanceBank,
        ),
        SizedBox(height: context.rs(6)),
        for (final key in cubit.requiredDocKeys) ...[
          FieldLabel(docLabels[key] ?? key, need: true),
          _DocTile(
            uploaded: state.docs.containsKey(key),
            error: _errText(context, state.errors[key]),
            onPick: () => cubit.pickDoc(key),
            onRemove: () => cubit.removeDoc(key),
          ),
        ],
        FieldLabel(t.formNote, need: false),
        FormInput(controller: cubit.message),
        _serverError(context, state.serverError),
        _submitBar(context, busy: state.busy, onSubmit: submit),
        SizedBox(height: context.rs(10)),
      ],
    ).animate().fadeIn(duration: 200.ms);
  }
}

final class _DocTile extends StatelessWidget {
  const _DocTile({
    required this.uploaded,
    required this.onPick,
    required this.onRemove,
    this.error,
  });

  final bool uploaded;
  final VoidCallback onPick;
  final VoidCallback onRemove;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onPick,
                icon: Icon(
                  uploaded ? Icons.check_circle_rounded : Icons.upload_file_rounded,
                  size: 18,
                  color: uploaded ? scheme.onSurface : null,
                ),
                label: Text(uploaded ? t.docReplace : t.docUpload),
                style: OutlinedButton.styleFrom(
                  minimumSize: Size.fromHeight(context.rs(46)),
                  side: BorderSide(
                    color: uploaded
                        ? scheme.onSurface
                        : scheme.outline.withValues(alpha: 0.7),
                  ),
                ),
              ),
            ),
            if (uploaded)
              IconButton(
 tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                onPressed: onRemove,
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
          ],
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(error!,
                style: TextStyle(color: AppPalette.of(context).danger, fontSize: 11.5)),
          ),
      ],
    );
  }
}

/* ─────────────────────────── Success page ─────────────────────────── */

final class SheetSuccess extends StatelessWidget {
  const SheetSuccess({super.key, required this.vehicle});

  final OnlineVehicle vehicle;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final state = context.watch<CarSheetCubit>().state;
    final scheme = Theme.of(context).colorScheme;

    // BuyReserved: deposit paid → the remaining purchase steps.
    if (state.method == PurchaseMethod.reserve &&
        (state.orderGuid ?? '').isNotEmpty) {
      final sheet = context.read<CarSheetCubit>();
      return BuyReservedView(
        carCard: SheetCarCard(vehicle: vehicle, color: state.color),
        deposit: sheet.downPayment,
        orderNo: state.reference,
        onComplete: () =>
            PurchaseCompleteScreen.open(context, state.orderGuid!),
        onLater: () => Navigator.of(context).maybePop(),
      );
    }

    final message = switch (state.method) {
      PurchaseMethod.reserve => t.successReserve,
      PurchaseMethod.finance => t.successFinance,
      PurchaseMethod.contact => t.csDoneContact,
    };

    // CallbackSent / PurchaseDone: ink check circle (no green), title,
    // one-line message, then a details card with the request number.
    return Center(
      child: SingleChildScrollView(
      padding: EdgeInsets.symmetric(
          horizontal: context.rs(16), vertical: context.rs(24)),
      child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Reserved / finance sent / callback requested: the check draws
          // once (success haptic on show; tap skips).
          Center(
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: scheme.onSurface,
                shape: BoxShape.circle,
              ),
              child: CheckDraw(size: 56, color: scheme.surface, fill: scheme.onSurface),
            ),
          ),
          SizedBox(height: context.rs(18)),
          Semantics(
            container: true,
            header: true,
            liveRegion: true,
            child: Text(t.csDoneTitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: context.rf(TypeScale.display), fontWeight: FontWeight.w800)),
          ),
          SizedBox(height: context.rs(6)),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: context.rf(TypeScale.label),
                height: 1.5,
                color: scheme.onSurfaceVariant),
          ),
          if (state.reference != null) ...[
            SizedBox(height: context.rs(18)),
            Container(
              // The copy button's 44 pt target sets the row height.
              padding: EdgeInsetsDirectional.fromSTEB(context.rs(16),
                  context.rs(6), context.rs(6), context.rs(6)),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: Corners.tile,
              ),
              child: Row(children: [
                Expanded(
                  child: Text(t.csDoneRef,
                      style: TextStyle(fontSize: context.rf(TypeScale.body))),
                ),
                Flexible(
                  child: CopyableValue(
                    label: t.cpyReference,
                    value: state.reference!,
                    showLabel: false,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.label),
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ]),
            ),
          ],
          if (state.method == PurchaseMethod.contact &&
              (state.detail?.buyOnline ?? true)) ...[
            SizedBox(height: context.rs(14)),
            Text(t.csDoneFinanceHint,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    color: scheme.onSurfaceVariant)),
          ],
          SizedBox(height: context.rs(26)),
          // Deposit paid → continue the purchase steps (website's
          // /car/complete/{orderGuid} continuation).
          if ((state.orderGuid ?? '').isNotEmpty) ...[
            FilledButton.icon(
              onPressed: () =>
                  PurchaseCompleteScreen.open(context, state.orderGuid!),
              style:
                  FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              label: Text(t.cpcCompletePurchase),
            ),
            SizedBox(height: context.rs(10)),
            OutlinedButton(
              onPressed: () => Navigator.of(context).maybePop(),
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52)),
              child: Text(t.successClose),
            ),
          ] else ...[
            FilledButton(
              onPressed: () => Navigator.of(context).maybePop(),
              style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52)),
              child: Text(t.csBackToStore),
            ),
            if (state.method == PurchaseMethod.contact &&
                (state.detail?.buyOnline ?? true)) ...[
              SizedBox(height: context.rs(10)),
              OutlinedButton(
                onPressed: () {
                  final cubit = context.read<CarSheetCubit>();
                  cubit.selectMethod(PurchaseMethod.finance);
                  cubit.goToMethods();
                },
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    backgroundColor: scheme.surface,
                    foregroundColor: scheme.onSurface,
                    // CallbackSent board: the same label weight as the
                    // primary button above.
                    textStyle: FilledButtonTheme.of(context)
                        .style
                        ?.textStyle
                        ?.resolve(const {})),
                child: Text(t.csApplyFinance),
              ),
            ],
          ],
        ],
      ),
      ),
      ),
    );
  }
}


/// The deposit return's order reference: `OrderGUID` (the sales order the
/// status call takes), else MyFatoorah's `paymentId`. Tolerant of the
/// server appending its query with a second «?».
@visibleForTesting
String? depositReturnRef(String url) {
  final p = PaymentCallbacks.params(url);
  final ref = p['orderguid'] ?? p['paymentid'];
  return (ref ?? '').trim().isEmpty ? null : ref!.trim();
}

/// The deposit after the gateway, from car-payment/status rows.
enum DepositOutcome { paid, pending, failed }

/// Verifies a deposit return with the EXISTING status call
/// ([OnlineStoreRepository.carsoPaymentStatus]): paid only when a row says
/// `Status` = success; no rows (not confirmed yet) is pending; any other
/// answer — a declined card returns to the same callback — is failed. No
/// reference to check: pending (never paid on the return alone).
@visibleForTesting
Future<DepositOutcome> verifyDeposit(
  String? ref,
  Future<List<Map<String, dynamic>>> Function(String guid) status,
) async {
  if (ref == null || ref.isEmpty) return DepositOutcome.pending;
  final rows = await status(ref);
  if (rows.isEmpty) return DepositOutcome.pending;
  final paid = rows.any(
    (r) => '${r['Status'] ?? r['status'] ?? ''}'.toLowerCase() == 'success',
  );
  return paid ? DepositOutcome.paid : DepositOutcome.failed;
}

/// MyFatoorah gateway for the car down-payment — intercepts the app
/// callback and pops the return's reference; the caller verifies it
/// ([verifyDeposit]) before anything shows as paid.
final class _OnlineGatewayPage extends StatefulWidget {
  const _OnlineGatewayPage({
    required this.url,
    this.amount,
    this.purpose,
    this.itemLine,
  });

  final String url;

  /// Fold_PayGateway summary (see [PayGatewayFrame]).
  final double? amount;
  final String? purpose;
  final String? itemLine;

  @override
  State<_OnlineGatewayPage> createState() => _OnlineGatewayPageState();
}

final class _OnlineGatewayPageState extends State<_OnlineGatewayPage> {
  late final WebViewController _controller;

  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        // The shared branded loader shows until the provider page paints.
        onPageFinished: (_) {
          if (mounted && _loading) setState(() => _loading = false);
        },
        onWebResourceError: (_) {
          if (mounted && _loading) setState(() => _loading = false);
        },
        onNavigationRequest: (request) {
          if (PaymentCallbacks.isCallback(request.url)) {
            // Returned from the gateway — NOT proof of payment: the
            // error URL is the callback too. The caller verifies with
            // car-payment/status before showing success.
            Navigator.of(context).pop((true, depositReturnRef(request.url)));
            return NavigationDecision.prevent;
          }
          return NavigationDecision.navigate;
        },
      ))
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    // PayGateway board: close on the start side, «دفع آمن» + the host.
    return PayGatewayFrame(
      loading: _loading,
      url: widget.url,
      onClose: () => Navigator.of(context).pop((false, null)),
      amount: widget.amount,
      purpose: widget.purpose,
      itemLine: widget.itemLine,
      child: SensitiveFlowScope(
        child: WebViewWidget(controller: _controller),
      ),
    );
  }
}
