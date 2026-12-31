import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../telemetry/marketing_events.dart';
import 'analytics.dart';

/// The sales-funnel events (backlog r31 #17 / #22) in one place, so every
/// call site sends the same names and the same non-personal props. All go
/// through [Analytics.track] (FeatureFlags.analytics, consent, PII scrub).
abstract final class FunnelEvents {
  /// The screen a funnel step started from («/models», «/home», «/offers»
  /// …): the matched route path only, never its query (which may carry a
  /// reference number). «other» outside the router (tests, dialogs).
  static String sourceOf(BuildContext context) {
    try {
      final path = GoRouter.maybeOf(context)
          ?.routerDelegate
          .currentConfiguration
          .uri
          .path;
      if (path == null || path.isEmpty) return 'other';
      // «/tracking/ABC123» → «/tracking»: a sub-path may be a reference.
      final first = path.split('/').where((s) => s.isNotEmpty).firstOrNull;
      return first == null ? 'other' : '/$first';
    } catch (_) {
      return 'other';
    }
  }

  /// A car / model page opened ([kind]: model | online).
  static void carView(
    BuildContext context, {
    required String kind,
    String? slug,
    String? model,
    String? year,
  }) =>
      Analytics.track('car_view', {
        'kind': kind,
        'slug': slug,
        'model': model,
        'year': year,
        'source': sourceOf(context),
      });

  /// The trim comparison opened.
  static void carCompare({required String kind, required int trims}) =>
      Analytics.track('car_compare', {'kind': kind, 'trims': trims});

  /// A share sheet opened for a page ([target]: the link's first path
  /// segment — vehicles, online, offers, news …).
  static void share(String url) {
    final uri = Uri.tryParse(url.trim());
    final seg = uri == null || !uri.hasScheme
        ? null
        : uri.pathSegments
        .where((s) => s.isNotEmpty)
        .firstOrNull;
    Analytics.track('share', {'target': seg ?? 'text'});
  }

  /// The car deposit was paid (the gateway came back successful): the
  /// marketing `purchase`. [orderId] is the order reference, never a
  /// person's number.
  static void depositPaid({
    required double value,
    String? orderId,
    String? model,
    String? year,
  }) =>
      Analytics.track('reserve_submit', {
        'kind': 'deposit_paid',
        'result': 'ok',
        'value': value,
        'currency': MarketingEvents.currency,
        'order_id': orderId,
        'model': model,
        'year': year,
      });

  /// A finance application was sent ([source]: finance page / offer).
  static void financeApplySubmit({
    required bool ok,
    String? source,
    String? bank,
    String? model,
  }) =>
      Analytics.track('finance_apply_submit', {
        'result': ok ? 'ok' : 'failed',
        'source': source,
        'bank': bank,
        'model': model,
      });

  /// An offer's detail opened ([id]: the offer id, [type]: its type).
  static void offerView({required int id, String? type}) =>
      Analytics.track('offer_view', {'offer_id': '$id', 'type': type});

  /// An offer request was sent ([kind]: reserve / contact / finance).
  static void offerRequest({
    required int id,
    required String kind,
    required bool ok,
    String? type,
  }) =>
      Analytics.track('offer_request', {
        'offer_id': '$id',
        'kind': kind,
        'type': type,
        'result': ok ? 'ok' : 'failed',
      });

  /// A part was added to the parts cart.
  static void addToCart({String? partNo, double? price, int qty = 1}) =>
      Analytics.track('add_to_cart', {
        'part_no': partNo,
        'qty': qty,
        'value': price == null ? null : price * qty,
        'currency': MarketingEvents.currency,
      });

  /// A parts order was paid ([value]: the total incl. VAT).
  static void partsPurchase({
    required double value,
    required int items,
    String? orderId,
  }) =>
      Analytics.track('parts_purchase', {
        'result': 'ok',
        'value': value,
        'currency': MarketingEvents.currency,
        'items': items,
        'order_id': orderId,
      });

  /// A settled search ([area]: parts / store). The term is sanitised
  /// first ([MarketingEvents.sanitizeSearchTerm]); an empty one is not
  /// sent.
  static void search({required String area, required String term, int? results}) {
    final t = MarketingEvents.sanitizeSearchTerm(term);
    if (t.isEmpty) return;
    Analytics.track('search', {'area': area, 'term': t, 'results': results});
  }
}
