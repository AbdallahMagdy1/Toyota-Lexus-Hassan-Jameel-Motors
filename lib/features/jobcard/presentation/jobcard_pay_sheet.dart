import '../../usage/presentation/usage_more.dart'
    show InspectionUsageSuggestion;
import '../../../shared/layout/text_lines.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/motion.dart';
import 'dart:convert' show base64Decode;
import 'dart:math' as math;

import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import 'package:flutter/material.dart';
import 'package:hj_mobile/shared/widgets/brand_logo.dart' show BrandLoader;
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/bidi.dart';
import '../../../core/utils/digits.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/navigation/sheet_routes.dart';
import '../../../shared/payments/payment_callbacks.dart';
import '../../coupons/domain/coupon_models.dart';
import '../../home/presentation/widgets/home_bits.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../data/jobcard_events.dart';
import '../data/jobcard_repository.dart';
import '../../account/presentation/service_evaluation_sheet.dart'
    show showServiceEvaluationSheet;
import '../../account/presentation/success_actions.dart';
import '../../../app/router/routes.dart';
import '../../../shared/navigation/sheet_exit.dart';
import '../../account/domain/account_models.dart' show WorkOrder, maskPlate;
import '../../workshop/presentation/home_live_extras.dart';
import '../../workshop/presentation/workshop_bits.dart' show wsClock;
import '../../../shared/motion/check_draw.dart';
import '../../../shared/motion/motion_tokens.dart' show MotionTheme;
import '../../../shared/widgets/back_header.dart' show BackHeader;
import '../../protection/presentation/protection_packages_view.dart'
    show StickyBarOverlay;
import '../../../shared/widgets/copyable_value.dart';
import '../../../shared/widgets/value_crossfade.dart';
import '../../../shared/payments/pay_models.dart';
import '../../../shared/payments/pay_widgets.dart';
import '../../../shared/widgets/app_media.dart';
import '../../../core/format/app_dates.dart';
import '../../../core/design/tokens.dart';
import '../../../shared/remote/sensitive_flow.dart';

/// Return URL the gateways redirect back to inside the WebView — never a
/// real page; navigation to it is intercepted and the capture endpoint runs.
// The payment return URL: PaymentCallbacks (carries the app language).

/// Opens the job-card payment sheet (بطاقة العمل) for the given job-card
/// GUID — the app-native version of the website's /jobCard/[number] page:
/// grouped line items, additional requests, cost summary, gateway picker
/// (MyFatoorah full / Tabby / Tamara / Sadad) and the in-app gateway WebView.
///
/// Phones (width < 600): it opens like the sheet (Job_Loading / Job_Failed
/// / Job_NotPayable / Job_Paid boards) and grows into a full page over the
/// tab bar once the card is payable (Invoice board) or just paid
/// (ServicePaid board). iPad / Fold / Duo keep the sheet throughout.
Future<void> showJobCardPaySheet(BuildContext context,
    {required String guid}) {
  if (jobCardAdaptsToPage(context)) {
    return Navigator.of(context, rootNavigator: true).push<void>(
      _JobCardRoute<void>(
        builder: (_) => _JobCardPaySheet(guid: guid, adaptive: true),
      ),
    );
  }
  return showAppModalSheet<void>(
    context,
    builder: (_) => _JobCardPaySheet(guid: guid),
  );
}

/// Whether the job card can grow into a full page (phones, width < 600).
bool jobCardAdaptsToPage(BuildContext context) =>
    opensAsPhonePage(context);

/// Phone job-card route: a dimmed, see-through route (the sheet's scrim
/// fades in on its own; tapping it closes the card) whose body slides up
/// from the bottom. The body decides how tall it is (sheet or page).
final class _JobCardRoute<T> extends PageRoute<T> {
  _JobCardRoute({required this.builder});

  final WidgetBuilder builder;

  @override
  bool get opaque => false;

  @override
  Color? get barrierColor => MediaInk.scrim.withValues(alpha: 0.55);

  @override
  String? get barrierLabel => 'sheet';

  @override
  bool get barrierDismissible => true;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 300);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 220);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation,
          Animation<double> secondaryAnimation) =>
      builder(context);

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation,
          Animation<double> secondaryAnimation, Widget child) =>
      SlideTransition(
        position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(
          CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          ),
        ),
        child: child,
      );
}

/* ─────────────────────────────── sheet ─────────────────────────────── */

enum _Phase { loading, failed, ready, success }

final class _JobCardPaySheet extends StatefulWidget {
  const _JobCardPaySheet({required this.guid, this.adaptive = false});

  final String guid;

  /// Phones: grows from a sheet into a full page for the Invoice and
  /// ServicePaid states (see [showJobCardPaySheet]).
  final bool adaptive;

  @override
  State<_JobCardPaySheet> createState() => _JobCardPaySheetState();
}

final class _JobCardPaySheetState extends State<_JobCardPaySheet> {
  late final JobCardRepository _repo = JobCardRepository(sl<ApiClient>());

  _Phase _phase = _Phase.loading;
  Map<String, dynamic>? _pay; // CheckJobCartStatus row
  Map<String, dynamic>? _netTotal; // summary.netTotal aggregates
  List<Map<String, dynamic>> _rows = const [];
  List<Map<String, dynamic>> _addLines = const [];
  Map<String, dynamic>? _addHeader;
  Map<String, dynamic>? _info; // Mntc_GetJobCardInfo — details row
  Map<String, dynamic>? _center; // center-info[0] — service provider
  bool _checkCustomer = false;
  bool _tamaraClose = false;

  bool _includeAdd = false;

  /// Phone page: once the card has grown into a page it stays one (paying,
  /// then «الفاتورة الضريبية» back to the bill), never shrinking back.
  bool _grown = false;

  /// Phone Invoice page: «طرق الدفع المتاحة» collapsed into one row (board
  /// Invoice) until tapped open into the method picker.
  bool _methodsOpen = false;

  /// Whether this card shows as a full page now (phones only).
  bool get _asPage {
    if (!widget.adaptive) return false;
    if (_phase == _Phase.success || (_phase == _Phase.ready && _canPay)) {
      _grown = true;
    }
    return _grown;
  }

  PaySelection _sel =
      PaySelection.initial(PayContext.service, ios: payIsApple);

  /// The existing backend channel for the chosen method: Apple Pay, card and
  /// STC Pay all settle through MyFatoorah 'full' (Apple Pay keeps its own
  /// 'applepay' tag, mapped to 'full' at approve time); BNPL goes to the
  /// chosen provider; SADAD keeps its own flow.
  String? get _method => switch (_sel.method) {
        PayMethod.applePay => 'applepay',
        PayMethod.card || PayMethod.stcPay => 'full',
        PayMethod.bnpl when _tamaraClose => null,
        PayMethod.bnpl =>
          _sel.provider == BnplProvider.tabby ? 'tabby' : 'tamara',
        PayMethod.sadad => 'sadad',
      };
  bool _busy = false;
  String? _error;
  String? _sadadIssued; // Sadad number issued during this session

  // Coupon — server-validated; the client only displays the verdict.
  final _couponCtrl = TextEditingController();
  CouponResult? _coupon;
  String _couponCode = '';
  bool _couponBusy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _couponCtrl.dispose();
    super.dispose();
  }

  /* ── derived state (mirrors the website page exactly) ── */

  // CheckJobCartStatus: status = 0 → PAID / settled / payment already issued
  // (e.g. a pending Sadad); status = 1 → still OPEN and payable. Do NOT invert.
  int get _status => jcNum(_pay, const ['status']).round();
  bool get _isPaid => _pay != null && _status == 0;

  String get _sadadNumber {
    if (_sadadIssued != null) return _sadadIssued!;
    if (_isPaid &&
        jcStr(_pay, const ['PaymentMethodID']).toLowerCase() == 'sadad') {
      return jcStr(_pay, const ['SadadNumber']);
    }
    return '';
  }

  double get _remaining => jcNum(_addHeader, const ['Remaining']);
  double get _paidAmount => jcNum(_addHeader, const ['PaidAmount']);

  /// The amount of the payment that just went through (ServicePaid).
  double _paidNow = 0;

  double get _total =>
      (_checkCustomer ? 0 : jcNum(_netTotal, const ['numberNet'])) +
      (_includeAdd ? _remaining : 0);

  /// Website gate: payment allowed only while the ERP order status is
  /// Approved / SentForPayment (empty status tolerated, like the site).
  bool get _stageAllowsPay {
    final s = jcStr(_info, const ['Order Status', 'OrderStatus']);
    return s.isEmpty ||
        RegExp('approved|sentforpayment', caseSensitive: false).hasMatch(s);
  }

  bool get _canPay =>
      !_checkCustomer &&
      _pay != null &&
      _status == 1 &&
      _sadadNumber.isEmpty &&
      _total > 0 &&
      _stageAllowsPay;

  /// Display-only coupon discount, capped at the payable total.
  double get _couponDiscount {
    final c = _coupon;
    if (c == null || !c.valid) return 0;
    return c.discountAmount.clamp(0.0, _total).toDouble();
  }

  /// Amount actually due after the coupon — drives the summary total and
  /// the BNPL split hints. (_netTotal is the raw summary aggregate map.)
  double get _dueTotal =>
      (_total - _couponDiscount).clamp(0.0, double.infinity).toDouble();

  /* ── data ── */

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _phase = _Phase.loading);
    final results = await Future.wait<dynamic>([
      _repo.paymentStatus(widget.guid),
      _repo.summary(widget.guid),
      _repo.tamaraStatus(widget.guid),
      _repo.additionalsLines(widget.guid),
      _repo.checkCustomer(widget.guid),
      _repo.info(widget.guid),
    ]);
    if (!mounted) return;
    final sum = results[1] as Map<String, dynamic>?;
    final lines = results[3] as List<Map<String, dynamic>>;
    final info = results[5] as Map<String, dynamic>?;
    final header = lines.isEmpty
        ? null
        : (await _repo.additionalsHeader(widget.guid)).firstOrNull;
    if (!mounted) return;
    // Website quirk: center-info wants the RECEPTION NUMBER off the info
    // row, not the job-card guid (guid only as fallback).
    final recId = jcStr(info, const ['Reception Number']);
    final center = (await _repo
            .centerInfo(recId.isEmpty ? widget.guid : recId))
        .firstOrNull;
    if (!mounted) return;
    setState(() {
      _pay = results[0] as Map<String, dynamic>?;
      _netTotal = jcMap(jcField(sum, const ['netTotal']));
      _rows = jcRows(jcField(sum, const ['jobCardRespons']));
      _tamaraClose = jcTruthy(
          (results[2] as List<Map<String, dynamic>>).firstOrNull,
          const ['TamarClose']);
      _addLines = lines;
      _addHeader = header;
      _info = info;
      _center = center;
      _checkCustomer = jcTruthy(
          (results[4] as List<Map<String, dynamic>>).firstOrNull,
          const ['CheckCustomer']);
      // No summary = no amounts: the failed state with a retry, never a
      // «تم سداد هذه البطاقة · ⃁ 0» built from an empty card.
      _phase = (sum == null && !silent)
          ? _Phase.failed
          : (_phase == _Phase.success ? _phase : _Phase.ready);
    });
  }

  /* ── coupon ── */

  Future<void> _applyCoupon() async {
    final code = _couponCtrl.text.trim().toUpperCase();
    if (code.isEmpty || _couponBusy) return;
    setState(() {
      _couponBusy = true;
      _coupon = null;
    });
    final lang = sl<LocaleCubit>().state.languageCode;
    final res = await _repo.validateCoupon(widget.guid, code, lang);
    if (!mounted) return;
    setState(() {
      _couponBusy = false;
      _coupon = res;
      _couponCode = code;
    });
  }

  void _clearCoupon() => setState(() {
        _coupon = null;
        _couponCode = '';
        _couponCtrl.clear();
      });

  /* ── payment flow ── */

  Future<void> _payNow(String Function(String, String) tr) async {
    // One tap = one charge (_busy is set before the first await).
    if (_busy) return;
    final method = _method;
    if (method == null) {
      setState(() => _error = tr('اختر طريقة الدفع.', 'Choose a payment method.'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });

    // CSV of the approved line GUIDs — same selection the website sends.
    final prudocts = [
      for (final r in _rows)
        if (jcTruthy(r, const ['Approved'])) jcStr(r, const ['GUID']),
    ].where((s) => s.isNotEmpty).join(',');

    // Apple Pay is the SAME MyFatoorah 'full' channel server-side — the
    // gateway page surfaces the Apple Pay sheet on Apple devices.
    final backendType = method == 'applepay' ? 'full' : method;
    final res = await _repo.approvePayment(
      widget.guid,
      prudocts: prudocts,
      paymentType: backendType,
      callback: PaymentCallbacks.of(
        sl<LocaleCubit>().state.languageCode,
      ).jobCard,
      // Only a code the server declared valid is forwarded — the backend
      // recomputes the discount itself.
      couponCode: (_coupon?.valid ?? false) ? _couponCode : null,
    );
    if (!mounted) return;

    // Sadad — the WORKING Agreements cycle (jobCard/index.jsx): the approve
    // proc returns a url_payment that MUST be visited; that hop registers
    // the bill and bounces back to the callback with PaymentMethod=sadad&
    // PaymentType=Fully. Only AFTER it does CreateSadadCodeMT return the
    // bill number. Skipping the hop (the old behavior here) left the bill
    // unregistered, so no number ever came back.
    if (method == 'sadad') {
      final url = jcStr(
          res, const ['url_payment', 'URL_Payment', 'Url', 'url_paymen']);
      if (url.isNotEmpty && url != 'null') {
        await Navigator.of(context, rootNavigator: true)
            .push<(String, String, String)>(MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => _JobCardGatewayPage(url: url),
        ));
        if (!mounted) return;
      }
      // Redirect completed / closed / not required by this proc variant —
      // fetch the number either way; the code endpoint is idempotent.
      await _issueSadad(res, tr);
      return;
    }

    final url = jcStr(res, const ['url_payment', 'URL_Paytabs', 'Url']);
    if (url.isEmpty || url == 'null') {
      final err = jcStr(res, const ['MessageError', 'Error_messages']);
      setState(() {
        _busy = false;
        _error = err.isNotEmpty && err != 'null'
            ? err
            : tr('تعذّر بدء عملية الدفع. حاول مرة أخرى.',
                'Could not start the payment. Please try again.');
      });
      return;
    }

    final ret = await Navigator.of(context, rootNavigator: true)
        .push<(String, String, String)>(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _JobCardGatewayPage(url: url),
    ));
    if (!mounted) return;
    if (ret == null) {
      // User closed the gateway — a cancel, not a failure.
      setState(() => _busy = false);
      return;
    }
    await _confirmReturn(ret.$1, ret.$2, ret.$3, method, tr);
  }

  /// CreateSadadCodeMT — issues/reads the Sadad bill number after the
  /// gateway hop. Parses tolerantly like the Agreements frontend: both
  /// sadadNumber/SadadNumber spellings, strips embedded quotes, and only
  /// accepts a numeric code.
  Future<void> _issueSadad(
      Map<String, dynamic>? approveRes, String Function(String, String) tr) async {
    final sadad = await _repo.sadadCode(widget.guid);
    if (!mounted) return;
    final snum = jcStr(sadad, const ['sadadNumber', 'SadadNumber'])
        .replaceAll('"', '')
        .trim();
    if (snum.isNotEmpty && snum != 'null' && int.tryParse(snum) != null) {
      setState(() {
        _busy = false;
        _sadadIssued = snum;
      });
      _load(silent: true); // pull the pending-Sadad payment status
    } else {
      final msg = jcStr(sadad, const [
        'sadadMessage', 'MessageError', 'Error_messages', 'ErrorMessage',
      ]);
      final approveMsg =
          jcStr(approveRes, const ['MessageError', 'Error_messages']);
      final best = msg.isNotEmpty && msg != 'null'
          ? msg
          : approveMsg.isNotEmpty && approveMsg != 'null'
              ? approveMsg
              : '';
      setState(() {
        _busy = false;
        _error = best.isNotEmpty
            ? best
            : tr('تعذّر إصدار فاتورة سداد. حاول مرة أخرى.',
                'Could not issue the Sadad invoice. Please try again.');
      });
    }
  }

  /// Post-return confirm/capture — the website's callback effect, plus the
  /// refetch it was missing so the paid state shows immediately.
  Future<void> _confirmReturn(String pm, String pt, String orderId,
      String chosenMethod, String Function(String, String) tr) async {
    var gateway = pm;
    if (gateway.isEmpty) {
      gateway = chosenMethod == 'full' || chosenMethod == 'applepay'
          ? 'myfatoorah'
          : chosenMethod;
    }
    final res = switch (gateway) {
      'paytabs' when pt == 'partial' =>
        await _repo.paytabsStatusPartially(widget.guid),
      'paytabs' => await _repo.paytabsStatusFully(widget.guid),
      'tamara' => await _repo.tamaraCapture(widget.guid, orderId),
      'tabby' => await _repo.tabbyCapture(widget.guid),
      _ => await _repo.myFatoorahStatusFully(widget.guid),
    };
    if (!mounted) return;

    final hasError = jcField(res, const ['MessageError', 'Error_messages']);
    final ok = jobCardPaymentConfirmed(
      res,
      // MyFatoorah (card / Apple Pay): an explicit success only. The other
      // gateways' capture answers keep their existing reading.
      strict: switch (gateway) {
        'paytabs' || 'tamara' || 'tabby' => false,
        _ => true,
      },
    );
    if (ok) {
      setState(() {
        _busy = false;
        _paidNow = _total;
        _phase = _Phase.success;
      });
      _load(silent: true); // refetch → the paid banner shows behind Done
      // Home, «طلباتي», live tracking and the Live Activity refetch too.
      JobCardEvents.notifyPaid();
    } else {
      final err = '${hasError ?? ''}'.trim();
      final failed = err.isNotEmpty && err != 'null';
      setState(() {
        _busy = false;
        // No explicit success is never «paid»: an error is a failure, no
        // answer is pending (the money may be taken — never ask to pay
        // again; the refetch shows the paid state once it is posted).
        _error = failed
            ? err
            : tr(
                'لم يصلنا تأكيد الدفع بعد. لا تُعِد الدفع، ستتحدّث حالة الفاتورة عند التأكيد.',
                'We have not received the payment confirmation yet. Please don\'t pay again — the invoice updates once it is confirmed.',
              );
      });
      if (!failed) _load(silent: true);
    }
  }

  /* ── job-card details (website /jobCard page parity) ── */

  static String _fmtDT(String raw, {bool dateOnly = false}) {
    final d = DateTime.tryParse(raw);
    if (d == null) return '—';
    String two(int n) => n.toString().padLeft(2, '0');
    // Job_Vehicle board: ISO «2024-03-18» (LTR-isolated by bidiValue).
    final date = dateOnly
        ? '${d.year}-${two(d.month)}-${two(d.day)}'
        : '${two(d.day)}/${two(d.month)}/${d.year}';
    return dateOnly ? date : '$date ${two(d.hour)}:${two(d.minute)}';
  }

  /// Job_* header dates: «20 أكتوبر · 11:05 ص» (day + month name, 12-hour
  /// clock with ص/م), Latin digits.
  static String _fmtWhen(String raw, String lang) {
    final d = DateTime.tryParse(raw);
    if (d == null) return '—';
    return latinDigits('${formatDate(d, DatePatterns.dayMonth, lang)} · '
        '${formatDate(d, DatePatterns.time, lang)}');
  }

  /// Mockup Job_* header: «بطاقة العمل» + number at the start, the car +
  /// plate at the end; under a hairline, receipt / delivery side by side
  /// and the reception engineer (with phone) across.
  Widget _headerCard(BuildContext context, String Function(String, String) tr,
      bool isAr, ColorScheme scheme) {
    final orderNo = jcStr(_info, const ['MaintenanceOrderID']);
    final receipt = jcStr(_info, const ['Receipt Date']);
    final delivery = jcStr(_info, const ['Date and time of delivery']);
    final engineer = isAr
        ? jcStr(_info, const ['Reception Engineer Ar', 'Reception Engineer'])
        : jcStr(_info, const ['Reception Engineer']);
    // No phone next to the engineer: `mobileNo` is the CUSTOMER's number
    // (it was shown here as if it were the engineer's), and a staff number
    // is never shown to customers (PDPL). The server drops/masks both.
    final model = jcStr(_info, const ['Model']);
    // Masked like every other surface (order cards, home, widgets).
    final plate = maskPlate(jcStr(_info, const ['Plate Number']));

    final cap = TextStyle(
        fontSize: context.rf(TypeScale.small), color: scheme.onSurfaceVariant);
    final val = TextStyle(
        fontSize: context.rf(TypeScale.label), fontWeight: FontWeight.w700);
    Widget cell(String label, String value, {bool ltr = false}) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: cap),
            Text(value.isEmpty ? '—' : value,
                textDirection: ltr ? TextDirection.ltr : null, style: val),
          ],
        );

    return Container(
      margin: EdgeInsets.only(bottom: context.rs(12)),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: softCardDecoration(context, radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr('بطاقة العمل', 'Job card'), style: cap),
                  if (orderNo.isNotEmpty)
                    CopyableValue(
                        label: AppLocalizations.of(context).cpyJobCardNo,
                        value: orderNo,
                        showLabel: false,
                        style: TextStyle(
                            fontSize: context.rf(TypeScale.title),
                            fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            if (model.isNotEmpty || plate.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (model.isNotEmpty) Text(model, style: cap),
                  if (plate.isNotEmpty)
                    Text(
                      plate,
                      textDirection: TextDirection.ltr,
                      style: cap,
                    ),
                ],
              ),
          ]),
          if (receipt.isNotEmpty ||
              delivery.isNotEmpty ||
              engineer.isNotEmpty) ...[
            const SizedBox(height: 10),
            Divider(height: 1, color: scheme.outlineVariant),
            const SizedBox(height: 10),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                  child: cell(tr('تاريخ الاستلام', 'Received'),
                      receipt.isEmpty ? '' : _fmtWhen(receipt, isAr ? 'ar' : 'en'))),
              const SizedBox(width: 12),
              Expanded(
                  child: cell(tr('موعد التسليم', 'Delivery'),
                      delivery.isEmpty ? '' : _fmtWhen(delivery, isAr ? 'ar' : 'en'))),
            ]),
            if (engineer.isNotEmpty) ...[
              const SizedBox(height: 8),
              cell(tr('مهندس الاستقبال', 'Reception engineer'), engineer),
            ],
          ],
        ],
      ),
    );
  }

  /// One collapsible details panel (collapsed by default, like the
  /// website). Mockup Job_Details: 15px bold title, 13px label/value
  /// rows split by hairlines.
  Widget _detailsPanel(BuildContext context, String title,
      List<(String, String)> rows, ColorScheme scheme,
      {Widget? extra, double rowHeight = 36,
      Map<String, String> copyLabels = const {}}) {
    return Container(
      margin: EdgeInsets.only(bottom: context.rs(10)),
      decoration: softCardDecoration(context, radius: 20),
      clipBehavior: Clip.antiAlias,
      // Own ink layer: the header's hover / press ink stays inside the
      // rounded card instead of painting a square on the sheet behind it.
      child: Material(
        type: MaterialType.transparency,
        child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16),
          minTileHeight: 52,
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          // Mockup Job_*: a light 18px --ink3 chevron (down / up).
          onExpansionChanged: (v) => setState(() => _panelOpen[title] = v),
          trailing: AnimatedRotation(
            turns: (_panelOpen[title] ?? false) ? 0.5 : 0,
            duration: context.reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 200),
            child: Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 22,
              color: Theme.of(context).inputDecorationTheme.hintStyle?.color ??
                  scheme.outline,
            ),
          ),
          title: Text(title,
              style: TextStyle(
                  fontSize: context.rf(TypeScale.bodyLarge), fontWeight: FontWeight.w700)),
          children: [
            for (final (label, value) in rows)
              Container(
                // Mockup Job_Vehicle: 36px rows; Job_Details: 40px.
                constraints: BoxConstraints(minHeight: rowHeight),
                alignment: AlignmentDirectional.centerStart,
                decoration: BoxDecoration(
                  border:
                      Border(top: BorderSide(color: scheme.outlineVariant)),
                ),
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: TextStyle(
                            fontSize: context.rf(TypeScale.label),
                            color: scheme.onSurfaceVariant)),
                    const SizedBox(width: 12),
                    Expanded(
                      // Phones, IDs, VINs, dates: LTR in written order;
                      // identifiers (VIN, plate, tax no.) copy.
                      child: copyLabels[label] != null &&
                              value.trim().isNotEmpty &&
                              value != 'null'
                          ? CopyableValue(
                              label: copyLabels[label]!,
                              value: value.trim(),
                              showLabel: false,
                              textAlign: TextAlign.end,
                              style: TextStyle(
                                  fontSize: context.rf(TypeScale.label),
                                  fontWeight: FontWeight.w700),
                            )
                          : BidiText(
                              value.isEmpty || value == 'null'
                                  ? '—'
                                  : bidiValue(value),
                              textAlign: TextAlign.end,
                              style: TextStyle(
                                  fontSize: context.rf(TypeScale.label),
                                  fontWeight: FontWeight.w700),
                            ),
                    ),
                  ],
                ),
              ),
            ?extra,
          ],
        ),
      ),
      ),
    );
  }

  /// The 15 visual-inspection checkboxes (ERP field codes verbatim).
  static const List<(String, String, String)> _inspectionItems = [
    ('FloorMat', 'دواسات الأرضية', 'Floor mats'),
    ('AshTry', 'المنفضة', 'Ashtray'),
    ('Lighter', 'الولاعة', 'Lighter'),
    ('SpareTire', 'الإطار الاحتياطي', 'Spare tire'),
    ('WhealJack', 'رافعة السيارة', 'Car jack'),
    ('WheelCaps', 'أغطية العجلات', 'Wheel covers'),
    ('ToolBox', 'صندوق العدة', 'Toolbox'),
    ('AllyWheel', 'الجنوط', 'Alloy wheels'),
    ('AllyWheelLock', 'قفل الجنوط', 'Alloy wheel lock'),
    ('FirstAidKit', 'حقيبة الإسعافات', 'First aid kit'),
    ('SmartKeyRemote', 'ريموت المفتاح', 'Smart key remote'),
    ('USBDevice', 'منفذ USB', 'USB device'),
    ('DVDnavScreen', 'شاشة الملاحة', 'Navigation screen'),
    ('NavMemoryCard', 'بطاقة ذاكرة الملاحة', 'Nav memory card'),
    ('AirComprissor', 'ضاغط الهواء', 'Air compressor'),
  ];

  Widget _inspectionPanel(BuildContext context,
      String Function(String, String) tr, bool isAr, ColorScheme scheme) {
    final img = jcStr(_info, const ['CarImage', 'carImage']);
    Uint8List? bytes;
    if (img.isNotEmpty && img != 'null') {
      try {
        bytes = base64Decode(img);
      } catch (_) {}
    }
    return _detailsPanel(
      context,
      tr('الفحص الظاهري', 'Visual inspection'),
      const [],
      scheme,
      extra: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (bytes != null) ...[
            // Job_Inspection board: the intake photo sits centred on a
            // 120 px grey stage (no caption chip).
            Semantics(
              image: true,
              label: tr('صورة السيارة عند الاستلام', 'Car photo at check-in'),
              child: Container(
                height: 120,
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: stageColors(context).first,
                  borderRadius: Corners.control,
                ),
                child: FractionallySizedBox(
                  widthFactor: 0.62,
                  child: AppMedia.image(
                    kind: MediaKind.carGallery,
                    image: MemoryImage(bytes),
                    decodeWidth: 240,
                  ),
                ),
              ),
            ),
            SizedBox(height: context.rs(10)),
          ],
          // Board: two columns, 28 px rows.
          Wrap(
            spacing: context.rs(10),
            runSpacing: 2,
            children: [
              for (final (code, ar, en) in _inspectionItems)
                SizedBox(
                  width: (MediaQuery.sizeOf(context).width - context.rs(80)) / 2,
                  child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 28),
                  child: Row(children: [
                    // Mockup: ink check vs an empty ring (shape carries
                    // the state, never colour alone).
                    Icon(
                      jcTruthy(_info, [code])
                          ? Icons.check_circle_outline_rounded
                          : Icons.radio_button_off_rounded,
                      size: IconSizes.s,
                      color: jcTruthy(_info, [code])
                          ? scheme.onSurface
                          : scheme.onSurfaceVariant,
                    ),
                    SizedBox(width: context.rs(6)),
                    Expanded(
                      child: Text(tr(ar, en),
                          maxLines: context.lines(1),
                          overflow: context.clip,
                          // Board: absent items read muted.
                          style: TextStyle(
                              fontSize: context.rf(TypeScale.small),
                              color: jcTruthy(_info, [code])
                                  ? scheme.onSurface
                                  : scheme.onSurfaceVariant)),
                    ),
                  ]),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Terms & conditions — numbered lines from the info row, '<>' → ' — '.
  void _showTerms(BuildContext context, String Function(String, String) tr,
      bool isAr) {
    final raw = isAr
        ? jcStr(_info, const ['TermsConditionsAr'])
        : jcStr(_info, const ['TermsConditionsEn']);
    final lines = raw
        .split('\n')
        .where((l) => l.trim().isNotEmpty)
        .map((l) => l.replaceAll('<>', ' — '))
        .toList();
    final orderNo = jcStr(_info, const ['MaintenanceOrderID']);
    // Mockup JobTerms: a 26-radius card inset 24, title + «بطاقة العمل
    // 58213», numbered terms split by hairlines, full-width «إغلاق».
    showDialog<void>(
      context: context,
      barrierColor: MediaInk.scrim.withValues(alpha: 0.2),
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          shape: RoundedRectangleBorder(borderRadius: Corners.sheet),
          backgroundColor: scheme.surface,
          surfaceTintColor: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(tr('الشروط والأحكام', 'Terms & conditions'),
                      style: TextStyle(
                          fontSize: ctx.rf(TypeScale.display),
                          height: 1.35,
                          fontWeight: FontWeight.w700)),
                ),
                if (orderNo.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  // JobTerms board: «بطاقة العمل 58213 · فرع الخبر» — the
                  // branch from the live-tracking details when known
                  // (cached; flags off → no request, number only).
                  HomeLiveBuilder(
                    order: WorkOrder(guid: widget.guid),
                    builder: (_, hl) => Text(
                        jobTermsSubtitle(tr('بطاقة العمل', 'Job card'),
                            orderNo, hl.details?.branch(isAr ? 'ar' : 'en')),
                        style: TextStyle(
                            fontSize: ctx.rf(TypeScale.small),
                            color: scheme.onSurfaceVariant)),
                  ),
                ],
                const SizedBox(height: 14),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: lines.length,
                    itemBuilder: (_, i) => Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        border: i == 0
                            ? null
                            : Border(
                                top: BorderSide(color: scheme.outlineVariant)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 18,
                            child: Text('${i + 1}.',
                                style: TextStyle(
                                    fontSize: ctx.rf(TypeScale.label),
                                    height: 1.6,
                                    fontWeight: FontWeight.w700)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(lines[i],
                                style: TextStyle(
                                    fontSize: ctx.rf(TypeScale.label), height: 1.6)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    foregroundColor: scheme.onSurface,
                    side: BorderSide(color: scheme.outlineVariant),
                    shape: RoundedRectangleBorder(
                        borderRadius: Corners.media),
                    textStyle: TextStyle(
                        fontFamily: kAppFontFamily,
                        fontSize: ctx.rf(TypeScale.subtitle),
                        fontWeight: FontWeight.w700),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(tr('إغلاق', 'Close')),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Expanded state of each details panel (for its chevron).
  final Map<String, bool> _panelOpen = {};

  /* ── build ── */

  @override
  Widget build(BuildContext context) {
    final lang = sl<LocaleCubit>().state.languageCode;
    final isAr = lang == 'ar';
    String tr(String ar, String en) => isAr ? ar : en;
    final scheme = Theme.of(context).colorScheme;
    final asPage = _asPage;

    final body = SafeArea(
        top: false,
        // Invoice page: the sticky pay bar clears the home indicator itself.
        bottom: !(asPage && _phase == _Phase.ready && _canPay),
        child: Column(children: [
          if (asPage) ...[
            // Board Invoice: the back disc and «الفاتورة» centred; board
            // ServicePaid has no top bar at all.
            if (_phase != _Phase.success)
              BackHeader(
                title: tr('الفاتورة', 'Invoice'),
                onBack: () => Navigator.of(context).maybePop(),
              ),
          ] else ...[
          const SheetHandle(),
          // Job_* boards: the sheet title at the start (22 pt), a round
          // surface close button at the end.
          Padding(
            padding: EdgeInsets.fromLTRB(
                context.rs(16), 0, context.rs(16), context.rs(8)),
            child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Semantics(
                    header: true,
                    container: true,
                    child: Text(
                      tr('دفع بطاقة العمل', 'Job card payment'),
                      style: TextStyle(
                          fontSize: context.rf(TypeScale.display),
                          height: 1.35,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                style: IconButton.styleFrom(
                  backgroundColor: scheme.surface,
                  minimumSize: const Size(44, 44),
                ),
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const CloseGlyph(),
              ),
            ]),
          ),
          ],
          Expanded(
            child: switch (_phase) {
              _Phase.loading => _Skeleton(),
              _Phase.failed => _FailedView(tr: tr, onRetry: _load),
              // ServicePaid «جاهزة الساعة 4:30 م» (FeatureFlags.
              // liveTrackingDetails): off → built without it, no request.
              _Phase.success => HomeLiveBuilder(
                order: WorkOrder(guid: widget.guid),
                builder: (context, hl) => _SuccessView(
                  topGap: asPage ? 96 : 24,
                  readyAt: hl.details?.etaAt,
                  branchName: hl.details?.branch(lang) ?? '',
                  onRate: () => showServiceEvaluationSheet(
                    context,
                    guid: widget.guid,
                  ),
                  tr: tr,
                  onDone: () => setState(() => _phase = _Phase.ready),
                  amount: _paidNow,
                  orderNo: jcStr(_info, const ['MaintenanceOrderID']),
                  car: [
                    jcStr(_info, const ['Model']),
                    jcStr(_info, const ['Model Year', 'Year']),
                  ].where((s) => s.isNotEmpty).join(' '),
                  branchAddress: isAr
                      ? jcStr(_center, const [
                          'BrnachAddressAr', 'BranchAddressAr',
                          'BranchAddressEn',
                        ])
                      : jcStr(_center, const [
                          'BranchAddressEn', 'BrnachAddressAr',
                          'BranchAddressAr',
                        ]),
                ),
              ),
              _Phase.ready => asPage && _canPay
                  ? _invoicePage(context, tr, isAr, scheme)
                  : _content(context, tr, isAr, scheme),
            },
          ),
        ]),
      );
    if (!widget.adaptive) {
      return SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.88,
        child: body,
      );
    }
    // Phone: the sheet (88% tall, rounded top) grows into the full page
    // (status bar included) when the card turns into the Invoice /
    // ServicePaid page.
    final size = MediaQuery.sizeOf(context);
    final m = MotionTheme.of(context);
    return Align(
      alignment: Alignment.bottomCenter,
      child: AnimatedContainer(
        duration: m.base,
        curve: m.standard,
        height: asPage ? size.height : size.height * 0.88,
        padding: EdgeInsets.only(
            top: asPage ? MediaQuery.paddingOf(context).top : 0),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          // ServicePaid board: the paid page is white (--surface).
          color: asPage && _phase == _Phase.success
              ? Theme.of(context).colorScheme.surface
              : Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.vertical(
              top: Radius.circular(asPage ? 0 : 24)),
        ),
        child: Material(type: MaterialType.transparency, child: body),
      ),
    );
  }

  /// Board Invoice (phone page): the bill scrolls under a sticky «ادفع»
  /// bar, and «طرق الدفع المتاحة» is one collapsed row until tapped.
  Widget _invoicePage(BuildContext context, String Function(String, String) tr,
      bool isAr, ColorScheme scheme) {
    return StickyBarOverlay(
      bar: _InvoicePayBar(
        child: PayCta(
          total: _dueTotal,
          selection: _sel,
          busy: _busy,
          showHeader: false,
          // Invoice board: «ادفع 1,195 ﷼» while the methods are the
          // collapsed «طرق الدفع المتاحة» row; the method's own wording
          // once the picker is open.
          message: _methodsOpen ? null : AppLocalizations.of(context).wsdPay,
          onPay: () => _payNow(tr),
        ),
      ),
      builder: (context, clearance) =>
          _content(context, tr, isAr, scheme, pinnedCta: clearance),
    );
  }

  Widget _amountCard(
      BuildContext context, String Function(String, String) tr) {
    final scheme = Theme.of(context).colorScheme;
    final no = jcStr(_info, const ['MaintenanceOrderID']);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: softCardDecoration(context, radius: 20),
      child: Column(children: [
        Text(
          [
            tr('المبلغ المستحق', 'Amount due'),
            if (no.isNotEmpty) tr('أمر عمل $no', 'Work order $no'),
          ].join(' · '),
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: context.rf(TypeScale.small), color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        PriceText(
          price: _dueTotal,
          currency: AppLocalizations.of(context).currency,
          contactForPrice: '',
          fontSize: context.rf(34),
        ),
        const SizedBox(height: 4),
        Text(
          tr('شامل ضريبة القيمة المضافة 15%', 'Including 15% VAT'),
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: context.rf(TypeScale.label), color: scheme.onSurfaceVariant),
        ),
      ]),
    );
  }

  /// [pinnedCta]: the phone Invoice page pins «ادفع» in a sticky bar
  /// this tall (null: the CTA sits in the list, as in the sheet); the
  /// methods then start as the collapsed «طرق الدفع المتاحة» row.
  Widget _content(BuildContext context, String Function(String, String) tr,
      bool isAr, ColorScheme scheme, {double? pinnedCta}) {
    final t = AppLocalizations.of(context);
    // Group the summary rows like the website (dedupe on "Group").
    final groups = <String, (String, List<Map<String, dynamic>>)>{};
    for (final r in _rows) {
      final key = jcStr(r, const ['Group']);
      final k = key.isEmpty ? '—' : key;
      final name = isAr
          ? jcStr(r, const ['Group Ar', 'Group'])
          : jcStr(r, const ['Group']);
      (groups[k] ??= (name.isEmpty ? '—' : name, [])).$2.add(r);
    }

    final pinned = pinnedCta != null;
    return ListView(
      padding: EdgeInsets.fromLTRB(context.rs(16), context.rs(6),
          context.rs(16), context.rs(28) + (pinnedCta ?? 0)),
      children: [
        // Mockup Invoice: while payable the page leads with the amount due
        // (order no., big total, VAT note); otherwise the website header.
        if (_canPay)
          _amountCard(context, tr)
        else if (_info != null)
          _headerCard(context, tr, isAr, scheme),
        if (_isPaid && _sadadNumber.isEmpty) _paidBanner(context, tr),
        if (_sadadNumber.isNotEmpty) _sadadPanel(context, tr, _sadadNumber),

        // ── بنود بطاقة العمل ──
        if (groups.isNotEmpty) ...[
          // Mockup: Invoice (payable) lists the items straight under the
          // amount; Job_NotPayable / Job_Paid label them.
          if (_canPay)
            SizedBox(height: context.rs(12))
          else
            _SectionLabel(tr('بنود بطاقة العمل', 'Job card items')),
          // Job_* boards: 44 px item rows split by hairlines.
          Container(
            padding: EdgeInsets.symmetric(horizontal: context.rs(16)),
            decoration: softCardDecoration(context, radius: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (gi, g) in groups.values.indexed) ...[
                  if (gi > 0)
                    Divider(
                        height: context.rs(18),
                        color: scheme.outline.withValues(alpha: 0.35)),
                  // Mockup: plain item rows; a group name only when the
                  // card really has several groups.
                  if (groups.length > 1) ...[
                    Text(g.$1,
                        style: TextStyle(
                            fontSize: context.rf(12.5),
                            fontWeight: FontWeight.w700)),
                    SizedBox(height: context.rs(6)),
                  ],
                  for (final (ii, it) in g.$2.indexed) ...[
                    if (ii > 0)
                      Divider(height: 1, color: scheme.outlineVariant),
                    _lineRow(
                      context,
                      name: isAr
                          ? jcStr(it, const ['Product Ar', 'Product'])
                          : jcStr(it, const ['Product']),
                      qty: jcNum(it, const ['Qty']),
                      price: jcNum(
                          it, const ['Net Total', 'Net Total Excluding Tax']),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ],

        // ── طلبات إضافية ──
        if (_addLines.isNotEmpty) ...[
          _SectionLabel(tr('طلبات إضافية', 'Additional requests')),
          Container(
            padding: EdgeInsets.all(context.rs(14)),
            decoration: softCardDecoration(context, radius: 18),
            child: Column(children: [
              for (final it in _addLines)
                _lineRow(
                  context,
                  name: isAr
                      ? jcStr(it, const ['OrderName', 'OrderNameEn'])
                      : jcStr(it, const ['OrderNameEn', 'OrderName']),
                  qty: jcNum(it, const ['Qty']),
                  price: jcNum(it, const ['NetTotal', 'SalesPrice']),
                ),
              if (!_checkCustomer && _remaining > 0) ...[
                SizedBox(height: context.rs(6)),
                InkWell(
                  borderRadius: Corners.control,
                  onTap: () => setState(() => _includeAdd = !_includeAdd),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: context.rs(10), vertical: context.rs(11)),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: Corners.control,
                    ),
                    child: Row(children: [
                      Icon(
                        _includeAdd
                            ? Icons.check_box_rounded
                            : Icons.check_box_outline_blank_rounded,
                        size: IconSizes.m,
                        color: _includeAdd
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                      SizedBox(width: context.rs(8)),
                      Expanded(
                        child: Text(
                          tr('تضمين المبلغ المتبقّي لبطاقة العمل الرئيسية',
                              'Include the remaining main job-card amount'),
                          style: TextStyle(
                              fontSize: context.rf(11.5),
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                      PriceText(
                          price: _remaining,
                          currency: '',
                          contactForPrice: '',
                          fontSize: context.rf(TypeScale.small)),
                    ]),
                  ),
                ),
              ],
            ]),
          ),
        ],

        // ── ملخص التكاليف ──
        SizedBox(height: context.rs(12)),
        // Board Invoice (payable, no discount / prepayment / coupon): a
        // grouped list — subtotal, VAT 15%, total — in 52 pt rows.
        if (_canPay &&
            _couponDiscount == 0 &&
            _paidAmount == 0 &&
            jcNum(_netTotal, const ['numberDiscount']) <= 0 &&
            jcNum(_netTotal, const ['numberTax']) > 0)
          _invoiceTotals(context, tr, scheme)
        else
        Container(
          padding: EdgeInsets.all(context.rs(16)),
          decoration: softCardDecoration(context, radius: 20),
          child: Column(children: [
            // Mockup Job_*: VAT + the total; the pre-discount lines only
            // when there really is a discount.
            if (jcNum(_netTotal, const ['numberDiscount']) > 0) ...[
              _priceRow(
                  context,
                  tr('الإجمالي قبل الخصم', 'Total before discount'),
                  jcNum(_netTotal, const ['numberTotalBefore'])),
              _priceRow(context, tr('الخصم', 'Discount'),
                  jcNum(_netTotal, const ['numberDiscount'])),
            ],
            // Board Invoice (payable): the pre-tax subtotal, then «ضريبة
            // القيمة المضافة 15%»; Job_* (not payable / paid) keep the
            // bare VAT row.
            if (_canPay && jcNum(_netTotal, const ['numberTax']) > 0)
              _priceRow(
                  context,
                  tr('المجموع قبل الضريبة', 'Subtotal before VAT'),
                  _total - jcNum(_netTotal, const ['numberTax'])),
            _priceRow(
                context,
                _canPay
                    ? tr('ضريبة القيمة المضافة 15%', 'VAT 15%')
                    : tr('ضريبة القيمة المضافة', 'VAT'),
                jcNum(_netTotal, const ['numberTax'])),
            if (_paidAmount > 0)
              _priceRow(context, tr('مدفوع مسبقًا', 'Prepaid'), _paidAmount,
                  hideNever: true),
            if (_couponDiscount > 0)
              Padding(
                padding: EdgeInsets.only(bottom: context.rs(6)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Flexible(
                          child: Text(
                            AppLocalizations.of(context).cpnCouponDiscount,
                            maxLines: context.lines(1),
                            overflow: context.clip,
                            style: TextStyle(
                                fontSize: context.rf(TypeScale.small),
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.onSurface),
                          ),
                        ),
                        Text(
                          ' ($_couponCode)',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                              fontSize: context.rf(10.5),
                              fontWeight: FontWeight.w700,
                              color: Theme.of(context).colorScheme.onSurface),
                        ),
                      ]),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      textDirection: TextDirection.ltr,
                      children: [
                        Text('−',
                            style: TextStyle(
                                fontSize: context.rf(12.5),
                                fontWeight: FontWeight.w700,
                                color: Theme.of(context).colorScheme.onSurface)),
                        _amount(context, _couponDiscount,
                            fontSize: context.rf(12.5),
                            color: Theme.of(context).colorScheme.onSurface),
                      ],
                    ),
                  ],
                ),
              ),
            Divider(
                height: context.rs(20),
                color: scheme.outline.withValues(alpha: 0.35)),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // The label takes what the amount leaves (2× text: «الإجمالي
                // المستحق» beside a large amount overflowed by 26 pt).
                Flexible(child: Text(
                    _isPaid
                        ? tr('المدفوع', 'Paid')
                        : _canPay
                            // Board Invoice: «الإجمالي».
                            ? tr('الإجمالي', 'Total')
                            : tr('الإجمالي المستحق', 'Amount due'),
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.body),
                        fontWeight: FontWeight.w700))),
                const SizedBox(width: 8),
                if (_checkCustomer)
                  Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: context.rs(12), vertical: context.rs(4)),
                    decoration: BoxDecoration(
                      color: AppPalette.of(context).success.withValues(alpha: 0.12),
                      borderRadius: Corners.pill,
                    ),
                    child: Text(tr('مجانًا', 'FREE'),
                        style: TextStyle(
                            fontSize: context.rf(12.5),
                            fontWeight: FontWeight.w700,
                            color: AppPalette.of(context).success)),
                  )
                else
                  // Crossfades to the new due total when the selection or the
                  // coupon changes it.
                  FadeNumber(
                    value: _dueTotal,
                    builder: (context, v) =>
                        _amount(context, v, fontSize: context.rf(TypeScale.title)),
                  ),
              ],
            ),
            // Job_* boards: the VAT row above already says it.
            if (!_checkCustomer && jcNum(_netTotal, const ['numberTax']) <= 0)
              Padding(
                padding: EdgeInsets.only(top: context.rs(4)),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    tr('شامل ضريبة القيمة المضافة', 'VAT included'),
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.micro),
                        color: scheme.onSurfaceVariant),
                  ),
                ),
              ),
          ]),
        ),

        // Website notice, mockup Job_NotPayable: the card exists but the
        // ERP stage doesn't allow payment yet — a lock row under the totals.
        if (!_canPay &&
            !_checkCustomer &&
            !_isPaid &&
            _sadadNumber.isEmpty &&
            _total > 0) ...[
          Container(
            margin: EdgeInsets.only(top: context.rs(12)),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: softCardDecoration(context, radius: 20),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.lock_outline_rounded,
                  size: 22, color: scheme.onSurfaceVariant),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr('الدفع غير متاح بعد', 'Payment isn\'t open yet'),
                        style: TextStyle(
                            fontSize: context.rf(TypeScale.label),
                            fontWeight: FontWeight.w700)),
                    Text(
                      tr('يُفتح الدفع عندما يصل طلبك إلى مرحلة الدفع.',
                          'Payment opens once your order reaches the payment stage.'),
                      style: TextStyle(fontSize: context.rf(TypeScale.small)),
                    ),
                  ],
                ),
              ),
            ]),
          ),
        ],

        // ── كود الكوبون (mockup: after the totals) ── (website parity: input + Apply → emerald pill
        // when valid, red text when invalid; 'unavailable' stays quiet)
        if (_canPay) ...[
          _SectionLabel(tr('رمز القسيمة', 'Coupon code')),
          _couponBox(context, tr, scheme),
        ],

        // ── الدفع ──
        // Board Invoice (phone page): the methods collapsed into one row
        // of badges; a tap opens the picker in place.
        if (_canPay && pinned && !_methodsOpen) ...[
          SizedBox(height: context.rs(12)),
          PayStrip(
            payContext: PayContext.service,
            onTap: () => setState(() => _methodsOpen = true),
          ),
          if (_error != null)
            Container(
              margin: EdgeInsets.only(top: context.rs(8)),
              padding: EdgeInsets.all(context.rs(12)),
              decoration: BoxDecoration(
                color: AppPalette.of(context).danger.withValues(alpha: 0.1),
                borderRadius: Corners.control,
              ),
              child: Text(_error!,
                  style: TextStyle(
                      color: AppPalette.of(context).danger,
                      fontSize: context.rf(TypeScale.small))),
            ),
        ] else if (_canPay) ...[
          SizedBox(height: context.rs(18)),
          PayMethodsSection(
            payContext: PayContext.service,
            total: _dueTotal,
            selection: _sel,
            enabled: !_busy,
            blocked: {
              if (_tamaraClose)
                PayMethod.bnpl: AppLocalizations.of(context).pmWhyBnplPaused,
            },
            onChanged: (s) => setState(() {
              _sel = s;
              _error = null;
            }),
          ),
          if (_error != null)
            Container(
              margin: EdgeInsets.only(top: context.rs(8)),
              padding: EdgeInsets.all(context.rs(12)),
              decoration: BoxDecoration(
                color: AppPalette.of(context).danger.withValues(alpha: 0.1),
                borderRadius: Corners.control,
              ),
              child: Text(_error!,
                  style: TextStyle(
                      color: AppPalette.of(context).danger,
                      fontSize: context.rf(TypeScale.small))),
            ),
          if (!pinned) ...[
            SizedBox(height: context.rs(14)),
            // The amount due sits right above in the cost summary.
            PayCta(
              total: _dueTotal,
              selection: _sel,
              busy: _busy,
              showHeader: false,
              onPay: () => _payNow(tr),
            ),
          ],
        ],
        // (Not payable: the lock notice under the totals says it — the
        // Job_NotPayable board shows no second message.)
        // Job_* boards: the totals (and the lock notice) follow the
        // items; the website's detail panels come last.
        // ── تفاصيل البطاقة — the website's five collapsible panels ──
        if (_info != null) ...[
          // Job_NotPayable / Job_Paid boards end on the totals: the
          // website's reference panels start a screen-gap further down
          // (reached by scrolling, board Job_Details).
          SizedBox(height: context.rs(32)),
          _SectionLabel(tr('تفاصيل بطاقة العمل', 'Job card details')),
          _detailsPanel(
            context,
            tr('معلومات الضيف', 'Guest information'),
            [
              (
                tr('مالك المركبة', 'Vehicle owner'),
                isAr
                    ? jcStr(_info,
                        const ['Vehicle Owner Ar', 'Vehicle Owner'])
                    : jcStr(_info, const ['Vehicle Owner'])
              ),
              (tr('الجوال', 'Mobile'), jcStr(_info, const ['mobileNo'])),
              (
                tr('الهوية / الإقامة', 'ID / Iqama'),
                jcStr(_info, const ['Personal Identification'])
              ),
              (
                tr('من أحضر المركبة', 'Brought by'),
                jcStr(_info, const ['Who brought the vehicle'])
              ),
              (
                tr('جوال مُحضِر المركبة', 'Carrier mobile'),
                jcStr(_info, const ['Who brought the vehicle Mobile'])
              ),
            ],
            scheme,
            rowHeight: 40,
          ),
          _detailsPanel(
            context,
            tr('معلومات الخدمة', 'Service information'),
            [
              for (final (ar, en, f) in const [
                ('طريقة الدفع', 'Payment method', 'Payment Method'),
                ('نوع الخدمة', 'Service type', 'Service Type'),
                ('نوع الإصلاح', 'Repair type', 'Repair Type'),
                ('نوع الضيف', 'Guest type', 'Guest type'),
                // ERP's own 'Retrun' typo — matched verbatim.
                ('إرجاع القطع القديمة', 'Return old parts',
                    'Retrun Old Parts'),
                ('خدمة نقل المركبة', 'Vehicle transport',
                    'Vehicle Transportation Service'),
              ])
                (
                  tr(ar, en),
                  isAr ? jcStr(_info, ['$f Ar', f]) : jcStr(_info, [f])
                ),
            ],
            scheme,
            rowHeight: 40,
          ),
          _detailsPanel(
            context,
            tr('معلومات المركبة', 'Vehicle information'),
            [
              (
                tr('الماركة والموديل', 'Brand & model'),
                // Mockup Job_Vehicle: «لكزس · ES 300h F SPORT».
                [
                  isAr
                      ? jcStr(_info, const ['Brand Ar', 'Brand'])
                      : jcStr(_info, const ['Brand']),
                  jcStr(_info, const ['Model']),
                ].map((x) => x.trim()).where((x) => x.isNotEmpty).join(' · ')
              ),
              (
                tr('رقم الهيكل', 'Chassis no.'),
                jcStr(_info, const ['Chassis number'])
              ),
              (
                tr('رقم اللوحة', 'Plate number'),
                jcStr(_info, const ['Plate Number'])
              ),
              (
                tr('تاريخ الشراء', 'Purchase date'),
                jcStr(_info, const ['The date of purchase']).isEmpty
                    ? ''
                    : _fmtDT(jcStr(_info, const ['The date of purchase']),
                        dateOnly: true)
              ),
              (
                tr('قراءة العداد', 'Meter reading'),
                jcStr(_info, const ['meter reading'])
              ),
              (
                tr('مؤشر الوقود', 'Fuel indicator'),
                jcStr(_info, const ['fuel indicator'])
              ),
              (
                tr('لمبات التحذير', 'Warning lights'),
                isAr
                    ? jcStr(_info,
                        const ['Warning bulbs Ar', 'Warning bulbs'])
                    : jcStr(_info, const ['Warning bulbs'])
              ),
            ],
            scheme,
            copyLabels: {
              tr('رقم الهيكل', 'Chassis no.'): t.cpyVin,
              tr('رقم اللوحة', 'Plate number'): t.cpyPlate,
            },
          ),
          _inspectionPanel(context, tr, isAr, scheme),
          // Usage profiles (flag off → nothing): the technician's suggestion
          // under the inspection (board Job_Inspection_Suggest).
          InspectionUsageSuggestion(
            carId: jcStr(_info, const ['Chassis number']).trim().toUpperCase(),
          ),
          if (_center != null)
            _detailsPanel(
              context,
              tr('معلومات المركز', 'Center information'),
              [
                (
                  tr('مزوّد الخدمة', 'Service provider'),
                  // Language-aware like the original agreements page (the
                  // Next.js port lost this and mixed languages).
                  isAr
                      ? jcStr(_center, const [
                          'ServiceProvidorAr', 'Company', 'ServiceProvidorEn',
                        ])
                      : jcStr(_center, const [
                          'ServiceProvidorEn', 'Company', 'ServiceProvidorAr',
                        ])
                ),
                (
                  tr('الرقم الضريبي', 'Tax number'),
                  jcStr(_center, const ['TaxIDNum', 'TaxIDNumber'])
                ),
                (
                  tr('السجل التجاري', 'Commercial record'),
                  jcStr(_center, const ['CRNumber'])
                ),
                (
                  tr('العنوان', 'Address'),
                  // The ERP's misspelled BrnachAddressAr — verbatim.
                  isAr
                      ? jcStr(_center, const [
                          'BrnachAddressAr', 'BranchAddressAr',
                          'BranchAddressEn',
                        ])
                      : jcStr(_center, const [
                          'BranchAddressEn', 'BrnachAddressAr',
                          'BranchAddressAr',
                        ])
                ),
                (
                  tr('أرقام التواصل', 'Contact'),
                  jcStr(_center, const ['BranchTel', 'CompanyTel'])
                ),
              ],
              scheme,
              copyLabels: {
                tr('الرقم الضريبي', 'Tax number'): t.cpyTaxNo,
                tr('أرقام التواصل', 'Contact'): t.cpyPhone,
              },
            ),
          if (jcStr(_info, const ['TermsConditionsAr']).isNotEmpty ||
              jcStr(_info, const ['TermsConditionsEn']).isNotEmpty)
            Padding(
              padding: EdgeInsets.only(bottom: context.rs(8)),
              // Board Job_Inspection: a secondary (white, hairline) button.
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  backgroundColor: scheme.surface,
                  foregroundColor: scheme.onSurface,
                  shape: RoundedRectangleBorder(
                      borderRadius: Corners.control),
                  side: BorderSide(color: scheme.outlineVariant),
                  textStyle: TextStyle(fontFamily: kAppFontFamily,
                      fontSize: context.rf(TypeScale.bodyLarge),
                      fontWeight: FontWeight.w700),
                ),
                onPressed: () => _showTerms(context, tr, isAr),
                icon: const Icon(Icons.description_outlined, size: 18),
                label: Text(tr('الشروط والأحكام', 'Terms & conditions')),
              ),
            ),
        ],
      ],
    );
  }

  /* ── pieces ── */

  /// Riyal amount that, unlike [PriceText], still renders "⃀ 0" for zero
  /// values (the website prints zero discounts/taxes, not a placeholder).
  Widget _amount(BuildContext context, double value,
      {required double fontSize, Color? color}) {
    if (value > 0) {
      return PriceText(
          price: value,
          currency: '',
          contactForPrice: '—',
          fontSize: fontSize,
          color: color);
    }
    final scheme = Theme.of(context).colorScheme;
    return Text.rich(
      TextSpan(children: [
        riyalSpan(fontSize: fontSize, color: color ?? scheme.onSurface),
        TextSpan(
          text: '0',
          style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              fontStyle: FontStyle.normal,
              color: color),
        ),
      ]),
      textDirection: TextDirection.ltr,
    );
  }

  /// Coupon input / applied pill — website parity: ticket-icon input +
  /// Apply; valid → emerald pill (code + server message + X to clear);
  /// invalid → red text; 'unavailable' or a network failure stays quiet.
  Widget _couponBox(BuildContext context, String Function(String, String) tr,
      ColorScheme scheme) {
    final t = AppLocalizations.of(context);
    final green = Theme.of(context).colorScheme.onSurface;
    final c = _coupon;

    if (c != null && c.valid) {
      return Container(
        padding: EdgeInsetsDirectional.fromSTEB(
            context.rs(12), context.rs(8), context.rs(4), context.rs(8)),
        decoration: BoxDecoration(
          color: green.withValues(alpha: 0.1),
          borderRadius: Corners.media,
          border: Border.all(color: green.withValues(alpha: 0.4)),
        ),
        child: Row(children: [
          Icon(Icons.check_circle_rounded, size: 18, color: green),
          SizedBox(width: context.rs(8)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_couponCode,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.start,
                    style: TextStyle(
                        fontSize: context.rf(12.5),
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                        color: green)),
                if ((c.message ?? '').isNotEmpty)
                  Text(c.message!,
                      maxLines: context.lines(1),
                      overflow: context.clip,
                      style: TextStyle(
                          fontSize: context.rf(10.5), color: green)),
              ],
            ),
          ),
          IconButton(
            onPressed: _clearCoupon,
            tooltip: t.cpnRemove,
            icon: Icon(Icons.close_rounded, size: 18, color: green),
          ),
        ]),
      );
    }

    final invalid = c != null && !c.valid && !c.unavailable;
    return Row(children: [
      Expanded(
        child: TextField(
          controller: _couponCtrl,
          textDirection: TextDirection.ltr,
          inputFormatters: [
            TextInputFormatter.withFunction(
                (o, n) => n.copyWith(text: n.text.toUpperCase())),
          ],
          // Board Invoice: «أدخل رمز القسيمة» in a 52 pt field.
          decoration: InputDecoration(
            hintText: tr('أدخل رمز القسيمة', 'Enter coupon code'),
            hintStyle: TextStyle(
                fontSize: context.rf(TypeScale.bodyLarge),
                color: scheme.onSurfaceVariant),
            isDense: true,
            errorText: invalid
                ? ((c.message ?? '').isNotEmpty
                    ? c.message
                    : t.pcCouponInvalid)
                : null,
            border:
                OutlineInputBorder(borderRadius: Corners.control),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          ),
        ),
      ),
      SizedBox(width: context.rs(8)),
      // Board Invoice: a secondary (white, hairline) «تطبيق».
      OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 52),
          backgroundColor: scheme.surface,
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: scheme.outlineVariant),
          shape: RoundedRectangleBorder(
              borderRadius: Corners.control),
          padding: EdgeInsets.symmetric(horizontal: context.rs(20)),
          textStyle: TextStyle(
              fontFamily: kAppFontFamily,
              fontSize: context.rf(TypeScale.title),
              fontWeight: FontWeight.w700),
        ),
        onPressed: _couponBusy ? null : _applyCoupon,
        child: _couponBusy
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2))
            : Text(t.pcApply),
      ),
    ]);
  }

  /// Mockup Job_Paid: a brand-soft banner, check + «تم سداد هذه البطاقة».
  Widget _paidBanner(BuildContext context, String Function(String, String) tr) {
    final scheme = Theme.of(context).colorScheme;
    // Paid is a success state: the success token's soft fill and check,
    // ink text (a brand-red tint read as an alert).
    final success = AppPalette.of(context).success;
    final ink = scheme.onSurface;
    final iconInk = success;
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: EdgeInsets.only(bottom: context.rs(12)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: success.withValues(alpha: 0.12),
          borderRadius: Corners.card,
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.check_circle_outline_rounded, size: 22, color: iconInk),
          const SizedBox(width: 10),
          Flexible(
            child: Text(tr('تم سداد هذه البطاقة', 'This job card has been paid'),
                style: TextStyle(
                    fontSize: context.rf(TypeScale.bodyLarge),
                    fontWeight: FontWeight.w700,
                    color: ink)),
          ),
        ]),
      ),
    );
  }

  Widget _sadadPanel(BuildContext context, String Function(String, String) tr,
      String number) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: EdgeInsets.only(bottom: context.rs(12)),
      padding: EdgeInsets.all(context.rs(14)),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: Corners.tile,
        border: Border.all(color: scheme.primary.withValues(alpha: 0.3)),
      ),
      child: Column(children: [
        Text(tr('رقم فاتورة سداد', 'Sadad invoice number'),
            style: TextStyle(
                fontSize: context.rf(10.5),
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
                color: scheme.primary)),
        SizedBox(height: context.rs(8)),
        Padding(
          padding: EdgeInsets.symmetric(
              horizontal: context.rs(14), vertical: context.rs(4)),
          child: CopyableValue(
            label: t.cpySadadNo,
            value: number,
            showLabel: false,
            grouping: CopyGrouping.fours,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: context.rf(18), fontWeight: FontWeight.w700),
          ),
        ),
        SizedBox(height: context.rs(4)),
        Text(t.pcSadadHint,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: context.rf(TypeScale.caption),
                height: 1.5,
                color: scheme.onSurfaceVariant)),
      ]),
    );
  }

  Widget _lineRow(BuildContext context,
      {required String name, required double qty, required double price}) {
    final scheme = Theme.of(context).colorScheme;
    // Board Invoice: 52 pt rows with 15 pt names (Job_*: 44 / 13).
    return Padding(
      padding: EdgeInsets.symmetric(vertical: context.rs(_canPay ? 14 : 12)),
      child: Row(children: [
        Expanded(
          child: Text(name.isEmpty ? '—' : name,
              maxLines: context.lines(2),
              overflow: context.clip,
              style: TextStyle(fontSize: context.rf(_canPay ? 15 : 13))),
        ),
        SizedBox(width: context.rs(8)),
        if (qty > 1)
        Text('×${qty % 1 == 0 ? qty.toInt() : qty}',
            textDirection: TextDirection.ltr,
            style: TextStyle(
                fontSize: context.rf(TypeScale.caption),
                color: scheme.onSurfaceVariant)),
        SizedBox(width: context.rs(10)),
        if (_checkCustomer)
          Text('—',
              style: TextStyle(
                  fontSize: context.rf(11.5),
                  color: scheme.onSurfaceVariant))
        else if (price == 0)
          // Job_NotPayable board: a no-charge line reads «مجانًا».
          Text(AppLocalizations.of(context).jcFree,
              style: TextStyle(
                  fontSize: context.rf(TypeScale.label),
                  // Board Invoice lists amounts in regular weight.
                  fontWeight: _canPay ? FontWeight.w400 : FontWeight.w700))
        else if (_canPay)
          Text.rich(
            TextSpan(children: [
              riyalSpan(fontSize: context.rf(TypeScale.label), color: scheme.onSurface),
              TextSpan(
                text: formatPrice(price),
                style: TextStyle(
                    fontSize: context.rf(TypeScale.label), color: scheme.onSurface),
              ),
            ]),
            textDirection: TextDirection.ltr,
          )
        else
          _amount(context, price, fontSize: context.rf(TypeScale.label)),
      ]),
    );
  }

  /// Board Invoice totals group: muted 15 pt labels and regular amounts,
  /// the total bold; 52 pt rows split by hairlines.
  Widget _invoiceTotals(BuildContext context,
      String Function(String, String) tr, ColorScheme scheme) {
    final tax = jcNum(_netTotal, const ['numberTax']);
    final muted = scheme.onSurfaceVariant;
    Widget money(double v, {required bool bold, required Color color}) =>
        Text.rich(
          TextSpan(children: [
            riyalSpan(
                fontSize: context.rf(bold ? 15 : 13), color: color),
            TextSpan(
              text: formatPrice(v),
              style: TextStyle(
                fontSize: context.rf(bold ? 15 : 13),
                fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                color: color,
              ),
            ),
          ]),
          textDirection: TextDirection.ltr,
        );
    Widget row(String label, Widget value,
            {bool first = false, bool bold = false}) =>
        Container(
          constraints: const BoxConstraints(minHeight: 52),
          decoration: first
              ? null
              : BoxDecoration(
                  border:
                      Border(top: BorderSide(color: scheme.outlineVariant))),
          child: Row(children: [
            Expanded(
              child: Text(label,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.bodyLarge),
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                    color: bold ? scheme.onSurface : muted,
                  )),
            ),
            value,
          ]),
        );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: softCardDecoration(context, radius: 20),
      child: Column(children: [
        row(tr('المجموع قبل الضريبة', 'Subtotal before VAT'),
            money(_total - tax, bold: false, color: muted),
            first: true),
        row(tr('ضريبة القيمة المضافة 15%', 'VAT 15%'),
            money(tax, bold: false, color: muted)),
        row(
          tr('الإجمالي', 'Total'),
          FadeNumber(
            value: _dueTotal,
            builder: (context, v) =>
                money(v, bold: true, color: scheme.onSurface),
          ),
          bold: true,
        ),
      ]),
    );
  }

  Widget _priceRow(BuildContext context, String label, double value,
      {bool hideNever = false}) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: context.rs(6)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(label,
                style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface.withValues(alpha: 0.7))),
          ),
          const SizedBox(width: 8),
          if (_checkCustomer && !hideNever)
            Text('—',
                style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    color: scheme.onSurfaceVariant))
          else
            _amount(context, value, fontSize: context.rf(12.5)),
        ],
      ),
    );
  }

}

/* ─────────────────────────── sub-views ─────────────────────────── */

/// Board Invoice sticky bar (`.sticky`): the pay button on an 86% surface
/// with a hairline on top, clear of the home indicator.
final class _InvoicePayBar extends StatelessWidget {
  const _InvoicePayBar({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: EdgeInsets.fromLTRB(
        context.rs(16),
        context.rs(12),
        context.rs(16),
        math.max(MediaQuery.paddingOf(context).bottom, context.rs(34)),
      ),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.86),
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: child,
    );
  }
}

final class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsetsDirectional.only(
          start: 4, top: context.rs(14), bottom: context.rs(8)),
      child: Semantics(
        header: true,
        container: true,
        child: Text(
          text,
          style: TextStyle(
            fontSize: context.rf(TypeScale.label),
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

final class _Skeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget bar(double f, [double h = 12]) => FractionallySizedBox(
          widthFactor: f,
          alignment: AlignmentDirectional.centerStart,
          child: Container(
            height: h,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        );
    // Mockup Job_Loading: four outlined cards with grey text bars.
    return Semantics(
      label: MaterialLocalizations.of(context).refreshIndicatorSemanticLabel,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
            context.rs(16), context.rs(10), context.rs(16), context.rs(28)),
        children: [
          for (final (h, bars) in const [
            (110.0, [0.38, 0.62, 0.8]),
            (150.0, [0.3, 0.9, 0.84, 0.7]),
            (130.0, [0.46, 0.88, 0.6]),
            (90.0, [0.54, 0.34]),
          ])
            Container(
              height: h,
              margin: EdgeInsets.only(bottom: context.rs(12)),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: Corners.card,
                border: Border.all(color: scheme.outlineVariant),
              ),
              // Board Job_Loading: the bars hug the start edge.
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, f) in bars.indexed) ...[
                    if (i > 0) const SizedBox(height: 12),
                    bar(f, i == 1 ? 18 : 12),
                  ],
                ],
              ),
            )
                .animate(
                    onPlay: (c) => c.repeat(reverse: true),
                    autoPlay: !context.reduceMotion)
                .fade(begin: 0.55, end: 1, duration: 700.ms),
        ],
      ),
    );
  }
}

final class _FailedView extends StatelessWidget {
  const _FailedView({required this.tr, required this.onRetry});

  final String Function(String, String) tr;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Mockup Job_Failed: wifi-off disc, title, a hint, full-width retry.
    return ListView(
      // Board: the sheet body's 14 px gap + 90 px.
      padding: const EdgeInsets.fromLTRB(24, 96, 24, 24),
      children: [
        Center(
          child: Container(
            width: 76,
            height: 76,
            decoration:
                BoxDecoration(color: scheme.surface, shape: BoxShape.circle),
            child: Icon(Icons.wifi_off_rounded,
                size: 34, color: scheme.onSurface),
          ),
        ),
        const SizedBox(height: 16),
        Semantics(
          liveRegion: true,
          child: Text(
            tr('تعذّر تحميل بطاقة العمل', 'Couldn\'t load the job card'),
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: context.rf(TypeScale.title),
                height: 1.45,
                fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          tr('تحقّق من اتصالك بالإنترنت ثم أعد المحاولة.',
              'Check your internet connection, then try again.'),
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: context.rf(TypeScale.label),
              height: 1.5,
              color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 22),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            shape:
                RoundedRectangleBorder(borderRadius: Corners.control),
            textStyle: TextStyle(
                fontFamily: kAppFontFamily,
                fontSize: context.rf(TypeScale.title),
                fontWeight: FontWeight.w700),
          ),
          onPressed: onRetry,
          child: Text(tr('إعادة المحاولة', 'Try again')),
        ),
      ],
    );
  }
}

/// Mockup ServicePaid: ink check, «تم الدفع، شكرًا لك», the amount, the
/// order line, the pickup card, then invoice / directions rows. Every
/// value comes from the job card just paid; a missing field hides its row.
final class _SuccessView extends StatelessWidget {
  const _SuccessView({
    required this.tr,
    required this.onDone,
    this.amount = 0,
    this.orderNo = '',
    this.car = '',
    this.branchAddress = '',
    this.branchName = '',
    this.readyAt,
    this.onRate,
    this.topGap = 24,
  });

  /// Space above the check: the full page (ServicePaid board) sets the
  /// check ~100pt under the status bar; the sheet keeps 24.
  final double topGap;

  /// Promised ready time (FeatureFlags.liveTrackingDetails); null hides it.
  final DateTime? readyAt;

  /// «فرع الخبر» (FeatureFlags.liveTrackingDetails) — names the pickup
  /// branch in the card title; empty → the generic title.
  final String branchName;

  /// Board ServicePaid «قيّم زيارتك»: opens the visit rating.
  final VoidCallback? onRate;

  final String Function(String, String) tr;
  final VoidCallback onDone;
  final double amount;
  final String orderNo;

  /// ServicePaid board «أمر عمل 58213 · ES 300h 2024»: the job card's car.
  final String car;
  final String branchAddress;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final messenger = ScaffoldMessenger.of(context);
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, topGap, 24, 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight:
                (box.maxHeight - topGap - 24).clamp(0.0, double.infinity),
          ),
          child: IntrinsicHeight(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Boards BookingDone / ServicePaid: an ink disc, page-colour
                // check.
                Center(
                  child: CheckDraw(
                    size: 56,
                    fill: Theme.of(context).colorScheme.onSurface,
                    color: Theme.of(context).scaffoldBackgroundColor,
                  ),
                ),
                const SizedBox(height: 24),
                Semantics(
                  liveRegion: true,
                  header: true,
                  container: true,
                  child: Text(
                    t.jcPaidTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.display),
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (amount > 0) ...[
                  const SizedBox(height: 6),
                  Center(
                    child: PriceText(
                      price: amount,
                      currency: t.currency,
                      contactForPrice: '',
                      fontSize: context.rf(30),
                    ),
                  ),
                ],
                if (orderNo.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    [t.jcOrderNo(orderNo), if (car.isNotEmpty) car]
                        .join(' · '),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.bodyLarge),
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: Corners.card,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        branchName.isNotEmpty
                            ? t.jcPickupFrom(branchName)
                            : t.jcPickupTitle,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.bodyLarge),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [
                          if (readyAt != null)
                            t.jcReadyAtHour(
                              wsClock(
                                readyAt!,
                                Localizations.localeOf(context).languageCode,
                              ),
                            ),
                          // Board: «جاهزة الساعة 4:30 م · لا حاجة لمراجعة
                          // الكاشير»; the address lives in «الاتجاهات».
                          t.jcPickupSub,
                        ].join(' · '),
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.label),
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SuccessActionGroup(
                  actions: [
                    // The job card is the tax invoice: back to the bill.
                    SuccessAction(
                      icon: Icons.description_outlined,
                      label: t.jcTaxInvoice,
                      onTap: onDone,
                    ),
                    if (branchAddress.isNotEmpty)
                      SuccessAction(
                        icon: Icons.place_outlined,
                        label: t.mbDirections,
                        onTap: () async {
                          final ok = await openDirections(branchAddress);
                          if (!ok) {
                            messenger.showSnackBar(
                              SnackBar(content: Text(t.mbOpenFailed)),
                            );
                          }
                        },
                      ),
                  ],
                ),
                const Spacer(),
                const SizedBox(height: 24),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: Corners.control,
                    ),
                    textStyle: TextStyle(
                      fontFamily: kAppFontFamily,
                      fontSize: context.rf(TypeScale.title),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  // Board ServicePaid: «قيّم زيارتك», then a text link
                  // «العودة للرئيسية».
                  onPressed: onRate ?? () => Navigator.of(context).maybePop(),
                  child: Text(onRate != null ? t.jcRateVisit : t.commonDone),
                ),
                if (onRate != null) ...[
                  const SizedBox(height: 6),
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                      foregroundColor: scheme.onSurface,
                      textStyle: TextStyle(
                        fontFamily: kAppFontFamily,
                        fontSize: context.rf(TypeScale.bodyLarge),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: () {
                      goFromSheet(context, Routes.home);
                    },
                    child: Text(t.jcBackHome),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/* ─────────────────────────── gateway page ─────────────────────────── */

/// Provider gateway WebView — same pattern as the parts/online gateways:
/// intercepts the app callback, parses PaymentMethod / PaymentType / orderId
/// (tolerating a second '?' in the return URL) and pops with them; the sheet
/// then runs the matching capture endpoint.
final class _JobCardGatewayPage extends StatefulWidget {
  const _JobCardGatewayPage({required this.url});

  final String url;

  @override
  State<_JobCardGatewayPage> createState() => _JobCardGatewayPageState();
}

final class _JobCardGatewayPageState extends State<_JobCardGatewayPage> {
  late final WebViewController _controller;
  bool _handled = false;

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
          if (PaymentCallbacks.matches(
            request.url,
            PaymentCallbacks.jobCardPath,
          )) {
            if (!_handled) {
              _handled = true;
              final p = _params(request.url);
              Navigator.of(context).pop((
                (p['paymentmethod'] ?? '').toLowerCase(),
                (p['paymenttype'] ?? '').toLowerCase(),
                p['orderid'] ?? p['order_id'] ?? '',
              ));
            }
            return NavigationDecision.prevent;
          }
          return NavigationDecision.navigate;
        },
      ))
      ..loadRequest(Uri.parse(widget.url));
  }

  /// Gateways sometimes append their params with a second '?' — normalize
  /// everything after the first into one query string, keys lowercased.
  static Map<String, String> _params(String url) {
    final qi = url.indexOf('?');
    if (qi < 0) return const {};
    final tail = url.substring(qi + 1).replaceAll('?', '&');
    Map<String, String> raw;
    try {
      raw = Uri.splitQueryString(tail);
    } catch (_) {
      raw = const {};
    }
    return {for (final e in raw.entries) e.key.toLowerCase(): e.value};
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Material(
      child: SafeArea(
        child: Column(children: [
          Row(children: [
            IconButton(
 tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              onPressed: () => Navigator.of(context).pop(),
              icon: const CloseGlyph(),
            ),
            Expanded(
              child: Text(t.payGatewayTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: TypeScale.bodyLarge, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 48),
          ]),
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                SensitiveFlowScope(
                  child: WebViewWidget(controller: _controller),
                ),
                if (_loading)
                  ColoredBox(
                    color: Theme.of(context).colorScheme.surface,
                    child: BrandLoader(label: t.payGatewayTitle),
                  ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

/// JobTerms dialog subtitle: «بطاقة العمل 58213 · فرع الخبر»; the branch
/// part only when [branch] is known.
String jobTermsSubtitle(String label, String orderNo, String? branch) => [
      '$label $orderNo',
      (branch ?? '').trim(),
    ].where((x) => x.isNotEmpty).join(' · ');

/// The job-card status answer confirms the payment with an explicit
/// success: `Status` = success, or a non-empty `SuccessMessage`. [strict]
/// (myfatoorah-status-fully): a missing error is NOT a success — pending or
/// failed, never paid. Not strict (PayTabs / Tamara / Tabby capture, as
/// before): no error also counts.
@visibleForTesting
bool jobCardPaymentConfirmed(Map<String, dynamic>? res, {bool strict = true}) {
  if (res == null) return false;
  // The backend now answers explicitly (myfatoorah-status-fully → isPaid);
  // older servers fall through to the column reading below.
  final explicit = res['isPaid'] ?? res['IsPaid'];
  if (explicit is bool) return explicit;
  if (!strict &&
      jcField(res, const ['MessageError', 'Error_messages']) == null) {
    return true;
  }
  if (jcStr(res, const ['Status', 'status']).toLowerCase() == 'success') {
    return true;
  }
  final msg = jcStr(res, const ['SuccessMessage', 'successMessage']).trim();
  return msg.isNotEmpty && msg != 'null';
}
