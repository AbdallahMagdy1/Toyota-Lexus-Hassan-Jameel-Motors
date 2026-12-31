import 'package:flutter/foundation.dart';

import '../remote_config/remote_flags.dart';

/// The feature flags as the app reads them at run time: the compile-time
/// `FeatureFlags` value combined with the control panel's override through
/// [RemoteFlags] (docs/REMOTE_CONFIG_SPEC.md §3.1). With no remote config
/// each getter is exactly its compile-time flag. Widget tests switch a
/// block on with the `…Override` fields and call [reset] in tearDown.
abstract final class FeatureSwitches {
  @visibleForTesting
  static bool? liveTrackingDetailsOverride;
  @visibleForTesting
  static bool? workshopDecisionsOverride;
  @visibleForTesting
  static bool? taxInvoicePdfOverride;
  @visibleForTesting
  static bool? partsPickupReadyTimeOverride;
  @visibleForTesting
  static bool? savedPaymentCardsOverride;
  @visibleForTesting
  static bool? custGroupShortLabelsOverride;
  @visibleForTesting
  static bool? partsPopularitySortOverride;
  @visibleForTesting
  static bool? complaintEscalationOverride;
  @visibleForTesting
  static bool? ordersBadgeOverride;
  @visibleForTesting
  static bool? partsMaintenanceKitOverride;
  @visibleForTesting
  static bool? offerPricesOverride;
  @visibleForTesting
  static bool? offerPartsKitOverride;
  @visibleForTesting
  static bool? guestDueServiceOverride;
  @visibleForTesting
  static bool? garageCarStatusOverride;
  @visibleForTesting
  static bool? offerRequestBranchOverride;
  @visibleForTesting
  static bool? storeCarBadgesOverride;
  @visibleForTesting
  static bool? homeLastInvoiceOverride;
  @visibleForTesting
  static bool? accountNewsTodayOverride;
  @visibleForTesting
  static bool? partsPickupEstimateOverride;
  @visibleForTesting
  static bool? partsCategoryCountsOverride;
  @visibleForTesting
  static bool? homeTileDetailsOverride;
  @visibleForTesting
  static bool? offerExtraCategoriesOverride;
  @visibleForTesting
  static bool? recallsOverride;

  static bool get liveTrackingDetails =>
      liveTrackingDetailsOverride ?? RemoteFlags.isOn(RemoteFeature.liveTrackingDetails);
  static bool get workshopDecisions =>
      workshopDecisionsOverride ?? RemoteFlags.isOn(RemoteFeature.workshopDecisions);
  static bool get taxInvoicePdf =>
      taxInvoicePdfOverride ?? RemoteFlags.isOn(RemoteFeature.taxInvoicePdf);
  static bool get partsPickupReadyTime =>
      partsPickupReadyTimeOverride ?? RemoteFlags.isOn(RemoteFeature.partsPickupReadyTime);
  static bool get savedPaymentCards =>
      savedPaymentCardsOverride ?? RemoteFlags.isOn(RemoteFeature.savedPaymentCards);
  static bool get custGroupShortLabels =>
      custGroupShortLabelsOverride ?? RemoteFlags.isOn(RemoteFeature.custGroupShortLabels);
  static bool get partsPopularitySort =>
      partsPopularitySortOverride ?? RemoteFlags.isOn(RemoteFeature.partsPopularitySort);
  static bool get complaintEscalation =>
      complaintEscalationOverride ?? RemoteFlags.isOn(RemoteFeature.complaintEscalation);
  static bool get ordersBadge =>
      ordersBadgeOverride ?? RemoteFlags.isOn(RemoteFeature.ordersBadge);
  static bool get partsMaintenanceKit =>
      partsMaintenanceKitOverride ?? RemoteFlags.isOn(RemoteFeature.partsMaintenanceKit);
  static bool get offerPrices =>
      offerPricesOverride ?? RemoteFlags.isOn(RemoteFeature.offerPrices);
  static bool get offerPartsKit =>
      offerPartsKitOverride ?? RemoteFlags.isOn(RemoteFeature.offerPartsKit);
  static bool get guestDueService =>
      guestDueServiceOverride ?? RemoteFlags.isOn(RemoteFeature.guestDueService);
  static bool get garageCarStatus =>
      garageCarStatusOverride ?? RemoteFlags.isOn(RemoteFeature.garageCarStatus);
  static bool get offerRequestBranch =>
      offerRequestBranchOverride ?? RemoteFlags.isOn(RemoteFeature.offerRequestBranch);
  static bool get storeCarBadges =>
      storeCarBadgesOverride ?? RemoteFlags.isOn(RemoteFeature.storeCarBadges);
  static bool get homeLastInvoice =>
      homeLastInvoiceOverride ?? RemoteFlags.isOn(RemoteFeature.homeLastInvoice);
  static bool get accountNewsToday =>
      accountNewsTodayOverride ?? RemoteFlags.isOn(RemoteFeature.accountNewsToday);
  static bool get partsPickupEstimate =>
      partsPickupEstimateOverride ?? RemoteFlags.isOn(RemoteFeature.partsPickupEstimate);
  static bool get partsCategoryCounts =>
      partsCategoryCountsOverride ?? RemoteFlags.isOn(RemoteFeature.partsCategoryCounts);
  static bool get homeTileDetails =>
      homeTileDetailsOverride ?? RemoteFlags.isOn(RemoteFeature.homeTileDetails);
  static bool get offerExtraCategories =>
      offerExtraCategoriesOverride ?? RemoteFlags.isOn(RemoteFeature.offerExtraCategories);
  static bool get recalls => recallsOverride ?? RemoteFlags.isOn(RemoteFeature.recalls);

  /// Back to the compile-time flags (tests: call in tearDown).
  @visibleForTesting
  static void reset() {
    liveTrackingDetailsOverride = null;
    workshopDecisionsOverride = null;
    taxInvoicePdfOverride = null;
    partsPickupReadyTimeOverride = null;
    savedPaymentCardsOverride = null;
    custGroupShortLabelsOverride = null;
    partsPopularitySortOverride = null;
    complaintEscalationOverride = null;
    ordersBadgeOverride = null;
    partsMaintenanceKitOverride = null;
    offerPricesOverride = null;
    offerPartsKitOverride = null;
    guestDueServiceOverride = null;
    garageCarStatusOverride = null;
    offerRequestBranchOverride = null;
    storeCarBadgesOverride = null;
    homeLastInvoiceOverride = null;
    accountNewsTodayOverride = null;
    partsPickupEstimateOverride = null;
    partsCategoryCountsOverride = null;
    homeTileDetailsOverride = null;
    offerExtraCategoriesOverride = null;
    recallsOverride = null;
  }
}
