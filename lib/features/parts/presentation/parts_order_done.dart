import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/motion/check_draw.dart';
import '../../../shared/payments/pay_widgets.dart';
import '../../../shared/widgets/copyable_value.dart';
import '../../../core/design/tokens.dart';

/// One ordered line on the PurchaseDone summary («فلتر زيت أصلي × 2»).
typedef PartsDoneLine = ({String name, int qty});

/// PurchaseDone board: the parts order is paid. Ink check, «أكّدنا طلبك»,
/// what was paid and how, the order card (number · items · pickup branch ·
/// ready time), the alert note and the pinned «تابع الطلب» /
/// «متابعة التسوق». Rows whose data is missing are hidden, never faked.
final class PartsOrderDoneView extends StatelessWidget {
  const PartsOrderDoneView({
    super.key,
    this.orderId,
    this.lines = const [],
    this.branch,
    this.readyAt,
    this.paid = 0,
    this.method,
    this.invoiceEmailed = false,
  });

  final String? orderId;
  final List<PartsDoneLine> lines;

  /// Pickup branch label («فرع الخبر · طريق الملك فهد»).
  final String? branch;

  /// Ready-for-pickup time, already formatted; the backend does not send one
  /// yet, so the row stays hidden until it does.
  final String? readyAt;

  /// Amount paid; 0 hides the «دفعت …» line.
  final double paid;

  /// Payment method name («Apple Pay»).
  final String? method;

  /// The account has an e-mail, so the invoice line mentions it.
  final bool invoiceEmailed;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final id = (orderId ?? '').trim();
    final b = (branch ?? '').trim();
    final ready = (readyAt ?? '').trim();
    final m = (method ?? '').trim();
    final items = lines
        .where((l) => l.name.trim().isNotEmpty)
        .map((l) => '${l.name.trim()} × ${l.qty}')
        .join('، ');

    // [copy] names an identifier (the order number): the shared copy
    // button, kept out of the row's merged semantics so it stays a button.
    Widget row(String label, String value, {bool ltr = false, String? copy}) =>
        ConstrainedBox(
          // Board `.li`: 52px rows, 16px side padding.
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.rs(16),
              vertical: context.rs(6),
            ),
            child: copy != null
                ? Row(
                    children: [
                      Text(label, style: TextStyle(fontSize: context.rf(TypeScale.bodyLarge))),
                      SizedBox(width: context.rs(12)),
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: CopyableValue(
                            label: copy,
                            value: value,
                            showLabel: false,
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.label),
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : MergeSemantics(
              child: Row(
                children: [
                  Text(label, style: TextStyle(fontSize: context.rf(TypeScale.bodyLarge))),
                  SizedBox(width: context.rs(12)),
                  Expanded(
                    // The value hugs the row's end edge; an LTR value (the
                    // order number) keeps its own reading order there.
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Text(
                        value,
                        textAlign: TextAlign.end,
                        textDirection: ltr ? TextDirection.ltr : null,
                        style: TextStyle(fontSize: context.rf(TypeScale.label)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

    final rows = <Widget>[
      if (id.isNotEmpty && id != 'null') row(t.pcOrderNo, id, copy: t.cpyOrderNo),
      if (items.isNotEmpty) row(t.pcOrder, items),
      if (b.isNotEmpty) row(t.pdPickup, b),
      if (ready.isNotEmpty) row(t.pdReadyAt, ready),
    ];

    final muted = TextStyle(
      fontSize: context.rf(TypeScale.label),
      height: 1.5,
      color: scheme.onSurfaceVariant,
    );

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              context.rs(16),
              context.rs(64) + MediaQuery.paddingOf(context).top,
              context.rs(16),
              context.rs(24),
            ),
            child: Center(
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
                        child: CheckDraw(
                          size: 56,
                          color: scheme.surface,
                          fill: scheme.onSurface,
                        ),
                      ),
                    ),
                    SizedBox(height: context.rs(16)),
                    Semantics(
                      container: true,
                      header: true,
                      liveRegion: true,
                      child: Text(
                        t.pdTitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.display),
                          height: 1.35,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (paid > 0 && m.isNotEmpty) ...[
                      SizedBox(height: context.rs(6)),
                      Text.rich(
                        payMessageWithAmount(
                          (a) => invoiceEmailed
                              ? t.pdPaidViaEmail(a, m)
                              : t.pdPaidVia(a, m),
                          paid,
                          fontSize: context.rf(TypeScale.label),
                          color: scheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                        style: muted,
                      ),
                    ],
                    if (rows.isNotEmpty) ...[
                      SizedBox(height: context.rs(16)),
                      Container(
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: scheme.surface,
                          borderRadius: Corners.card,
                        ),
                        child: Column(
                          children: [
                            for (var k = 0; k < rows.length; k++) ...[
                              if (k > 0)
                                Divider(
                                  height: 1,
                                  color: scheme.outlineVariant,
                                ),
                              rows[k],
                            ],
                          ],
                        ),
                      ),
                    ],
                    SizedBox(height: context.rs(16)),
                    Text(
                      t.pdNotify,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        height: 1.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surface,
            border: Border(top: BorderSide(color: scheme.outlineVariant)),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              context.rs(16),
              context.rs(12),
              context.rs(16),
              context.rs(12) + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton(
                  // Owner decision: a placed order lands on Orders (طلباتي).
                  onPressed: () => context.go(Routes.tracking),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  child: Text(t.pdTrack),
                ),
                SizedBox(height: context.rs(8)),
                OutlinedButton(
                  onPressed: () => context.go(Routes.store),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    backgroundColor: scheme.surface,
                    foregroundColor: scheme.onSurface,
                    textStyle: TextStyle(
                      fontFamily: kAppFontFamily,
                      fontSize: context.rf(TypeScale.title),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: Text(t.pcContinue),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
