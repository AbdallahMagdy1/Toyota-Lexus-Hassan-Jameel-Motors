import '../../../l10n/app_localizations.dart';
import 'order_status.dart';

/// The word sets the surfaces title a stage with. Each surface keeps the
/// copy its board specifies (the phone home's «قيد الإصلاح», the Duo stage
/// card's «قيد العمل», the widget's «جاهزة للتسليم»…), but the WORD is
/// always picked from the order's [OrderPhase] by [orderStageTitle] — no
/// surface maps an index or a status to a label itself.
enum StageVocabulary {
  /// Phone home live card / «طلباتي» work-order row (hmStageNow*).
  headline,

  /// Duo / Fold / tabletop stage cards (acStage*).
  board,

  /// The iPad strip's five short columns («الدفع»).
  boardShort,

  /// Home-screen widgets and the Live Activity (wdStage*).
  widget,

  /// The live tracking page header («… الآن», trlStage*).
  tracking,

  /// The live tracking timeline's short names.
  trackingShort,

  /// «طلباتي» service-journey cards (trkStage*).
  journey,

  /// The finance tracker's stepper (finStage*).
  finance,

  /// «طلباتي» finance rows («لدى البنك»).
  financeRow,
}

/// The title of [phase] in [v]. Exhaustive over the sealed phases: a new
/// phase does not compile until every vocabulary words it.
String orderStageTitle(
  AppLocalizations t,
  OrderPhase phase,
  StageVocabulary v,
) {
  final String? word = switch (phase) {
    OrderReceived(booked: final booked) => switch (v) {
      StageVocabulary.headline => t.hmStageNow0,
      StageVocabulary.board || StageVocabulary.boardShort => t.acStageReceived,
      StageVocabulary.widget => t.wdStageReceived,
      StageVocabulary.tracking => t.trlStageReceived,
      StageVocabulary.trackingShort => t.trlStageReceivedShort,
      StageVocabulary.journey => booked ? t.trkStageBooked : t.trkStageReceived,
      StageVocabulary.finance ||
      StageVocabulary.financeRow => t.finStageReceived,
    },
    OrderInProgress(step: final step) => switch (step) {
      OrderWorkStep.qualityCheck => switch (v) {
        StageVocabulary.headline => t.hmStageNow2,
        StageVocabulary.board || StageVocabulary.boardShort => t.acStageQuality,
        StageVocabulary.widget => t.wdStageQualityCheck,
        StageVocabulary.tracking ||
        StageVocabulary.trackingShort => t.trlStageFinalCheck,
        StageVocabulary.journey => t.trkStageQuality,
        StageVocabulary.finance || StageVocabulary.financeRow => null,
      },
      OrderWorkStep.agreement when v == StageVocabulary.journey =>
        t.trkStageAgreement,
      OrderWorkStep.contacting
          when v == StageVocabulary.finance ||
              v == StageVocabulary.financeRow =>
        t.finStageContacting,
      OrderWorkStep.atBank when v == StageVocabulary.finance =>
        t.finStageSentToBank,
      OrderWorkStep.atBank when v == StageVocabulary.financeRow =>
        t.ordFinAtBank,
      _ => switch (v) {
        StageVocabulary.headline => t.hmStageNow1,
        StageVocabulary.board ||
        StageVocabulary.boardShort => t.acStageInProgress,
        StageVocabulary.widget => t.wdStageInProgress,
        StageVocabulary.tracking ||
        StageVocabulary.trackingShort => t.trlStageInProgress,
        StageVocabulary.journey => t.trkStageInProgress,
        StageVocabulary.finance || StageVocabulary.financeRow => null,
      },
    },
    OrderReady() => switch (v) {
      StageVocabulary.headline => t.hmStageNow3,
      StageVocabulary.board || StageVocabulary.boardShort => t.acStageReady,
      StageVocabulary.widget => t.wdStageReady,
      StageVocabulary.tracking => t.trlStageReady,
      StageVocabulary.trackingShort => t.trlStageReadyShort,
      StageVocabulary.journey => t.trkStageReady,
      StageVocabulary.finance ||
      StageVocabulary.financeRow => t.finStageApproved,
    },
    // Never «التسليم»: the car is not handed over until the bill is paid.
    OrderAwaitingPayment() => switch (v) {
      StageVocabulary.headline => t.hmStageNow4,
      StageVocabulary.boardShort ||
      StageVocabulary.trackingShort => t.acStagePaymentShort,
      StageVocabulary.widget => t.wdStagePayment,
      StageVocabulary.tracking => t.trlStagePayPickup,
      _ => t.acStagePayment,
    },
    OrderAwaitingDocuments() => switch (v) {
      StageVocabulary.finance || StageVocabulary.financeRow => t.frWaitingDoc,
      _ => t.opPhaseAwaitingDocs,
    },
    OrderCompleted() => switch (v) {
      StageVocabulary.journey => t.trkStageDelivered,
      _ => t.opPhaseCompleted,
    },
    OrderCancelled() => switch (v) {
      StageVocabulary.finance ||
      StageVocabulary.financeRow => t.finStageRejected,
      _ => t.trkCanceled,
    },
    OrderUnknown() => null,
  };
  return word ?? t.woStageProcessing;
}

/// The labels under a stage bar: [track]'s phases in [v].
List<String> orderTrackLabels(
  AppLocalizations t,
  List<OrderPhase> track,
  StageVocabulary v,
) => [for (final p in track) orderStageTitle(t, p, v)];
