part of 'live_tracking_screen.dart';

/// Duo_Half_Tabletop_Tracking, below the crease: what the customer acts on
/// for the car in the workshop — the pending decision (a wide row), the
/// amount due with the pay button, and the advisor. Each card hides when
/// its data is absent; when the job can't be loaded the [fallback] (the
/// Home tabletop actions) shows instead. The live status itself is above
/// the crease (the shell's TabletopGlance).
final class TabletopTrackingActions extends StatelessWidget {
  const TabletopTrackingActions({
    super.key,
    required this.order,
    required this.fallback,
  });

  final WorkOrder order;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    final ref = (order.guid ?? '').isNotEmpty
        ? order.guid!
        : (order.orderId ?? '');
    if (ref.isEmpty) return fallback;
    final user = sl<AuthBloc>().state.user;
    return BlocProvider(
      key: ValueKey('tabletop-$ref'),
      create: (_) => LiveTrackingCubit(
        source: LiveTrackingRepository(sl<ApiClient>()),
        ref: ref,
        custId: user?.custId ?? '',
        userId: user?.userId ?? 0,
        detailsEnabled: FeatureFlags.liveTrackingDetails,
      ),
      child: _TabletopTrackingView(fallback: fallback),
    );
  }
}

final class _TabletopTrackingView extends StatelessWidget {
  const _TabletopTrackingView({required this.fallback});

  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    final live = context.watch<LiveTrackingCubit>().state;
    final guid = live.order?.guid ?? '';
    return switch (live.load) {
      LiveLoad.loading => const SizedBox.shrink(),
      LiveLoad.error || LiveLoad.notFound => fallback,
      LiveLoad.ready when live.order == null => fallback,
      LiveLoad.ready when FeatureSwitches.workshopDecisions && guid.isNotEmpty =>
        BlocProvider(
          key: ValueKey('tabletop-decisions-$guid'),
          create: (_) => WorkshopDecisionCubit(
            WorkshopDecisionsRepository(sl<ApiClient>()),
            guid,
          ),
          child: Builder(
            builder: (context) {
              final decision = context.watch<WorkshopDecisionCubit>().state;
              return TabletopTrackingCards(
                live: live,
                decision: decision,
                actions: _actions(
                  context,
                  live,
                  () => _openSheet(context, live),
                ),
              );
            },
          ),
        ),
      LiveLoad.ready => TabletopTrackingCards(
        live: live,
        actions: _actions(context, live, null),
      ),
    };
  }
}

/// The pure lower-half cards (injectable for tests and the preview).
final class TabletopTrackingCards extends StatelessWidget {
  const TabletopTrackingCards({
    super.key,
    required this.live,
    this.decision,
    this.actions = const LiveTrackingActions(),
  });

  final LiveTrackingState live;
  final WorkshopDecisionState? decision;
  final LiveTrackingActions actions;

  @override
  Widget build(BuildContext context) {
    final order = live.order;
    if (order == null) return const SizedBox.shrink();
    final pending = decision?.decided == null ? decision?.pending : null;
    final due = _due(live, order) != null;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        if (pending != null) ...[
          _TabletopDecisionRow(
            item: pending,
            busy: decision!.submitting,
            actions: actions,
          ),
          const SizedBox(height: 12),
        ],
        // Large text (L_Duo_Land_Orders): the advisor over the amount due,
        // side by side each card was one word per line.
        if (context.largeText) ...[
          _AdvisorWide(live: live, actions: actions),
          if (due) ...[
            const SizedBox(height: 12),
            _DueCard(
              live: live,
              order: order,
              decision: decision,
              actions: actions,
            ),
          ],
        ] else
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Board order (RTL): the advisor at the start, the amount
              // due beyond it.
              Expanded(
                child: _AdvisorWide(live: live, actions: actions),
              ),
              if (due) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: _DueCard(
                    live: live,
                    order: order,
                    decision: decision,
                    actions: actions,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// The pending item as one wide row: «بانتظار موافقتك», the item and its
/// price, the note; decline + review-and-approve at the end.
final class _TabletopDecisionRow extends StatelessWidget {
  const _TabletopDecisionRow({
    required this.item,
    required this.busy,
    required this.actions,
  });

  final AdditionalItem item;
  final bool busy;
  final LiveTrackingActions actions;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final note = item.note(lang);
    return WsCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WsText(
                  t.wsdAwaitingApproval,
                  style: WsType.cap(context).copyWith(
                    color: brandInk(context),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  children: [
                    WsText(item.name(lang), style: WsType.head(context)),
                    wsAmount(context, item.amount, size: 17),
                  ],
                ),
                if (note.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  WsText(note, style: WsType.cap(context)),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          WsButton(
            primary: false,
            small: true,
            onPressed: busy ? null : actions.onReject,
            child: WsText(t.wsdRejectShort),
          ),
          const SizedBox(width: 8),
          WsButton(
            small: true,
            onPressed: busy ? null : (actions.onReview ?? actions.onApprove),
            child: WsText(t.wsdReviewApprove),
          ),
        ],
      ),
    );
  }
}
