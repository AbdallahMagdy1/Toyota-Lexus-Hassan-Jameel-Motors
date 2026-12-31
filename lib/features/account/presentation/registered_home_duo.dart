part of 'registered_home_view.dart';

/* ───────── iPhone Duo / half-folded home (mockup Duo_* boards) ───────── */

/// Which Duo-board home a window gets — decided from the window's size,
/// the shell's navigation and the fold posture only (never the device):
///
/// - [tabletop]: a horizontal half-open fold (Duo_Half_Tabletop_Home) —
///   the shell shows the live status above the crease; this page is the
///   lower half: actions only.
/// - [book]: a vertical half-open fold (Duo_Half_Book_Home) — two panes,
///   one each side of the crease.
/// - [cover]: a phone-width page whose navigation sits in a side system
///   column (Duo_Cover_Home): flat logos header, inset car card, compact
///   stage card.
/// - [inner]: a phone layout ≥ 520 wide beside the rail (a book window
///   without a hinge, Duo_Inner_Home): the dashboard pieces in one column.
enum DuoHomeLayout { tabletop, book, cover, inner }

/// Narrowest page that gets the [DuoHomeLayout.inner] dashboard (no phone
/// in portrait is this wide; a 669 book window beside the rail is ~570).
const double kDuoInnerMinWidth = 520;

DuoHomeLayout? duoHomeLayoutOf(BuildContext context) {
  final posture = FoldPosture.of(context);
  if (posture.isTabletop) return DuoHomeLayout.tabletop;
  if (posture.isBook) return DuoHomeLayout.book;
  if (appLayoutOf(context) != AppLayout.phone) return null;
  final nav = ShellNav.kindOf(context);
  if (ShellNav.besideCompactNav(context) &&
      MediaQuery.sizeOf(context).width >= kDuoInnerMinWidth) {
    return DuoHomeLayout.inner;
  }
  if (nav == ShellNavKind.column) return DuoHomeLayout.cover;
  return null;
}

final class _DuoHome extends StatelessWidget {
  const _DuoHome({
    required this.layout,
    required this.home,
    required this.lang,
  });

  final DuoHomeLayout layout;
  final HomeState home;
  final String lang;

  bool get _liveOrder => home.cardKind == 'workorder' && home.workOrder != null;

  /// The live work order, presented (its own car, phase and action).
  OrderPresentation? get _order => _liveOrder
      ? OrderPresenter.homeWorkOrder(home, home.workOrder!)
      : null;

  /// The live card (booking / work order / add car) — never the 'car'
  /// card, which repeats the next-maintenance card.
  bool get _showLive =>
      home.cardKind == 'workorder' ||
      home.cardKind == 'booking' ||
      (home.garage.isEmpty && home.car == null);

  /// No car in the garage at all (State_NoCar).
  bool get _noCar => home.garage.isEmpty && home.car == null;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<RegisteredHomeCubit>();
    final bottom = MediaQuery.paddingOf(context).bottom;
    Widget list(List<Widget> children, {EdgeInsets? padding}) => ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: padding ?? EdgeInsets.fromLTRB(16, 8, 16, 24 + bottom),
      children: children,
    );
    final body = switch (layout) {
      DuoHomeLayout.inner => list(
        _innerChildren(
          // The strip rides on the order's own car in the car card; an
          // order whose car the card can't show keeps its live card.
          stripOnCar:
              dashCarForOrder(
                home,
                context.select((settings.ThemeCubit c) => c.state.brandKey),
              ) !=
              null,
        ),
        padding: EdgeInsets.fromLTRB(16, 12, 16, 32 + bottom),
      ),
      DuoHomeLayout.cover => Column(
        children: [
          // Duo_Cover_*: logos only, on the page (no bar fill).
          const AppHeader(showMenu: false, flat: true),
          Expanded(
            child: list(
              [
                // Remote config (no greeting on the cover).
                RemoteScreenTop(
                  screen: 'home',
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  carModels: homeCarModels(home),
                ),
                // The live card pads itself.
                for (final w in _coverChildren())
                  w is _DynamicCard
                      ? w
                      : Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: w,
                        ),
                // «عروض لسيارتك · عرض الكل» + the top offer (its own
                // 16 pt side padding).
                KeepAliveSection(
                  child: _OffersTabs(home: home, lang: lang, stacked: true),
                ),
              ],
              padding: EdgeInsets.fromLTRB(0, 8, 0, 24 + bottom),
            ),
          ),
        ],
      ),
      DuoHomeLayout.tabletop => list(
        _tabletopChildren(
          columnNav: ShellNav.kindOf(context) == ShellNavKind.column,
        ),
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + bottom),
      ),
      DuoHomeLayout.book => _book(context, list),
    };
    return RefreshIndicator(onRefresh: cubit.refresh, child: body);
  }

  Widget _gap([double h = 12]) => SizedBox(height: h);

  /// One vertical rhythm between the inner home's cards (Space.l). It was
  /// 16 / 26 / 0 / 16: the car card and the tiles carry their own bottom
  /// margins (14 and 4, shared with the wide dashboard), and nothing
  /// separated the pay card from the tiles.
  static const double _section = Space.l;
  static const double _carCardMargin = 14; // _DashCarCard's own bottom margin
  static const double _tilesMargin = 4; // _DashTiles' own bottom padding

  /// Duo_Inner_Home: greeting, the car card with the stage strip, three
  /// tiles, the live card beside contact, the offer for the car.
  List<Widget> _innerChildren({required bool stripOnCar}) {
    final hasCar = home.garage.isNotEmpty;
    return [
    _DashGreeting(home: home, lang: lang),
    _gap(_section),
    if (hasCar)
      KeepAliveSection(
        child: _DashCarCard(
          home: home,
          lang: lang,
          height: _liveOrder ? 352 : 280,
          withStrip: true,
          stats: false,
        ),
      ),
    // Duo_Inner_Home_AwaitPay: the stage strip on the car ends at «الدفع»;
    // its pay card sits right under it (before the tiles).
    if (OrderActionPanel.shows(_order)) ...[
      _gap(hasCar ? _section - _carCardMargin : 0),
      WorkOrderPayCard(presentation: _order!),
      _gap(_section),
    ] else if (hasCar)
      _gap(_section - _carCardMargin),
    // No car yet: the add-car card (with the brand car shadow) takes the
    // full row above the tiles instead of half a row beside contact.
    if (_noCar) ...[
      _DynamicCard(home: home, lang: lang, padded: false),
      _gap(_section),
    ],
    _DashTiles(home: home, lang: lang),
    _gap(_section - _tilesMargin),
    _TwoUp(
      first: _showLive && (!_liveOrder || !stripOnCar) && !_noCar
          ? _DynamicCard(home: home, lang: lang, padded: false)
          : null,
      second: _DashContactCard(order: _liveOrder ? home.workOrder : null),
    ),
    // Duo_Inner_Home: «بانتظار موافقتك · مراجعة وموافقة» and the advisor
    // (FeatureFlags.workshopDecisions / liveTrackingDetails).
    if (_liveOrder)
      _HomeLiveCards(
        order: home.workOrder!,
        padding: const EdgeInsets.only(top: _section),
      ),
    if (!_showLive && home.car != null)
      Padding(
        padding: const EdgeInsets.only(top: _section),
        child: _ActiveCarCard(home: home, lang: lang),
      ),
    // Owner R9: «سجل الصيانة» (last visit · km) on every Duo home too.
    if (home.car != null)
      Padding(
        padding: const EdgeInsets.only(top: _section),
        child: ServiceHistoryRow(home: home),
      ),
    KeepAliveSection(
      child: _OffersTabs(home: home, lang: lang, compact: true),
    ),
  ];
  }

  /// Duo_Cover_Home: inset car card, compact stage card, three tiles,
  /// offers.
  List<Widget> _coverChildren() => [
    if (home.garage.isNotEmpty)
      KeepAliveSection(
        child: _DashCarCard(home: home, lang: lang, height: 200, stats: false),
      ),
    if (_liveOrder)
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: _DuoStageCard(order: home.workOrder!),
      )
    else if (_showLive)
      _DynamicCard(home: home, lang: lang)
    else if (home.car != null)
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: _ActiveCarCard(home: home, lang: lang),
      ),
    if (_liveOrder || _showLive || home.car != null) _gap(14),
    _DashTiles(home: home, lang: lang, subtitles: false, centered: true),
    // Owner R9: «سجل الصيانة» (last visit · km) on every Duo home too.
    if (home.car != null)
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: ServiceHistoryRow(home: home),
      ),
    _gap(8),
  ];

  /// Duo_Half_Tabletop_Home, below the crease: what you act on — the
  /// three tiles with their lines, then contact.
  List<Widget> _tabletopChildren({required bool columnNav}) => [
    // Remote config (below the crease, no greeting here).
    RemoteScreenTop(
      screen: 'home',
      padding: const EdgeInsets.only(top: 12),
      carModels: homeCarModels(home),
    ),
    // The live status above the crease has no pay action: an order
    // awaiting payment leads the lower half with its pay card.
    if (OrderActionPanel.shows(_order))
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: WorkOrderPayCard(presentation: _order!),
      ),
    // Fold_Half (no side system column): «بانتظار موافقتك» then the four
    // things to do for the car in the workshop.
    if (_liveOrder && !columnNav) ...[
      _HomeLiveCards(
        order: home.workOrder!,
        twoButtons: true,
        advisor: false,
        oneRow: true,
        padding: const EdgeInsets.only(top: 12),
      ),
      const SizedBox(height: 12),
      _FoldTabletopTiles(order: home.workOrder!),
    ] else
      ..._duoTabletopChildren(),
  ];

  List<Widget> _duoTabletopChildren() => [
    if (_showLive && !_liveOrder) ...[
      _DynamicCard(home: home, lang: lang, padded: false),
      _gap(14),
    ],
    // Duo_Half_Tabletop_Home: «بانتظار موافقتك» first under the crease.
    if (_liveOrder)
      _HomeLiveCards(
        order: home.workOrder!,
        twoButtons: true,
        advisor: false,
        oneRow: true,
        padding: const EdgeInsets.only(top: 12),
      ),
    if (_liveOrder) _gap(14),
    _DashTiles(home: home, lang: lang),
    // Board: with a job in the workshop «تواصل معنا» is the third tile —
    // no extra contact card under the crease.
    if (!_liveOrder) ...[_gap(12), const _DashContactCard()],
    // Owner R9: «سجل الصيانة» (last visit · km) on every Duo home too.
    if (home.car != null)
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: ServiceHistoryRow(home: home),
      ),
  ];

  /// Duo_Half_Book_Home: the car and its status on the start side; today
  /// (live card, tiles, contact, offers) beyond the crease.
  Widget _book(
    BuildContext context,
    Widget Function(List<Widget>, {EdgeInsets? padding}) list,
  ) {
    final crease = FoldPosture.of(context).crease!;
    final top = MediaQuery.paddingOf(context).top;
    return BookPanes(
      crease: crease,
      start: list(
        [
          _DashGreeting(home: home, lang: lang),
          _gap(14),
          if (home.garage.isNotEmpty)
            KeepAliveSection(
              child: _DashCarCard(
                home: home,
                lang: lang,
                height: 212,
                stats: false,
              ),
            ),
          if (_liveOrder)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: _DuoStageCard(order: home.workOrder!),
            ),
          if (home.car != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: _ActiveCarCard(home: home, lang: lang),
            ),
          if (home.car != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: ServiceHistoryRow(home: home),
            ),
        ],
        padding: EdgeInsetsDirectional.fromSTEB(
          16,
          top + 12,
          FoldPosture.keepClear + 4,
          24,
        ).resolve(Directionality.of(context)),
      ),
      end: list(
        [
          const DuoLogosRow(),
          _TodayHeader(home: home, lang: lang),
          if (_showLive && !_liveOrder)
            _DynamicCard(home: home, lang: lang, padded: false),
          // Duo_Half_Book_Home: «بانتظار موافقتك · رفض | موافقة» and the
          // advisor (flags off → nothing).
          if (_liveOrder)
            _HomeLiveCards(
              order: home.workOrder!,
              twoButtons: true,
              padding: const EdgeInsets.only(top: 12),
            ),
          _gap(14),
          _DashTiles(home: home, lang: lang, subtitles: false),
          _gap(12),
          _DashContactCard(order: _liveOrder ? home.workOrder : null),
          KeepAliveSection(
            child: _OffersTabs(home: home, lang: lang, compact: true),
          ),
        ],
        padding: EdgeInsetsDirectional.fromSTEB(
          FoldPosture.keepClear + 4,
          top + 4,
          16,
          24,
        ).resolve(Directionality.of(context)),
      ),
    );
  }
}

/// Two cards side by side (equal widths, equal heights); one alone takes
/// the row.
final class _TwoUp extends StatelessWidget {
  const _TwoUp({this.first, this.second});

  final Widget? first;
  final Widget? second;

  @override
  Widget build(BuildContext context) {
    final items = [?first, ?second];
    if (items.isEmpty) return const SizedBox.shrink();
    if (items.length == 1) return items.single;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: items[0]),
          const SizedBox(width: 12),
          Expanded(child: items[1]),
        ],
      ),
    );
  }
}

/// Duo_Cover_Home / Duo_Half_Book_Home: the job in the workshop as one
/// compact card — «سيارتك الآن في» + the current stage, the five stages
/// as segments, «المرحلة n من 5 · أمر عمل N». The ready time has no field
/// in the payload, so it is not shown. Opens the tracking page.
final class _DuoStageCard extends StatelessWidget {
  const _DuoStageCard({required this.order});

  final WorkOrder order;

  // FeatureFlags.liveTrackingDetails: «جاهزة 4:30 م» at the headline's
  // end; off → built once without it, no request.
  @override
  Widget build(BuildContext context) => HomeLiveBuilder(
    order: order,
    builder: (context, hl) => _build(context, hl),
  );

  Widget _build(BuildContext context, HomeLive hl) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    // Phase, stage words and action: the shared presenter.
    final p = OrderPresenter.workOrder(order);
    final labels = p.trackLabels(t, StageVocabulary.board);
    final idx = p.stageIndex;
    final orderNo = (order.orderId ?? '').trim();
    final foot = [
      t.foldStageOf(idx + 1, labels.length),
      if (orderNo.isNotEmpty) t.todayWorkOrder(orderNo),
    ].join(' · ');
    return Material(
      color: scheme.surface,
      borderRadius: Corners.card,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go(Routes.tracking),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.foldCarNowIn,
                          style: TextStyle(
                            fontSize: TypeScale.small,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        Semantics(
                          header: true,
                          liveRegion: true,
                          child: Text(
                            p.title(t, StageVocabulary.board),
                            style: const TextStyle(
                              fontSize: TypeScale.display,
                              fontWeight: FontWeight.w800,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (hl.details?.etaAt != null)
                    HomeReadyAt(
                      eta: hl.details!.etaAt!,
                      color: scheme.onSurface,
                      muted: scheme.onSurfaceVariant,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              // Segments: done = ink, now = brand, next = faint; the
              // stage name above carries the state in words.
              ExcludeSemantics(
                child: Row(
                  children: [
                    for (var i = 0; i < labels.length; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      Expanded(
                        child: Container(
                          height: 6,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(3),
                            color: i < idx
                                ? scheme.onSurface
                                : i == idx
                                ? scheme.primary
                                : scheme.outlineVariant,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                foot,
                style: TextStyle(fontSize: TypeScale.small, color: scheme.onSurfaceVariant),
              ),
              // Awaiting payment: «الفاتورة جاهزة للدفع», the amount due
              // and «ادفع الآن» (nothing otherwise).
              OrderActionPanel(presentation: p),
            ],
          ),
        ),
      ),
    );
  }
}

@visibleForTesting
Widget debugDuoStageCard(WorkOrder order) => _DuoStageCard(order: order);

/// Duo_Half_Tabletop_Tracking, below the crease (the Orders tab in a
/// tabletop posture): the job's decision / amount due / advisor cards;
/// without them (no job, or nothing to act on) the Orders tab's own [list]
/// — never the Home tiles. Shares the shell's registered-home payload.
final class TabletopOrdersBottom extends StatelessWidget {
  const TabletopOrdersBottom({super.key, this.list});

  /// The order list shown when the job has no cards to act on; null keeps
  /// the Home tabletop actions (callers without a list).
  final Widget? list;

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthBloc b) => b.state.user);
    if (user == null) return const SizedBox.shrink();
    return _SharedHomeProvider(child: _TabletopOrdersBody(list: list));
  }
}

final class _TabletopOrdersBody extends StatelessWidget {
  const _TabletopOrdersBody({this.list});

  final Widget? list;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RegisteredHomeCubit>().state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    if (state.status != RegisteredHomeStatus.ready) {
      return const SizedBox.shrink();
    }
    final home = state.home;
    final fallback =
        list ??
        _DuoHome(layout: DuoHomeLayout.tabletop, home: home, lang: lang);
    final order = home.cardKind == 'workorder' ? home.workOrder : null;
    if (order == null) return fallback;
    return TabletopTrackingActions(order: order, fallback: fallback);
  }
}

/// Marks the order list inside [OrdersLiveSplit] while the split draws
/// the title row across both panes: the list then drops its own header
/// and title. Always in the tree (no remount when a job appears).
final class OrdersSplitScope extends InheritedWidget {
  const OrdersSplitScope({
    super.key,
    required this.active,
    this.workOrder,
    required super.child,
  });

  final bool active;

  /// The job shown in the live pane (Duo_Land_Orders): its row in the
  /// list carries the selection ring.
  final WorkOrder? workOrder;

  static WorkOrder? workOrderOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<OrdersSplitScope>()
      ?.workOrder;

  static bool of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<OrdersSplitScope>()
          ?.active ??
      false;

  @override
  bool updateShouldNotify(OrdersSplitScope old) =>
      old.active != active || old.workOrder != workOrder;
}

/// True when the tracked [o] is the workshop [job] the Duo_Land_Orders
/// live pane shows: a maintenance journey whose job order number or job
/// card GUID matches (case- and space-insensitive). Null job → false.
bool isLiveJob(TrackedOrder o, WorkOrder? job) {
  if (job == null || o.kind != 'maintenance') return false;
  String n(String? v) => (v ?? '').trim().toLowerCase();
  final no = n(job.orderId);
  final guid = n(job.guid);
  return (no.isNotEmpty && n(o.jobOrderNo) == no) ||
      (guid.isNotEmpty && (n(o.jobOrderGuid) == guid || n(o.guid) == guid));
}

/// Duo_Land_Orders (≥ 840 wide, navigation in the side system column):
/// the order [list] at the start beside the car in the workshop — the
/// dark live card, then its amount due / decision / advisor. Without a
/// job in the workshop the list takes the whole width.
final class OrdersLiveSplit extends StatelessWidget {
  const OrdersLiveSplit({super.key, required this.list});

  /// Width of the list column (Duo_Land_Orders: 316 + margins).
  static const double listWidth = 340;

  final Widget list;

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthBloc b) => b.state.user);
    if (user == null) return list;
    return _SharedHomeProvider(child: _OrdersLiveSplitBody(list: list));
  }
}

final class _OrdersLiveSplitBody extends StatelessWidget {
  const _OrdersLiveSplitBody({required this.list});

  final Widget list;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RegisteredHomeCubit>().state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final home = state.home;
    final order = state.status == RegisteredHomeStatus.ready &&
            home.cardKind == 'workorder'
        ? home.workOrder
        : null;
    final size = MediaQuery.sizeOf(context);
    // The list keeps its own tree position either way (no remount when
    // the live job appears or ends). Without a job it takes the width the
    // body actually gets (the side column already sits outside it).
    Widget listPane(double fullWidth) {
      final width = order == null ? fullWidth : OrdersLiveSplit.listWidth;
      return SizedBox(
        width: width,
        child: PaneMediaQuery(
          size: Size(width, size.height),
          child: OrdersSplitScope(
            active: order != null,
            workOrder: order,
            child: list,
          ),
        ),
      );
    }

    // The order's own car (VIN, else plate) — never the active car.
    final p = order == null ? null : OrderPresenter.homeWorkOrder(home, order);
    final car = p?.car;
    // Duo_Land_Orders: with the car in the workshop the title row
    // («طلباتي», the logos at its end) spans both panes; the list below
    // drops its own header and title ([OrdersSplitScope]).
    final split = LayoutBuilder(
      builder: (context, box) => Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        listPane(box.maxWidth.isFinite ? box.maxWidth : size.width),
        if (order != null)
          Expanded(
            child: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // The dark live card (its own inset, logos and radius
                  // beside the side column).
                  SizedBox(
                    height: 316,
                    child: MediaQuery.removePadding(
                      context: context,
                      removeTop: true,
                      child: TabletopWorkshopStatus(
                        order: order,
                        carName: p?.carHeadline(lang) ?? '',
                        imageUrl: car?.image,
                        showCar: true,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: MediaQuery.removePadding(
                      context: context,
                      removeTop: true,
                      child: TabletopTrackingActions(
                        order: order,
                        fallback: const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (order != null)
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              20,
              MediaQuery.paddingOf(context).top,
              20,
              16,
            ),
            // A text row: at least 56 pt, taller with the text (owner 11-02).
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Row(
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      AppLocalizations.of(context).pfMyOrders,
                      style: const TextStyle(
                        fontSize: 26,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const Spacer(),
                  const DuoLogosRow(padding: EdgeInsets.zero),
                ],
              ),
            ),
          ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: order != null,
            child: split,
          ),
        ),
      ],
    );
  }
}

/// Boards iPad_Home / iPad_Portrait_Home / Duo_* / Fold_Open «اليوم»
/// column: «بانتظار موافقتك» (FeatureFlags.workshopDecisions) and the
/// service advisor with «اتصال» / «رسالة» (FeatureFlags.
/// liveTrackingDetails). Nothing is built (or requested) while both are
/// off or the job has no extras.
final class _HomeLiveCards extends StatelessWidget {
  const _HomeLiveCards({
    required this.order,
    this.twoButtons = false,
    this.advisor = true,
    this.oneRow = false,
    this.padding = const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 0),
  });

  final WorkOrder order;
  final bool twoButtons;

  /// See [HomeDecisionCard.oneRow] (Fold_Half / Duo_Half_Tabletop_*).
  final bool oneRow;
  final bool advisor;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    if (!HomeLiveData.enabled) return const SizedBox.shrink();
    return HomeLiveBuilder(
      order: order,
      builder: (context, hl) {
        final lang = Localizations.localeOf(context).languageCode;
        final a = hl.details?.advisor;
        final showAdvisor = advisor && a != null && a.name(lang).isNotEmpty;
        if (hl.pending == null && !showAdvisor) return const SizedBox.shrink();
        final guid = order.guid ?? order.orderId ?? '';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hl.pending != null)
              Padding(
                padding: padding,
                child: HomeDecisionCard(
                  item: hl.pending!,
                  twoButtons: twoButtons,
                  oneRow: oneRow,
                  onReview: () => context.push(
                    LiveTrackingScreen.location(guid, decide: true),
                  ),
                ),
              ),
            if (showAdvisor)
              Padding(
                padding: padding,
                child: HomeAdvisorCard(
                  advisor: a,
                  withIcons: !twoButtons,
                  onCall: (p) => callNumber(context, p, whatsapp: p),
                  onMessage: (n) => openWhatsApp(
                    context,
                    n,
                    text: jobWhatsAppText(
                      AppLocalizations.of(context),
                      orderNo: order.orderId,
                      plate: order.plateNo,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

@visibleForTesting
Widget debugHomeLiveCards(WorkOrder order, {bool twoButtons = false}) =>
    _HomeLiveCards(order: order, twoButtons: twoButtons);

@visibleForTesting
Widget debugFoldStageCard(WorkOrder order) => _FoldStageCard(order: order);

@visibleForTesting
Widget debugDashStageStrip(WorkOrder order) =>
    _DashStageStrip(order: order, fg: MediaInk.onMedia, muted: MediaInk.onMedia.withValues(alpha: 0.7));

@visibleForTesting
Widget debugWithLastInvoice(HomeState home, String lang, Widget offers) =>
    _withLastInvoice(home, lang, offers);

@visibleForTesting
Widget debugDashTiles(HomeState home, String lang) =>
    _DashTiles(home: home, lang: lang);

/// Fold_Half, below the crease: the four things to do for the car in the
/// workshop — call the advisor, message, directions, pay ahead. Lines come
/// from the live details (FeatureFlags.liveTrackingDetails); without them
/// the tiles fall back to the contact page. «ادفع مسبقًا» only while an
/// amount is due.
final class _FoldTabletopTiles extends StatelessWidget {
  const _FoldTabletopTiles({required this.order});

  final WorkOrder order;

  @override
  Widget build(BuildContext context) => HomeLiveBuilder(
    order: order,
    builder: (context, hl) {
      final t = AppLocalizations.of(context);
      final scheme = Theme.of(context).colorScheme;
      final lang = Localizations.localeOf(context).languageCode;
      final a = hl.details?.advisor;
      final branch = hl.details?.branch(lang) ?? '';
      final phone = (a?.phone ?? '').trim();
      final wa = (a?.whatsapp ?? '').trim();
      final p = OrderPresenter.workOrder(order);
      final due = p.amountDue ?? 0;
      final guid = order.guid ?? '';
      void contact() => context.push(Routes.contact);
      Widget tile({
        required IconData icon,
        required String title,
        Widget? sub,
        required VoidCallback onTap,
      }) => Expanded(
        child: Semantics(
          button: true,
          child: Material(
            color: scheme.surface,
            borderRadius: Corners.card,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.topEnd,
                      child: HjIcon(icon, size: 24, color: scheme.onSurface),
                    ),
                    const SizedBox(height: 36),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: TypeScale.bodyLarge,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    DefaultTextStyle.merge(
                      style: TextStyle(
                        fontSize: TypeScale.small,
                        color: scheme.onSurfaceVariant,
                      ),
                      child: sub ?? const SizedBox(height: 18),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      final advisorLine = [
        if (a != null && a.name(lang).isNotEmpty) a.name(lang),
        if (branch.isNotEmpty) branch,
      ].join(' · ');
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          tile(
            icon: Icons.phone_outlined,
            title: t.trlCallAdvisor,
            sub: advisorLine.isEmpty ? null : Text(advisorLine),
            onTap: phone.isEmpty
                ? contact
                : () => callNumber(context, phone,
                    whatsapp: wa.isEmpty ? null : wa),
          ),
          const SizedBox(width: 12),
          tile(
            icon: HjIcons.chat,
            title: t.trlMessage,
            sub: a?.replyMinutes == null
                ? null
                : Text(t.foldReplyIn(a!.replyMinutes!)),
            onTap: wa.isEmpty
                ? contact
                : () => openWhatsApp(
                    context,
                    wa,
                    text: jobWhatsAppText(
                      t,
                      orderNo: order.orderId,
                      plate: order.plateNo,
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          tile(
            icon: Icons.place_outlined,
            title: t.foldDirections,
            sub: branch.isEmpty ? null : Text(branch),
            onTap: contact,
          ),
          if (due > 0 && guid.isNotEmpty && !p.awaitingPayment) ...[
            const SizedBox(width: 12),
            tile(
              icon: Icons.description_outlined,
              title: t.foldPrepay,
              sub: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PriceText(
                    price: due,
                    currency: '',
                    contactForPrice: '',
                    fontSize: TypeScale.small,
                    color: scheme.onSurfaceVariant,
                  ),
                  Text(' ${t.trlNow}'),
                ],
              ),
              onTap: () => showJobCardPaySheet(context, guid: guid),
            ),
          ],
        ],
      );
    },
  );
}
