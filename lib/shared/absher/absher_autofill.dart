import 'package:flutter/material.dart';
import '../../core/utils/bidi.dart' show ltrRun;
import 'package:flutter/services.dart';

import '../../core/constants/api_paths.dart';
import '../../core/di/injector.dart';
import '../../core/network/api_client.dart';
import '../../core/utils/responsive.dart';
import '../../features/auth/presentation/widgets/auth_bits.dart' show OtpField;
import '../../features/settings/bloc/locale_cubit.dart';
import '../../l10n/app_localizations.dart';
import '../navigation/sheet_routes.dart';
import '../../core/design/tokens.dart';
import '../../core/utils/digits.dart';

/// Absher/Yakeen autofill entry (website AbsherAutofill parity), shared by
/// the finance wizard, the offer forms and the online-store forms. Returns
/// the verified name / mobile / identity through [onFilled].
///
/// Boards: the row card (BuyReserve, FinPersonal), then the sheet —
/// AbsherFill (ID, mobile, birth month), AbsherOtp (4-digit code),
/// AbsherOtpError (red boxes + message) and AbsherFilled (snackbar).
final class AbsherAutofillButton extends StatelessWidget {
  const AbsherAutofillButton({
    super.key,
    required this.onFilled,
    this.title,
    this.dense = false,
  });

  /// Overrides the default «املأ البيانات من أبشر» title.
  final String? title;

  /// Board FinPersonal row: 12×14 padding and a 13px title.
  final bool dense;

  final void Function({String? fullName, String? mobile9, String? identityNo})
  onFilled;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    // Own Material: the row's white must paint above any coloured box
    // between it and the page's Material (sheets, forms).
    return Semantics(
      button: true,
      // The card's white is the Material itself (not an Ink decoration),
      // so it always paints — AbsherFilled lost an Ink-only card after the
      // sheet closed.
      child: Material(
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: Corners.card,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
        // No hover tint under a resting pointer (the card stays white).
        hoverColor: Colors.transparent,
        borderRadius: Corners.card,
        onTap: () async {
          final data = await showAppModalSheet<Map<String, String?>>(
            context,
            // AbsherFill / AbsherOtp boards: a WHITE sheet, grey close.
            backgroundColor: Theme.of(context).colorScheme.surface,
            builder: (_) => const AbsherSheet(),
          );
          if (data != null) {
            onFilled(
              fullName: data['fullName'],
              mobile9: data['mobile'],
              identityNo: data['identity'],
            );
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(t.finAbsherFilled),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          }
        },
        // Mockup: a white row card — person icon in brand, title + what it
        // fills, chevron at the end.
        child: Padding(
          padding: dense
              ? const EdgeInsets.symmetric(horizontal: 14, vertical: 12)
              : EdgeInsets.all(context.rs(16)),
          child: Row(
            children: [
              Icon(
                Icons.person_outline_rounded,
                size: IconSizes.l,
                color: scheme.primary,
              ),
              SizedBox(width: context.rs(12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title ?? t.finAbsherCardTitle,
                      style: TextStyle(
                        fontSize: dense ? 13 : context.rf(15),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      t.finAbsherSub,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                // Forward chevron: auto-mirrors to «‹» in RTL.
                Icons.chevron_right_rounded,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

/// The two-step Absher sheet (send code → verify code). Same endpoints and
/// payloads as before: POST [ApiPaths.absher] (actionType 3) then
/// POST /api/user/absher/fetch.
final class AbsherSheet extends StatefulWidget {
  const AbsherSheet({super.key});

  /// «+966 50 ••• 6543» for the OTP hint.
  static String maskPhone(String mobile9) {
    final d = mobile9.replaceAll(RegExp(r'\D'), '');
    if (d.length != 9) return '+966 $d';
    return '+966 ${d.substring(0, 2)} ••• ${d.substring(5)}';
  }

  @override
  State<AbsherSheet> createState() => _AbsherSheetState();
}

final class _AbsherSheetState extends State<AbsherSheet> {
  final _id = TextEditingController();
  final _mobile = TextEditingController();
  final _otp = TextEditingController();
  DateTime _birth = DateTime(1995);
  String? _guid;
  bool _busy = false;
  String? _error;

  /// Wrong code (AbsherOtpError): boxes turn red with the message.
  bool _badOtp = false;

  @override
  void dispose() {
    _id.dispose();
    _mobile.dispose();
    _otp.dispose();
    super.dispose();
  }

  String get _mobile9 {
    var mob = _mobile.text.trim().replaceAll(RegExp(r'\D'), '');
    if (mob.startsWith('966')) mob = mob.substring(3);
    if (mob.startsWith('0')) mob = mob.substring(1);
    return mob;
  }

  Future<void> _send() async {
    final id = int.tryParse(_id.text.trim());
    final mob = _mobile9;
    if (id == null || mob.length != 9) {
      setState(() => _error = AppLocalizations.of(context).formCheckFields);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final lang = sl<LocaleCubit>().state.languageCode;
      final res = await sl<ApiClient>().post<Map<String, dynamic>>(
        ApiPaths.absher,
        body: {
          'actionType': 3,
          'insertIdentity': id,
          'insertMobile': mob,
          'insertDateOfBirth':
              '${_birth.year}-${_birth.month.toString().padLeft(2, '0')}',
          'insertLanguage': lang,
          'insertCreatedUser': 'MobileAppAutofill',
        },
      );
      final ok = res.data?['ok'] == true;
      final guid = res.data?['guid']?.toString();
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (ok && (guid ?? '').isNotEmpty) {
          _guid = guid;
          _otp.clear();
          _badOtp = false;
        } else {
          _error =
              res.data?['error']?.toString() ??
              AppLocalizations.of(context).offersSubmitFailed;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = AppLocalizations.of(context).offersSubmitFailed;
      });
    }
  }

  /// Verifies the code; true pops the sheet with the Absher data.
  Future<bool> _confirm() async {
    final otp = int.tryParse(_otp.text.trim());
    if (otp == null) return false;
    setState(() {
      _busy = true;
      _error = null;
      _badOtp = false;
    });
    try {
      final res = await sl<ApiClient>().post<Map<String, dynamic>>(
        '/api/user/absher/fetch',
        body: {'guid': _guid, 'otp': otp},
      );
      final ok = res.data?['ok'] == true;
      final d = res.data?['data'] as Map<String, dynamic>?;
      if (!mounted) return false;
      if (ok && d != null) {
        final name = (d['fullNameAr'] ?? '').toString().trim().isNotEmpty
            ? d['fullNameAr'].toString()
            : [
                d['firstNameAr'],
                d['fatherNameAr'],
                d['grandFatherNameAr'],
                d['familyNameAr'],
              ].whereType<String>().where((s) => s.isNotEmpty).join(' ');
        Navigator.of(context).pop({
          'fullName': name,
          'mobile': d['mobile']?.toString(),
          'identity': d['identity']?.toString(),
        });
        return true;
      }
      setState(() {
        _busy = false;
        _badOtp = true;
        _error = AppLocalizations.of(context).finAbsherBadOtp;
      });
      return false;
    } catch (_) {
      if (!mounted) return false;
      setState(() {
        _busy = false;
        _error = AppLocalizations.of(context).offersSubmitFailed;
      });
      return false;
    }
  }

  /// Board field: white, 14 radius, line-strong outline (3:1 against the
  /// sheet), 2px ink when focused (never brand red).
  InputDecoration _deco(
    BuildContext context, {
    Widget? suffix,
    Widget? prefix,
  }) {
    final scheme = Theme.of(context).colorScheme;
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: Corners.media,
          borderSide: BorderSide(color: c, width: w),
        );
    final line = scheme.onSurfaceVariant.withValues(alpha: 0.8);
    return InputDecoration(
      suffixIcon: suffix,
      prefixIcon: prefix,
      filled: true,
      fillColor: scheme.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: border(line),
      enabledBorder: border(line),
      focusedBorder: border(scheme.onSurface, 2),
      errorBorder: border(scheme.error),
      focusedErrorBorder: border(scheme.error, 2),
    );
  }

  Widget _label(BuildContext context, String text) => Padding(
    padding: EdgeInsets.only(top: context.rs(18), bottom: context.rs(8)),
    child: Text(
      text,
      style: TextStyle(
        fontSize: context.rf(TypeScale.label),
        fontWeight: FontWeight.w700,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final otpStage = _guid != null;
    final birth = '${_birth.year}-${_birth.month.toString().padLeft(2, '0')}';

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          context.rs(20),
          context.rs(10),
          context.rs(20),
          context.rs(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: SheetHandle()),
            SizedBox(height: context.rs(8)),
            // Title on the start side, close on the end side.
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    container: true,
                    header: true,
                    child: Text(
                      t.finAbsher,
                      style: TextStyle(
                        fontSize: context.rf(18),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SheetCloseButton(iconSize: 24),
              ],
            ),
            Text(
              otpStage
                  // LTR isolate + no-break spaces: the number stays in
                  // order on one line («+966 50 ••• 6543»).
                  ? t.finAbsherOtpSent(
                      ltrRun(AbsherSheet.maskPhone(_mobile9)),
                    )
                  : t.finAbsherIntro,
              style: TextStyle(
                fontSize: context.rf(TypeScale.label),
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (!otpStage) ...[
              _label(context, t.finAbsherId),
              Directionality(
                textDirection: TextDirection.ltr,
                child: TextField(
                  controller: _id,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    const LatinDigitsFormatter(),
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  decoration: _deco(
                    context,
                    suffix: Icon(
                      Icons.badge_outlined,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              _label(context, t.finAbsherMobile),
              Directionality(
                textDirection: TextDirection.ltr,
                child: TextField(
                  controller: _mobile,
                  autofillHints: const [AutofillHints.telephoneNumberNational],
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    const LatinDigitsFormatter(),
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(9),
                  ],
                  decoration: _deco(
                    context,
                    prefix: IntrinsicHeight(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(width: 14),
                          Text(
                            '+966',
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.bodyLarge),
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 10),
                          VerticalDivider(
                            width: 1,
                            thickness: 1,
                            color: scheme.outlineVariant,
                          ),
                          const SizedBox(width: 10),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              _label(context, t.finAbsherBirth),
              // Birth month (Absher needs YYYY-MM).
              Semantics(
                button: true,
                label: '${t.finAbsherBirth} $birth',
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: Corners.media,
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _birth,
                      firstDate: DateTime(1930),
                      lastDate: DateTime.now(),
                      initialDatePickerMode: DatePickerMode.year,
                    );
                    if (picked != null) setState(() => _birth = picked);
                  },
                  child: InputDecorator(
                    // AbsherFill board: the calendar at the field's end
                    // (left in Arabic), like Sell4's expiry date.
                    decoration: _deco(
                      context,
                      suffix: Icon(
                        Icons.calendar_today_outlined,
                        size: IconSizes.m,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    child: Text(
                      birth,
                      textDirection: TextDirection.ltr,
                      style: TextStyle(fontSize: context.rf(TypeScale.subtitle)),
                    ),
                  ),
                ),
              ),
            ] else ...[
              SizedBox(height: context.rs(16)),
              OtpField(
                key: ValueKey('absher-otp-$_guid'),
                controller: _otp,
                // Focus = ink (never brand red); errors animate red.
                focusColor: scheme.onSurface,
                onVerify: (_) => _confirm(),
                // Mockup AbsherOtpError: red rings until the code changes.
                hasError: _badOtp,
                onChanged: (_) {
                  if (_badOtp) {
                    setState(() {
                      _badOtp = false;
                      _error = null;
                    });
                  }
                },
              ),
              if (!_badOtp)
                Center(
                  child: TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                            _guid = null;
                            _error = null;
                          }),
                    style: TextButton.styleFrom(
                      foregroundColor: scheme.onSurfaceVariant,
                    ),
                    child: Text(
                      t.finAbsherEdit,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.body),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
            if (_error != null)
              Padding(
                padding: EdgeInsets.only(top: context.rs(10)),
                child: Semantics(
                  liveRegion: true,
                  // Mockup `.err-msg`: a 16px info-circle before the text.
                  child: Text.rich(
                    TextSpan(
                      children: [
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Padding(
                            padding: const EdgeInsetsDirectional.only(end: 6),
                            child: ExcludeSemantics(
                              child: Icon(
                                Icons.info_outline_rounded,
                                size: IconSizes.s,
                                color: scheme.error,
                              ),
                            ),
                          ),
                        ),
                        TextSpan(text: _error!),
                      ],
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: scheme.error,
                      fontSize: context.rf(12.5),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            SizedBox(height: context.rs(18)),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: _busy ? null : (otpStage ? _confirm : _send),
              child: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.2),
                    )
                  : Text(otpStage ? t.finAbsherConfirm : t.finAbsherSend),
            ),
          ],
        ),
      ),
    );
  }
}
