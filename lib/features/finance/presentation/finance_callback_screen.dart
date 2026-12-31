import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/back_header.dart';
import '../../../shared/widgets/ltr_input.dart' show GroupedDigitsController;
import '../../auth/bloc/auth_bloc.dart';
import '../data/finance_repository.dart';
import '../domain/finance_models.dart';
import 'widgets/fin_kit.dart';
import '../../../core/design/tokens.dart';

/// What the callback form is about — the car row on the board («كامري
/// هايبرد E 2.5 · مصرف الراجحي · 60 شهرًا · 1,890 شهريًا (تقديري)»).
/// Every field is optional: opened from the hub with no car, the row hides.
typedef FinanceCallbackContext = ({
  String? carName,
  String? bankName,
  int? period,
  double? monthly,
  String? carSlug,
  String? productId,
  String? bankPriceListTypeId,
});

/// Opens the FinanceLead page («اطلب اتصالًا»). [onFullApplication] wires
/// «قدّم طلب التمويل كاملًا» (null hides the link).
Future<void> openFinanceCallback(
  BuildContext context, {
  FinanceCallbackContext? about,
  VoidCallback? onFullApplication,
  FinanceRepository? repository,
}) {
  return Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute(
      builder: (_) => FinanceCallbackScreen(
        about: about,
        onFullApplication: onFullApplication,
        repository: repository ?? FinanceRepository(sl<ApiClient>()),
      ),
    ),
  );
}

enum _Phase { form, sending, sent }

final class FinanceCallbackScreen extends StatefulWidget {
  const FinanceCallbackScreen({
    super.key,
    required this.repository,
    this.about,
    this.onFullApplication,
  });

  final FinanceRepository repository;
  final FinanceCallbackContext? about;
  final VoidCallback? onFullApplication;

  @override
  State<FinanceCallbackScreen> createState() => _FinanceCallbackScreenState();
}

final class _FinanceCallbackScreenState extends State<FinanceCallbackScreen> {
  final _name = TextEditingController();
  // «55 123 4567»; the request strips the spaces (as before).
  final _phone = GroupedDigitsController.saudiNational();
  final _form = GlobalKey<FormState>();
  var _time = CallbackTime.morning;
  var _phase = _Phase.form;
  var _failed = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthBloc>().state.user;
    if (user != null) {
      final lang =
          WidgetsBinding.instance.platformDispatcher.locale.languageCode;
      _name.text = user.displayName(lang == 'ar' ? 'ar' : 'en');
      final digits = (user.phone ?? '').replaceAll(RegExp(r'\D'), '');
      final local = digits.startsWith('966') ? digits.substring(3) : digits;
      _phone.text = local.startsWith('0') ? local.substring(1) : local;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _phase = _Phase.sending;
      _failed = false;
    });
    final a = widget.about;
    final ok = await widget.repository.requestCallback(
      FinanceCallbackRequest(
        name: _name.text.trim(),
        phone: _phone.text.replaceAll(' ', ''),
        time: _time,
        carSlug: a?.carSlug,
        productId: a?.productId,
        bankPriceListTypeId: a?.bankPriceListTypeId,
        period: a?.period,
        monthlyEstimate: a?.monthly,
      ),
    );
    if (!mounted) return;
    setState(() {
      _phase = ok ? _Phase.sent : _Phase.form;
      _failed = !ok;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Column(
        children: [
          SafeArea(bottom: false, child: BackHeader(title: t.fhLeadTitle)),
          Expanded(
            child: _phase == _Phase.sent
                ? _Sent(t: t)
                : Form(
                    key: _form,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  t.fhLeadHeading,
                                  style: const TextStyle(
                                    fontSize: TypeScale.title,
                                    height: 1.45,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                t.fhLeadBody,
                                style: TextStyle(
                                  fontSize: TypeScale.label,
                                  height: 1.5,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (widget.about?.carName != null) ...[
                          const SizedBox(height: 14),
                          _CarRow(about: widget.about!),
                        ],
                        const SizedBox(height: 14),
                        FinFieldLabel(t.fhLeadName),
                        TextFormField(
                          controller: _name,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.name],
                          style: const TextStyle(fontSize: TypeScale.title),
                          decoration: _input(context),
                          validator: (v) => (v ?? '').trim().length < 2
                              ? t.fhLeadNameError
                              : null,
                        ),
                        const SizedBox(height: 14),
                        FinFieldLabel(t.fhLeadPhone),
                        // Board FinanceLead: «+966 | 55 123 4567».
                        FinPhoneInput(
                          controller: _phone,
                          validator: (v) => RegExp(
                            r'^5\d{8}$',
                          ).hasMatch(v.replaceAll(' ', ''))
                              ? null
                              : t.fhLeadPhoneError,
                        ),
                        const SizedBox(height: 14),
                        FinFieldLabel(t.fhLeadTime),
                        FinSeg<CallbackTime>(
                          label: t.fhLeadTime,
                          values: CallbackTime.values,
                          labelOf: (c) => c == CallbackTime.morning
                              ? t.fhLeadMorning
                              : t.fhLeadEvening,
                          selected: _time,
                          onChanged: (c) => setState(() => _time = c),
                        ),
                        if (widget.onFullApplication != null) ...[
                          const SizedBox(height: 14),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Semantics(
                              button: true,
                              child: InkWell(
                                onTap: widget.onFullApplication,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: 44,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    child: Align(
                                      alignment:
                                          AlignmentDirectional.centerStart,
                                      widthFactor: 1,
                                      child: Text.rich(
                                        TextSpan(
                                          children: [
                                            TextSpan(text: '${t.fhLeadReady} '),
                                            TextSpan(
                                              text: t.fhLeadFull,
                                              style: const TextStyle(
                                                decoration:
                                                    TextDecoration.underline,
                                              ),
                                            ),
                                          ],
                                        ),
                                        style: TextStyle(
                                          fontSize: TypeScale.body,
                                          color: scheme.onSurface,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                        if (_failed) ...[
                          const SizedBox(height: 12),
                          Semantics(
                            liveRegion: true,
                            child: Row(
                              children: [
                                Icon(
                                  Icons.error_outline_rounded,
                                  size: 18,
                                  color: scheme.error,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    t.fhLeadFailed,
                                    style: TextStyle(
                                      fontSize: TypeScale.label,
                                      color: scheme.error,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
          ),
          if (_phase != _Phase.sent)
            DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.surface.withValues(alpha: 0.86),
                border: Border(top: BorderSide(color: scheme.outlineVariant)),
              ),
              child: SafeArea(
                top: false,
                minimum: const EdgeInsets.only(bottom: 34),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: FinPrimaryButton(
                    label: t.fhLeadSubmit,
                    busy: _phase == _Phase.sending,
                    onPressed: _submit,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  InputDecoration _input(BuildContext context) => finInputDecoration(context);
}

final class _CarRow extends StatelessWidget {
  const _CarRow({required this.about});
  final FinanceCallbackContext about;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: finCard(context),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  about.carName!,
                  style: const TextStyle(
                    fontSize: TypeScale.bodyLarge,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (about.bankName != null && about.period != null)
                  Text(
                    t.fhLeadCarTerms(about.bankName!, '${about.period}'),
                    style: finCap(context),
                  ),
              ],
            ),
          ),
          if (about.monthly != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FinAmount(about.monthly!),
                Text(t.fhLeadEstimate, style: finCap(context)),
              ],
            ),
        ],
      ),
    );
  }
}

final class _Sent extends StatelessWidget {
  const _Sent({required this.t});
  final AppLocalizations t;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.phone_callback_rounded,
                size: 34,
                color: scheme.primary,
              ),
            ),
            const SizedBox(height: 14),
            Semantics(
              header: true,
              liveRegion: true,
              child: Text(
                t.fhLeadSentTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: TypeScale.display,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              t.fhLeadSentBody,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: TypeScale.bodyLarge, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            FinPrimaryButton(
              label: t.successClose,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ],
        ),
      ),
    );
  }
}
