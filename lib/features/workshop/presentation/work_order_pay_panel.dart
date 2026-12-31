import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/design/tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/copyable_value.dart';
import '../../../shared/widgets/price_text.dart';
import '../../account/domain/account_models.dart';
import '../../account/domain/order_presentation.dart';
import '../../jobcard/presentation/jobcard_pay_sheet.dart';
import '../../../core/theme/app_palette.dart';

/// Key of every order's «ادفع الآن» button (tests).
const kWorkOrderPayNowKey = ValueKey('wo-pay-now');

/// Same key, by its general name.
const kOrderPayNowKey = kWorkOrderPayNowKey;

/// Key of the panel's «عرض الفاتورة» link (tests).
const kWorkOrderInvoiceKey = ValueKey('wo-view-invoice');

/// Key of the «إرفاق المستندات» action (tests).
const kOrderUploadKey = ValueKey('order-upload');

/// Opens what pays through [target]: the job-card pay sheet by GUID, the
/// order's payment link, the live tracking page by work-order number, or —
/// for a Sadad bill — copies its number for the bank app.
void openPayTarget(BuildContext context, PayTarget target) {
  switch (target) {
    case JobCardPayTarget(:final guid):
      showJobCardPaySheet(context, guid: guid);
    case PaymentLinkTarget(:final url):
      launchUrl(url, mode: LaunchMode.externalApplication);
    case TrackingPayTarget(:final ref):
      context.push(OrderRoutes.live(ref));
    case SadadPayTarget(:final number):
      copyToClipboard(
        context,
        value: number,
        label: AppLocalizations.of(context).cpySadadNo,
      );
  }
}

/// How [OrderActionPanel] draws.
enum OrderActionStyle {
  /// The full block: «الفاتورة جاهزة للدفع», «المبلغ المستحق», the Sadad
  /// number, «ادفع الآن» and «عرض الفاتورة» (home cards, tracking).
  panel,

  /// One compact button (the «طلباتي» list cards, which show the amount
  /// and Sadad number on their own line).
  button,

  /// The large boards' black full-width button (Apple Pay wording on
  /// Apple devices) under their own «المستحق الآن» amount.
  prominent,
}

/// THE primary action of an order, from its [OrderPresentation] — every
/// layout renders this widget, so none can lose the pay (or upload) action
/// another layout has (test/parity). A track action is the card's own tap
/// and draws nothing here; no action draws nothing.
final class OrderActionPanel extends StatelessWidget {
  const OrderActionPanel({
    super.key,
    required this.presentation,
    this.onPay,
    this.style = OrderActionStyle.panel,
  });

  final OrderPresentation presentation;

  /// What «ادفع الآن» does instead of [openPayTarget] — the live tracking
  /// page passes its own pay action (it must not reopen itself).
  final VoidCallback? onPay;

  final OrderActionStyle style;

  /// Whether [p] has an action this widget draws.
  static bool shows(OrderPresentation? p) => switch (p?.primaryAction) {
    PayOrderAction() || UploadOrderAction() => true,
    _ => false,
  };

  @override
  Widget build(BuildContext context) {
    final p = presentation;
    return switch (p.primaryAction) {
      PayOrderAction(:final target) => _pay(
        p,
        onPay ?? () => openPayTarget(context, target),
        jobCard: target is JobCardPayTarget,
      ),
      // The live tracking page pays in place even when the only target is
      // its own order number.
      NoOrderAction() || TrackOrderAction()
          when onPay != null && p.awaitingPayment =>
        _pay(p, onPay!, jobCard: false),
      UploadOrderAction(:final route) => _UploadButton(
        onTap: () => context.push(route),
      ),
      TrackOrderAction() || NoOrderAction() => const SizedBox.shrink(),
    };
  }

  Widget _pay(OrderPresentation p, VoidCallback pay, {required bool jobCard}) =>
      switch (style) {
        OrderActionStyle.panel => _PayBlock(
          presentation: p,
          onPay: pay,
          invoice: jobCard,
        ),
        OrderActionStyle.button => _PayButton(onPay: pay, jobCard: jobCard),
        OrderActionStyle.prominent => _ProminentPayButton(
          onPay: pay,
          pickup: p.readyForPickup,
        ),
      };
}

/// The black pay button of the large tracking boards: Apple Pay on Apple
/// devices (theme platform = the device unless overridden — the job-card
/// sheet's MyFatoorah channel surfaces it there), «ادفع الآن» elsewhere.
final class _ProminentPayButton extends StatelessWidget {
  const _ProminentPayButton({required this.onPay, this.pickup = false});

  final VoidCallback onPay;

  /// Ready for pickup: the pay-at-pickup line under the button.
  final bool pickup;

  @override
  Widget build(BuildContext context) {
    final button = _button(context);
    if (!pickup) return button;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [button, const _PickupNote()],
    );
  }

  Widget _button(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return FilledButton(
      key: kWorkOrderPayNowKey,
      style: FilledButton.styleFrom(
        // The standard primary CTA (an ink fill turned into a white pill
        // in dark mode).
        minimumSize: const Size(double.infinity, 52),
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        shape: const RoundedRectangleBorder(borderRadius: Corners.control),
        textStyle: TextStyle(
          fontFamily: kAppFontFamily,
          fontSize: context.rf(TypeScale.subtitle),
          fontWeight: FontWeight.w700,
        ),
      ),
      onPressed: onPay,
      child: Text(
        Theme.of(context).platform == TargetPlatform.iOS
            ? t.trlPayApple
            : t.jdPayNow,
      ),
    );
  }
}

final class _PayBlock extends StatelessWidget {
  const _PayBlock({
    required this.presentation,
    required this.onPay,
    required this.invoice,
  });

  final OrderPresentation presentation;
  final VoidCallback onPay;

  /// «عرض الفاتورة»: the job card loads by GUID only.
  final bool invoice;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final due = presentation.amountDue;
    final sadad = presentation.sadadNumber;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Space.m),
        Semantics(
          container: true,
          liveRegion: true,
          child: Row(
            children: [
              // Visual comfort (one accent): the status line is ink; the
              // brand stays on «ادفع الآن» (boards *_AwaitPay).
              Icon(
                Icons.receipt_long_rounded,
                size: IconSizes.s,
                color: scheme.onSurface,
              ),
              const SizedBox(width: Space.s),
              Expanded(
                child: Text(
                  presentation.readyForPickup
                      ? t.woReadyForPickup
                      : t.wdReadyToPay,
                  style: TextStyle(
                    fontSize: TypeScale.label,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
        // Never invented: no amount in the payload → no number.
        if (due != null) ...[
          const SizedBox(height: Space.s),
          MergeSemantics(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    t.woAmountDue,
                    style: TextStyle(
                      fontSize: TypeScale.label,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                PriceText(
                  price: due,
                  currency: '',
                  contactForPrice: '',
                  fontSize: TypeScale.subtitle,
                  color: scheme.onSurface,
                ),
              ],
            ),
          ),
        ],
        if (sadad.isNotEmpty)
          CopyableValue(
            label: t.cpySadadNo,
            value: sadad,
            showLabel: false,
            leading: '${t.acSadad}:',
            style: TextStyle(
              fontSize: TypeScale.caption,
              fontWeight: FontWeight.w400,
              color: scheme.onSurfaceVariant,
            ),
          ),
        const SizedBox(height: Space.m),
        FilledButton(
          key: kWorkOrderPayNowKey,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(ControlHeights.buttonSmall + 4),
            shape: const RoundedRectangleBorder(borderRadius: Corners.control),
            textStyle: const TextStyle(
              fontFamily: kAppFontFamily,
              fontSize: TypeScale.bodyLarge,
              fontWeight: FontWeight.w700,
            ),
          ),
          onPressed: onPay,
          child: Text(t.jdPayNow),
        ),
        if (presentation.readyForPickup) const _PickupNote(),
        if (invoice)
          TextButton(
            key: kWorkOrderInvoiceKey,
            style: TextButton.styleFrom(
              minimumSize: const Size.fromHeight(TapTarget.min),
              foregroundColor: AppPalette.of(context).link,
              textStyle: const TextStyle(
                fontFamily: kAppFontFamily,
                fontSize: TypeScale.body,
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: onPay,
            child: Text(t.notifActionViewInvoice),
          ),
      ],
    );
  }
}

/// «ادفع الآن واستلمها مباشرة، أو ادفع عند الاستلام.» — a ready car can
/// also be paid at the branch on pickup (board AS_TrackReady).
final class _PickupNote extends StatelessWidget {
  const _PickupNote();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Space.s),
      child: Text(
        t.woPayAtPickup,
        key: const ValueKey('order-pay-at-pickup'),
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: TypeScale.small,
          height: 1.5,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

final class _PayButton extends StatelessWidget {
  const _PayButton({required this.onPay, required this.jobCard});

  final VoidCallback onPay;
  final bool jobCard;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      // The list cards' 10 pt gap above their action.
      padding: const EdgeInsets.only(top: 10),
      child: FilledButton.icon(
        key: kWorkOrderPayNowKey,
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(42),
          shape: const RoundedRectangleBorder(borderRadius: Corners.control),
          textStyle: const TextStyle(
            fontFamily: kAppFontFamily,
            fontSize: TypeScale.small,
            fontWeight: FontWeight.w700,
          ),
        ),
        onPressed: onPay,
        icon: Icon(
          jobCard ? Icons.payments_rounded : Icons.payments_outlined,
          size: IconSizes.s,
        ),
        label: Text(t.jdPayNow),
      ),
    );
  }
}

final class _UploadButton extends StatelessWidget {
  const _UploadButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      // The list cards' 10 pt gap above their action.
      padding: const EdgeInsets.only(top: 10),
      child: FilledButton.icon(
        key: kOrderUploadKey,
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(42),
          shape: const RoundedRectangleBorder(borderRadius: Corners.control),
          textStyle: const TextStyle(
            fontFamily: kAppFontFamily,
            fontSize: TypeScale.small,
            fontWeight: FontWeight.w700,
          ),
        ),
        onPressed: onTap,
        icon: const Icon(Icons.upload_file_rounded, size: IconSizes.s),
        label: Text(t.opUploadDocs),
      ),
    );
  }
}

/// [OrderActionPanel] for a work order — every home layout and the Orders
/// list show it while the order awaits payment (the ERP's SentForPayment).
/// Both buttons open the job-card pay sheet, which loads by the job card
/// GUID only; without a GUID «ادفع الآن» falls back to the order's own
/// payment link, else the live tracking page by the work order number.
final class WorkOrderPayPanel extends StatelessWidget {
  const WorkOrderPayPanel({super.key, required this.order, this.onPay});

  final WorkOrder order;

  /// See [OrderActionPanel.onPay].
  final VoidCallback? onPay;

  /// Whether [order] gets the panel at all.
  static bool shows(WorkOrder? order) =>
      order != null &&
      OrderPresenter.workOrder(order).primaryAction is PayOrderAction;

  /// What pays [order] where the customer already is: the job card by
  /// GUID, else its payment link. Null when only its tracking page is left
  /// (the caller IS that page).
  static VoidCallback? payInPlace(BuildContext context, WorkOrder order) {
    final target = OrderPresenter.workOrder(order).payTarget;
    if (target == null || target is TrackingPayTarget) return null;
    return () => openPayTarget(context, target);
  }

  /// Opens what pays [order].
  static void open(BuildContext context, WorkOrder order) {
    final target = OrderPresenter.workOrder(order).payTarget;
    if (target != null) openPayTarget(context, target);
  }

  @override
  Widget build(BuildContext context) => OrderActionPanel(
    presentation: OrderPresenter.workOrder(order),
    onPay: onPay,
  );
}

/// [OrderActionPanel] on its own surface card — for layouts whose order has
/// no stage card to carry it (Duo inner / tabletop).
final class WorkOrderPayCard extends StatelessWidget {
  const WorkOrderPayCard({super.key, required this.presentation});

  final OrderPresentation presentation;

  @override
  Widget build(BuildContext context) {
    if (!OrderActionPanel.shows(presentation)) return const SizedBox.shrink();
    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: Corners.card,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          Space.l,
          Space.xs,
          Space.l,
          Space.m,
        ),
        child: OrderActionPanel(presentation: presentation),
      ),
    );
  }
}
