import 'package:flutter/foundation.dart';

import '../config/feature_flags.dart';

/// Every feature the control panel can switch (docs/REMOTE_CONFIG_SPEC.md
/// §3.1, §13.2): its key in `flags`, its compile-time value and whether the
/// panel may turn it ON. Any feature can always be turned OFF (kill switch).
///
/// [remoteOn] is true only for features that are complete in this build and
/// degrade to "hidden" when their data is absent. To allow one more: set it
/// here (app release) and `RemoteOnAllowed = 1` in `dbo.App_RC_Flags`.
enum RemoteFeature {
  // ── Built, flagged off; the panel may turn them on ──
  accountNewsToday(
    'accountNewsToday',
    FeatureFlags.accountNewsToday,
    remoteOn: true,
  ),
  offerPrices('offerPrices', FeatureFlags.offerPrices, remoteOn: true),
  garageCarStatus(
    'garageCarStatus',
    FeatureFlags.garageCarStatus,
    remoteOn: true,
  ),
  storeCarBadges('storeCarBadges', FeatureFlags.storeCarBadges, remoteOn: true),
  homeLastInvoice(
    'homeLastInvoice',
    FeatureFlags.homeLastInvoice,
    remoteOn: true,
  ),
  partsCategoryCounts(
    'partsCategoryCounts',
    FeatureFlags.partsCategoryCounts,
    remoteOn: true,
  ),
  homeTileDetails(
    'homeTileDetails',
    FeatureFlags.homeTileDetails,
    remoteOn: true,
  ),
  offerExtraCategories(
    'offerExtraCategories',
    FeatureFlags.offerExtraCategories,
    remoteOn: true,
  ),
  custGroupShortLabels(
    'custGroupShortLabels',
    FeatureFlags.custGroupShortLabels,
    remoteOn: true,
  ),
  complaintEscalation(
    'complaintEscalation',
    FeatureFlags.complaintEscalation,
    remoteOn: true,
  ),
  ordersBadge('ordersBadge', FeatureFlags.ordersBadge, remoteOn: true),
  partsPickupReadyTime(
    'partsPickupReadyTime',
    FeatureFlags.partsPickupReadyTime,
    remoteOn: true,
  ),
  liveTrackingDetails(
    'liveTrackingDetails',
    FeatureFlags.liveTrackingDetails,
    remoteOn: true,
  ),
  // The website endpoint is already live; the panel switches it on once it
  // accepts `source=app` (MARKETING_TRACKING.md §5).
  marketingTracking(
    'marketingTracking',
    FeatureFlags.marketingTracking,
    remoteOn: true,
  ),

  // ── Built, flagged off; need a new endpoint / payload first (kill only) ──
  workshopDecisions('workshopDecisions', FeatureFlags.workshopDecisions),
  taxInvoicePdf('taxInvoicePdf', FeatureFlags.taxInvoicePdf),
  savedPaymentCards('savedPaymentCards', FeatureFlags.savedPaymentCards),
  partsPopularitySort('partsPopularitySort', FeatureFlags.partsPopularitySort),
  partsMaintenanceKit('partsMaintenanceKit', FeatureFlags.partsMaintenanceKit),
  offerPartsKit('offerPartsKit', FeatureFlags.offerPartsKit),
  guestDueService('guestDueService', FeatureFlags.guestDueService),
  offerRequestBranch('offerRequestBranch', FeatureFlags.offerRequestBranch),
  partsPickupEstimate('partsPickupEstimate', FeatureFlags.partsPickupEstimate),
  recalls('recalls', FeatureFlags.recalls),

  // ── Shipped features (on in the build): kill switch only ──
  analytics('analytics', FeatureFlags.analytics),
  onlineStore('onlineStore', true, routes: ['/online-store']),
  usedCars('usedCars', true, routes: ['/used-cars']),
  parts('parts', true, routes: ['/parts', '/parts/cart', '/parts/checkout']),
  finance('finance', true, routes: ['/finance']),
  protection('protection', true, routes: ['/protection']),
  maintenanceBooking(
    'maintenanceBooking',
    true,
    routes: ['/maintenance', '/maintenance/packages'],
  ),
  offers('offers', true, routes: ['/offers']),
  coupons('coupons', true, routes: ['/coupons']),
  news('news', true, routes: ['/news']),
  carCart('carCart', true, routes: ['/cart']);

  const RemoteFeature(
    this.key,
    this.compiled, {
    this.remoteOn = false,
    this.routes = const [],
  });

  /// The key in the config's `flags` object.
  final String key;

  /// The build's own value (FeatureFlags, or `true` for a shipped feature).
  final bool compiled;

  /// Whether the panel may turn this feature ON.
  final bool remoteOn;

  /// App routes owned by this feature: OFF sends them to the
  /// «غير متاحة مؤقتًا» page.
  final List<String> routes;

  static RemoteFeature? byKey(String key) {
    for (final f in values) {
      if (f.key == key) return f;
    }
    return null;
  }
}

/// THE runtime read for remotely controllable features: the compile-time
/// value combined with the panel's override (§3.1). With no config (404,
/// offline, first launch) every answer is the compile-time value, so release
/// behaviour is unchanged.
abstract final class RemoteFlags {
  static Map<String, bool> _overrides = const {};

  /// Fires when the overrides change (the router re-checks killed routes).
  static final ValueNotifier<int> revision = ValueNotifier(0);

  /// Applied by RemoteConfigCubit whenever the effective config changes.
  static void apply(Map<String, bool> flags) {
    if (mapEquals(flags, _overrides)) return;
    _overrides = Map.unmodifiable(flags);
    revision.value++;
  }

  static bool isOn(RemoteFeature f) => resolve(f, _overrides[f.key]);

  /// The rule table of §3.1, as a pure function.
  static bool resolve(RemoteFeature f, bool? remote) {
    if (remote == false) return false; // kill switch: always allowed
    if (remote == true) return f.compiled || f.remoteOn;
    return f.compiled;
  }

  /// The switched-off feature that owns [location], or null.
  static RemoteFeature? killedRouteOwner(String location) {
    final path = Uri.tryParse(location)?.path ?? location;
    for (final f in RemoteFeature.values) {
      if (f.routes.isEmpty || isOn(f)) continue;
      for (final r in f.routes) {
        if (path == r || path.startsWith('$r/')) return f;
      }
    }
    return null;
  }

  @visibleForTesting
  static void reset() => apply(const {});
}
