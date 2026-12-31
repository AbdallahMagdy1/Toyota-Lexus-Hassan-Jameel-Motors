import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/router/routes.dart';
import '../../../../core/config/feature_switches.dart';
import '../../../../core/di/injector.dart';
import '../../data/online_store_repository.dart';
import '../../../../core/theme/theme_factory.dart' show kAppFontFamily;
import '../../../../core/utils/responsive.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../core/design/tokens.dart';

/// Google Calendar "new event" template link for the delivery appointment
/// (no calendar package: the link opens the calendar app or browser).
Uri buyDoneCalendarUri({
  required String title,
  required DateTime start,
  String? location,
}) {
  String f(DateTime d) {
    final u = d.toUtc();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${u.year}${two(u.month)}${two(u.day)}T${two(u.hour)}${two(u.minute)}00Z';
  }

  return Uri.https('calendar.google.com', '/calendar/render', {
    'action': 'TEMPLATE',
    'text': title,
    'dates': '${f(start)}/${f(start.add(const Duration(hours: 1)))}',
    if ((location ?? '').isNotEmpty) 'location': location!,
  });
}

/// BuyDone «الفاتورة الضريبية (PDF)» (FeatureFlags.taxInvoicePdf): asks the
/// planned invoice endpoint for a short-lived PDF link and opens it. Null
/// (row hidden) while the flag is off or there is no sales order yet.
/// [load] is the test seam; the app uses [OnlineStoreRepository.taxInvoiceUrl].
VoidCallback? buyDoneInvoiceAction(
  BuildContext context,
  String? salesOrderGuid, {
  Future<Uri?> Function(String guid)? load,
  Future<bool> Function(Uri url)? open,
}) {
  final guid = (salesOrderGuid ?? '').trim();
  if (!FeatureSwitches.taxInvoicePdf || guid.isEmpty) return null;
  return () async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final url = await (load ?? sl<OnlineStoreRepository>().taxInvoiceUrl)(
      guid,
    );
    final ok = url != null &&
        await (open ??
            (u) => launchUrl(u, mode: LaunchMode.externalApplication))(url);
    if (!ok) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(t.buyDoneInvoiceNotReady)));
    }
  };
}

/// Maps search link for the delivery branch.
Uri buyDoneDirectionsUri(String query) =>
    Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': query});

/// BuyDone / PurchaseDone success actions: tax invoice (flagged), add the
/// delivery appointment to the calendar, directions to the branch, then
/// "View order" and "Go to home". Rows whose data is missing are hidden.
final class BuyDoneActions extends StatelessWidget {
  const BuyDoneActions({
    super.key,
    this.orderId,
    this.deliveryAt,
    this.branch,
    this.onInvoice,
    this.rowsOnly = false,
  });

  /// BuyDone page: the rows card only (the page pins the buttons).
  final bool rowsOnly;

  final String? orderId;
  final DateTime? deliveryAt;

  /// Branch / showroom name used for directions and the calendar location.
  final String? branch;

  /// Opens the tax invoice PDF (FeatureFlags.taxInvoicePdf).
  final VoidCallback? onInvoice;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final b = (branch ?? '').trim();
    final rows = <(IconData, String, VoidCallback)>[
      if (FeatureSwitches.taxInvoicePdf && onInvoice != null)
        (Icons.description_outlined, t.buyDoneInvoice, onInvoice!),
      if (deliveryAt != null)
        (
          Icons.calendar_today_outlined,
          t.buyDoneCalendar,
          () => launchUrl(
            buyDoneCalendarUri(
              title: t.buyDoneCalendarTitle,
              start: deliveryAt!,
              location: b,
            ),
            mode: LaunchMode.externalApplication,
          ),
        ),
      if (b.isNotEmpty)
        (
          Icons.directions_outlined,
          t.buyDoneDirections,
          () => launchUrl(
            buyDoneDirectionsUri(b),
            mode: LaunchMode.externalApplication,
          ),
        ),
    ];
    final id = (orderId ?? '').trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (rows.isNotEmpty) ...[
          SizedBox(height: context.rs(14)),
          Material(
            color: scheme.surfaceContainerLowest,
            borderRadius: Corners.tile,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: scheme.outlineVariant),
                  InkWell(
                    onTap: rows[i].$3,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 52),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: context.rs(16),
                          vertical: context.rs(12),
                        ),
                        child: Row(
                          children: [
                            Icon(rows[i].$1, size: 22, color: scheme.onSurface),
                            SizedBox(width: context.rs(12)),
                            Expanded(
                              child: Text(
                                rows[i].$2,
                                style: TextStyle(fontSize: context.rf(TypeScale.body)),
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
                ],
              ],
            ),
          ),
        ],
        if (!rowsOnly) ...[
          SizedBox(height: context.rs(16)),
          BuyDoneButtons(orderId: id),
        ],
      ],
    );
  }
}

/// «عرض الطلب» (primary) + «إلى الرئيسية» (outlined) — BuyDone board.
final class BuyDoneButtons extends StatelessWidget {
  const BuyDoneButtons({super.key, this.orderId});

  final String? orderId;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final id = (orderId ?? '').trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          onPressed: () => context.go(
            id.isEmpty
                ? Routes.tracking
                : '${Routes.tracking}?kind=order&ref=${Uri.encodeQueryComponent(id)}',
          ),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          child: Text(t.buyDoneViewOrder),
        ),
        SizedBox(height: context.rs(10)),
        OutlinedButton(
          onPressed: () => context.go(Routes.home),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            backgroundColor: scheme.surface,
            foregroundColor: scheme.onSurface,
            textStyle: TextStyle(
                fontFamily: kAppFontFamily,
                fontSize: context.rf(TypeScale.subtitle), fontWeight: FontWeight.w700),
          ),
          child: Text(t.buyDoneHome),
        ),
      ],
    );
  }
}
