import 'package:flutter/foundation.dart' show kDebugMode;
import '../../../shared/layout/text_lines.dart';
import '../../../core/utils/bidi.dart' show ltrRun;
import '../../../core/theme/app_palette.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../core/network/load_failure.dart';
import '../../../shared/widgets/board_checkbox.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../app/router/routes.dart';
import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/local_store.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../home/presentation/widgets/home_bits.dart';
import '../../profile/data/profile_repository.dart';
import '../../profile/domain/profile_models.dart';
import '../../protection/data/protection_repository.dart';
import '../../protection/domain/protection_models.dart';
import '../data/online_store_repository.dart';
import 'widgets/buy_done_actions.dart';
import 'widgets/buy_parts.dart';
import '../../auth/presentation/widgets/otp_field.dart';
import 'widgets/code_boxes.dart' show kAbsherCodeLength;
import '../domain/delivery_days.dart';
import '../../../core/utils/phone_mask.dart';
import '../domain/online_store_models.dart';
import '../../../shared/layout/fold_posture.dart';
import '../../../shared/navigation/shell_nav.dart';
import '../../../shared/widgets/side_safe_area.dart';
import '../../../shared/layout/fold_layout.dart';
import '../../../shared/motion/check_draw.dart';
import '../../../shared/payments/pay_models.dart';
import '../../../shared/payments/pay_widgets.dart';
import '../../../shared/widgets/availability_calendar.dart';
import '../../../shared/widgets/time_pills.dart';
import '../../../shared/widgets/copyable_value.dart';
import '../../../core/format/app_dates.dart';
import '../../../core/design/tokens.dart';
import '../../../shared/data/lowest_monthly.dart' show FinanceCarKey;
import '../../../shared/widgets/price_pair.dart' show InstalmentPrompt;
import '../../../shared/icons/hj_icons.dart';
import '../../../shared/widgets/hj_car_icon.dart' show iconGlyph;
import '../../../shared/remote/sensitive_flow.dart';

/// POST-DEPOSIT car-purchase continuation — the website's
/// /car/complete/{orderGuid} (CarPurchaseCompleteView) with FULL step parity:
///   0. Protection & Shading  (protection-by-model packages)
///   1. Contract & signature  (Site_Car_Payment init + Absher OTP signature)
///   2. Delivery scheduling   (schedule row → date → slot → book)
///   3. Remaining payment     (Site_Car_Payment charge → gateway / SADAD)
/// Steps unlock progressively exactly like the website's in-memory ladder;
/// test-group cars ('test' product group) skip Absher + the gateway.
final class PurchaseCompleteScreen extends StatefulWidget {
  const PurchaseCompleteScreen({super.key, required this.orderGuid});

  final String orderGuid;

  /// Full-screen push over everything (root navigator), like the payment
  /// gateway pages.
  /// Phone: over everything (no tab bar). iPad / Fold: inside the shell
  /// so the sidebar stays (iPad_BuyContract board).
  static Future<void> open(BuildContext context, String orderGuid) =>
      Navigator.of(context,
              // Beside the compact rail (Duo inner, a 690 fold) the flow
              // keeps the rail (Duo_Inner_ / Fold_BuyContract_Narrow).
              rootNavigator: MediaQuery.sizeOf(context).width < 600 &&
                  !ShellNav.besideCompactNav(context))
          .push(MaterialPageRoute(
        // Fold_BuyContract_Narrow: the open fold's two panes beside the
        // rail, not the narrowed phone window.
        // Book posture: the start pane only, never across the crease.
        builder: (_) => BookStartPane(
          child: FoldWindowRestore(
            child: PurchaseCompleteScreen(orderGuid: orderGuid),
          ),
        ),
      ));

  @override
  State<PurchaseCompleteScreen> createState() => _PurchaseCompleteScreenState();
}

/* ── Case-insensitive dynamic-row readers (the procs' column casing varies) ── */
String _rowStr(Map<String, dynamic>? row, List<String> keys) {
  if (row == null) return '';
  for (final k in keys) {
    for (final e in row.entries) {
      if (e.key.toLowerCase() == k.toLowerCase() && e.value != null) {
        final s = '${e.value}';
        if (s.isNotEmpty && s != 'null') return s;
      }
    }
  }
  return '';
}

bool _rowTruthy(Map<String, dynamic>? row, List<String> keys) {
  final v = _rowStr(row, keys).toLowerCase();
  return v == 'true' || v == '1';
}

/// "16:00:00" → "16:00".
String _hhmm(String t) => t.length >= 5 ? t.substring(0, 5) : t;

final class _PurchaseCompleteScreenState extends State<PurchaseCompleteScreen> {
  bool _loading = true;
  CarReservation? _reservation;

  int _active = 0; // 0 protection | 1 contract | 2 delivery | 3 payment
  bool _finished = false; // remaining payment confirmed

  bool _packagesLoading = false;
  List<ProtectionPackage> _packages = const [];
  final Set<String> _selected = {};

  // The REAL sales order created by the contract step (delivery + payment).
  ({String guid, String id})? _salesOrder;

  /// Delivery appointment booked in step 3 (BuyDone calendar action).
  DateTime? _deliveryAt;
  String _deliveryPlace = '';

  bool get _isTest =>
      (_reservation?.productGroupId ?? '').toLowerCase() == 'test';

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// The reservation could not load (r31 #28) — not «not found».
  bool _loadFailed = false;

  Future<void> _load() async {
    final CarReservation? r;
    try {
      r = await OnlineStoreRepository(sl<ApiClient>())
          .reservationByGuid(widget.orderGuid);
    } on LoadFailure {
      if (mounted) {
        setState(() {
          _loadFailed = true;
          _loading = false;
        });
      }
      return;
    }
    if (!mounted) return;
    setState(() {
      _loadFailed = false;
      _reservation = r;
      _loading = false;
    });
    if (r == null) return;
    // Keep the continuation reachable later (store banner).
    final lang = Localizations.localeOf(context).languageCode;
    await sl<LocalStore>().setPendingCarPurchase(
        guid: widget.orderGuid, carName: r.name(lang));
    // Protection & Shading catalog — same resolution the website's
    // fetchProtectionByModel uses (type + brand bucket).
    final type = (r.type ?? '').trim();
    if (type.isEmpty) return;
    if (!mounted) return;
    setState(() => _packagesLoading = true);
    final res = await ProtectionRepository(sl<ApiClient>())
        .protectionByModel(type, r.protectionBrandId);
    if (!mounted) return;
    setState(() {
      _packages = res?.services ?? const [];
      _packagesLoading = false;
    });
  }

  List<ProtectionPackage> get _chosen =>
      _packages.where((p) => _selected.contains(p.id ?? '')).toList();

  double get _chosenTotal => _chosen.fold(0, (sum, p) => sum + (p.price ?? 0));

  Future<void> _onPurchaseFinished() async {
    await sl<LocalStore>().clearPendingCarPurchase();
    if (mounted) setState(() => _finished = true);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final user = sl<AuthBloc>().state.user;

    final inSteps = !_loading && user != null && _reservation != null;
    // iPad_/Fold_PurchaseSignIn: a guest on a wide window sees the car and
    // the four steps beside the sign-in state.
    if (!_loading &&
        user == null &&
        _reservation != null &&
        MediaQuery.sizeOf(context).width >= 600) {
      return _wideSignIn(context);
    }
    // iPad_/Fold_BuyContract: the header sits in the summary column.
    final wideSteps = inSteps && !_finished && _wide(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Buy boards: round back + centred title + round call button.
            // Duo_Inner_BuyContract: the start-aligned title + order no.
            // and the car card head the column instead (see _body).
            if (!_finished &&
                !wideSteps &&
                !(inSteps && (_duoInner(context) || _duoCover(context))))
              BuyHeader(
                title: inSteps ? t.cpcStepsTitle : t.cpcTitle,
                onBack: () => Navigator.of(context).maybePop(),
              ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : user == null
                      ? const _SignInGate()
                      : _loadFailed
                          ? AppErrorState(
                              key: const ValueKey('purchase-load-error'),
                              title: t.stateErrorTitle,
                              message: t.stateErrorBody,
                              retryLabel: t.stateRetry,
                              onRetry: () {
                                setState(() => _loading = true);
                                _load();
                              },
                            )
                          : _reservation == null
                          ? _NotFound()
                          : _finished
                              ? _doneView(context)
                              : _body(context),
            ),
          ],
        ),
      ),
    );
  }

  /// A phone page ≥ 520 wide beside compact navigation (the Duo inner
  /// column): the phone steps under the wide header + car card.
  bool _duoInner(BuildContext context) =>
      ShellNav.besideCompactNav(context) &&
      MediaQuery.sizeOf(context).width >= 520 &&
      !_wide(context);

  /// Duo_Cover_BuyContract: a phone window with the navigation in a side
  /// system column — the large start-aligned title + order no., plain bars.
  bool _duoCover(BuildContext context) =>
      SideSafeArea.navColumnOf(context) != null &&
      !_wide(context) &&
      !_duoInner(context);

  /// Duo_Land_BuyContract: a short wide window — car + stepper beside one
  /// contract card (full amounts, then the Absher code); no amounts card.
  bool _shortWide(BuildContext context) =>
      _wide(context) &&
      !isFoldOpen(context) &&
      MediaQuery.sizeOf(context).height < 720;

  /// iPad (≥840) or an open foldable: summary column + step pane.
  bool _wide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 840 || isFoldOpen(context);

  /// Wide boards: round back, then the start-aligned title (+ order no).
  Widget _wideHeader(BuildContext context, String title, {String? sub}) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(0, context.rs(6), 0, context.rs(14)),
      child: Row(children: [
        BuyRoundButton(
          icon: Icons.chevron_left_rounded,
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onTap: () => Navigator.of(context).maybePop(),
        ),
        SizedBox(width: context.rs(12)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                container: true,
                header: true,
                child: Text(title,
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.display),
                        fontWeight: FontWeight.w800)),
              ),
              if ((sub ?? '').isNotEmpty)
                Text(sub!,
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        color: scheme.onSurfaceVariant)),
            ],
          ),
        ),
      ]),
    );
  }

  /// Car card shared by the wide layouts (image, name, year).
  Widget _carCard(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final r = _reservation!;
    return Container(
      padding: EdgeInsets.all(context.rs(12)),
      decoration: BoxDecoration(
          color: scheme.surface, borderRadius: Corners.card),
      child: Row(children: [
        BuyCarThumb(url: r.image),
        SizedBox(width: context.rs(12)),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.name(lang).isEmpty ? t.cpcYourCar : r.name(lang),
                maxLines: context.lines(2),
                overflow: context.clip,
                style: TextStyle(
                    fontSize: context.rf(TypeScale.body), fontWeight: FontWeight.w800)),
            if ((r.year ?? '').isNotEmpty)
              Text(r.year!,
                  style: TextStyle(
                      fontSize: context.rf(TypeScale.small),
                      color: scheme.onSurfaceVariant)),
          ]),
        ),
      ]),
    );
  }

  /// iPad_/Fold_BuyContract summary: car, the six-stop vertical stepper
  /// (deposit done → handover) and the amounts card.
  List<Widget> _wideSummary(
    BuildContext context, {
    bool showCar = true,
    bool showAmounts = true,
  }) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final r = _reservation!;
    final names = [
      t.cpcRailDeposit,
      t.cpcRailProtection,
      t.cpcShortContract,
      t.cpcShortDelivery,
      t.cpcRailPayment,
      t.cpcRailReceive,
    ];
    // Stop 0 (deposit) is done on arrival; stops 1–4 follow the steps.
    final current = _finished ? names.length - 1 : _active + 1;
    Widget dot(int i) {
      final done = i < current;
      final now = i == current;
      return Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done ? scheme.onSurface : scheme.surface,
          border: Border.all(
            color: done || now ? scheme.onSurface : buyLineStrong(scheme),
            width: now ? 2 : 1.5,
          ),
        ),
        child: done
            ? Icon(Icons.check_rounded, size: 11, color: scheme.surface)
            : null,
      );
    }

    final stepper = Container(
      padding: EdgeInsets.symmetric(
          horizontal: context.rs(16), vertical: context.rs(12)),
      decoration: BoxDecoration(
          color: scheme.surface, borderRadius: Corners.card),
      child: Column(children: [
        for (final (i, n) in names.indexed)
          Semantics(
            container: true,
            selected: i == current,
            label: '$n${i < current ? ' ✓' : ''}',
            excludeSemantics: true,
            child: SizedBox(
              height: 44,
              child: Row(children: [
                SizedBox(
                  width: 16,
                  child: Stack(alignment: Alignment.center, children: [
                    // The connector: ink where done, line-strong ahead.
                    Column(children: [
                      Expanded(
                        child: Container(
                          width: 2,
                          color: i == 0
                              ? Colors.transparent
                              : i <= current
                                  ? scheme.onSurface
                                  : scheme.outlineVariant,
                        ),
                      ),
                      Expanded(
                        child: Container(
                          width: 2,
                          color: i == names.length - 1
                              ? Colors.transparent
                              : i < current
                                  ? scheme.onSurface
                                  : scheme.outlineVariant,
                        ),
                      ),
                    ]),
                    dot(i),
                  ]),
                ),
                SizedBox(width: context.rs(12)),
                Expanded(
                  child: Text(n,
                      style: TextStyle(
                          fontSize: context.rf(13.5),
                          fontWeight: i == current
                              ? FontWeight.w800
                              : FontWeight.w400,
                          color: i <= current
                              ? scheme.onSurface
                              : scheme.onSurfaceVariant)),
                ),
              ]),
            ),
          ),
      ]),
    );
    final car = r.total ?? r.salePrice ?? 0;
    final total = car + _chosenTotal;
    final deposit = r.reqDownPayment ?? 0;
    Widget line(String label, double v,
            {bool strong = false, bool minus = false}) =>
        Padding(
          padding: EdgeInsets.symmetric(vertical: context.rs(9)),
          // Large text: the label over the amount («المتب/قي» beside the
          // big remaining amount on Duo_Inner).
          child: Flex(
              direction:
                  context.largeText ? Axis.vertical : Axis.horizontal,
              crossAxisAlignment: context.largeText
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.center,
              children: [
            expandedUnless(
              context.largeText,
              SizedBox(
                width: context.largeText ? double.infinity : null,
                child: WordSafeText(label,
                  style: TextStyle(
                      fontSize: context.rf(strong ? 15 : 13),
                      fontWeight: strong ? FontWeight.w700 : FontWeight.w400,
                      color: strong ? scheme.onSurface : scheme.onSurfaceVariant)),
              ),
            ),
            Text.rich(
              TextSpan(children: [
                // A deduction: the sign on the number («⃁ −1,000»),
                // never ahead of the riyal glyph.
                riyalSpan(
                    fontSize: context.rf(strong ? 17 : 13),
                    color: scheme.onSurface),
                TextSpan(text: ' ${minus ? '−' : ''}${formatPrice(v)}'),
              ]),
              textDirection: TextDirection.ltr,
              style: TextStyle(
                  fontSize: context.rf(strong ? 17 : 13),
                  fontWeight: strong ? FontWeight.w800 : FontWeight.w700,
                  color: scheme.onSurface),
            ),
          ]),
        );
    final lines = <Widget>[
      if (car > 0) line(t.cpcLineCar, car),
      if (_chosenTotal > 0) line(t.cpcLineProtection, _chosenTotal),
      if (total > 0) line(t.cpcLineTotal, total),
      if (deposit > 0) line(t.cpcDepositPaid, deposit, minus: true),
      if (total > 0) line(t.cpcRemaining, total - deposit, strong: true),
    ];
    final amounts = Container(
      padding: EdgeInsets.fromLTRB(
          context.rs(16), context.rs(14), context.rs(16), context.rs(6)),
      decoration: BoxDecoration(
          color: scheme.surface, borderRadius: Corners.card),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(
          container: true,
          header: true,
          child: Text(t.cpcAmounts,
              style: TextStyle(
                  fontSize: context.rf(TypeScale.body), fontWeight: FontWeight.w800)),
        ),
        SizedBox(height: context.rs(4)),
        for (var i = 0; i < lines.length; i++) ...[
          if (i > 0) Divider(height: 1, color: scheme.outlineVariant),
          lines[i],
        ],
      ]),
    );
    return [
      if (showCar) ...[
        _carCard(context),
        SizedBox(height: context.rs(14)),
      ],
      stepper,
      if (showAmounts) ...[SizedBox(height: context.rs(14)), amounts],
    ];
  }

  Widget _wideSignIn(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final r = _reservation!;
    final fold = isFoldOpen(context);
    final steps = [
      (t.cpcStepProtection, HjGlyph.shieldCheck),
      (t.cpcStepContract, Icons.description_outlined),
      (t.cpcStepDelivery, Icons.calendar_today_outlined),
      (t.cpcStepPayment, Icons.lock_outline_rounded),
    ];
    final car = Container(
      padding: EdgeInsets.all(context.rs(12)),
      decoration: BoxDecoration(
          color: scheme.surface, borderRadius: Corners.card),
      child: Row(children: [
        BuyCarThumb(url: r.image),
        SizedBox(width: context.rs(12)),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.name(lang).isEmpty ? t.cpcYourCar : r.name(lang),
                maxLines: context.lines(2),
                overflow: context.clip,
                style: TextStyle(
                    fontSize: context.rf(TypeScale.body), fontWeight: FontWeight.w800)),
            if ((r.year ?? '').isNotEmpty)
              Text(r.year!,
                  style: TextStyle(
                      fontSize: context.rf(TypeScale.small), color: scheme.onSurfaceVariant)),
          ]),
        ),
      ]),
    );
    final stepsCard = Container(
      decoration: BoxDecoration(
          color: scheme.surface, borderRadius: Corners.card),
      child: Column(children: [
        for (final (i, s) in steps.indexed)
          Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: EdgeInsets.symmetric(horizontal: context.rs(16)),
            decoration: BoxDecoration(
              border: i == steps.length - 1
                  ? null
                  : Border(bottom: BorderSide(color: scheme.outlineVariant)),
            ),
            child: Row(children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: scheme.onSurface, width: 1.5),
                ),
                child: Text('${i + 1}',
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.label), fontWeight: FontWeight.w700)),
              ),
              SizedBox(width: context.rs(12)),
              Expanded(
                child: Text(s.$1,
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.body), fontWeight: FontWeight.w700)),
              ),
              iconGlyph(s.$2, size: IconSizes.m, color: scheme.onSurfaceVariant),
            ]),
          ),
      ]),
    );
    final summary = ListView(
      // Fold_PurchaseSignIn: the car card starts 72 under the top, under
      // the start pane's header row.
      padding: fold
          ? EdgeInsets.fromLTRB(context.rs(20),
              MediaQuery.paddingOf(context).top + context.rs(72),
              context.rs(20), context.rs(24))
          : EdgeInsets.zero,
      children: [
        car,
        Padding(
          padding: EdgeInsets.fromLTRB(
              context.rs(4), context.rs(18), context.rs(4), context.rs(10)),
          child: Semantics(
            container: true,
            header: true,
            child: Text(t.cpcSignInSteps,
                style: TextStyle(
                    fontSize: context.rf(TypeScale.title), fontWeight: FontWeight.w700)),
          ),
        ),
        stepsCard,
      ],
    );
    final state = const _SignInGate(centered: true);
    return Scaffold(
      body: SafeArea(
        child: fold
            // Fold_PurchaseSignIn (side-rail redesign): back + start-aligned
            // title and the sign-in state in the start pane (state near the
            // top, not centred), the car + steps in the end pane; two equal
            // panes, no hinge line.
            ? Row(children: [
                Expanded(
                  child: Column(children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                          context.rs(16), context.rs(6), context.rs(16), 0),
                      child: _wideHeader(context, t.cpcTitle),
                    ),
                    const Expanded(child: _SignInGate(top: 150)),
                  ]),
                ),
                Expanded(child: summary),
              ])
            // iPad_PurchaseSignIn: start-aligned header, the sign-in state
            // on a white card at the start, car + steps at the end.
            : Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                    context.rs(16), context.rs(8), context.rs(16), context.rs(16)),
                child: Column(children: [
                  _wideHeader(context, t.cpcTitle),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Material(
                            color: scheme.surface,
                            borderRadius: BorderRadius.circular(28),
                            child: state,
                          ),
                        ),
                        SizedBox(width: context.rs(16)),
                        // iPad_PurchaseSignIn: two equal columns (~362 /
                        // 364 on the board), not a fixed 380 side column.
                        Expanded(child: summary),
                      ],
                    ),
                  ),
                ]),
              ),
      ),
    );
  }

  /// BuyDone board: ink check, «مبروك، اكتمل الشراء», when we hand the
  /// car over, the car, order no + total paid, the follow-up rows, the
  /// delivery-day note and the pinned «عرض الطلب» / «إلى الرئيسية».
  Widget _doneView(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final r = _reservation!;
    // Total paid = deposit + final payment = car total + chosen
    // protection (the deposit is part of the car total, not extra).
    final paid = ((r.total ?? r.salePrice ?? 0) + _chosenTotal)
        .clamp(0, double.infinity)
        .toDouble();
    final orderId = (_salesOrder?.id ?? r.orderId ?? '').trim();
    Widget line(String label, Widget value, {bool strong = false}) => Padding(
          padding: EdgeInsets.symmetric(
              horizontal: context.rs(16), vertical: context.rs(14)),
          child: Row(children: [
            Expanded(
              child: WordSafeText(label,
                  style: TextStyle(
                      fontSize: context.rf(strong ? 15 : 14),
                      fontWeight: strong ? FontWeight.w700 : FontWeight.w400)),
            ),
            value,
          ]),
        );
    final rows = <Widget>[
      if (orderId.isNotEmpty)
        line(
            t.reservedOrderNo,
            Flexible(
              child: CopyableValue(
                  label: t.cpyOrderNo,
                  value: orderId,
                  showLabel: false,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                      fontSize: context.rf(TypeScale.label),
                      fontWeight: FontWeight.w400)),
            )),
      if (paid > 0)
        line(
            t.cpcTotalPaid,
            PriceText(
              price: paid,
              currency: t.currency,
              contactForPrice: '',
              fontSize: context.rf(18),
            ),
            strong: true),
      if (_deliveryPlace.isNotEmpty)
        line(
            t.cpcDonePlace,
            Flexible(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Text(_deliveryPlace,
                    textAlign: TextAlign.end,
                    style: TextStyle(fontSize: context.rf(TypeScale.label))),
              ),
            )),
    ];
    final head = <Widget>[
                  Center(
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                          color: scheme.onSurface, shape: BoxShape.circle),
                      child: CheckDraw(size: 56, color: scheme.surface, fill: scheme.onSurface),
                    ),
                  ),
                  SizedBox(height: context.rs(18)),
                  Semantics(
                    container: true,
                    header: true,
                    liveRegion: true,
                    child: Text(t.cpcDoneTitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: context.rf(TypeScale.display),
                            fontWeight: FontWeight.w800)),
                  ),
                  if (_deliveryAt != null) ...[
                    SizedBox(height: context.rs(6)),
                    Text(
                        t.cpcDoneWhen(buyDateTimeLabel(_deliveryAt!, lang)),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: context.rf(TypeScale.label),
                            color: scheme.onSurfaceVariant)),
                  ],
                  SizedBox(height: context.rs(18)),
                  Container(
                    // Board car row: 10pt top/bottom, 12pt sides.
                    padding: EdgeInsets.symmetric(
                        horizontal: context.rs(12), vertical: context.rs(10)),
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: Corners.card,
                    ),
                    child: Row(children: [
                      BuyCarThumb(url: r.image),
                      SizedBox(width: context.rs(12)),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                r.name(lang).isEmpty
                                    ? t.cpcYourCar
                                    : r.name(lang),
                                maxLines: context.lines(2),
                                overflow: context.clip,
                                style: TextStyle(
                                    fontSize: context.rf(TypeScale.body),
                                    fontWeight: FontWeight.w800)),
                            if ((r.year ?? '').isNotEmpty)
                              Text(r.year!,
                                  style: TextStyle(
                                      fontSize: context.rf(TypeScale.small),
                                      color: scheme.onSurfaceVariant)),
                          ],
                        ),
                      ),
                    ]),
                  ),
                  if (rows.isNotEmpty) ...[
                    SizedBox(height: context.rs(14)),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: Corners.card,
                      ),
                      child: Column(children: [
                        for (var k = 0; k < rows.length; k++) ...[
                          if (k > 0)
                            Divider(height: 1, color: scheme.outlineVariant),
                          rows[k],
                        ],
                      ]),
                    ),
                  ],
    ];
    final tail = <Widget>[
                  BuyDoneActions(
                    orderId: orderId,
                    deliveryAt: _deliveryAt,
                    rowsOnly: true,
                    // FeatureFlags.taxInvoicePdf: null (hidden) while off.
                    onInvoice: buyDoneInvoiceAction(
                      context,
                      _salesOrder?.guid,
                    ),
                  ),
                  SizedBox(height: context.rs(14)),
                  Text(t.cpcDoneNote,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          color: scheme.onSurfaceVariant)),
    ];
    final buttons = BuyBottomBar(children: [
      // The buttons stay in the 520 content column, never window-wide.
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: BuyDoneButtons(orderId: orderId),
        ),
      ),
    ]);
    // An open fold: the 520 column would sit across the hinge — the
    // purchase summary in the start pane, the follow-ups and the two
    // buttons in the end pane, nothing on the crease.
    if (isFoldOpen(context)) {
      Widget scroll(List<Widget> children) => SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(context.rs(16), context.rs(44),
                context.rs(16), context.rs(24)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          );
      return FoldPanes(
        start: scroll(head),
        end: Column(children: [
          Expanded(child: scroll(tail)),
          buttons,
        ]),
      );
    }
    return Column(children: [
      Expanded(
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
                context.rs(16), context.rs(44), context.rs(16), context.rs(24)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [...head, ...tail],
              ),
            ),
          ),
        ),
      ),
      buttons,
    ]);
  }

  Widget _body(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final r = _reservation!;

    // Phone: the protection step pins its remainder + CTA (BuyProtection).
    final phone =
        MediaQuery.sizeOf(context).width < 840 && !isFoldOpen(context);
    final step = <Widget>[
        // ── Active step body (website's in-memory ladder) ──
        if (_active == 0)
          _protectionCard(context, footer: !phone)
        else if (_active == 1)
          _contractStep(context, r)
        else if (_active == 2)
          _DeliveryStep(
            key: const ValueKey('delivery'),
            reservation: r,
            salesOrderId: _salesOrder?.id ?? '',
            onBack: () => setState(() => _active = 1),
            onDone: () => setState(() => _active = 3),
            onBooked: (at) => _deliveryAt = at,
            onPlace: (p) => _deliveryPlace = p,
          )
        else
          _paymentStep(r),
    ];

    // iPad_BuyContract: car + steps in a start column, the active step in
    // a wide end pane. Phones and portrait keep one scrolling column.
    final orderNo = (_salesOrder?.id ?? r.orderId ?? '').trim();
    final header = _wideHeader(context, t.cpcStepsTitle,
        sub: orderNo.isEmpty ? null : t.cpcOrderRef(orderNo));
    return LayoutBuilder(builder: (context, box) {
      // Fold_BuyContract (+_Narrow): header, car, stepper and amounts in
      // the start pane; the active step (contract, OTP…) beyond the hinge.
      if (isFoldOpen(context)) {
        return FoldPanes(
          start: ListView(
            padding: EdgeInsets.fromLTRB(
                context.rs(20), context.rs(6), context.rs(20), context.rs(28)),
            // Fold boards: no order line under the title; the narrow
            // (690) fold drops the car card too.
            children: [
              _wideHeader(context, t.cpcStepsTitle),
              ..._wideSummary(context,
                  showCar: MediaQuery.sizeOf(context).width >= 760),
            ],
          ),
          // The contract step pins its CTA, so it gets the bounded pane.
          end: _active == 1
              ? Padding(
                  padding: EdgeInsets.fromLTRB(context.rs(20), context.rs(16),
                      context.rs(20), context.rs(16)),
                  child: step.single,
                )
              : ListView(
                  padding: EdgeInsets.fromLTRB(context.rs(20),
                      context.rs(16), context.rs(20), context.rs(28)),
                  children: step,
                ),
        );
      }
      // iPad_BuyContract: header + summary in a narrow start column, the
      // active step on a white card beside it.
      if (_wide(context)) {
        return Column(children: [
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
                context.rs(16), 0, context.rs(16), 0),
            child: header,
          ),
          Expanded(
            child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 300,
              child: ListView(
                padding: EdgeInsetsDirectional.fromSTEB(context.rs(16),
                    0, context.rs(8), context.rs(28)),
                // Duo_Land_BuyContract: the amounts live in the contract
                // card, not under the stepper.
                children: _wideSummary(context,
                    showAmounts: !_shortWide(context)),
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                    context.rs(8), 0, context.rs(16), context.rs(16)),
                child: Material(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(28),
                  clipBehavior: Clip.antiAlias,
                  child: _active == 1
                      ? Padding(
                          padding: EdgeInsets.all(context.rs(20)),
                          child: step.single,
                        )
                      : ListView(
                          padding: EdgeInsets.all(context.rs(20)),
                          children: step,
                        ),
                ),
              ),
            ),
          ],
            ),
          ),
        ]);
      }
      // Phone (BuyProtection … BuyFinalPay boards): the progress card,
      // then the active step.
      final progress = BuyProgressCard(
        // Duo_Inner_BuyContract: plain bars under the car card;
        // Duo_Cover_BuyContract: plain bars under the title.
        plain: _duoInner(context) || _duoCover(context),
        step: _finished ? 4 : _active,
        names: [
          t.cpcStepProtection,
          t.cpcShortContract,
          t.cpcShortDelivery,
          t.cpcShortPayment,
        ],
      );
      // BuyFinalPay: the payment step scrolls itself and pins its CTA.
      final duoHead = _duoInner(context)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                _carCard(context),
                SizedBox(height: context.rs(12)),
              ],
            )
          : _duoCover(context)
          ? header
          : null;
      if (_active == 3) {
        return _paymentStep(
          r,
          leading: duoHead == null
              ? progress
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [duoHead, progress],
                ),
        );
      }
      // BuyContract: the step scrolls with the header + progress above it
      // and pins «وقّع العقد» under them.
      if (_active == 1) {
        return _contractStep(
          context,
          r,
          leading: duoHead == null
              ? progress
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [duoHead, progress],
                ),
        );
      }
      // BuyDelivery: the step scrolls under the progress card and pins
      // «ثبّت التسليم».
      if (_active == 2) {
        return _DeliveryStep(
          key: const ValueKey('delivery'),
          reservation: r,
          salesOrderId: _salesOrder?.id ?? '',
          onBack: () => setState(() => _active = 1),
          onDone: () => setState(() => _active = 3),
          onBooked: (at) => _deliveryAt = at,
          onPlace: (p) => _deliveryPlace = p,
          leading: duoHead == null
              ? progress
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [duoHead, progress],
                ),
        );
      }
      final list = ListView(
        padding: EdgeInsets.fromLTRB(
            context.rs(16), context.rs(4), context.rs(16), context.rs(28)),
        children: [
          ?duoHead,
          progress,
          SizedBox(height: context.rs(16)),
          ...step,
        ],
      );
      if (_active != 0) return list;
      return Column(children: [
        Expanded(child: list),
        BuyBottomBar(children: _protectionFooter(context)),
      ]);
    }).animate().fadeIn(duration: 250.ms);
  }

  /// The contract step. Phone / Duo: [leading] (header, progress) scrolls
  /// above it and «وقّع العقد» pins under it.
  Widget _contractStep(BuildContext context, CarReservation r,
          {Widget? leading}) =>
      _ContractStep(
        key: const ValueKey('contract'),
        wide: _wide(context),
        duo: _duoInner(context) ||
            _duoCover(context) ||
            (_shortWide(context) &&
                ShellNav.kindOf(context) == ShellNavKind.column),
        fullTable: _shortWide(context),
        leading: leading,
        reservation: r,
        chosen: _chosen,
        existingOrder: _salesOrder,
        isTest: _isTest,
        onBack: () => setState(() => _active = 0),
        onSigned: (order) => setState(() {
          _salesOrder = order;
          _active = 2;
        }),
      );

  Widget _paymentStep(CarReservation r, {Widget? leading}) => _PaymentStep(
        key: const ValueKey('payment'),
        reservation: r,
        salesOrder: _salesOrder,
        chosen: _chosen,
        isTest: _isTest,
        deliveryAt: _deliveryAt,
        deliveryPlace: _deliveryPlace,
        leading: leading,
        onBack: () => setState(() => _active = 2),
        onFinished: _onPurchaseFinished,
      );

  /* ── Step 0: Protection & Shading ── */
  /// BuyProtection board: heading + hint, one white option card per
  /// package (multi-select, website parity) plus «بدون حماية», the running
  /// remainder and «التالي: العقد».
  Widget _protectionCard(BuildContext context, {bool footer = true}) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final r = _reservation!;
    final base = (r.total ?? r.salePrice);
    final afterDeposit =
        base == null ? null : base - (r.reqDownPayment ?? 0);

    Widget amountRow(String label, double v, {bool plus = false}) => Padding(
          padding: EdgeInsets.symmetric(
              horizontal: context.rs(16), vertical: context.rs(14)),
          child: Row(children: [
            Expanded(
                child: Text(label, style: TextStyle(fontSize: context.rf(TypeScale.body)))),
            Text.rich(
              TextSpan(children: [
                if (plus) const TextSpan(text: '+'),
                riyalSpan(fontSize: context.rf(TypeScale.label), color: scheme.onSurface),
                TextSpan(text: ' ${formatPrice(v)}'),
              ]),
              textDirection: TextDirection.ltr,
              style: TextStyle(
                  fontSize: context.rf(TypeScale.label),
                  fontStyle: FontStyle.normal,
                  color: scheme.onSurface),
            ),
          ]),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          header: true,
          child: Text(t.cpcStepProtection,
              style: TextStyle(
                  fontSize: context.rf(18), fontWeight: FontWeight.w700)),
        ),
        SizedBox(height: context.rs(4)),
        Text(t.cpcProtectionHint,
            style: TextStyle(
                fontSize: context.rf(12.5),
                height: 1.5,
                color: scheme.onSurfaceVariant)),
        SizedBox(height: context.rs(12)),
        if (_packagesLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 22),
            child: Center(child: CircularProgressIndicator()),
          )
        else ...[
          for (final p in _packages) _packageTile(context, p),
          _optionTile(
            context,
            selected: _selected.isEmpty,
            title: t.cpcNoProtection,
            subtitle: t.cpcNoProtectionSub,
            price: 0,
            onTap: () => setState(_selected.clear),
          ),
        ],
        if (afterDeposit != null) ...[
          SizedBox(height: context.rs(4)),
          DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: Corners.card,
            ),
            child: Column(children: [
              amountRow(t.cpcAfterDeposit, afterDeposit),
              for (final c in _chosen) ...[
                Divider(height: 1, color: scheme.outlineVariant),
                amountRow(c.name(lang), c.price ?? 0, plus: true),
              ],
            ]),
          ),
        ],
        if (footer) ...[
          SizedBox(height: context.rs(16)),
          ..._protectionFooter(context),
        ],
      ],
    );
  }

  /// «المتبقي بعد الحماية» + «التالي: العقد» (pinned on phones).
  List<Widget> _protectionFooter(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final r = _reservation!;
    final base = (r.total ?? r.salePrice);
    final afterDeposit =
        base == null ? null : base - (r.reqDownPayment ?? 0);
    return [
        if (afterDeposit != null)
          Padding(
            padding: EdgeInsets.only(bottom: context.rs(10)),
            child: Row(children: [
              Expanded(
                child: Text(t.cpcAfterProtection,
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.label),
                        color: scheme.onSurfaceVariant)),
              ),
              PriceText(
                price: afterDeposit + _chosenTotal,
                currency: t.currency,
                contactForPrice: '',
                fontSize: context.rf(18),
              ),
            ]),
          ),
        FilledButton(
          onPressed: () => setState(() => _active = 1),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          child: Text(t.cpcNextContract),
        ),
    ];
  }

  Widget _packageTile(BuildContext context, ProtectionPackage p) {
    final lang = Localizations.localeOf(context).languageCode;
    final id = p.id ?? '';
    final on = _selected.contains(id);
    return _optionTile(
      context,
      selected: on,
      title: p.name(lang),
      subtitle: p.description(lang),
      price: p.price,
      plus: true,
      onTap: id.isEmpty
          ? null
          : () => setState(() {
                on ? _selected.remove(id) : _selected.add(id);
              }),
    );
  }

  /// White option card: check circle (filled brand + check when chosen),
  /// title + one-line subtitle, the price on the end side.
  Widget _optionTile(
    BuildContext context, {
    required bool selected,
    required String title,
    required String subtitle,
    required double? price,
    required VoidCallback? onTap,
    bool plus = false,
  }) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    // Large text: the price moves under the title so the name keeps the
    // card's width (2× text broke «الباقة الفضية» letter by letter).
    final priceBelow = MediaQuery.textScalerOf(context).scale(10) > 13;
    final Widget priceText =
                price == null
                    ? Text(t.cpcByChoice,
                        style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            fontWeight: FontWeight.w700))
                    : Text.rich(
                        TextSpan(children: [
                          if (plus && price > 0) const TextSpan(text: '+'),
                          riyalSpan(
                              fontSize: context.rf(TypeScale.body),
                              color: scheme.onSurface),
                          TextSpan(text: ' ${formatPrice(price)}'),
                        ]),
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.body),
                          fontWeight: FontWeight.w700,
                          fontStyle: FontStyle.normal,
                          color: scheme.onSurface,
                        ),
                      );
    return Padding(
      padding: EdgeInsets.only(bottom: context.rs(10)),
      child: Semantics(
        checked: selected,
        button: true,
        child: Material(
          color: scheme.surface,
          borderRadius: Corners.card,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              padding: EdgeInsets.symmetric(
                  horizontal: context.rs(16), vertical: context.rs(14)),
              decoration: BoxDecoration(
                borderRadius: Corners.card,
                border: Border.all(
                  color: selected ? scheme.primary : Colors.transparent,
                  width: 2,
                ),
              ),
              child: Row(children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? scheme.primary : Colors.transparent,
                    border: Border.all(
                        color: selected
                            ? scheme.primary
                            : buyLineStrong(scheme),
                        width: 1.5),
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
                      Text(title,
                          style: TextStyle(
                              fontSize: context.rf(TypeScale.bodyLarge),
                              fontWeight: FontWeight.w700)),
                      if (subtitle.isNotEmpty)
                        // No lone last word, and no stray space before a
                        // full stop («السيارة .») leaving «.» on its own.
                        Text(
                            noOrphan(subtitle.replaceAll(
                                RegExp(r'\s+(?=[.،,؛])'), '')),
                            maxLines: context.lines(2),
                            overflow: context.clip,
                            style: TextStyle(
                                fontSize: context.rf(12.5),
                                color: scheme.onSurfaceVariant)),
                      if (priceBelow) ...[
                        SizedBox(height: context.rs(4)),
                        priceText,
                      ],
                    ],
                  ),
                ),
                if (!priceBelow) ...[
                  SizedBox(width: context.rs(8)),
                  priceText,
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/* ═══════════════ Step 1: Contract & signature (website Step C) ═══════════════ */

final class _ContractStep extends StatefulWidget {
  const _ContractStep({
    super.key,
    required this.reservation,
    required this.chosen,
    required this.existingOrder,
    required this.isTest,
    required this.onBack,
    required this.onSigned,
    this.wide = false,
    this.duo = false,
    this.leading,
    this.fullTable = false,
  });

  /// iPad_/Fold_BuyContract: contract rows and Absher signing side by side
  /// (stacked when narrow), the footnote + «وقّع العقد» under them.
  final bool wide;

  /// Duo_*_BuyContract: the amounts as plain rows in the contract card (no
  /// inner frame) and the footnote beside the sticky CTA.
  final bool duo;

  /// Phone / Duo: what scrolls above the step (header, progress); the step
  /// then owns the scroll and pins «وقّع العقد» under it.
  final Widget? leading;

  /// Duo_Land_BuyContract: the full amounts table in the contract card and
  /// the Absher code under it (one column), not the three summary rows.
  final bool fullTable;

  final CarReservation reservation;
  final List<ProtectionPackage> chosen;
  final ({String guid, String id})? existingOrder;
  final bool isTest;
  final VoidCallback onBack;
  final ValueChanged<({String guid, String id})> onSigned;

  @override
  State<_ContractStep> createState() => _ContractStepState();
}

final class _ContractStepState extends State<_ContractStep> {
  final _repo = OnlineStoreRepository(sl<ApiClient>());
  final _otp = TextEditingController();

  bool _preparing = true;
  bool _contractReady = false;
  String _orderGuid = '';
  String _orderId = '';
  String? _error;

  bool _agreed = false;
  bool _signSent = false;
  bool _signing = false;

  /// The last code was rejected: the boxes keep their red rings until the
  /// next digit (OtpField `hasError`).
  bool _badCode = false;

  /// Seconds before «إعادة إرسال الرمز» is offered again (0 = now).
  int _resendLeft = 0;
  Timer? _resendTimer;

  void _startResendCountdown() {
    _resendTimer?.cancel();
    setState(() => _resendLeft = 60);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (tm) {
      if (!mounted) return tm.cancel();
      setState(() => _resendLeft = (_resendLeft - 1).clamp(0, 60));
      if (_resendLeft == 0) tm.cancel();
    });
  }

  String get _resendClock =>
      '0:${(_resendLeft % 60).toString().padLeft(2, '0')}';

  /// «•••• 456» — the last three digits of the profile mobile.
  String? get _maskedPhone {
    final d = (_profile?.phone ?? '').replaceAll(RegExp(r'\D'), '');
    // One unbreakable LTR unit: the dots never wrap away from the digits
    // (iPad / Fold BuyContract boards).
    return d.length < 3
        ? null
        : '\u2066••••\u00A0${d.substring(d.length - 3)}\u2069';
  }

  /// A sales order carried back from a later step means the contract was
  /// already created AND signed this session — never re-init or re-sign.
  bool get _alreadySigned => widget.existingOrder != null;

  ProfileUser? _profile;

  double get _netSale =>
      widget.reservation.total ?? widget.reservation.salePrice ?? 0;
  double get _deposit => widget.reservation.reqDownPayment ?? 0;
  double get _accTotal =>
      widget.chosen.fold(0, (s, p) => s + (p.price ?? 0));

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _otp.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    // The signed-in user's FULL record — identity (Absher signature), city and
    // address feed the order payload like the website's useAuth().user.
    final auth = sl<AuthBloc>().state.user;
    if (auth != null) {
      _profile = await ProfileRepository(sl(), sl()).fetchUser(auth.guid);
    }
    if (!mounted) return;
    final t = AppLocalizations.of(context);

    // Sales order already created earlier in this session → don't re-init
    // (Site_Car_Payment would create a duplicate order); just re-confirm the
    // contract PDF is reachable.
    if (widget.existingOrder != null) {
      _orderGuid = widget.existingOrder!.guid;
      _orderId = widget.existingOrder!.id;
      final b64 = await _repo
          .carsoAgreementPdf(OnlineStoreRepository.contractPdfUrl(_orderGuid));
      if (!mounted) return;
      setState(() {
        _contractReady = b64 != null;
        _preparing = false;
      });
      return;
    }

    // ---- create the REAL order from the reservation draft (website payload,
    // field-for-field: InitializeOrder=true + OrderDraftID) ----
    final r = widget.reservation;
    final lang = Localizations.localeOf(context).languageCode;
    final accessoryIds = widget.chosen
        .map((p) => p.id)
        .whereType<String>()
        .where((s) => s.isNotEmpty)
        .join(',');
    final payload = <String, dynamic>{
      'URL': 'https://hjapp.payment/carso',
      'Lang': lang,
      'Product': [
        {
          'id': r.productId,
          'quantity': 1,
          'colorID': r.colorId,
          'Type': 1,
          'price': _netSale,
          'CartID': null,
          'CostShipping': 0,
          'VIN': r.sn,
          'MiniDownPayment': _deposit,
        }
      ],
      'Accessories': accessoryIds.isEmpty ? null : accessoryIds,
      'NoteAccessories': '',
      'UserID': _profile?.userId ?? auth?.userId,
      'City': _profile?.cityId,
      'DelivaryAddress': _profile?.address,
      'NotificationWhatsApp': 0,
      'customerDetails': {'IP': ''},
      'DataAmount': {
        'FinalTotal': _netSale + _accTotal,
        'AmountShipping': 0,
        'SubAmountTotal': _netSale,
        'TotalTaxAmount': 0,
        'TotalDiscount': 0,
        'MiniDownPayment': _deposit,
      },
      'PaymentAmount': _deposit,
      'TypePaymnet': {
        'IsReservation': false,
        'IsPayment': true,
        'PaymnetTypeID': 'Cash',
        'MethodPayment': 'Myfatoorah&SADAD',
      },
      'DeliveryType': {'ByBranch': false, 'ByLocation': true},
      'DeliveryData': {'InfoBranch': null, 'InfoLocation': _profile?.cityId},
      'CobonData': {'Code': null, 'ID': null, 'Amount': null},
      'RefrancePayment': null,
      'status': 1,
      'InitializeOrder': true,
      'InitializeOrderID': null,
      'OrderDraftID': r.orderGuid,
    };

    final rows = await _repo.carsoCarPayment(payload);
    if (!mounted) return;
    Map<String, dynamic>? row;
    for (final x in rows) {
      if (_rowStr(x, ['OrderGUID']).isNotEmpty) {
        row = x;
        break;
      }
    }
    row ??= rows.isEmpty ? null : rows.first;
    final og = _rowStr(row, ['OrderGUID']);
    final oid = _rowStr(row, ['OrderId', 'OrderID']);
    final msg = _rowStr(row, ['MessageError']);
    if (og.isEmpty) {
      setState(() {
        _error = msg.isNotEmpty ? msg : t.cpcContractFailed;
        _preparing = false;
      });
      return;
    }
    _orderGuid = og;
    _orderId = oid;
    final b64 = await _repo
        .carsoAgreementPdf(OnlineStoreRepository.contractPdfUrl(og));
    if (!mounted) return;
    setState(() {
      _contractReady = b64 != null;
      _preparing = false;
    });
  }

  Future<void> _sendSign() async {
    final t = AppLocalizations.of(context);
    if (!_agreed) {
      setState(() => _error = t.cpcAgreeFirst);
      return;
    }
    final identity = (_profile?.identity ?? '').trim();
    if (!RegExp(r'^\d{10}$').hasMatch(identity)) {
      setState(() => _error = t.cpcNoIdentity);
      return;
    }
    setState(() {
      _error = null;
      _signing = true;
    });
    final lang = Localizations.localeOf(context).languageCode;
    final res = await _repo.carsoSignSend(identity, lang);
    if (!mounted) return;
    final ok = _rowStr(res, ['status']) == '1' ||
        _rowStr(res, ['verificationCode']).isNotEmpty;
    setState(() {
      _signing = false;
      if (ok) {
        _signSent = true;
      } else {
        _error = t.cpcSignSendFailed;
      }
    });
    if (ok) _startResendCountdown();
  }

  /// The «وقّع العقد» button: the same check as the code field's own
  /// submit after the last digit, then the signed step.
  Future<void> _verifySign() async {
    if (_signing) return;
    if (await _checkSignCode(_otp.text)) _signed();
  }

  void _signed() => widget.onSigned((guid: _orderGuid, id: _orderId));

  /// The EXISTING Absher signature check (carsoSignVerify, unchanged
  /// payload): true when the code matched. [OtpField] calls it by itself
  /// once the last digit is in (board Otp_Contract: «إدخال الرمز يعني
  /// توقيعك على العقد»).
  Future<bool> _checkSignCode(String code) async {
    final t = AppLocalizations.of(context);
    final identity = (_profile?.identity ?? '').trim();
    final c = code.trim();
    if (!absherCodeReady(c) || _signing) return false;
    setState(() {
      _signing = true;
      _badCode = false;
      _error = null;
    });
    final res = await _repo.carsoSignVerify(identity, c);
    if (!mounted) return false;
    final status = _rowStr(res, ['status']);
    final ok = status == '1' ||
        _rowStr(res, ['isMatched']) == '1' ||
        _rowStr(res, ['Matched']) == '1' ||
        status.toLowerCase() == 'success';
    setState(() {
      _signing = false;
      _badCode = !ok;
      if (!ok) _error = t.cpcSignInvalidOtp;
    });
    return ok;
  }

  /// The calm code entry shared by every OTP in the app (option A: no
  /// spinning digits; verifying / success / wrong moments).
  Widget _codeField(ColorScheme scheme) => OtpField(
        controller: _otp,
        length: kAbsherCodeLength,
        focusColor: scheme.onSurface,
        hasError: _badCode,
        onVerify: _checkSignCode,
        onVerified: _signed,
        onChanged: (_) => setState(() {
          if (_badCode) {
            _badCode = false;
            _error = null;
          }
        }),
      );

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final canSign = _contractReady && _agreed && _orderGuid.isNotEmpty;
    final spinner = const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2.2));

    Widget agreeRow() => Row(children: [
          SizedBox(
            width: 44,
            height: 44,
            child: BoardCheckbox(
              value: _agreed,
              onChanged: (v) => setState(() => _agreed = v ?? false),
            ),
          ),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _agreed = !_agreed),
              child: Text(t.cpcAgreeContract,
                  style: TextStyle(fontSize: context.rf(12.5))),
            ),
          ),
        ]);

    if (widget.wide &&
        !_preparing &&
        _orderGuid.isNotEmpty &&
        !_alreadySigned &&
        !widget.isTest) {
      return _wideBody(context, agreeRow, spinner);
    }

    // Phone / Duo boards: «وقّع العقد» is a sticky footer under the
    // scrolling step (disabled until the code is in).
    final pinned = !widget.wide &&
        !_preparing &&
        _orderGuid.isNotEmpty &&
        !_alreadySigned &&
        !widget.isTest;

    // BuyContract board: «عقد البيع» card (PDF link + cost table), then
    // «وقّع عبر أبشر» with the code entry and «وقّع العقد». (Wide panes
    // give this step a bounded height, hence the scroll view there.)
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null)
          Container(
            margin: EdgeInsets.only(bottom: context.rs(10)),
            padding: EdgeInsets.all(context.rs(12)),
            decoration: BoxDecoration(
              color: scheme.error.withValues(alpha: 0.08),
              borderRadius: Corners.control,
            ),
            child: Text(_error!,
                style: TextStyle(
                    color: scheme.error, fontSize: context.rf(12.5))),
          ),
        if (_preparing)
          Container(
            padding: EdgeInsets.all(context.rs(16)),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: Corners.card,
            ),
            child: Row(children: [
              spinner,
              SizedBox(width: context.rs(12)),
              Expanded(
                child: Text(t.cpcContractPreparing,
                    style: TextStyle(fontSize: context.rf(12.5), height: 1.5)),
              ),
            ]),
          )
        else if (_orderGuid.isNotEmpty) ...[
          Container(
            padding: EdgeInsets.all(context.rs(16)),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: Corners.card,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  Expanded(
                    child: Semantics(
                      container: true,
                      header: true,
                      child: Text(t.cpcContractTitle,
                          style: TextStyle(
                              fontSize: context.rf(TypeScale.subtitle),
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                  // The PDF opens externally (no inline PDF renderer).
                  TextButton(
                    onPressed: () => launchUrl(
                      Uri.parse(
                          OnlineStoreRepository.contractPdfUrl(_orderGuid)),
                      mode: LaunchMode.externalApplication,
                    ),
                    style: TextButton.styleFrom(
                        foregroundColor: AppPalette.of(context).link,
                        minimumSize: const Size(44, 44)),
                    child: Text(t.cpcViewContract,
                        style: TextStyle(
                            fontSize: context.rf(TypeScale.label),
                            fontWeight: FontWeight.w700)),
                  ),
                ]),
                SizedBox(height: context.rs(8)),
                // Phone board: the amounts in an inner frame; Duo boards:
                // plain rows in the card.
                _CostTable(
                  reservation: widget.reservation,
                  chosen: widget.chosen,
                  showTotal: true,
                  bordered: !widget.duo,
                  plainRows: widget.duo,
                  // Duo_Cover_BuyContract: no «المتبقي» row (the
                  // remaining amount shows on the payment step).
                  showRemaining: !(widget.duo &&
                      MediaQuery.sizeOf(context).width < 520),
                ),
              ],
            ),
          ),
          SizedBox(height: context.rs(18)),
          if (_alreadySigned)
            FilledButton(
              onPressed: () =>
                  widget.onSigned((guid: _orderGuid, id: _orderId)),
              style:
                  FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              child: Text(t.cpcContinue),
            )
          else if (widget.isTest) ...[
            // TEST-MODE parity: sign without Absher. The «test mode» note and
            // label are for debug builds only; customers see the plain flow.
            if (kDebugMode)
            Container(
              margin: EdgeInsets.only(bottom: context.rs(10)),
              padding: EdgeInsets.all(context.rs(10)),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: Corners.control,
              ),
              child: Text(t.cpcTestModeSign,
                  style: TextStyle(
                      fontSize: context.rf(TypeScale.small), fontWeight: FontWeight.w700)),
            ),
            agreeRow(),
            SizedBox(height: context.rs(10)),
            FilledButton(
              onPressed: canSign
                  ? () => widget.onSigned((guid: _orderGuid, id: _orderId))
                  : null,
              style:
                  FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              child: Text(kDebugMode ? t.cpcSignTest : t.cpcContinue),
            ),
          ] else ...[
            Semantics(
              container: true,
              header: true,
              child: Text(t.cpcSignAbsherTitle,
                  style: TextStyle(
                      fontSize: context.rf(TypeScale.title), fontWeight: FontWeight.w700)),
            ),
            SizedBox(height: context.rs(4)),
            // BuyContract board: the hint ends with the masked Absher
            // mobile («… في أبشر +966 55 ••• 4567») once the code is sent.
            Text(
                [
                  t.cpcSignOtpHint,
                  if (_signSent &&
                      formatMaskedPhone(_profile?.phone).isNotEmpty)
                    // One unbreakable unit: the number never wraps (320 pt).
                    ltrRun(formatMaskedPhone(_profile?.phone)),
                ].join(' '),
                style: TextStyle(
                    fontSize: context.rf(12.5),
                    color: scheme.onSurfaceVariant)),
            SizedBox(height: context.rs(12)),
            if (!_signSent) ...[
              agreeRow(),
              // Pinned layouts: the send / sign CTA lives in the bottom bar.
              if (!pinned) ...[
                SizedBox(height: context.rs(10)),
                FilledButton.icon(
                  onPressed: canSign && !_signing ? _sendSign : null,
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52)),
                  icon: _signing
                      ? spinner
                      : const HjGlyphIcon(HjGlyph.shieldCheck, size: 18),
                  label: Text(t.cpcSignAbsher),
                ),
              ],
            ] else ...[
              // Boards BuyContract / Otp_Contract: four digit boxes that
              // sign by themselves after the last digit.
              _codeField(scheme),
              Row(children: [
                if (_resendLeft > 0)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: context.rs(12)),
                    child: Text(t.cpcResendIn(_resendClock),
                        style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            color: scheme.onSurfaceVariant)),
                  )
                else
                TextButton(
                  onPressed: _signing ? null : _sendSign,
                  style: TextButton.styleFrom(
                      foregroundColor: scheme.onSurfaceVariant),
                  child: Text(t.cpcSignResend,
                      style: TextStyle(fontSize: context.rf(TypeScale.small))),
                ),
                // One line beside the countdown (Duo boards).
                const SizedBox(width: 12),
                Expanded(
                  child: Text(t.cpcSignByCode,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          color: scheme.onSurfaceVariant)),
                ),
              ]),
              if (!pinned) ...[
                SizedBox(height: context.rs(8)),
                FilledButton(
                  onPressed: _codeReady && !_signing ? _verifySign : null,
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52)),
                  child: _signing ? spinner : Text(t.cpcSignConfirm),
                ),
              ],
            ],
          ],
        ] else
          OutlinedButton(onPressed: widget.onBack, child: Text(t.cpcBack)),
      ],
    );
    if (pinned || (!widget.wide && widget.leading != null)) {
      final cta = FilledButton(
        onPressed: !pinned
            ? null
            : _signSent
            ? (_codeReady && !_signing ? _verifySign : null)
            : (canSign && !_signing ? _sendSign : null),
        style: FilledButton.styleFrom(minimumSize: const Size(146, 52)),
        child: _signing
            ? spinner
            : Text(_signSent ? t.cpcSignConfirm : t.cpcSignAbsher),
      );
      // Duo_Inner_BuyContract: the footnote beside the CTA; phones and the
      // Duo cover: the full-width CTA alone.
      final besideNote = widget.duo && MediaQuery.sizeOf(context).width >= 520;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                  context.rs(16), context.rs(4), context.rs(16), context.rs(28)),
              children: [
                ?widget.leading,
                if (widget.leading != null) SizedBox(height: context.rs(16)),
                column,
              ],
            ),
          ),
          if (pinned)
            BuyBottomBar(children: [
              if (besideNote)
                Row(children: [
                  Expanded(
                    child: Text(t.cpcSignFootnote,
                        style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            height: 1.5,
                            color: scheme.onSurfaceVariant)),
                  ),
                  SizedBox(width: context.rs(16)),
                  cta,
                ])
              else
                cta,
            ]),
        ],
      );
    }
    return widget.wide ? SingleChildScrollView(child: column) : column;
  }

  /// The code is in: the Absher signing code is [kAbsherCodeLength] (4)
  /// digits, so «وقّع العقد» wakes once every box is filled.
  bool get _codeReady => absherCodeReady(_otp.text);

  /// iPad_/Fold_BuyContract: «عقد البيع» rows (car, protection, total) and
  /// «التوقيع عبر أبشر» (code sent to the masked mobile, the code, the
  /// resend countdown); the footnote and «وقّع العقد» below.
  Widget _wideBody(
      BuildContext context, Widget Function() agreeRow, Widget spinner) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final total = _netSale + _accTotal;
    Widget row(String label, Widget value, {bool last = false}) => Container(
          padding: EdgeInsets.symmetric(vertical: context.rs(10)),
          decoration: BoxDecoration(
            border: last
                ? null
                : Border(bottom: BorderSide(color: scheme.outlineVariant)),
          ),
          child: Row(children: [
            WordSafeText(label,
                style: TextStyle(
                    fontSize: context.rf(TypeScale.label),
                    color: scheme.onSurfaceVariant)),
            SizedBox(width: context.rs(12)),
            Expanded(
              child: Align(
                  alignment: AlignmentDirectional.centerEnd, child: value),
            ),
          ]),
        );
    Text strong(String v) => Text(v,
        textAlign: TextAlign.end,
        style: TextStyle(
            fontSize: context.rf(13.5), fontWeight: FontWeight.w700));
    final name = widget.reservation.name(lang);
    final contract = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [
          Expanded(
            child: Semantics(
              container: true,
              header: true,
              child: Text(t.cpcContractTitle,
                  style: TextStyle(
                      fontSize: context.rf(TypeScale.headline), fontWeight: FontWeight.w800)),
            ),
          ),
          TextButton(
            onPressed: () => launchUrl(
              Uri.parse(OnlineStoreRepository.contractPdfUrl(_orderGuid)),
              mode: LaunchMode.externalApplication,
            ),
            style: TextButton.styleFrom(
                foregroundColor: AppPalette.of(context).link,
                minimumSize: const Size(44, 44)),
            // Duo_Land_BuyContract keeps the phone copy «اقرأ العقد (PDF)».
            child: Text(widget.fullTable ? t.cpcViewContract : t.cpcViewPdf,
                style: TextStyle(
                    fontSize: context.rf(TypeScale.label), fontWeight: FontWeight.w700)),
          ),
        ]),
        SizedBox(height: context.rs(4)),
        // Duo_Land_BuyContract: the full amounts table (car, protection,
        // total, deposit, remaining) as plain rows.
        if (widget.fullTable)
          _CostTable(
            reservation: widget.reservation,
            chosen: widget.chosen,
            showTotal: true,
            plainRows: true,
          ),
        if (!widget.fullTable && name.isNotEmpty)
          row(t.cpcLineCar, strong(name)),
        if (!widget.fullTable && widget.chosen.isNotEmpty)
          row(t.cpcLineProtection,
              strong(widget.chosen.map((p) => p.name(lang)).join(' + '))),
        if (!widget.fullTable)
        row(
          t.cpcTotalVat,
          PriceText(
            price: total,
            currency: t.currency,
            contactForPrice: '',
            fontSize: context.rf(TypeScale.title),
          ),
          last: true,
        ),
      ],
    );
    final sign = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          header: true,
          // Duo_Land_BuyContract: «وقّع عبر أبشر» under the table.
          child: Text(
              widget.fullTable ? t.cpcSignAbsherTitle : t.cpcSignAbsher,
              style: TextStyle(
                  fontSize: context.rf(widget.fullTable ? 17 : 20),
                  fontWeight: FontWeight.w800)),
        ),
        SizedBox(height: context.rs(4)),
        Text(
            _signSent && !widget.fullTable
                ? [t.cpcSignSentTo, ?_maskedPhone].join(' ')
                : t.cpcSignOtpHint,
            style: TextStyle(
                fontSize: context.rf(12.5), color: scheme.onSurfaceVariant)),
        SizedBox(height: context.rs(14)),
        if (!_signSent)
          agreeRow()
        else ...[
          _codeField(scheme),
          SizedBox(height: context.rs(6)),
          // Duo_Land_BuyContract: the countdown at the start, «بإدخال الرمز
          // توافق على العقد» at the end of one row.
          if (widget.fullTable)
            Row(children: [
              if (_resendLeft > 0)
                Text(t.cpcResendIn(_resendClock),
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        color: scheme.onSurfaceVariant))
              else
                TextButton(
                  onPressed: _signing ? null : _sendSign,
                  style: TextButton.styleFrom(
                      foregroundColor: scheme.onSurfaceVariant,
                      minimumSize: const Size(44, 44)),
                  child: Text(t.cpcSignResend,
                      style: TextStyle(fontSize: context.rf(TypeScale.small))),
                ),
              // One line beside the countdown (Duo boards).
              const SizedBox(width: 12),
              Expanded(
                child: Text(t.cpcSignByCode,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        color: scheme.onSurfaceVariant)),
              ),
            ])
          else ...[
          if (_resendLeft > 0)
            Text(t.cpcResendIn(_resendClock),
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    color: scheme.onSurfaceVariant))
          else
            Center(
              child: TextButton(
                onPressed: _signing ? null : _sendSign,
                style: TextButton.styleFrom(
                    foregroundColor: scheme.onSurfaceVariant,
                    minimumSize: const Size(44, 44)),
                child: Text(t.cpcSignResend,
                    style: TextStyle(fontSize: context.rf(TypeScale.small))),
              ),
            ),
          ],
        ],
      ],
    );
    final canSend = _contractReady && _agreed && !_signing;
    final cta = FilledButton(
      onPressed: _signSent
          ? (_codeReady && !_signing ? _verifySign : null)
          : (canSend ? _sendSign : null),
      style: FilledButton.styleFrom(
          minimumSize: Size(widget.fullTable ? 200 : 160, 52)),
      child: _signing
          ? spinner
          : Text(_signSent ? t.cpcSignConfirm : t.cpcSignAbsher),
    );
    return LayoutBuilder(builder: (context, box) {
      final twoCol = box.maxWidth >= 480 && !widget.fullTable;
      final body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null)
            Container(
              margin: EdgeInsets.only(bottom: context.rs(10)),
              padding: EdgeInsets.all(context.rs(12)),
              decoration: BoxDecoration(
                color: scheme.error.withValues(alpha: 0.08),
                borderRadius: Corners.control,
              ),
              child: Text(_error!,
                  style: TextStyle(
                      color: scheme.error, fontSize: context.rf(12.5))),
            ),
          if (twoCol)
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: contract),
              SizedBox(width: context.rs(28)),
              Expanded(child: sign),
            ])
          else ...[
            contract,
            SizedBox(height: context.rs(20)),
            sign,
          ],
        ],
      );
      // The footnote sits beside the CTA whenever the pane is wide enough
      // (Duo_Land_BuyContract too, where the body is one column).
      final footer = <Widget>[
          if (box.maxWidth >= 480)
            Row(children: [
              Expanded(
                // Duo_Land_BuyContract: only the next step beside the CTA.
                child: Text(
                    widget.fullTable ? t.cpcSignFootnoteNext : t.cpcSignFootnote,
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        height: 1.5,
                        color: scheme.onSurfaceVariant)),
              ),
              SizedBox(width: context.rs(16)),
              cta,
            ])
          else ...[
            Text(t.cpcSignFootnote,
                style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    height: 1.5,
                    color: scheme.onSurfaceVariant)),
            SizedBox(height: context.rs(10)),
            SizedBox(width: double.infinity, child: cta),
          ],
      ];
      // Bounded pane (iPad card / Fold end pane): the footnote + CTA pin
      // to the bottom under a hairline, the rest scrolls.
      if (box.hasBoundedHeight) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: SingleChildScrollView(child: body)),
            Container(
              padding: EdgeInsets.only(top: context.rs(16)),
              decoration: BoxDecoration(
                border:
                    Border(top: BorderSide(color: scheme.outlineVariant)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: footer,
              ),
            ),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [body, SizedBox(height: context.rs(24)), ...footer],
      );
    });
  }
}

/// Cost lines shared by BuyContract and BuyFinalPay: car, chosen
/// protection, [total incl. VAT], deposit paid (−), remaining.
final class _CostTable extends StatelessWidget {
  const _CostTable({
    required this.reservation,
    required this.chosen,
    this.showTotal = false,
    this.bordered = false,
    this.plainRows = false,
    this.showRemaining = true,
  });

  final CarReservation reservation;

  /// The «المتبقي» row (off on Duo_Cover_BuyContract).
  final bool showRemaining;
  final List<ProtectionPackage> chosen;
  final bool showTotal;

  /// Inside a card that already pads its content: no side padding, no
  /// surface of its own (Duo_Land_BuyContract).
  final bool plainRows;

  /// Inner hairline frame (inside the contract card).
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final car = reservation.total ?? reservation.salePrice ?? 0;
    final extras = chosen.fold<double>(0, (s, p) => s + (p.price ?? 0));
    final total = car + extras;
    final deposit = reservation.reqDownPayment ?? 0;
    Widget line(String label, double v,
            {bool strong = false, bool minus = false}) =>
        Padding(
          padding: EdgeInsets.symmetric(
              horizontal: plainRows ? 0 : context.rs(16),
              vertical: context.rs(plainRows ? 11 : 14)),
          // Large text: the label over the amount, so neither squeezes
          // the other («المتب/قي» beside the big total on Duo_Inner).
          child: Flex(
              direction:
                  context.largeText ? Axis.vertical : Axis.horizontal,
              crossAxisAlignment: context.largeText
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.center,
              children: [
            // Duo / iPad boards (plain rows): muted labels, bold ink
            // amounts (`b.num`, ≈15 pt).
            expandedUnless(
              context.largeText,
              SizedBox(
                width: context.largeText ? double.infinity : null,
                child: WordSafeText(label,
                  style: TextStyle(
                      fontSize: context.rf(strong ? 15 : 14),
                      fontWeight: strong ? FontWeight.w700 : FontWeight.w400,
                      color: plainRows && !strong
                          ? scheme.onSurfaceVariant
                          : null)),
              ),
            ),
            Text.rich(
              // Duo_*_BuyContract (plain rows): «1,000 ⃁» with the glyph
              // tight after the number and a spaced «– » before a
              // deduction; the phone board keeps «−⃁ 1,000».
              TextSpan(
                  children: plainRows
                      ? [
                          TextSpan(
                              text: '${minus ? '−' : ''}${formatPrice(v)} '),
                          riyalSpan(
                              fontSize: context.rf(strong ? 20 : 14),
                              color: scheme.onSurface),
                        ]
                      : [
                          riyalSpan(
                              fontSize: context.rf(strong ? 17 : 13),
                              color: scheme.onSurface),
                          TextSpan(
                              text: ' ${minus ? '−' : ''}${formatPrice(v)}'),
                        ]),
              textDirection: TextDirection.ltr,
              style: TextStyle(
                // Duo boards: 14 pt bold amounts, the total 20 pt.
                fontSize: context.rf(
                    plainRows ? (strong ? 20 : 14) : (strong ? 17 : 13)),
                fontWeight: strong
                    ? FontWeight.w800
                    : (plainRows ? FontWeight.w700 : FontWeight.w400),
                fontStyle: FontStyle.normal,
                color: scheme.onSurface,
              ),
            ),
          ]),
        );
    final rows = <Widget>[
      if (car > 0) line(t.cpcLineCar, car),
      for (final p in chosen) line(p.name(lang), p.price ?? 0),
      if (showTotal && total > 0) line(t.cpcTotalVat, total, strong: true),
      if (deposit > 0) line(t.cpcDepositPaid, deposit, minus: true),
      if (total > 0 && showRemaining)
        line(t.cpcRemaining, total - deposit, strong: !showTotal),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: plainRows ? null : scheme.surface,
        borderRadius: BorderRadius.circular(bordered ? 16 : 20),
        border: bordered ? Border.all(color: scheme.outlineVariant) : null,
      ),
      child: Column(children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) Divider(height: 1, color: scheme.outlineVariant),
          rows[i],
        ],
      ]),
    );
  }
}

/* ═══════════════ Step 2: Delivery scheduling (website Step D) ═══════════════ */

final class _DeliveryStep extends StatefulWidget {
  const _DeliveryStep({
    super.key,
    required this.reservation,
    required this.salesOrderId,
    required this.onBack,
    required this.onDone,
    this.onBooked,
    this.onPlace,
    this.leading,
  });

  /// Phone: the progress card scrolling above the step; set → the step
  /// scrolls itself and pins «ثبّت التسليم» (BuyDelivery board).
  final Widget? leading;

  final CarReservation reservation;
  final String salesOrderId;
  final VoidCallback onBack;
  final VoidCallback onDone;

  /// The booked delivery start (feeds BuyDone "add to calendar").
  final ValueChanged<DateTime>? onBooked;

  /// The delivery branch name, when the record has one (BuyDone row).
  final ValueChanged<String>? onPlace;

  @override
  State<_DeliveryStep> createState() => _DeliveryStepState();
}

final class _DeliveryStepState extends State<_DeliveryStep> {
  final _repo = OnlineStoreRepository(sl<ApiClient>());

  bool _loadingRec = true;
  Map<String, dynamic>? _record;
  DateTime? _date;
  bool _loadingSlots = false;
  List<Map<String, dynamic>> _slots = const [];
  Map<String, dynamic>? _selected;
  bool _booking = false;
  bool _booked = false;
  String? _error;

  String get _scheduleGuid => _rowStr(_record, ['GUID']);
  /// Showroom name, when the delivery record carries one (BuyDelivery).
  String get _branchName => _rowStr(_record, Localizations.localeOf(context).languageCode == 'ar' ? ['BranchNameAr', 'SiteNameAr', 'BranchName', 'SiteName'] : ['BranchNameEn', 'SiteNameEn', 'BranchName', 'SiteName']);
  String get _siteId => _rowStr(_record, ['SiteID', 'SiteId']);
  bool get _standardDuration =>
      _rowTruthy(_record, ['StandardDeliveryDuration']);

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// r31 #28: the schedule row / the day's slots could not load.
  bool _recFailed = false;
  bool _slotsFailed = false;

  Future<void> _load() async {
    final custId = sl<AuthBloc>().state.user?.custId ?? '';
    final List<Map<String, dynamic>> rows;
    try {
      rows = await _repo.carsoDeliveryVehicle(
        widget.reservation.sn ?? '',
        widget.salesOrderId,
        custId,
        strict: true,
      );
    } on LoadFailure {
      if (mounted) {
        setState(() {
          _recFailed = true;
          _loadingRec = false;
        });
      }
      return;
    }
    if (!mounted) return;
    setState(() {
      _recFailed = false;
      _record = rows.isEmpty ? null : rows.first;
      _loadingRec = false;
    });
    // BuyDelivery board: the first bookable day starts selected, so its
    // times show right away.
    if (_record != null && _date == null) {
      final min = DateTime.now().add(const Duration(days: 1));
      await _onDate(DateTime(min.year, min.month, min.day));
    }
  }

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// A day was chosen on the inline month grid → load its slots.
  Future<void> _onDate(DateTime picked) async {
    setState(() {
      _date = picked;
      _selected = null;
      _slots = const [];
    });
    if (_siteId.isEmpty) return;
    setState(() {
      _loadingSlots = true;
      _slotsFailed = false;
    });
    final List<Map<String, dynamic>> rows;
    try {
      rows = await _repo.carsoDeliveryAvailable(
        _fmtDate(picked),
        _siteId,
        _standardDuration,
        strict: true,
      );
    } on LoadFailure {
      if (mounted) {
        setState(() {
          _slotsFailed = true;
          _loadingSlots = false;
        });
      }
      return;
    }
    if (!mounted) return;
    setState(() {
      _slots = rows;
      _loadingSlots = false;
    });
  }

  Future<void> _book() async {
    if (_booking) return; // one tap = one delivery booking
    final t = AppLocalizations.of(context);
    if (_scheduleGuid.isEmpty || _selected == null || _date == null) return;
    setState(() {
      _booking = true;
      _error = null;
    });
    final d = _fmtDate(_date!);
    final res = await _repo.carsoDeliveryBook(
      _scheduleGuid,
      '$d ${_rowStr(_selected, ['FromTime'])}',
      '$d ${_rowStr(_selected, ['ToTime'])}',
    );
    if (!mounted) return;
    setState(() {
      _booking = false;
      if (res != null && _rowTruthy(res, ['ok'])) {
        _booked = true;
        final hm = _hhmm(_rowStr(_selected, ['FromTime'])).split(':');
        widget.onBooked?.call(DateTime(_date!.year, _date!.month, _date!.day,
            int.tryParse(hm.first) ?? 9,
            hm.length > 1 ? int.tryParse(hm[1]) ?? 0 : 0));
        if (_branchName.isNotEmpty) widget.onPlace?.call(_branchName);
      } else {
        final e = _rowStr(res, ['error']);
        _error = e.isNotEmpty ? e : t.cpcDeliveryBookFailed;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final green = scheme.onSurface; // ink, not green

    // BuyDelivery board: plain column of white cards on the page; on
    // phones ([_DeliveryStep.leading]) it scrolls under the progress card
    // and the confirm button is pinned at the foot.
    Widget shell(List<Widget> children, {Widget? cta}) {
      final lead = widget.leading;
      if (lead == null) {
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [...children, ?cta]);
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(context.rs(16), context.rs(4),
                  context.rs(16), context.rs(28)),
              children: [lead, SizedBox(height: context.rs(4)), ...children],
            ),
          ),
          if (cta != null) BuyBottomBar(children: [cta]),
        ],
      );
    }

    if (_loadingRec) {
      return shell([
        Row(children: [
          const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2.2)),
          SizedBox(width: context.rs(12)),
          Text(t.cpcDeliveryLoading,
              style: TextStyle(fontSize: context.rf(TypeScale.small))),
        ]),
      ]);
    }

    if (_recFailed) {
      return shell([
        AppErrorState(
          key: const ValueKey('delivery-load-error'),
          title: t.stateErrorTitle,
          message: t.stateErrorBody,
          retryLabel: t.stateRetry,
          onRetry: () {
            setState(() => _loadingRec = true);
            _load();
          },
          compact: true,
        ),
      ]);
    }

    // Schedule row not ready (order still being confirmed by the ERP) →
    // allow skipping to payment, exactly like the website.
    if (_record == null || _scheduleGuid.isEmpty) {
      return shell([
        Text(t.cpcStepDelivery,
            style: TextStyle(
                fontSize: context.rf(TypeScale.body), fontWeight: FontWeight.w700)),
        SizedBox(height: context.rs(10)),
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(context.rs(14)),
          decoration: BoxDecoration(
            borderRadius: Corners.control,
            border: Border.all(color: scheme.outline.withValues(alpha: 0.5)),
          ),
          child: Text(
            t.cpcDeliveryNotReady,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: context.rf(11.5),
              height: 1.5,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        SizedBox(height: context.rs(12)),
        Row(children: [
          OutlinedButton(onPressed: widget.onBack, child: Text(t.cpcBack)),
          const Spacer(),
          FilledButton(
              onPressed: widget.onDone, child: Text(t.cpcContinuePayment)),
        ]),
      ]);
    }

    if (_booked) {
      return shell([
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(context.rs(12)),
          decoration: BoxDecoration(
            color: green.withValues(alpha: 0.1),
            borderRadius: Corners.control,
            border: Border.all(color: green.withValues(alpha: 0.35)),
          ),
          child: Row(children: [
            Icon(Icons.check_circle_rounded, size: 18, color: green),
            SizedBox(width: context.rs(8)),
            Expanded(
              child: Text(
                '${t.cpcDeliveryBooked} · ${_date == null ? '' : _fmtDate(_date!)} ${_hhmm(_rowStr(_selected, ['FromTime']))}',
                textDirection: TextDirection.ltr,
                style: TextStyle(
                    fontSize: context.rf(11.5),
                    fontWeight: FontWeight.w700,
                    color: green),
              ),
            ),
          ]),
        ),
        SizedBox(height: context.rs(12)),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: FilledButton(
              onPressed: widget.onDone, child: Text(t.cpcContinuePayment)),
        ),
      ]);
    }

    final confirm = FilledButton(
        onPressed: _selected != null && !_booking ? _book : null,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        child: _booking
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2.2))
            : Text(_selected != null && _date != null
                ? t.cpcDeliveryConfirmAt(
                    buyDateTimeLabel(
                        _date!.add(Duration(
                            hours: int.tryParse(_hhmm(_rowStr(_selected, ['FromTime'])).split(':').first) ?? 0,
                            minutes: int.tryParse(_hhmm(_rowStr(_selected, ['FromTime'])).split(':').last) ?? 0)),
                        Localizations.localeOf(context).languageCode))
                : t.cpcDeliveryConfirm),
      );
    return shell([
      // BuyDelivery board: no heading — the progress card names the step.
      if (_error != null)
        Container(
          width: double.infinity,
          margin: EdgeInsets.only(top: context.rs(10)),
          padding: EdgeInsets.all(context.rs(10)),
          decoration: BoxDecoration(
            color: AppPalette.of(context).danger.withValues(alpha: 0.1),
            borderRadius: Corners.control,
          ),
          child: Text(_error!,
              style:
                  TextStyle(color: AppPalette.of(context).danger, fontSize: TypeScale.small)),
        ),
      SizedBox(height: context.rs(12)),

      // BuyDelivery board: the branch card (only when the delivery record
      // names the showroom), then the SAME shared month calendar the
      // maintenance booking uses. Carso gives slots per day, not a month
      // map, so every day from tomorrow to +90 is offered and the legend
      // explains the states.
      if (_branchName.isNotEmpty) ...[
        Container(
          padding: EdgeInsets.all(context.rs(16)),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: Corners.card,
          ),
          child: Row(children: [
            Icon(Icons.location_on_outlined, size: IconSizes.l, color: scheme.primary),
            SizedBox(width: context.rs(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_branchName,
                      style: TextStyle(
                          fontSize: context.rf(TypeScale.body),
                          fontWeight: FontWeight.w700)),
                  // BuyDelivery board: the first day this screen offers.
                  SizedBox(height: context.rs(2)),
                  Text(
                      t.cpcReadyFrom(formatDate(DateTime.now().add(const Duration(days: 1)), DatePatterns.weekdayDayMonth, Localizations.localeOf(context).languageCode)),
                      style: TextStyle(
                          fontSize: context.rf(12.5),
                          color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
          ]),
        ),
        SizedBox(height: context.rs(14)),
      ],
      Container(
        padding: const EdgeInsets.all(14),
        decoration: softCardDecoration(context, radius: 20),
        child: Builder(builder: (context) {
          final min = DateTime.now().add(const Duration(days: 1));
          final first = DateTime(min.year, min.month, min.day);
          return AvailabilityCalendar(
            selected: _date,
            minDate: first,
            onPicked: _onDate,
            // BuyDelivery board: showrooms deliver Saturday–Thursday;
            // every Friday of the month (past ones too) is «إجازة».
            days: deliveryCalendarDays(first),
          );
        }),
      ),

      if (_date != null) ...[
        SizedBox(height: context.rs(14)),
        Semantics(
          container: true,
          header: true,
          child: Text(t.cpcDeliveryTimes,
              style: TextStyle(
                  fontSize: context.rf(TypeScale.title), fontWeight: FontWeight.w700)),
        ),
        SizedBox(height: context.rs(8)),
        if (_loadingSlots)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_slotsFailed)
          AppErrorState(
            key: const ValueKey('delivery-slots-error'),
            title: t.stateErrorTitle,
            retryLabel: t.stateRetry,
            onRetry: () {
              final d = _date;
              if (d != null) _onDate(d);
            },
            compact: true,
          )
        else if (_slots.isEmpty)
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(context.rs(12)),
            decoration: BoxDecoration(
              borderRadius: Corners.control,
              border:
                  Border.all(color: scheme.outline.withValues(alpha: 0.5)),
            ),
            child: Text(
              t.cpcDeliveryNoSlots,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: context.rf(11.5),
                color: scheme.onSurfaceVariant,
              ),
            ),
          )
        else
          // Shared 12-hour pills (ص/م), the chosen one in ink; BuyDelivery
          // board: they wrap into rows (none cut at the edge).
          TimePills(
            hours: [for (final x in _slots) _hhmm(_rowStr(x, ['FromTime']))],
            selected: _selected == null
                ? null
                : _hhmm(_rowStr(_selected, ['FromTime'])),
            onSelect: (h) => setState(() => _selected = _slots.firstWhere(
                (x) => _hhmm(_rowStr(x, ['FromTime'])) == h)),
          ),
      ],

      SizedBox(height: context.rs(12)),
      Text(t.cpcDeliveryNote,
          style: TextStyle(
              fontSize: context.rf(TypeScale.small), color: scheme.onSurfaceVariant)),
      SizedBox(height: context.rs(14)),
      if (widget.leading == null) confirm,
      // BuyDelivery board (phone): no «السابق / جدولة لاحقًا» row — the
      // contract is already signed. «جدولة لاحقًا» stays as the way out
      // when the chosen day has no free slot.
      if (widget.leading == null || (!_loadingSlots && _slots.isEmpty))
      Row(children: [
        TextButton(
            onPressed: widget.onBack,
            style: TextButton.styleFrom(
                foregroundColor: scheme.onSurfaceVariant),
            child: Text(t.cpcBack)),
        const Spacer(),
        TextButton(
            onPressed: widget.onDone,
            style: TextButton.styleFrom(
                foregroundColor: scheme.onSurfaceVariant),
            child: Text(t.cpcDeliveryLater)),
      ]),
    ], cta: widget.leading == null ? null : confirm);
  }
}

/* ═══════════════ Step 3: Remaining payment (website Step E) ═══════════════ */

final class _PaymentStep extends StatefulWidget {
  const _PaymentStep({
    super.key,
    required this.reservation,
    required this.salesOrder,
    required this.chosen,
    required this.isTest,
    required this.onBack,
    required this.onFinished,
    this.deliveryAt,
    this.deliveryPlace = '',
    this.leading,
  });

  final CarReservation reservation;
  final ({String guid, String id})? salesOrder;
  final List<ProtectionPackage> chosen;
  final bool isTest;
  final DateTime? deliveryAt;

  /// Delivery branch / showroom picked in step 3 («· معرض الخبر»).
  final String deliveryPlace;

  /// Phone (BuyFinalPay board): the progress card on top; the step then
  /// scrolls itself and pins «تدفع الآن» + the pay button at the bottom.
  final Widget? leading;
  final VoidCallback onBack;
  final VoidCallback onFinished;

  @override
  State<_PaymentStep> createState() => _PaymentStepState();
}

final class _PaymentStepState extends State<_PaymentStep> {
  final _repo = OnlineStoreRepository(sl<ApiClient>());

  bool _paying = false;
  bool _confirming = false;
  bool _paid = false;
  bool _testPaid = false;
  String? _sadad;
  String? _error;
  PaySelection _sel = PaySelection.initial(PayContext.car, ios: payIsApple);

  double get _netSale =>
      widget.reservation.total ?? widget.reservation.salePrice ?? 0;
  double get _deposit => widget.reservation.reqDownPayment ?? 0;
  double get _accTotal =>
      widget.chosen.fold(0, (s, p) => s + (p.price ?? 0));
  double get _remaining {
    final v = _netSale + _accTotal - _deposit;
    return v < 0 ? 0 : v;
  }

  Future<void> _pay() async {
    if (_paying) return; // one tap = one charge
    final t = AppLocalizations.of(context);
    final order = widget.salesOrder;
    if (order == null || order.id.isEmpty) {
      setState(() => _error = t.cpcContractFailed);
      return;
    }
    setState(() {
      _error = null;
      _paying = true;
    });
    final r = widget.reservation;
    final lang = Localizations.localeOf(context).languageCode;
    final profile = sl<AuthBloc>().state.user;
    final accessoryIds = widget.chosen
        .map((p) => p.id)
        .whereType<String>()
        .where((s) => s.isNotEmpty)
        .join(',');
    // Website Step E payload, field-for-field: charge the EXISTING order
    // (InitializeOrder=false + InitializeOrderID).
    final payload = <String, dynamic>{
      'URL': 'https://hjapp.payment/carso',
      'Lang': lang,
      'Product': [
        {
          'id': r.productId,
          'quantity': 1,
          'colorID': r.colorId,
          'Type': 1,
          'price': _netSale,
          'CartID': null,
          'CostShipping': 0,
          'VIN': r.sn,
          'MiniDownPayment': _deposit,
        }
      ],
      'Accessories': accessoryIds.isEmpty ? null : accessoryIds,
      'NoteAccessories': '',
      'UserID': profile?.userId,
      'City': null,
      'DelivaryAddress': null,
      'NotificationWhatsApp': 0,
      'customerDetails': {'IP': ''},
      'DataAmount': {
        'FinalTotal': _netSale + _accTotal,
        'AmountShipping': 0,
        'SubAmountTotal': _remaining,
        'TotalTaxAmount': 0,
        'TotalDiscount': 0,
        'MiniDownPayment': _deposit,
      },
      'PaymentAmount': _remaining,
      'TypePaymnet': {
        'IsReservation': false,
        'IsPayment': true,
        'PaymnetTypeID': 'Cash',
        'MethodPayment': 'Myfatoorah&SADAD',
      },
      'DeliveryType': {'ByBranch': false, 'ByLocation': true},
      'DeliveryData': {'InfoBranch': null, 'InfoLocation': null},
      'CobonData': {'Code': null, 'ID': null, 'Amount': null},
      'RefrancePayment': null,
      'status': 1,
      'InitializeOrder': false,
      'InitializeOrderID': order.id,
      'OrderDraftID': null,
    };
    final rows = await _repo.carsoCarPayment(payload);
    if (!mounted) return;
    Map<String, dynamic>? row;
    for (final x in rows) {
      if (_rowStr(x, ['URL_Payment']).isNotEmpty ||
          _rowStr(x, ['SadadNumber']).isNotEmpty ||
          _rowStr(x, ['MessageError']).isNotEmpty) {
        row = x;
        break;
      }
    }
    row ??= rows.isEmpty ? null : rows.first;
    final url = _rowStr(row, ['URL_Payment']);
    final code = _rowStr(row, ['SadadNumber']);
    setState(() => _paying = false);

    if (url.isNotEmpty) {
      // In-app gateway (hjapp.payment callback pattern) → confirm status.
      // iPad: a modal sheet over the page (iPad_PayGateway).
      final params = await pushPayGateway<Map<String, String>>(
        context,
        (_) => _CarsoGatewayPage(url: url),
      );
      if (!mounted) return;
      if (params != null) {
        await _confirmStatus(params['Id'] ?? params['id'] ?? order.guid);
      }
      return;
    }
    if (code.isNotEmpty) {
      setState(() => _sadad = code);
      // SadadRef board: the number in a dialog with copy + steps.
      await showSadadRef(context,
          number: code,
          purpose: AppLocalizations.of(context).sadadAmountRemaining,
          amount: _remaining);
      return;
    }
    final msg = _rowStr(row, ['MessageError', 'Message', 'ResponsMessage']);
    setState(
        () => _error = msg.isNotEmpty ? msg : AppLocalizations.of(context).pcPayFailed);
  }

  /// Gateway-return poller — website CarPurchasePaymentReturn.
  Future<void> _confirmStatus(String guid) async {
    setState(() => _confirming = true);
    final rows = await _repo.carsoPaymentStatus(guid);
    if (!mounted) return;
    Map<String, dynamic>? win;
    for (final x in rows) {
      if (_rowStr(x, ['Status']).toLowerCase() == 'success') {
        win = x;
        break;
      }
    }
    win ??= rows.isEmpty ? null : rows.first;
    final ok = _rowStr(win, ['Status']).toLowerCase() == 'success';
    final code = _rowStr(win, ['SadadNumber']);
    setState(() {
      _confirming = false;
      _paid = ok;
      if (code.isNotEmpty) _sadad = code;
    });
    if (ok) widget.onFinished();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final green = Theme.of(context).colorScheme.onSurface; // ink — the identity has no green

    Widget money(double v, {Color? color, bool negative = false}) => Text.rich(
          TextSpan(children: [
            riyalSpan(fontSize: context.rf(TypeScale.label), color: color),
            TextSpan(text: '${negative ? '−' : ''}${formatPrice(v)}'),
          ]),
          textDirection: TextDirection.ltr,
          // Board BuyFinalPay: 13pt regular amounts (t-label).
          style: TextStyle(
            fontSize: context.rf(TypeScale.label),
            fontWeight: FontWeight.w400,
            fontStyle: FontStyle.normal,
            color: color,
          ),
        );

    // Board `.li`: 52pt rows, 15pt labels.
    Widget line(String label, Widget value, {bool strong = false}) =>
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: EdgeInsets.symmetric(
                horizontal: context.rs(16), vertical: context.rs(6)),
            // Large text: the label over the amount (side by side the big
            // amount squeezed «المتبقي» to 35%).
            child: context.largeText
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      WordSafeText(label,
                          style: TextStyle(
                              fontSize: context.rf(TypeScale.bodyLarge),
                              fontWeight: strong
                                  ? FontWeight.w700
                                  : FontWeight.w400)),
                      Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: value),
                    ],
                  )
                : Row(children: [
                    Expanded(
                      child: WordSafeText(label,
                          style: TextStyle(
                              fontSize: context.rf(TypeScale.bodyLarge),
                              fontWeight: strong
                                  ? FontWeight.w700
                                  : FontWeight.w400)),
                    ),
                    value,
                  ]),
          ),
        );
    Widget big(double v) => Text.rich(
          TextSpan(children: [
            riyalSpan(fontSize: context.rf(TypeScale.title), color: scheme.onSurface),
            TextSpan(text: ' ${formatPrice(v)}'),
          ]),
          textDirection: TextDirection.ltr,
          style: TextStyle(
            fontSize: context.rf(TypeScale.title),
            fontWeight: FontWeight.w700,
            fontStyle: FontStyle.normal,
            color: scheme.onSurface,
          ),
        );
    final lang = Localizations.localeOf(context).languageCode;
    final rows = <Widget>[
      line(t.cpcLineCar, money(_netSale, color: scheme.onSurface)),
      for (final p in widget.chosen)
        line(p.name(lang), money(p.price ?? 0, color: scheme.onSurface)),
      line(t.cpcDepositPaid,
          money(_deposit, color: scheme.onSurface, negative: true)),
      line(t.cpcRemaining, big(_remaining), strong: true),
    ];

    // Phone: «تدفع الآن» + the pay button pin to the bottom (board sticky).
    final pin = widget.leading != null &&
        !widget.isTest &&
        !_confirming &&
        !_testPaid &&
        !_paid &&
        _sadad == null;
    final cta = PayCta(
      total: _remaining,
      selection: _sel,
      busy: _paying,
      label: t.cpcPayNow,
      onPay: _remaining <= 0 ? null : _pay,
    );

    // BuyFinalPay board: cost card, the delivery appointment, the payment
    // methods and the pay button with «تدفع الآن».
    final body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null)
            Container(
              margin: EdgeInsets.only(bottom: context.rs(10)),
              padding: EdgeInsets.all(context.rs(12)),
              decoration: BoxDecoration(
                color: scheme.error.withValues(alpha: 0.08),
                borderRadius: Corners.control,
              ),
              child: Text(_error!,
                  style: TextStyle(
                      color: scheme.error, fontSize: context.rf(12.5))),
            ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: Corners.card,
            ),
            child: Column(children: [
              for (var k = 0; k < rows.length; k++) ...[
                if (k > 0) Divider(height: 1, color: scheme.outlineVariant),
                rows[k],
              ],
            ]),
          ),
          if (widget.deliveryAt != null)
            Container(
              margin: EdgeInsets.only(top: context.rs(14)),
              // Board: a 12×14 card, 22pt muted calendar, «· the place».
              padding: EdgeInsets.symmetric(
                  horizontal: context.rs(14), vertical: context.rs(12)),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: Corners.card,
              ),
              child: Row(children: [
                Icon(Icons.calendar_today_outlined,
                    size: 22, color: scheme.onSurfaceVariant),
                SizedBox(width: context.rs(12)),
                Expanded(
                  child: Text(
                      [
                        t.cpcDeliveryOn(
                            buyDateTimeLabel(widget.deliveryAt!, lang)),
                        widget.deliveryPlace.trim(),
                      ].where((x) => x.isNotEmpty).join(' · '),
                      style: TextStyle(fontSize: context.rf(TypeScale.label))),
                ),
              ]),
            ),
          // «تفضّل التقسيط؟ من Y/شهرياً · N بنوك» before the final payment
          // (LowestMonthly; hidden once paid or when no bank lists the car).
          if (!_paid && !_testPaid && !_confirming && _sadad == null)
            Padding(
              padding: EdgeInsets.only(top: context.rs(14)),
              child: InstalmentPrompt(
                car: FinanceCarKey(
                  productId: widget.reservation.productId,
                  slug: widget.reservation.slug,
                  year: widget.reservation.year,
                  type: widget.reservation.type,
                  price: widget.reservation.salePrice ??
                      widget.reservation.total,
                ),
              ),
            ),
          SizedBox(height: context.rs(16)),
          if (_confirming)
            Row(children: [
              const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2.2)),
              SizedBox(width: context.rs(10)),
              Text(t.cpcPayConfirming,
                  style: TextStyle(fontSize: context.rf(TypeScale.small))),
            ])
          else if (_testPaid || _paid) ...[
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(context.rs(16)),
              decoration: BoxDecoration(
                color: green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: green.withValues(alpha: 0.35)),
              ),
              child: Column(children: [
                // Purchase complete: check draws once (+ success haptic).
                CheckDraw(size: 38, color: green),
                SizedBox(height: context.rs(8)),
                Text(
                  _testPaid && kDebugMode ? t.cpcTestPaid : t.cpcPayDone,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: context.rf(TypeScale.body),
                      fontWeight: FontWeight.w700,
                      color: green),
                ),
                if ((widget.salesOrder?.id ?? '').isNotEmpty)
                  Padding(
                    padding: EdgeInsets.only(top: context.rs(3)),
                    child: Text(widget.salesOrder!.id,
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          fontSize: context.rf(10.5),
                          color: scheme.onSurfaceVariant,
                        )),
                  ),
                SizedBox(height: context.rs(6)),
                Text(
                  _testPaid ? t.cpcTestPaidHint : t.cpcPayThanks,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: context.rf(11.5),
                    height: 1.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ]),
            ),
            // BuyDone: calendar / directions / invoice + view order, home.
            BuyDoneActions(
              orderId: widget.salesOrder?.id,
              deliveryAt: widget.deliveryAt,
              // FeatureFlags.taxInvoicePdf: null (hidden) while off.
              onInvoice: buyDoneInvoiceAction(
                context,
                widget.salesOrder?.guid,
              ),
            ),
          ]
          else if (_sadad != null)
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(context.rs(14)),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                border:
                    Border.all(color: scheme.outline.withValues(alpha: 0.5)),
              ),
              child: Column(children: [
                Text(t.pcSadadTitle.toUpperCase(),
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.micro),
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                      color: scheme.onSurfaceVariant,
                    )),
                SizedBox(height: context.rs(6)),
                SelectableText(
                  _sadad!,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.headline),
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                    color: scheme.primary,
                  ),
                ),
                SizedBox(height: context.rs(6)),
                Text(
                  t.cpcSadadOpenBank,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: context.rf(10.5),
                    height: 1.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ]),
            )
          else ...[
            if (widget.isTest && kDebugMode)
              Container(
                width: double.infinity,
                margin: EdgeInsets.only(bottom: context.rs(10)),
                padding: EdgeInsets.all(context.rs(10)),
                decoration: BoxDecoration(
                  color: AppPalette.of(context).warning.withValues(alpha: 0.1),
                  borderRadius: Corners.control,
                ),
                child: Text(t.cpcTestModePay,
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.caption),
                        fontWeight: FontWeight.w700,
                        color: AppPalette.of(context).warning)),
              ),
            // The remaining car amount: the one shared picker (car context:
            // BNPL disabled with the reason). Every available method opens
            // the same existing Site_Car_Payment charge (MyFatoorah&SADAD).
            if (!widget.isTest) ...[
              PayMethodsSection(
                payContext: PayContext.car,
                total: _remaining,
                selection: _sel,
                enabled: !_paying,
                onChanged: (v) => setState(() => _sel = v),
              ),
              SizedBox(height: context.rs(14)),
            ],
            widget.isTest
                ? FilledButton(
                    onPressed: () {
                      setState(() => _testPaid = true);
                      widget.onFinished();
                    },
                    style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52)),
                    child: Text(kDebugMode ? t.cpcPayTest : t.cpcCompletePurchase),
                  )
                : pin
                    ? const SizedBox.shrink()
                    : cta,
            TextButton(
              onPressed: widget.onBack,
              style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  foregroundColor: scheme.onSurfaceVariant),
              child: Text(t.cpcBack),
            ),
          ],
        ],
    );
    final leading = widget.leading;
    if (leading == null) return body;
    return Column(children: [
      Expanded(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              context.rs(16), context.rs(4), context.rs(16), context.rs(28)),
          children: [leading, SizedBox(height: context.rs(16)), body],
        ),
      ),
      if (pin) BuyBottomBar(children: [cta]),
    ]);
  }
}

/// MyFatoorah gateway for the REMAINING amount — intercepts the app callback
/// (`https://hjapp.payment…?PaymentMethod=…&Id=<salesOrderGUID>`) and pops
/// the query parameters, same pattern as the parts/jobcard gateway pages.
final class _CarsoGatewayPage extends StatefulWidget {
  const _CarsoGatewayPage({required this.url});

  final String url;

  @override
  State<_CarsoGatewayPage> createState() => _CarsoGatewayPageState();
}

final class _CarsoGatewayPageState extends State<_CarsoGatewayPage> {
  static const _callback = 'https://hjapp.payment';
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
          if (request.url.startsWith(_callback)) {
            final params =
                Uri.tryParse(request.url)?.queryParameters ?? const {};
            Navigator.of(context).pop(Map<String, String>.from(params));
            return NavigationDecision.prevent;
          }
          return NavigationDecision.navigate;
        },
      ))
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    // PayGateway board (shared frame with the deposit gateway).
    return PayGatewayFrame(
      loading: _loading,
      url: widget.url,
      onClose: () => Navigator.of(context).pop(),
      child: SensitiveFlowScope(
        child: WebViewWidget(controller: _controller),
      ),
    );
  }
}

/* ───────────────────────── Small pieces ───────────────────────── */

final class _SignInGate extends StatelessWidget {
  const _SignInGate({this.centered = false, this.top = 150});

  /// Wide panes centre the state (iPad_PurchaseSignIn).
  final bool centered;

  /// Space above the state when not [centered] (Fold_PurchaseSignIn).
  final double top;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    // PurchaseSignIn board.
    return BuyStateView(
      centered: centered,
      top: top,
      icon: Icons.lock_outline_rounded,
      title: t.cpcSignInTitle,
      body: t.cpcSignInFirst,
      actionLabel: t.authSignIn,
      onAction: () {
        Navigator.of(context).maybePop();
        sl<GoRouter>().go(Routes.signIn);
      },
    );
  }
}

final class _NotFound extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    // PurchaseNotFound board.
    return BuyStateView(
      icon: Icons.search_off_rounded,
      top: 137,
      title: t.cpcNotFoundTitle,
      body: t.cpcNotFound,
      actionLabel: t.csBackToStore,
      onAction: () {
        Navigator.of(context).maybePop();
        sl<GoRouter>().go(Routes.onlineStore);
      },
    );
  }
}

/// Whether [code] fills the Absher signing boxes ([kAbsherCodeLength]
/// digits): «وقّع العقد» is enabled from then on.
bool absherCodeReady(String code) =>
    code.trim().length >= kAbsherCodeLength;
