import '../../../../core/theme/app_palette.dart';
import 'package:flutter/material.dart';
import '../../../../shared/layout/fold_posture.dart' show BookStartPane;

import '../../../../core/theme/theme_factory.dart' show kAppFontFamily;
import '../../../../core/utils/responsive.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/motion/check_draw.dart';
import '../../../../shared/widgets/hj_car_icon.dart' show iconGlyph;
import '../../../../shared/payments/pay_models.dart';
import '../../../../shared/payments/pay_widgets.dart';
import '../../../../shared/widgets/copyable_value.dart';
import '../../../../shared/widgets/snack_clearance.dart';
import '../../../../shared/layout/fold_layout.dart' show isFoldOpen;
import '../../../home/presentation/widgets/home_bits.dart';
import '../../../../shared/widgets/app_media.dart';
import '../../../../core/format/app_dates.dart';
import '../../../../core/format/app_numbers.dart';
import '../../../../core/design/tokens.dart';
import '../../../../shared/contact/contact_links.dart';
import '../../../../shared/widgets/brand_logo.dart' show BrandLoader;

/* ───────────────────────── PayGateway (board) ───────────────────────── */

/// PayGateway board: a close button on the end side, «دفع آمن» with the
/// provider host under a lock, the provider page, and a footnote saying we
/// come back on our own. Wide windows centre a readable column.
final class PayGatewayFrame extends StatelessWidget {
  const PayGatewayFrame({
    super.key,
    required this.url,
    required this.onClose,
    required this.child,
    this.amount,
    this.purpose,
    this.itemLine,
    this.loading = false,
  });

  /// The provider page has not painted yet: the shared branded loader
  /// (the brand mark, breathing) over the blank frame — never a raw
  /// spinner, never a blank white page.
  final bool loading;

  final String url;
  final VoidCallback onClose;
  final Widget child;

  /// Fold_PayGateway: the app-native summary beside the provider page —
  /// «حسن جميل للسيارات · [purpose]», the amount, [itemLine]. Without an
  /// amount (or on a single pane) the page is the gateway alone.
  final double? amount;
  final String? purpose;
  final String? itemLine;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final host = Uri.tryParse(url)?.host.replaceFirst('www.', '') ?? '';
    final note = Padding(
      padding: EdgeInsets.fromLTRB(
        context.rs(24),
        context.rs(10),
        context.rs(24),
        context.rs(12),
      ),
      child: Text(
        t.gatewayNote,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: context.rf(TypeScale.small),
          height: 1.6,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
    final gateway = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: ReadableWidth.form),
        child: Stack(
          fit: StackFit.expand,
          children: [
            child,
            if (loading)
              ColoredBox(
                key: const ValueKey('pay-gateway-loader'),
                color: scheme.surface,
                child: BrandLoader(label: t.payGatewayTitle),
              ),
          ],
        ),
      ),
    );
    // In the window (iPad / Fold, pushPayGateway) the gateway stands alone.
    final split =
        amount != null &&
        isFoldOpen(context) &&
        ModalRoute.of(context) is! DialogRoute;
    return Material(
      // PayGateway board: the provider page sits on the grey page colour.
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        child: Column(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.surface,
                border: Border(
                  bottom: BorderSide(color: scheme.outlineVariant),
                ),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: context.rs(8),
                  vertical: context.rs(16),
                ),
                child: Row(
                  children: [
                    // Board: close on the start side, beside the title.
                    IconButton(
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).closeButtonTooltip,
                      onPressed: onClose,
                      icon: const Icon(Icons.close_rounded),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Semantics(
                            container: true,
                            header: true,
                            child: Text(
                              t.payGatewayTitle,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: context.rf(TypeScale.subtitle),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (host.isNotEmpty)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                    host,
                                    textDirection: TextDirection.ltr,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: context.rf(TypeScale.small),
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.lock_outline_rounded,
                                  size: 13,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
            ),
            if (split)
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.all(context.rs(20)),
                        children: [
                          _GatewaySummary(
                            amount: amount!,
                            purpose: purpose,
                            itemLine: itemLine,
                          ),
                          note,
                        ],
                      ),
                    ),
                    VerticalDivider(width: 1, color: scheme.outlineVariant),
                    Expanded(child: gateway),
                  ],
                ),
              )
            else ...[
              Expanded(child: gateway),
              note,
            ],
          ],
        ),
      ),
    );
  }
}

/// Fold_PayGateway: «حسن جميل للسيارات · عربون الحجز», «SAR 1,000.00» (the
/// provider's own amount format) and the car line.
final class _GatewaySummary extends StatelessWidget {
  const _GatewaySummary({
    required this.amount,
    this.purpose,
    this.itemLine,
  });

  final double amount;
  final String? purpose;
  final String? itemLine;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final head = [t.gatewayMerchant, ?purpose].join(' · ');
    final sar = formatSar(amount);
    return Container(
      padding: EdgeInsets.all(context.rs(18)),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: Corners.tile,
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(head,
              style: TextStyle(
                  fontSize: context.rf(TypeScale.small), color: scheme.onSurfaceVariant)),
          SizedBox(height: context.rs(18)),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(sar,
                textDirection: TextDirection.ltr,
                style: TextStyle(
                    fontSize: context.rf(30), fontWeight: FontWeight.w800)),
          ),
          if ((itemLine ?? '').isNotEmpty) ...[
            SizedBox(height: context.rs(18)),
            Text(itemLine!,
                style: TextStyle(
                    fontSize: context.rf(TypeScale.label), color: scheme.onSurfaceVariant)),
          ],
        ],
      ),
    );
  }
}

/// Opens a payment gateway page: a centred window (≤ 640) over the dimmed
/// page on a tablet or an open Fold, beside the rail (iPad_PayGateway,
/// Fold_PayGateway); full screen on a phone.
Future<T?> pushPayGateway<T>(BuildContext context, WidgetBuilder builder) {
  final size = MediaQuery.sizeOf(context);
  if (size.shortestSide >= 600 || isFoldOpen(context)) {
    // iPad_PayGateway: the scrim covers the whole window (rail included)
    // while the modal centres on the page beside the rail, not on the
    // window.
    var inset = const EdgeInsets.all(24);
    // The calling page's own Scaffold (not the tapped button).
    final box = (context.findAncestorStateOfType<ScaffoldState>()?.context ??
            context)
        .findRenderObject();
    if (box is RenderBox && box.hasSize) {
      final rect = box.localToGlobal(Offset.zero) & box.size;
      final left = rect.left.clamp(0.0, size.width);
      final right = (size.width - rect.right).clamp(0.0, size.width);
      if (size.width - left - right >= 524 + 48) {
        inset = EdgeInsets.fromLTRB(left + 24, 24, right + 24, 24);
      }
    }
    return showDialog<T>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        clipBehavior: Clip.antiAlias,
        insetPadding: inset,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: SizedBox(
          width: 524,
          height: (size.height * 0.86).clamp(420.0, 820.0),
          child: MediaQuery.removePadding(
            context: ctx,
            removeTop: true,
            removeBottom: true,
            child: builder(ctx),
          ),
        ),
      ),
    );
  }
  return Navigator.of(context, rootNavigator: true).push<T>(
    MaterialPageRoute(
      fullscreenDialog: true,
      // Book posture: the start pane only, never across the crease.
      builder: (ctx) => BookStartPane(child: builder(ctx)),
    ),
  );
}

/* ───────────────────────── SadadRef (board) ───────────────────────── */

/// SadadRef board: the SADAD bill number in a dialog — logo, title, what
/// the amount is for, the number with a copy button, three steps, «تم».
Future<void> showSadadRef(
  BuildContext context, {
  required String number,
  required String purpose,
  double? amount,
}) => showDialog<void>(
  context: context,
  builder: (_) =>
      SadadRefDialog(number: number, purpose: purpose, amount: amount),
);

final class SadadRefDialog extends StatelessWidget {
  const SadadRefDialog({
    super.key,
    required this.number,
    required this.purpose,
    this.amount,
  });

  final String number;

  /// What is being paid («المبلغ المتبقي لشراء سيارتك» / «عربون السيارة»).
  final String purpose;
  final double? amount;

  /// 1029447188 36 → «1029 4471 8836» (groups of four, LTR).
  static String grouped(String n) => groupCopyValue(n, CopyGrouping.fours);

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final small = TextStyle(
      fontSize: context.rf(TypeScale.label),
      height: 1.6,
      color: scheme.onSurfaceVariant,
    );
    return Dialog(
      backgroundColor: scheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      insetPadding: EdgeInsets.symmetric(horizontal: context.rs(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(context.rs(20)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: scheme.outlineVariant),
                    borderRadius: Corners.badge,
                  ),
                  child: const PayLogo(PayBrand.sadad),
                ),
              ),
              SizedBox(height: context.rs(12)),
              Semantics(
                container: true,
                header: true,
                child: Text(
                  t.pcSadadTitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.title),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              SizedBox(height: context.rs(4)),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 4,
                children: [
                  Text(amount == null ? purpose : '$purpose ·', style: small),
                  if (amount != null)
                    PriceText(
                      price: amount,
                      currency: t.currency,
                      contactForPrice: '',
                      fontSize: context.rf(TypeScale.label),
                      color: scheme.onSurfaceVariant,
                    ),
                ],
              ),
              SizedBox(height: context.rs(16)),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: context.rs(12),
                  vertical: context.rs(10),
                ),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: Corners.tile,
                ),
                // SadadRef board: the number in fours with its copy
                // button; the dark «تم نسخ الرقم» toast floats above the
                // dialog's scrim (a page snackbar would sit under it).
                child: CopyableValue(
                  label: t.cpySadadNo,
                  value: number,
                  showLabel: false,
                  grouping: CopyGrouping.fours,
                  textAlign: TextAlign.center,
                  copiedMessage: t.sadadCopied,
                  style: TextStyle(
                    fontSize: context.rf(26),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              SizedBox(height: context.rs(16)),
              for (final (i, s) in [
                t.sadadStep1,
                t.sadadStep2,
                t.sadadStep3,
              ].indexed)
                Padding(
                  padding: EdgeInsets.only(bottom: context.rs(6)),
                  child: Text('${i + 1}. $s', style: small),
                ),
              SizedBox(height: context.rs(12)),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: Text(t.commonDone),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/* ───────────────────────── BuyReserved (board) ───────────────────────── */

/// BuyReserved board: ink check, «حجزنا سيارتك», «دفعت عربون ﷼ X · رقم
/// الطلب …», the car, the four remaining steps, then «أكمل الشراء» and
/// «لاحقًا».
final class BuyReservedView extends StatelessWidget {
  const BuyReservedView({
    super.key,
    required this.carCard,
    required this.deposit,
    required this.onComplete,
    required this.onLater,
    this.orderNo,
  });

  final Widget carCard;
  final double deposit;
  final String? orderNo;
  final VoidCallback onComplete;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final muted = TextStyle(
      fontSize: context.rf(TypeScale.label),
      color: scheme.onSurfaceVariant,
      height: 1.5,
    );
    final steps = [
      (t.reservedStep1, t.reservedStep1Sub),
      (t.reservedStep2, t.reservedStep2Sub),
      (t.reservedStep3, t.reservedStep3Sub),
      (t.reservedStep4, t.reservedStep4Sub),
    ];
    final ref = (orderNo ?? '').trim();
    return Column(
      children: [
        Expanded(
          child: Align(
          alignment: Alignment.topCenter,
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                top: context.rs(44), bottom: context.rs(24)),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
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
                      child: Text(
                        t.reservedTitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.display),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    SizedBox(height: context.rs(4)),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 4,
                      children: [
                        Text(t.reservedPaid, style: muted),
                        PriceText(
                          price: deposit,
                          currency: t.currency,
                          contactForPrice: '',
                          fontSize: context.rf(TypeScale.label),
                          color: scheme.onSurfaceVariant,
                        ),
                        if (ref.isNotEmpty) ...[
                          Text('· ${t.reservedOrderNo}', style: muted),
                          CopyableValue(
                            label: t.cpyOrderNo,
                            value: ref,
                            showLabel: false,
                            style: muted.copyWith(fontWeight: FontWeight.w400),
                          ),
                        ],
                      ],
                    ),
                    // Board: 16pt between the blocks.
                    SizedBox(height: context.rs(16)),
                    carCard,
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        context.rs(20),
                        context.rs(16),
                        context.rs(20),
                        context.rs(16),
                      ),
                      child: Semantics(
                        container: true,
                        header: true,
                        child: Text(
                          t.reservedNext,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.title),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    Container(
                      margin: EdgeInsets.symmetric(horizontal: context.rs(16)),
                      // Board card: 16pt padding, 14pt between steps.
                      padding: EdgeInsets.symmetric(
                        horizontal: context.rs(16),
                        vertical: context.rs(9),
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: Corners.card,
                      ),
                      child: Column(
                        children: [
                          for (final (i, s) in steps.indexed)
                            Padding(
                              padding: EdgeInsets.symmetric(
                                vertical: context.rs(7),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Step number: the next one filled (shape +
                                  // colour), the rest outlined.
                                  Container(
                                    width: 26,
                                    height: 26,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: i == 0
                                          ? scheme.primary
                                          : Colors.transparent,
                                      border: Border.all(
                                        color: i == 0
                                            ? scheme.primary
                                            : scheme.onSurface,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Text(
                                      '${i + 1}',
                                      style: TextStyle(
                                        fontSize: context.rf(TypeScale.label),
                                        fontWeight: FontWeight.w700,
                                        color: i == 0
                                            ? scheme.onPrimary
                                            : scheme.onSurface,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: context.rs(12)),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          s.$1,
                                          style: TextStyle(
                                            fontSize: context.rf(TypeScale.label),
                                            height: 1.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        SizedBox(height: context.rs(2)),
                                        Text(
                                          s.$2,
                                          style: TextStyle(
                                            fontSize: context.rf(TypeScale.small),
                                            height: 1.5,
                                            color: scheme.onSurfaceVariant,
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
                    SizedBox(height: context.rs(16)),
                    Text(
                      t.reservedLaterNote,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        BuyBottomBar(
          children: [
            FilledButton(
              onPressed: onComplete,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              child: Text(t.cpcCompletePurchase),
            ),
            SizedBox(height: context.rs(10)),
            OutlinedButton(
              onPressed: onLater,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                backgroundColor: scheme.surface,
                foregroundColor: scheme.onSurface,
                textStyle: TextStyle(
                fontFamily: kAppFontFamily,
                  fontSize: context.rf(TypeScale.subtitle),
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: Text(t.reservedLater),
            ),
          ],
        ),
      ],
    );
  }
}

/// The boards' pinned bottom bar: white, hairline on top, stacked actions.
final class BuyBottomBar extends StatelessWidget {
  const BuyBottomBar({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Toasts float above the bar, its CTA visible (board PayFailed).
    return StickyFooterClearance(
      child: DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      // Board bottom bar: 12pt padding; the home-indicator inset comes from
      // the enclosing SafeArea (or MediaQuery padding when there is none).
      child: Padding(
          padding: EdgeInsets.fromLTRB(
              context.rs(16),
              context.rs(12),
              context.rs(16),
              context.rs(12) + MediaQuery.paddingOf(context).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}

/// «العربون اليوم ﷼ 1,000» — label on the start, bold amount on the end.
final class DepositTodayRow extends StatelessWidget {
  const DepositTodayRow({super.key, required this.amount});

  final double amount;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            t.pmDepositToday,
            style: TextStyle(
              fontSize: context.rf(TypeScale.label),
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        PriceText(
          price: amount,
          currency: t.currency,
          contactForPrice: '',
          fontSize: context.rf(18),
        ),
      ],
    );
  }
}

/* ───────────────────────── Buy-flow header ───────────────────────── */

/// The buy boards' header: round back button on the start side, centred
/// title, round «call us» button on the end side (the unified hotline).
final class BuyHeader extends StatelessWidget {
  const BuyHeader({super.key, required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  static const hotline = '920018996';

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
          context.rs(8), context.rs(6), context.rs(8), context.rs(6)),
      child: Row(children: [
        BuyRoundButton(
          icon: Icons.arrow_back_ios_new_rounded,
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onTap: onBack,
        ),
        Expanded(
          child: Semantics(
            container: true,
            header: true,
            child: Text(title,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: context.rf(TypeScale.title), fontWeight: FontWeight.w700)),
          ),
        ),
        BuyRoundButton(
          icon: Icons.phone_outlined,
          tooltip: t.buyCallDealer,
          onTap: () => callNumber(context, hotline),
        ),
      ]),
    );
  }
}

/// 44pt white circle with a soft shadow (board round buttons).
final class BuyRoundButton extends StatelessWidget {
  const BuyRoundButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        excludeSemantics: true,
        child: Material(
          color: scheme.surface,
          shape: const CircleBorder(),
          elevation: 2,
          shadowColor: AppPalette.of(context).shadow,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Icon(icon, size: IconSizes.m, color: scheme.onSurface),
            ),
          ),
        ),
      ),
    );
  }
}

/// «الخطوة 2 من 4: العقد» with four segment bars (done/current in ink).
final class BuyProgressCard extends StatelessWidget {
  const BuyProgressCard({
    super.key,
    required this.step,
    required this.names,
    this.plain = false,
  });

  /// Duo_Inner_BuyContract: the bars and caption sit on the page, no card.
  final bool plain;

  /// 0-based current step; `names.length` means all done.
  final int step;
  final List<String> names;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final n = names.length;
    final cur = step.clamp(0, n - 1);
    return Container(
      padding: plain
          ? EdgeInsets.symmetric(vertical: context.rs(4))
          : EdgeInsets.all(context.rs(16)),
      decoration: plain
          ? null
          : BoxDecoration(
              color: scheme.surface,
              borderRadius: Corners.card,
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            for (var i = 0; i < n; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: i <= step
                        ? scheme.onSurface
                        : scheme.onSurface.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
          ]),
          SizedBox(height: context.rs(10)),
          Text(t.cpcProgress(names[cur], cur + 1, n),
              style: TextStyle(
                  fontSize: context.rf(12.5),
                  color: scheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

/// Centred state (PurchaseSignIn / PurchaseNotFound boards): soft icon
/// circle, title, body, one full-width action.
final class BuyStateView extends StatelessWidget {
  const BuyStateView({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.actionLabel,
    required this.onAction,
    this.top = 150,
    this.centered = false,
  });

  /// iPad_/Fold_PurchaseSignIn: the block centred in its pane and a
  /// compact (content-sized, ≥190pt) button instead of a full-width one.
  final bool centered;

  final IconData icon;

  /// Space above the icon (PurchaseSignIn 150, PurchaseNotFound 137).
  final double top;
  final String title;
  final String body;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // PurchaseSignIn / PurchaseNotFound: ~150pt under the header.
    return Align(
      alignment: centered ? Alignment.center : Alignment.topCenter,
      child: SingleChildScrollView(
        padding: centered
            ? EdgeInsets.all(context.rs(24))
            : EdgeInsets.fromLTRB(context.rs(24), context.rs(top),
                context.rs(24), context.rs(80)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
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
                  // PurchaseNotFound: the lens with the × inside.
                  child: Center(
                      child: iconGlyph(icon,
                          size: 30, color: scheme.onSurface)),
                ),
              ),
              SizedBox(height: context.rs(18)),
              Semantics(
                container: true,
                header: true,
                child: Text(title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.title),
                        fontWeight: FontWeight.w700)),
              ),
              SizedBox(height: context.rs(8)),
              Text(body,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: context.rf(TypeScale.label),
                      height: 1.6,
                      color: scheme.onSurfaceVariant)),
              SizedBox(height: context.rs(20)),
              if (centered)
                Center(
                  child: FilledButton(
                    onPressed: onAction,
                    style: FilledButton.styleFrom(
                        minimumSize: const Size(190, 52),
                        padding: EdgeInsets.symmetric(
                            horizontal: context.rs(28))),
                    child: Text(actionLabel),
                  ),
                )
              else
                FilledButton(
                  onPressed: onAction,
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52)),
                  child: Text(actionLabel),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// «الأحد 25 أكتوبر، 11:00 ص» — names from the locale, digits Latin like
/// the rest of the app (BuyDone / BuyFinalPay / BuyDelivery boards).
String buyDateTimeLabel(DateTime d, String lang) {
  final day = formatDate(d, DatePatterns.weekday, lang);
  final month = formatDate(d, DatePatterns.month, lang);
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final mm = d.minute.toString().padLeft(2, '0');
  final ampm = lang == 'ar' ? (d.hour < 12 ? 'ص' : 'م') : (d.hour < 12 ? 'AM' : 'PM');
  return lang == 'ar'
      ? '$day ${d.day} $month، $h:$mm $ampm'
      : '$day ${d.day} $month, $h:$mm $ampm';
}

/// Board token line-strong (#7D8390 on light): unselected radios, checkbox
/// outlines and field borders — ≥3:1 non-text contrast.
Color buyLineStrong(ColorScheme scheme) =>
    scheme.onSurfaceVariant.withValues(alpha: 0.8);

/// The buy flow's 72×46 car thumbnail (BuyReserve, PayFailed,
/// BuyReserved…): the car photo, else — missing, failed or still on its
/// way — the sedan art on the grey tile, never an empty box.
final class BuyCarThumb extends StatelessWidget {
  const BuyCarThumb({super.key, required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: Corners.thumb,
      child: Container(
        width: 72,
        height: 46,
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: AppMedia(kind: MediaKind.carThumb, url: url, decodeWidth: 72),
      ),
    );
  }
}
