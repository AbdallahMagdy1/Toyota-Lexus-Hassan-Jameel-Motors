part of 'live_tracking_screen.dart';

/// Which large-window board the page follows.
enum _WideMode { landscape, portrait, fold }

/// iPad / foldable layout (boards iPad_Tracking, iPad_Portrait_Tracking,
/// Fold_Tracking): the dark live hero + timeline + work-order lines beside
/// an «اليوم» column (decision, advisor, amount due).
final class _WideLayout extends StatelessWidget {
  const _WideLayout({
    required this.live,
    required this.order,
    required this.decision,
    required this.now,
    required this.actions,
    required this.mode,
  });

  final LiveTrackingState live;
  final WorkOrder order;
  final WorkshopDecisionState? decision;
  final DateTime now;
  final LiveTrackingActions actions;
  final _WideMode mode;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final car = _carName(live, order, lang, t);
    // No garage car / description for the order: the fallback is the page
    // title itself, so leave it out of the subtitle (never «تتبع السيارة ·
    // تتبع السيارة»).
    final knownCar = car != t.trlTitle;
    final plate = live.presentationOf(order).plate(lang);
    final branch = live.details?.branch(lang) ?? '';
    final orderNo = order.orderId ?? '';

    final header = _WideHeader(
      padding: mode == _WideMode.landscape
          ? const EdgeInsetsDirectional.only(top: 20)
          : const EdgeInsetsDirectional.fromSTEB(24, 20, 24, 0),
      title: t.trlTitle,
      subtitle: switch (mode) {
        _WideMode.landscape => [
          if (knownCar) car,
          if (plate.isNotEmpty) '\u2066$plate\u2069',
        ].join(' · '),
        _WideMode.portrait => [
          if (orderNo.isNotEmpty) t.trlOrderNo(orderNo),
          if (knownCar) car,
        ].join(' · '),
        _WideMode.fold => '',
      },
    );
    final todayCaption = switch (mode) {
      _WideMode.portrait => branch,
      _ => [
        if (orderNo.isNotEmpty) t.trlWorkOrderNo(orderNo),
        if (branch.isNotEmpty) branch,
      ].join(' · '),
    };

    final hero = _Hero(
      live: live,
      order: order,
      car: car,
      // iPad_Portrait_Tracking (side-rail redesign): the full-width hero
      // carries the horizontal stages too.
      stepper: mode != _WideMode.fold,
      // Car stage height per board (hero 360 / 500 / 250 px tall).
      carHeight: switch (mode) {
        _WideMode.landscape => 137,
        _WideMode.portrait => 275,
        _WideMode.fold => 89,
      },
      // iPad_Portrait_Tracking: a ~310px sedan centred in the 275px stage
      // (filling the height made it ~510px wide).
      carWidth: mode == _WideMode.portrait ? 320 : null,
    );
    final timeline = _Timeline(live: live, order: order, wide: true);
    final lines = decision?.data;
    final today = <Widget>[
      _TodayHeader(caption: todayCaption),
      if (decision?.pending != null)
        _InlineDecision(
          item: decision!.pending!,
          busy: decision!.submitting,
          actions: actions,
        ),
      if (mode == _WideMode.fold && lines != null && lines.lines.isNotEmpty)
        _LinesCard(data: lines, withTitle: false),
      _AdvisorWide(live: live, actions: actions),
      if (mode != _WideMode.fold)
        _DueCard(
          live: live,
          order: order,
          decision: decision,
          actions: actions,
        ),
    ];

    if (mode == _WideMode.fold) {
      // Two equal panes at the hinge: live status in the start pane, the
      // day's actions (and the pay bar) in the end pane.
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(
              children: [
                SafeArea(bottom: false, child: header),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      16,
                      20,
                      24 + MediaQuery.paddingOf(context).bottom,
                    ),
                    children: [
                      hero,
                      const SizedBox(height: 16),
                      timeline,
                      if (VisitFactsCard.hasAny(order)) ...[
                        const SizedBox(height: 16),
                        VisitFactsCard(order: order),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Fold_Tracking: two equal panes, no hinge line drawn.
          Expanded(
            child: Column(
              children: [
                Expanded(
                  child: SafeArea(
                    bottom: false,
                    child: ListView(
                      // «اليوم» lines up with the start pane's title.
                  padding: const EdgeInsets.fromLTRB(20, 30, 20, 24),
                      // Board Fold_Tracking spacing: 36 under «اليوم», 16
                      // between decision and lines, 20 above the advisor.
                      children: [
                        for (final (i, w) in today.indexed) ...[
                          if (i > 0)
                            SizedBox(
                              height: i == 1 ? 23 : (i == today.length - 1 ? 20 : 16),
                            ),
                          w,
                        ],
                      ],
                    ),
                  ),
                ),
                _DueBar(live: live, order: order, actions: actions),
              ],
            ),
          ),
        ],
      );
    }

    final landscape = mode == _WideMode.landscape;
    final main = <Widget>[
      // Portrait: the hero spans the page above both columns.
      if (landscape) hero,
      if (lines != null && lines.lines.isNotEmpty)
        _LinesCard(
          data: lines,
          withTitle: true,
          pendingCount: true,
          titleOutside: !landscape,
        ),
      // Portrait: the amount due sits under the lines, «اليوم» keeps the
      // decision and the advisor.
      if (!landscape)
        _DueCard(
          live: live,
          order: order,
          decision: decision,
          actions: actions,
        ),
      if (VisitFactsCard.hasAny(order)) VisitFactsCard(order: order),
    ];
    if (!landscape) today.removeLast();
    final todayWidth = landscape ? 320.0 : 280.0;
    // Landscape: the page title heads the main column and «اليوم» heads
    // its own column beside it. Portrait: the title spans the page, the
    // cards of both columns start on one line under «اليوم».
    // At large text two columns leave each card one word per line
    // (Duo_Land_Orders): the «اليوم» column goes under the main one.
    final Widget row = context.largeText
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (landscape) ...[header, const SizedBox(height: 12)],
              ..._gap(main, 16),
              const SizedBox(height: 16),
              ..._gap(today, 14),
            ],
          )
        : Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (landscape) ...[header, const SizedBox(height: 12)],
              ..._gap(main, 16),
            ],
          ),
        ),
        const SizedBox(width: 16),
        SizedBox(
          width: todayWidth,
          child: Column(
            children: [
              if (landscape) const SizedBox(height: 32),
              ..._gap(today, 14),
            ],
          ),
        ),
      ],
    );
    final pad = landscape ? 16.0 : 24.0;
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            0, 0, 0, 24 + MediaQuery.paddingOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!landscape) ...[
              header,
              Padding(
                padding: EdgeInsets.fromLTRB(pad, 16, pad, 20),
                child: hero,
              ),
            ],
            Padding(
              padding: EdgeInsets.fromLTRB(pad, 0, pad, 0),
              child: row,
            ),
          ],
        ),
      ),
    );
  }
}

List<Widget> _gap(List<Widget> items, double gap) => [
  for (final (i, w) in items.indexed) ...[if (i > 0) SizedBox(height: gap), w],
];

/// Back button + large page title (+ caption) at the start.
final class _WideHeader extends StatelessWidget {
  const _WideHeader({
    required this.title,
    required this.subtitle,
    this.padding = const EdgeInsetsDirectional.fromSTEB(16, 20, 16, 0),
  });

  final EdgeInsetsGeometry padding;

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Tooltip(
            message: MaterialLocalizations.of(context).backButtonTooltip,
            child: Material(
              color: scheme.surface,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => appBack(context),
                child: const SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  container: true,
                  child: WsText(
                    title,
                    style: TextStyle(
                      fontSize: context.rf(24),
                      height: 1.25,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (subtitle.isNotEmpty)
                  WsText(subtitle, style: WsType.cap(context)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The dark live card: «{car} الآن في» · stage · ready time · car · steps.
final class _Hero extends StatelessWidget {
  const _Hero({
    required this.live,
    required this.order,
    required this.car,
    required this.stepper,
    this.carHeight = 110,
    this.carWidth,
  });

  final LiveTrackingState live;
  final WorkOrder order;
  final String car;
  final bool stepper;
  final double carHeight;

  /// Caps the car art's width inside the stage (null: as wide as fits).
  final double? carWidth;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final scheme = Theme.of(context).colorScheme;
    // Phase and stage words: the shared presenter.
    final p = live.presentationOf(order);
    final idx = p.stageIndex;
    final eta = live.details?.etaAt;
    const white = MediaInk.onMedia;
    final dim = white.withValues(alpha: .72);
    final big = TextStyle(
      // Fold pane is narrow: the board steps the hero type down.
      // Fold_Tracking: 24 keeps the stage and the time apart in the pane.
      fontSize: context.rf(carHeight < 100 ? 24 : 30),
      height: 1.3,
      fontWeight: FontWeight.w700,
      color: white,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(26, 24, 26, 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const RadialGradient(
          center: Alignment(0, -.2),
          radius: 1.1,
          colors: [MediaInk.heroTop, MediaInk.stage],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: WsText(
                  // Ready To Release (AS_TrackReady): the car's name over
                  // «السيارة جاهزة للاستلام».
                  p.readyForPickup && car != t.trlTitle
                      ? car
                      // Unknown car: «سيارتك الآن في», not «تتبع السيارة
                      // الآن في».
                      : car == t.trlTitle
                      ? t.hmYourCarNowIn
                      : t.trlNowIn(car),
                  style: TextStyle(fontSize: context.rf(TypeScale.label), color: dim),
                ),
              ),
              if (eta != null)
                WsText(
                  orderStageTitle(
                    t,
                    const OrderReady(),
                    StageVocabulary.trackingShort,
                  ),
                  style: TextStyle(fontSize: context.rf(TypeScale.label), color: dim),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: WsText(
                  p.readyForPickup
                      ? t.woReadyForPickup
                      : p.title(t, StageVocabulary.tracking),
                  style: big,
                ),
              ),
              // Board: the stage at the start, the time at the far end.
              if (eta != null) ...[
                const SizedBox(width: 16),
                WsText(wsClock(eta, lang), style: big),
              ],
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: carHeight,
            // Boards iPad_/Fold_Tracking: the white sedan art when the
            // car has no photo (never an empty stage).
            // The one car stage (CAR_CARD_SPEC): 8:3, centred, shadowed.
            child: Center(
              child: SizedBox(
                width: carWidth ?? double.infinity,
                child: CarStageBox(
                  shadow: (live.carOf(order)?.image ?? '').trim().isNotEmpty,
                  photo: AppMedia(
                    kind: MediaKind.carHeroDark,
                    url: live.carOf(order)?.image,
                    decodeWidth: 260,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (stepper)
            _HeroStepper(live: live, order: order)
          else
            Row(
              children: [
                LiveDot(size: 8, color: scheme.primary),
                const SizedBox(width: 8),
                // Flexible: at large text the stage line wraps instead of
                // overflowing the hero (Fold_Job at 2×).
                Flexible(
                  child: WsText(
                    t.trlLiveStage(idx + 1, p.stageCount),
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.label),
                      fontWeight: FontWeight.w700,
                      color: white,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Short stage names of the large boards.
// SentForPayment: the car is not handed over yet — «الدفع», never
// «التسليم» (owner report: the invoice was waiting): the short names
// come from the presenter (StageVocabulary.trackingShort).
List<String> _shortStages(AppLocalizations t) =>
    orderTrackLabels(t, kWorkOrderTrack, StageVocabulary.trackingShort);

/// Stage time: the real one when known, «الآن» on the current stage, the
/// ETA on «جاهزة».
String _stageTime(
  AppLocalizations t,
  LiveTrackingState live,
  WorkOrder o,
  int i,
  String lang,
) {
  final idx = o.stageIndex;
  if (i == idx) return t.trlNow;
  final at = live.details?.timeOf(i) ?? (i == 0 ? o.dateIn : null);
  if (i < idx) return at == null ? '' : wsClock(at, lang);
  if (i == 3 && live.details?.etaAt != null) {
    return wsClock(live.details!.etaAt!, lang);
  }
  return '';
}

/// Horizontal steps inside the hero (iPad landscape).
final class _HeroStepper extends StatelessWidget {
  const _HeroStepper({required this.live, required this.order});

  final LiveTrackingState live;
  final WorkOrder order;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final scheme = Theme.of(context).colorScheme;
    final stages = _shortStages(t);
    final idx = order.stageIndex.clamp(0, stages.length - 1);
    const white = MediaInk.onMedia;
    final dim = white.withValues(alpha: .45);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < stages.length; i++)
          Expanded(
            child: Semantics(
              container: true,
              hint: i < idx ? t.wsdLineDone : null,
              child: Column(
                children: [
                  SizedBox(
                    height: 20,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                height: 2,
                                color: i == 0
                                    ? Colors.transparent
                                    : (i <= idx ? white : dim),
                              ),
                            ),
                            Expanded(
                              child: Container(
                                height: 2,
                                color: i == stages.length - 1
                                    ? Colors.transparent
                                    : (i < idx ? white : dim),
                              ),
                            ),
                          ],
                        ),
                        Container(
                          width: i == idx ? 20 : 16,
                          height: i == idx ? 20 : 16,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < idx
                                ? white
                                : i == idx
                                ? scheme.primary
                                : MediaInk.photoDark,
                            border: Border.all(
                              color: i == idx ? white : (i < idx ? white : dim),
                              width: 2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  WsText(
                    stages[i],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.label),
                      fontWeight: FontWeight.w700,
                      color: i <= idx ? white : dim,
                    ),
                  ),
                  const SizedBox(height: 12),
                  WsText(
                    _stageTime(t, live, order, i, lang),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.small),
                      color: white.withValues(alpha: .7),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

final class _TodayHeader extends StatelessWidget {
  const _TodayHeader({required this.caption});

  final String caption;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            container: true,
            child: WsText(
              t.trlToday,
              style: TextStyle(
                fontSize: context.rf(TypeScale.headline),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        // Flexible: a long caption wraps instead of squeezing «اليوم» out.
        if (caption.isNotEmpty)
          Flexible(child: WsText(caption, style: WsType.cap(context))),
      ],
    );
  }
}

/// «بانتظار موافقتك» with decline / approve right on the card.
final class _InlineDecision extends StatelessWidget {
  const _InlineDecision({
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WsText(
            t.wsdAwaitingApproval,
            style: WsType.cap(
              context,
            ).copyWith(color: brandInk(context), fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: WsText(item.name(lang), style: WsType.head(context)),
              ),
              wsAmount(context, item.amount, size: 17),
            ],
          ),
          if (note.isNotEmpty) ...[
            const SizedBox(height: 6),
            WsText(note, style: WsType.cap(context)),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: WsButton(
                  primary: false,
                  small: true,
                  onPressed: busy ? null : actions.onReject,
                  child: WsText(t.wsdRejectShort),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: WsButton(
                  small: true,
                  onPressed: busy ? null : actions.onApprove,
                  child: WsText(t.wsdApproveShort),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Advisor with labelled call / message buttons (large boards).
final class _AdvisorWide extends StatelessWidget {
  const _AdvisorWide({required this.live, required this.actions});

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
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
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
                      WsText(
                        t.trlAdvisorContactBranch,
                        style: WsType.cap(context),
                      )
                    else if (a.replyMinutes != null)
                      WsText(
                        t.trlAdvisorReplies(a.replyMinutes!),
                        style: WsType.cap(context),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: WsButton(
                  primary: false,
                  small: true,
                  onPressed: known && phone.isNotEmpty && actions.onCall != null
                      ? () => actions.onCall!(phone)
                      : (known ? null : actions.onContact),
                  child: ButtonText(known ? t.trlCall : t.trlAdvisorContactBranch),
                ),
              ),
              if (known && wa.isNotEmpty) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: WsButton(
                    primary: false,
                    small: true,
                    onPressed: actions.onWhatsApp == null
                        ? null
                        : () => actions.onWhatsApp!(wa),
                    child: WsText(t.trlMessage),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// The large boards' pay button: the shared action widget's prominent
/// style — while the order awaits payment, or is ready for pickup with its
/// bill (pay now or at pickup); before that the boards show the amount
/// without a pay button, like the phone page.
Widget _payButton(
  BuildContext context,
  LiveTrackingState live,
  WorkOrder order,
  LiveTrackingActions actions,
) => OrderActionPanel(
  presentation: live.presentationOf(order),
  onPay: actions.onPay,
  style: OrderActionStyle.prominent,
);

/// What is owed, as the server sent it (the presenter's amountDue).
double? _due(LiveTrackingState live, WorkOrder o) =>
    live.presentationOf(o).amountDue;

final class _DueCard extends StatelessWidget {
  const _DueCard({
    required this.live,
    required this.order,
    required this.decision,
    required this.actions,
  });

  final LiveTrackingState live;
  final WorkOrder order;
  final WorkshopDecisionState? decision;
  final LiveTrackingActions actions;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final due = _due(live, order);
    if (due == null) return const SizedBox.shrink();
    final pending = decision?.pending;
    final ifApproved = decision?.data?.totalIfApproved;
    return WsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WsText(t.trlDueNow, style: WsType.body(context, bold: true)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: WsText(t.trlPayNoWait, style: WsType.cap(context)),
              ),
              wsAmount(context, due, size: 20),
            ],
          ),
          if (PaidSoFarText.has(order)) ...[
            const SizedBox(height: 6),
            PaidSoFarText(order: order),
          ],
          if (pending != null && ifApproved != null) ...[
            const SizedBox(height: 6),
            WsText(
              t.trlWithItemAfter(
                pending.shortName(lang),
                formatPrice(ifApproved),
              ),
              style: WsType.cap(context),
            ),
          ],
          const SizedBox(height: 14),
          _payButton(context, live, order, actions),
        ],
      ),
    );
  }
}

/// Fold: amount due + pay pinned to the bottom of the end pane.
final class _DueBar extends StatelessWidget {
  const _DueBar({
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
    final scheme = Theme.of(context).colorScheme;
    final due = _due(live, order);
    if (due == null) return const SizedBox.shrink();
    return Container(
      padding: EdgeInsets.fromLTRB(
        20, 16, 20, 3 + wsBottomInset(context),
      ),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(child: WsText(t.trlDueNow, style: WsType.cap(context))),
              wsAmount(context, due, size: 17),
            ],
          ),
          const SizedBox(height: 12),
          _payButton(context, live, order, actions),
        ],
      ),
    );
  }
}

/// «بنود أمر العمل» on the large boards (status «قيد التنفيذ»).
final class _LinesCard extends StatelessWidget {
  const _LinesCard({
    required this.data,
    required this.withTitle,
    this.pendingCount = false,
    this.titleOutside = false,
  });

  final WorkshopDecisions data;
  final bool withTitle;
  final bool pendingCount;

  /// iPad_Portrait_Tracking: the title row sits above the card, level
  /// with the «اليوم» heading beside it.
  final bool titleOutside;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final scheme = Theme.of(context).colorScheme;
    final pending = data.items
        .where((i) => i.decision == ItemDecision.pending)
        .length;
    final titleRow = Row(
      children: [
        Expanded(
          child: WsText(t.wsdLinesTitle, style: WsType.head(context)),
        ),
        WsText(
          [
            t.trlItemsCount(data.lines.length),
            if (pendingCount && pending > 0) t.wsdPendingCount(pending),
          ].join(' · '),
          style: WsType.cap(context),
        ),
      ],
    );
    final card = WsCard(
      padding: withTitle && !titleOutside
          ? const EdgeInsets.fromLTRB(20, 14, 20, 12)
          : titleOutside
          ? const EdgeInsets.fromLTRB(20, 4, 20, 4)
          : const EdgeInsets.fromLTRB(16, 6, 16, 1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (withTitle && !titleOutside) ...[
            Row(
              children: [
                Expanded(
                  child: WsText(t.wsdLinesTitle, style: WsType.head(context)),
                ),
                WsText(
                  [
                    t.trlItemsCount(data.lines.length),
                    if (pendingCount && pending > 0) t.wsdPendingCount(pending),
                  ].join(' · '),
                  style: WsType.cap(context),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          for (final (i, l) in data.lines.indexed)
            Container(
              constraints: const BoxConstraints(minHeight: 44),
              decoration: BoxDecoration(
                border: Border(
                  top: i == 0 && withTitle ? BorderSide.none : BorderSide.none,
                  bottom: BorderSide(color: scheme.outlineVariant),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: WsText(l.name(lang), style: WsType.label(context)),
                  ),
                  WsText(switch (l.status) {
                    LineStatus.done => t.wsdLineDone,
                    LineStatus.now => t.wsdLineInProgress,
                    LineStatus.pending => '',
                  }, style: WsType.cap(context)),
                  const SizedBox(width: 16),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 64),
                    child: Align(
                      // Board: amounts hug the status column.
                    alignment: AlignmentDirectional.centerStart,
                      child: l.isFree
                          ? WsText(
                              t.wsdFree,
                              style: WsType.label(context, bold: true),
                            )
                          : wsAmount(context, l.amount!),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
    if (!titleOutside) return card;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: titleRow,
        ),
        const SizedBox(height: 14),
        card,
      ],
    );
  }
}
