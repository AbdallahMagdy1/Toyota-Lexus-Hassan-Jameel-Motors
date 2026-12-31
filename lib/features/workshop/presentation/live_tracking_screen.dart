import '../../vehicles/presentation/widgets/car_page.dart' show CarStageBox;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/theme/app_palette.dart' show MediaInk;
import '../../../core/config/feature_flags.dart';
import '../../../core/config/feature_switches.dart';
import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/theme/theme_factory.dart' show hairlineOf;
import '../../../shared/layout/fold_layout.dart';
import '../../../shared/layout/text_lines.dart' show ButtonText, EvenColumns, TextLines;
import '../../../shared/motion/live_dot.dart';
import '../../home/presentation/widgets/home_bits.dart' show formatPrice;
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/back_header.dart';
import '../../account/domain/account_models.dart';
import '../../account/domain/order_presentation.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../bloc/live_tracking_cubit.dart';
import '../bloc/workshop_decision_cubit.dart';
import '../data/live_tracking_repository.dart';
import '../data/workshop_decisions_repository.dart';
import '../domain/workshop_decision_models.dart';
import 'decision_sheet.dart';
import 'workshop_bits.dart';
import 'visit_facts_card.dart';
import 'work_order_pay_panel.dart';
import '../../../shared/widgets/chat_bubble_icon.dart';
import '../../../shared/widgets/copyable_value.dart';
import '../../../shared/contact/contact_links.dart';
import '../../../shared/widgets/app_media.dart';
import '../../../core/design/tokens.dart';
import '../../../shared/icons/hj_icons.dart';

part 'live_tracking_wide.dart';
part 'live_tracking_duo.dart';

/// تتبع السيارة — the dedicated live page for ONE car in the workshop
/// (board Tracking, and TrackApproved / TrackRejected after a decision).
/// Opened from the order card in «طلباتي» and the home work-order card.
final class LiveTrackingScreen extends StatelessWidget {
  const LiveTrackingScreen({
    super.key,
    required this.ref,
    this.openDecision = false,
  });

  /// go_router path; `ref` = work-order no. or job-order GUID.
  static const path = '${Routes.tracking}/:ref';

  static String location(String ref, {bool decide = false}) =>
      OrderRoutes.live(ref, decide: decide);

  final String ref;

  /// Open the decision sheet as soon as a pending item loads (switching
  /// cars from inside the sheet).
  final bool openDecision;

  @override
  Widget build(BuildContext context) {
    final user = sl<AuthBloc>().state.user;
    return BlocProvider(
      create: (_) => LiveTrackingCubit(
        source: LiveTrackingRepository(sl<ApiClient>()),
        ref: ref,
        custId: user?.custId ?? '',
        userId: user?.userId ?? 0,
        detailsEnabled: FeatureFlags.liveTrackingDetails,
      ),
      child: _LiveView(openDecision: openDecision),
    );
  }
}

final class _LiveView extends StatelessWidget {
  const _LiveView({required this.openDecision});

  final bool openDecision;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final live = context.watch<LiveTrackingCubit>().state;
    final cubit = context.read<LiveTrackingCubit>();
    final guid = live.order?.guid ?? '';

    final Widget body = switch (live.load) {
      LiveLoad.loading => SkeletonList(
        itemCount: 4,
        itemHeight: context.rs(96),
      ),
      LiveLoad.error => AppErrorState(
        title: t.trlLoadError,
        retryLabel: t.stateRetry,
        onRetry: cubit.load,
      ),
      LiveLoad.notFound => AppEmptyState(
        icon: HjGlyph.tool,
        title: t.trlNotFound,
        actionLabel: t.pfMyOrders,
        onAction: () => context.go(Routes.tracking),
      ),
      LiveLoad.ready when FeatureSwitches.workshopDecisions && guid.isNotEmpty =>
        BlocProvider(
          key: ValueKey('decisions-$guid'),
          create: (_) => WorkshopDecisionCubit(
            WorkshopDecisionsRepository(sl<ApiClient>()),
            guid,
          ),
          child: _WithDecisions(openDecision: openDecision),
        ),
      LiveLoad.ready => LiveTrackingBody(
        live: live,
        now: DateTime.now(),
        actions: _actions(context, live, null),
      ),
    };

    // A loaded page brings its own header (phone back bar, or the large
    // boards' title block).
    if (live.load == LiveLoad.ready) return body;
    return Column(
      children: [
        SafeArea(bottom: false, child: BackHeader(title: t.trlTitle)),
        Expanded(child: body),
      ],
    );
  }
}

/// Wires the decision cubit into the page: prompt, sheet, result states.
final class _WithDecisions extends StatefulWidget {
  const _WithDecisions({required this.openDecision});

  final bool openDecision;

  @override
  State<_WithDecisions> createState() => _WithDecisionsState();
}

final class _WithDecisionsState extends State<_WithDecisions> {
  bool _autoOpened = false;

  @override
  Widget build(BuildContext context) {
    final live = context.watch<LiveTrackingCubit>().state;
    final decision = context.watch<WorkshopDecisionCubit>().state;
    if (widget.openDecision &&
        !_autoOpened &&
        decision.pending != null &&
        decision.decided == null) {
      _autoOpened = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openSheet(context, live);
      });
    }
    return LiveTrackingBody(
      live: live,
      decision: decision,
      now: DateTime.now(),
      actions: _actions(context, live, () => _openSheet(context, live)),
    );
  }
}

Future<void> _openSheet(BuildContext context, LiveTrackingState live) async {
  final order = live.order;
  if (order == null) return;
  final lang = Localizations.localeOf(context).languageCode;
  final router = GoRouter.of(context);
  final details = live.details;
  String tabLabel(WorkOrder o) {
    final p = live.presentationOf(o);
    final car = p.car;
    final name = car?.model(lang).trim().isNotEmpty == true
        ? car!.model(lang)
        : (p.maskedPlate.isNotEmpty ? p.maskedPlate : (o.orderId ?? ''));
    final eta = o == order && details?.etaAt != null
        ? wsClock(details!.etaAt!, lang)
        : null;
    return eta == null ? name : '$name · $eta';
  }

  final others = live.orders.where((o) => (o.guid ?? '').isNotEmpty).toList();
  await showWorkshopDecisionSheet(
    context,
    cubit: context.read<WorkshopDecisionCubit>(),
    header: DecisionSheetHeader(
      orderNo: order.orderId ?? '',
      branch: details?.branch(lang) ?? '',
      stageIndex: order.stageIndex,
      advisorPhone: details?.advisor?.phone,
    ),
    tabs: [
      for (final o in others)
        DecisionCarTab(
          label: tabLabel(o),
          selected: o.guid == order.guid,
          onTap: () {
            Navigator.of(context, rootNavigator: true).maybePop();
            router.pushReplacement(
              LiveTrackingScreen.location(o.guid!, decide: true),
            );
          },
        ),
    ],
    onCall: (p) => callNumber(context, p),
  );
}

LiveTrackingActions _actions(
  BuildContext context,
  LiveTrackingState live,
  VoidCallback? onReview,
) {
  final order = live.order;
  return LiveTrackingActions(
    onReview: onReview,
    onUndo: () => context.read<WorkshopDecisionCubit>().undo(),
    // The job card by GUID, else the order's own payment link (a job
    // without a GUID used to leave «ادفع» disabled for good).
    onPay: order == null ? null : WorkOrderPayPanel.payInPlace(context, order),
    onCall: (p) => callNumber(context, p, whatsapp: p),
    // 966-normalised (wa.me/05… is «invalid number») and prefilled with
    // the job order and plate, so the advisor knows which car.
    onWhatsApp: (n) =>
        openWhatsApp(
      context,
      n,
      text: jobWhatsAppText(
        AppLocalizations.of(context),
        orderNo: live.order?.orderId,
        plate: live.order?.plateNo,
      ),
    ),
    onContact: () => context.push(Routes.contact),
    onApprove: onReview == null ? null : () => _decideInline(context, true),
    onReject: onReview == null ? null : () => _decideInline(context, false),
  );
}

/// Approve / decline from the large boards' card; failures surface as a
/// snackbar and the item stays pending.
Future<void> _decideInline(BuildContext context, bool approve) async {
  final cubit = context.read<WorkshopDecisionCubit>();
  final item = cubit.state.pending;
  if (item == null) return;
  final t = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final ok = await (approve ? cubit.approve(item) : cubit.reject(item));
  if (ok) return;
  messenger?.showSnackBar(SnackBar(
      content: Text(cubit.state.failure == DecisionFailure.conflict
          ? t.wsdConflict
          : t.wsdError)));
}

/// The page's callbacks, injectable for tests and the preview.
final class LiveTrackingActions {
  const LiveTrackingActions({
    this.onReview,
    this.onUndo,
    this.onPay,
    this.onCall,
    this.onWhatsApp,
    this.onContact,
    this.onApprove,
    this.onReject,
  });

  /// Large boards decide right on the card (no sheet).
  final VoidCallback? onApprove;
  final VoidCallback? onReject;
  final VoidCallback? onReview;
  final VoidCallback? onUndo;
  final VoidCallback? onPay;
  final ValueChanged<String>? onCall;
  final ValueChanged<String>? onWhatsApp;
  final VoidCallback? onContact;
}

/// Pure page body: the Tracking layout, or — right after a decision — the
/// TrackApproved / TrackRejected layout with the sticky pay bar.
final class LiveTrackingBody extends StatelessWidget {
  const LiveTrackingBody({
    super.key,
    required this.live,
    this.decision,
    required this.now,
    this.actions = const LiveTrackingActions(),
  });

  final LiveTrackingState live;
  final WorkshopDecisionState? decision;
  final DateTime now;
  final LiveTrackingActions actions;

  @override
  Widget build(BuildContext context) {
    final order = live.order;
    if (order == null) return const SizedBox.shrink();
    final decided = decision?.decided;
    final data = decision?.data;
    return LayoutBuilder(builder: (context, c) {
      // Large windows (iPad / open fold): the dashboard boards.
      if (wideLayoutAt(context, c.maxWidth) && decided == null) {
        return _WideLayout(
          live: live,
          order: order,
          decision: decision,
          now: now,
          actions: actions,
          mode: appLayoutOf(context) == AppLayout.fold
              ? _WideMode.fold
              : c.maxWidth >= 880
                  ? _WideMode.landscape
                  : _WideMode.portrait,
        );
      }
      return Column(children: [
        SafeArea(
            bottom: false,
            child: BackHeader(title: AppLocalizations.of(context).trlTitle)),
        Expanded(child: _phone(order, decided, data)),
      ]);
    });
  }

  Widget _phone(
      WorkOrder order, AdditionalItem? decided, WorkshopDecisions? data) {
    if (decided != null && data != null) {
      return _ResultLayout(
        live: live,
        order: order,
        item: decided,
        data: data,
        now: now,
        actions: actions,
      );
    }
    // Board AS_TrackReady: Ready To Release — the car waits at the branch.
    if (live.presentationOf(order).readyForPickup) {
      return _ReadyLayout(live: live, order: order, actions: actions);
    }
    return _TrackingLayout(
      live: live,
      order: order,
      decision: decision,
      now: now,
      actions: actions,
    );
  }
}

/// Board AS_TrackReady: the order's own car on the photo stage, «السيارة
/// جاهزة للاستلام» with the stage chip and bar, the amount and the job
/// order number, then pay now or at pickup — the shared [OrderActionPanel]
/// on the presenter's pay action. Only data the app has (no ready-since
/// time or branch hours).
final class _ReadyLayout extends StatelessWidget {
  const _ReadyLayout({
    required this.live,
    required this.order,
    required this.actions,
  });

  final LiveTrackingState live;
  final WorkOrder order;
  final LiveTrackingActions actions;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final scheme = Theme.of(context).colorScheme;
    final p = live.presentationOf(order);
    final due = p.amountDue;
    final orderNo = (order.orderId ?? '').trim();
    final branch = live.details?.branch(lang) ?? '';
    final count = live.details?.lineCount;
    final labels = p.trackLabels(t, StageVocabulary.boardShort);
    final line = [
      _carName(live, order, lang, t),
      if (branch.isNotEmpty) branch,
    ].join(' · ');
    return Column(
      children: [
        Expanded(
          child: ListView(
            key: const ValueKey('track-ready'),
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
            children: [
              WsCard(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: context.rs(150),
                      decoration: BoxDecoration(
                        borderRadius: Corners.tile,
                        gradient: photoStageGradient(context),
                      ),
                      child: CarStageBox(
                        top: context.rs(34),
                        shadow: (live.carOf(order)?.image ?? '')
                            .trim()
                            .isNotEmpty,
                        photo: AppMedia(
                          kind: MediaKind.carHero,
                          url: live.carOf(order)?.image,
                          decodeWidth: 360,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 10, 8, 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Semantics(
                                  header: true,
                                  child: WsText(
                                    t.woReadyForPickup,
                                    style: WsType.title(context),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 9, vertical: 3),
                                decoration: BoxDecoration(
                                  color: scheme.surfaceContainerHighest,
                                  borderRadius: Corners.pill,
                                ),
                                child: WsText(
                                  p.title(t, StageVocabulary.trackingShort),
                                  style: WsType.cap(context).copyWith(
                                    color: scheme.onSurface,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (line.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            WsText(line, style: WsType.label(context)),
                          ],
                          const SizedBox(height: 10),
                          StageSegments(
                              current: p.stageIndex, count: p.stageCount),
                          const SizedBox(height: 6),
                          // 2× text: a stage word too wide for its
                          // fifth stacks the labels instead of shrinking.
                          if (context.largeText)
                            // Large text: the current stage and «المرحلة
                            // n من N» at the start edge — no stacked list
                            // running under the pay bar.
                            WsText(
                              '${labels[p.stageIndex]} · '
                              '${t.foldStageOf(p.stageIndex + 1, labels.length)}',
                              style: WsType.cap(context).copyWith(
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurface,
                              ),
                            )
                          else
                          EvenColumns(
                            texts: labels,
                            style: WsType.cap(context)
                                .copyWith(fontWeight: FontWeight.w700),
                            children: [
                              for (var i = 0; i < labels.length; i++)
                                WsText(
                                    labels[i],
                                    textAlign: TextAlign.center,
                                    style: WsType.cap(context).copyWith(
                                      fontWeight: i == p.stageIndex
                                          ? FontWeight.w700
                                          : FontWeight.w400,
                                      color: i == p.stageIndex
                                          ? scheme.onSurface
                                          : null,
                                    ),
                                  ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              WsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (due != null)
                      Row(
                        children: [
                          Expanded(
                            child: WsText(
                              [
                                t.trlDueNow,
                                if (count != null && count > 0)
                                  t.trlItemsCount(count),
                                t.trlVatIncluded,
                              ].join(' · '),
                              style: WsType.label(context),
                            ),
                          ),
                          wsAmount(context, due, size: 15),
                        ],
                      ),
                    if (orderNo.isNotEmpty) ...[
                      if (due != null) const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: WsText(t.cpyJobCardNo,
                                style: WsType.label(context)),
                          ),
                          CopyableValue(
                            label: t.cpyJobCardNo,
                            value: orderNo,
                            showLabel: false,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (VisitFactsCard.hasAny(order)) ...[
                const SizedBox(height: 12),
                VisitFactsCard(order: order),
              ],
            ],
          ),
        ),
        // Pay now (the shared panel's pay action, Apple Pay wording on
        // Apple devices) or at pickup.
        if (OrderActionPanel.shows(p))
          DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surface,
              border: Border(top: BorderSide(color: scheme.outlineVariant)),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                  16, 12, 16, 12 + wsBottomInset(context)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (due != null) ...[
                    Row(
                      children: [
                        Expanded(
                          child: WsText(t.trlTotalVat,
                              style: WsType.label(context)),
                        ),
                        wsAmount(context, due, size: 17),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                  OrderActionPanel(
                    presentation: p,
                    onPay: actions.onPay,
                    style: OrderActionStyle.prominent,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

String _carName(
  LiveTrackingState live,
  WorkOrder o,
  String lang,
  AppLocalizations t,
) {
  final car = live.carOf(o);
  if (car != null) {
    // Nicknamed car: «نيمو · كامري 2024» (GarageCar.carLine).
    if (car.hasAlias) return car.carLine(lang);
    final name = [
      car.model(lang),
      car.year ?? '',
    ].where((s) => s.trim().isNotEmpty).join(' ');
    if (name.isNotEmpty) return name;
  }
  final d = o.description(lang);
  return d.isNotEmpty ? d : t.trlTitle;
}

String _updated(AppLocalizations t, DateTime? at, DateTime now) {
  if (at == null) return '';
  final mins = now.difference(at).inMinutes;
  return mins < 1 ? t.trlUpdatedNow : t.trlUpdatedMins(mins);
}

/// Name + live pill + "أمر عمل … · فرع … · آخر تحديث …" (+ bar and stage
/// line in the result states).
final class _CarHeaderCard extends StatelessWidget {
  const _CarHeaderCard({
    required this.live,
    required this.order,
    required this.now,
    this.withProgress = false,
  });

  final LiveTrackingState live;
  final WorkOrder order;
  final DateTime now;
  final bool withProgress;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final branch = live.details?.branch(lang) ?? '';
    final eta = live.details?.etaAt;
    // Phase and stage words: the shared presenter.
    final p = live.presentationOf(order);
    final stage = p.stageIndex;
    final orderNo = (order.orderId ?? '').trim();
    // Board AS_Track: «فرع الخبر · أمر العمل» over the copyable number.
    final caption = [
      if (branch.isNotEmpty) branch,
      if (orderNo.isNotEmpty) t.cpyJobCardNo,
      _updated(t, live.updatedAt, now),
    ].where((s) => s.isNotEmpty).join(' · ');
    final image = live.carOf(order)?.image;
    // Large text: «مباشر» moves into the text column so the name and the
    // order number get the row's width («582/13» broke at 2× on 320).
    final pillInColumn = MediaQuery.textScalerOf(context).scale(10) > 13;
    return WsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Board AS_Track: the car's photo (or the camera stand-in)
              // at the start of the header.
              ClipRRect(
                borderRadius: Corners.control,
                child: SizedBox(
                  width: context.rs(72),
                  height: context.rs(48),
                  child: AppMedia(
                    kind: MediaKind.carThumb,
                    url: image,
                    decodeWidth: 128,
                  ),
                ),
              ),
              SizedBox(width: context.rs(12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (pillInColumn) ...[
                      LivePill(label: t.trackLive),
                      const SizedBox(height: 4),
                    ],
                    WsText(
                      _carName(live, order, lang, t),
                      style: WsType.head(context),
                    ),
                    if (caption.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      WsText(caption, style: WsType.cap(context)),
                    ],
                    if (orderNo.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      CopyableValue(
                        label: t.cpyJobCardNo,
                        value: orderNo,
                        showLabel: false,
                      ),
                    ],
                  ],
                ),
              ),
              if (!pillInColumn) ...[
                const SizedBox(width: 8),
                LivePill(label: t.trackLive),
              ],
            ],
          ),
          if (withProgress) ...[
            const SizedBox(height: 12),
            StageSegments(current: stage),
            const SizedBox(height: 8),
            WsText(
              [
                p.phase is OrderUnknown
                    ? p.title(t, StageVocabulary.tracking)
                    : t.trlStageNow(p.title(t, StageVocabulary.tracking)),
                if (eta != null) t.trlReadyAt(wsClock(eta, lang)),
              ].join(' · '),
              style: WsType.cap(context),
            ),
          ],
        ],
      ),
    );
  }
}

final class _TrackingLayout extends StatelessWidget {
  const _TrackingLayout({
    required this.live,
    required this.order,
    required this.decision,
    required this.now,
    required this.actions,
  });

  final LiveTrackingState live;
  final WorkOrder order;
  final WorkshopDecisionState? decision;
  final DateTime now;
  final LiveTrackingActions actions;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final pending = decision?.pending;
    // Awaiting payment (SentForPayment): the shared pay block — status,
    // amount due and «ادفع الآن» — in place of the «so far» total.
    final p = live.presentationOf(order);
    final payNow = p.awaitingPayment && actions.onPay != null;
    final due = payNow ? null : p.amountDue;
    final count = live.details?.lineCount ?? decision?.data?.lineCount;
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 6, 16, 32 + wsBottomInset(context)),
      children: [
        _CarHeaderCard(live: live, order: order, now: now),
        const SizedBox(height: 12),
        _Timeline(live: live, order: order),
        if (pending != null) ...[
          const SizedBox(height: 12),
          _DecisionPrompt(item: pending, onReview: actions.onReview),
        ],
        if (payNow) ...[
          const SizedBox(height: 12),
          WsCard(
            child: OrderActionPanel(presentation: p, onPay: actions.onPay),
          ),
        ],
        if ((due ?? 0) > 0) ...[
          const SizedBox(height: 12),
          WsCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WsText(
                        t.trlDueSoFar,
                        style: WsType.body(context, bold: true),
                      ),
                      WsText(
                        [
                          if (count != null && count > 0)
                            t.trlItemsCount(count),
                          t.trlVatIncluded,
                        ].join(' · '),
                        style: WsType.cap(context),
                      ),
                      PaidSoFarText(order: order),
                    ],
                  ),
                ),
                wsAmount(context, due!, size: 17),
              ],
            ),
          ),
        ],
        if (VisitFactsCard.hasAny(order)) ...[
          const SizedBox(height: 12),
          VisitFactsCard(order: order),
        ],
        const SizedBox(height: 12),
        _AdvisorCard(live: live, actions: actions),
      ],
    );
  }
}

/// Five ERP stages on a vertical rail; a time shows only when the data has
/// one (received = dateIn, the rest from the flagged details payload).
final class _Timeline extends StatelessWidget {
  const _Timeline({required this.live, required this.order, this.wide = false});

  final LiveTrackingState live;
  final WorkOrder order;

  /// Large boards: short stage names, plain ready time, only the current
  /// stage in bold.
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final scheme = Theme.of(context).colorScheme;
    // Board AS_Track (phone too): the short stage names.
    // Board AS_Track (phone too): the short stage names.
    final p = live.presentationOf(order);
    final stages = p.trackLabels(t, StageVocabulary.trackingShort);
    final idx = p.stageIndex;
    final details = live.details;

    String timeOf(int i) {
      if (wide) return _stageTime(t, live, order, i, lang);
      if (i == idx) return t.trlNow;
      final at = details?.timeOf(i) ?? (i == 0 ? order.dateIn : null);
      if (i < idx) return at == null ? '' : wsClock(at, lang);
      if (i == 3 && details?.etaAt != null) {
        return t.trlExpected(wsClock(details!.etaAt!, lang));
      }
      return '';
    }

    return WsCard(
      // Large boards: the card closes right under the last stage.
      padding: wide ? const EdgeInsets.fromLTRB(16, 16, 16, 6) : null,
      child: Column(
        children: [
          for (var i = 0; i < stages.length; i++)
            Semantics(
              container: true,
              // Done stages say so (state is not colour-only).
              hint: i < idx ? t.wsdLineDone : null,
              child: IntrinsicHeight(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: 20,
                        child: Column(
                          children: [
                            _Bullet(
                              // Large boards: done stages are plain
                              // filled dots (phone: dots with a check).
                              check: !wide,
                              state: i < idx
                                  ? 0
                                  : i == idx
                                  ? 1
                                  : 2,
                            ),
                            if (i < stages.length - 1)
                              Expanded(
                                child: Container(
                                  width: 2,
                                  margin: const EdgeInsets.symmetric(
                                    vertical: 2,
                                  ),
                                  // Dark: the board's --line connector
                                  // (Dark_Tracking), not the card edge.
                                  color: i < idx
                                      ? scheme.onSurface
                                      : hairlineOf(scheme),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: WsText(
                                  stages[i],
                                  style: WsType.body(context, bold: wide ? i == idx : i <= idx)
                                      .copyWith(
                                        color: i <= idx
                                            ? null
                                            : scheme.onSurfaceVariant,
                                      ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: WsText(
                                  timeOf(i),
                                  style: WsType.cap(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Rail bullet: 0 done (ink + check), 1 now (brand ring), 2 to come.
final class _Bullet extends StatelessWidget {
  const _Bullet({required this.state, this.check = true});

  final int state;

  /// Whether a done stage carries the check mark (filled dot either way).
  final bool check;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 20,
      height: 20,
      margin: const EdgeInsets.only(top: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: state == 0 ? scheme.onSurface : scheme.surface,
        border: Border.all(
          width: 2,
          color: switch (state) {
            0 => scheme.onSurface,
            1 => scheme.primary,
            // Board `.vs .b`: a --line ring (dark: white 12 %).
            _ => hairlineOf(scheme),
          },
        ),
        boxShadow: state == 1
            ? [
                BoxShadow(
                  color: scheme.primary.withValues(alpha: .16),
                  spreadRadius: 4,
                ),
              ]
            : null,
      ),
      child: switch (state) {
        0 when check => Icon(
          Icons.check_rounded,
          size: 12,
          color: scheme.surface,
        ),
        1 => Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: scheme.primary,
          ),
        ),
        _ => null,
      },
    );
  }
}

/// «بانتظار قرارك» — entry to the decision sheet.
final class _DecisionPrompt extends StatelessWidget {
  const _DecisionPrompt({required this.item, required this.onReview});

  final AdditionalItem item;
  final VoidCallback? onReview;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final scheme = Theme.of(context).colorScheme;
    // Board Dark_Tracking draws this card without the brand ring.
    final dark = Theme.of(context).brightness == Brightness.dark;
    return WsCard(
      outline: dark ? null : scheme.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WsText(
            t.wsdAwaiting,
            style: WsType.cap(
              context,
            ).copyWith(color: brandInk(context), fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          WsText(
            t.wsdSuggested(item.proposal(lang)),
            style: WsType.body(context, bold: true),
          ),
          const SizedBox(height: 8),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              wsAmount(context, item.amount),
              if (item.keepsEta)
                WsText(' · ${t.wsdKeepsEta}', style: WsType.label(context)),
            ],
          ),
          const SizedBox(height: 8),
          WsButton(
            small: true,
            expand: false,
            onPressed: onReview,
            child: WsText(t.wsdReview),
          ),
        ],
      ),
    );
  }
}

/// Service advisor (flagged details) — or, until that ships, a plain
/// "contact the branch" row that opens the contact page.
final class _AdvisorCard extends StatelessWidget {
  const _AdvisorCard({required this.live, required this.actions});

  final LiveTrackingState live;
  final LiveTrackingActions actions;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final scheme = Theme.of(context).colorScheme;
    final a = live.details?.advisor;
    final name = a?.name(lang) ?? '';
    final known = a != null && name.isNotEmpty;
    final phone = a?.phone ?? '';
    final wa = a?.whatsapp ?? '';
    return WsCard(
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: scheme.surfaceContainerHighest,
            ),
            child: Icon(
              Icons.person_outline_rounded,
              size: 22,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WsText(
                  known ? t.trlAdvisorRole(name) : t.trlAdvisor,
                  style: WsType.body(context, bold: true),
                ),
                if (!known)
                  WsText(t.trlAdvisorContactBranch, style: WsType.cap(context))
                else if (a.replyMinutes != null)
                  WsText(
                    t.trlAdvisorReplies(a.replyMinutes!),
                    style: WsType.cap(context),
                  ),
              ],
            ),
          ),
          if (known && phone.isNotEmpty) ...[
            const SizedBox(width: 12),
            WsIconButton(
              icon: Icons.phone_outlined,
              tooltip: t.trlCallAdvisor,
              onPressed: actions.onCall == null
                  ? null
                  : () => actions.onCall!(phone),
            ),
          ],
          if (known && wa.isNotEmpty) ...[
            const SizedBox(width: 12),
            WsIconButton(
              icon: HjIcons.chat,
              tooltip: t.trlWhatsAdvisor,
              onPressed: actions.onWhatsApp == null
                  ? null
                  : () => actions.onWhatsApp!(wa),
            ),
          ],
          if (!known) ...[
            const SizedBox(width: 12),
            WsIconButton(
              icon: HjIcons.chat,
              tooltip: t.trlAdvisorContactBranch,
              onPressed: actions.onContact,
            ),
          ],
        ],
      ),
    );
  }
}

/// TrackApproved / TrackRejected.
final class _ResultLayout extends StatelessWidget {
  const _ResultLayout({
    required this.live,
    required this.order,
    required this.item,
    required this.data,
    required this.now,
    required this.actions,
  });

  final LiveTrackingState live;
  final WorkOrder order;
  final AdditionalItem item;
  final WorkshopDecisions data;
  final DateTime now;
  final LiveTrackingActions actions;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final scheme = Theme.of(context).colorScheme;
    final approved = item.decision == ItemDecision.approved;
    final eta = live.details?.etaAt;
    final due = data.amountDue ?? live.presentationOf(order).amountDue;

    final banner = approved
        ? WsCard(
            color: scheme.onSurface,
            child: Row(
              children: [
                Icon(Icons.check_rounded, size: IconSizes.l, color: scheme.surface),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WsText(
                        t.wsdApprovedTitle(item.shortName(lang)),
                        style: WsType.body(
                          context,
                          bold: true,
                        ).copyWith(color: scheme.surface),
                      ),
                      WsText(
                        eta == null
                            ? t.wsdApprovedBodyNoEta
                            : t.wsdApprovedBody(wsClock(eta, lang)),
                        style: TextStyle(
                          // Board 13px fits «…كما هو 4:30 م.» on one line;
                          // the app's shaping runs ~3% wider, so 12.6 keeps
                          // the board's two-line banner.
                          fontSize: context.rf(12.6),
                          height: 1.5,
                          color: scheme.surface.withValues(alpha: .85),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        : WsCard(
            outline: scheme.onSurfaceVariant,
            outlineWidth: 1,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WsText(
                        t.wsdRejectedTitle(item.shortName(lang)),
                        style: WsType.body(context, bold: true),
                      ),
                      WsText(t.wsdRejectedBody, style: WsType.cap(context)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                WsButton(
                  primary: false,
                  small: true,
                  expand: false,
                  onPressed: actions.onUndo,
                  child: WsText(t.wsdUndo),
                ),
              ],
            ),
          );

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
            children: [
              Semantics(liveRegion: true, child: banner),
              const SizedBox(height: 12),
              _CarHeaderCard(
                live: live,
                order: order,
                now: now,
                withProgress: true,
              ),
              const SizedBox(height: 12),
              OrderLinesCard(data: data, lang: lang),
            ],
          ),
        ),
        if ((due ?? 0) > 0)
          Container(
            padding: EdgeInsets.fromLTRB(16, 12, 16, wsBottomInset(context)),
            decoration: BoxDecoration(
              color: scheme.surface,
              border: Border(top: BorderSide(color: scheme.outlineVariant)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          WsText(t.wsdDueVat, style: WsType.label(context)),
                          WsText(t.wsdPayHint, style: WsType.cap(context)),
                        ],
                      ),
                    ),
                    wsAmount(context, due!, size: 22),
                  ],
                ),
                const SizedBox(height: 10),
                WsButton(
                  onPressed: actions.onPay,
                  child: wsLabelWithAmount(
                    context,
                    approved ? t.wsdReviewPay : t.wsdPay,
                    due,
                    size: context.rf(17),
                    color: scheme.onPrimary,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
