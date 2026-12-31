part of 'registered_home_view.dart';

/* ───────────── iPad / unfolded dashboard (mockup iPad_Home) ───────────── */

/// The registered home when the shell gives it a wide pane (side rail
/// visible): greeting + date, a dark car card that swipes through the
/// garage, a row of four service tiles and the offers; live cards (workshop
/// / booking), next maintenance, contact and coupons sit in a side column
/// when there is room, else follow the main column.
final class _WideDashboard extends StatelessWidget {
  const _WideDashboard({required this.home, required this.lang});

  final HomeState home;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<RegisteredHomeCubit>();
    final showLive =
        home.cardKind == 'workorder' ||
        home.cardKind == 'booking' ||
        home.garage.isEmpty;

    // iPad (side rail, ≥ 840 wide): board proportions — the car card is
    // 404 tall at 1180x820 and 420 at 820x1180, scaled with the screen.
    final screen = MediaQuery.sizeOf(context);
    final layout = appLayoutOf(context);
    final ipad = layout.hasSideNav || layout == AppLayout.tabletPortrait;
    // iPad_Rail_Home (840–1099): a 348-tall card at 1024x768 with the car
    // only (no stat column) and title-only tiles.
    final rail = layout == AppLayout.rail;
    // Duo_Land_Home: navigation in the side system column (no brand mark
    // on a rail), so the logos top the «اليوم» column.
    final columnNav = ShellNav.kindOf(context) == ShellNavKind.column;
    // Duo_Land_Home: a 420 hero in the 678 window (the car ~260 wide).
    final cardHeight = columnNav
        ? (screen.height * 420 / 678).clamp(300.0, 480.0)
        : !ipad
        ? 300.0
        : rail
        ? (screen.height * 348 / 768).clamp(300.0, 480.0)
        : screen.width > screen.height
        ? (screen.height * 404 / 820).clamp(300.0, 480.0)
        : (screen.height * 400 / 1180).clamp(300.0, 480.0);
    // The work order rides in the car card on iPad; the «اليوم» column
    // keeps its card only while it needs a payment action.
    // Only on the order's own car: an order whose car the card can't show
    // (no VIN / plate match in the brand's garage) keeps its side card.
    final stripInCard =
        ipad &&
        dashCarForOrder(
              home,
              context.select((settings.ThemeCubit c) => c.state.brandKey),
            ) !=
            null;
    // …and never twice: a 'car' live card is the same next-maintenance
    // card the column already shows below.
    final sideLive =
        showLive &&
        !stripInCard &&
        !(home.cardKind == 'car' && home.car != null);
    // iPad_*_Home_AwaitPay / Duo_Land_Home_AwaitPay: the strip on the car
    // ends at «الدفع»; the pay card sits right under the car card (never a
    // second stage card in «اليوم»).
    final payUnderCar =
        stripInCard &&
        home.cardKind == 'workorder' &&
        home.workOrder != null
        ? OrderPresenter.homeWorkOrder(home, home.workOrder!)
        : null;

    // The car card carries the live work order's strip on iPad: every
    // layout below places THIS widget (never main[i] — an index shifted by
    // the recall banner once dropped it, and the order with it, from iPad
    // portrait).
    // Duo_Land_Home_AwaitPay (a 669-tall window): a shorter hero while a
    // payment waits, so «ادفع الآن» under it is on the first screen.
    final payPending = OrderActionPanel.shows(payUnderCar);
    final carCard = home.garage.isEmpty
        ? null
        : KeepAliveSection(
            child: _DashCarCard(
              home: home,
              lang: lang,
              height: payPending && screen.height < 760
                  ? math.max(290.0, cardHeight * 0.7)
                  : cardHeight,
              maxShare: payPending && screen.height < 760 ? 0.54 : 0.66,
              withStrip: ipad,
              // Rail board: the car only; iPad portrait (full-width hero)
              // keeps the stat column.
              stats: !rail,
            ),
          );
    final payCard = payPending
        ? Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: WorkOrderPayCard(presentation: payUnderCar!),
          )
        : null;
    final recall = RecallHomeBanner(
      cars: home.garage,
      margin: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 16),
    );
    final main = <Widget>[
      _DashGreeting(home: home, lang: lang),
      const SizedBox(height: 16),
      // FeatureFlags.recalls: an open safety recall tops the dashboard.
      recall,
      ?carCard,
      ?payCard,
      _DashTiles(home: home, lang: lang, subtitles: !rail),
      // Duo_Land_Home: the offer closes the «اليوم» column instead.
      if (!columnNav)
      // iPad boards: a compact offer card under the tiles, then «آخر
      // فاتورة» (FeatureFlags.homeLastInvoice; off → the offer alone).
      KeepAliveSection(
        child: _withLastInvoice(
          home,
          lang,
          _OffersTabs(home: home, lang: lang, compact: ipad),
          // iPad_Home (landscape): two half-width cards side by side.
          sideBySide: ipad && screen.width > screen.height,
        ),
      ),
    ];
    final side = <Widget>[
      if (columnNav) const DuoLogosRow(),
      _TodayHeader(home: home, lang: lang),
      if (sideLive) _DynamicCard(home: home, lang: lang),
      // iPad_Home / iPad_Portrait_Home / Duo_Land_Home: «بانتظار موافقتك»
      // and the advisor (FeatureFlags.workshopDecisions /
      // liveTrackingDetails; nothing while off).
      if (home.cardKind == 'workorder' && home.workOrder != null)
        _HomeLiveCards(order: home.workOrder!),
      if (home.car != null)
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 0),
          child: _ActiveCarCard(home: home, lang: lang),
        ),
      if (home.car != null)
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 0),
          child: ServiceHistoryRow(home: home),
        ),
      Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 0),
        child: _DashContactCard(
          order: home.cardKind == 'workorder' ? home.workOrder : null,
        ),
      ),
      // iPad boards: the active coupon as one compact row under the
      // column; other widths keep the banner carousel.
      if (ipad)
        const Padding(
          padding: EdgeInsetsDirectional.fromSTEB(16, 12, 16, 0),
          child: KeepAliveSection(child: DashActiveCouponCard()),
        )
      else
        const KeepAliveSection(child: CouponBannerCarousel()),
      // Duo_Land_Home: one compact offer card, no section header.
      if (columnNav)
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 0),
          child: KeepAliveSection(
            child: _OffersTabs(home: home, lang: lang, compact: true),
          ),
        ),
    ];

    return RefreshIndicator(
      onRefresh: cubit.refresh,
      child: LayoutBuilder(
        builder: (context, box) {
          // No rail below the expanded size class (iPad portrait /
          // unfolded): the bell and branches come back in a top bar.
          final railless = !layout.hasSideNav;
          // Unfolded foldable (mockup Fold_Open / Fold_Open_Narrow): two
          // equal panes at the hinge — header, car, live card and the
          // quick actions in the start pane (over the tab bar); «اليوم»
          // (live card, next maintenance, offers for the car) beyond it.
          if (isFoldOpen(context)) {
            return FoldPanes(
              start: Column(
                children: [
                  // Fold_Open beside the rail: only the dealer logo heads
                  // the start pane (the rail has the bell and branches).
                  SafeArea(bottom: false, child: const DealerLogoHeader()),
                  Expanded(
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        16,
                        24,
                        16,
                        MediaQuery.paddingOf(context).bottom + 40,
                      ),
                      children: [
                        // Remote config (no greeting in this pane).
                        RemoteScreenTop(
                          screen: 'home',
                          padding: const EdgeInsetsDirectional.only(
                            bottom: 12,
                          ),
                          carModels: homeCarModels(home),
                        ),
                        if (home.garage.isNotEmpty)
                          KeepAliveSection(
                            child: _DashCarCard(
                              home: home,
                              lang: lang,
                              // Fold_Open: the taller 250 hero.
                              height: 250,
                              stats: false,
                            ),
                          ),
                        // The live workshop / booking card; the next
                        // maintenance already sits in «اليوم» — never twice.
                        if (home.cardKind == 'workorder' ||
                            home.cardKind == 'booking' ||
                            (home.garage.isEmpty && home.car == null))
                          home.cardKind == 'workorder' &&
                                  home.workOrder != null
                              // Fold_Open: the job's stages as a list.
                              // Fold_Open_Narrow (beside the rail): the
                              // compact stage card; Fold_Open: the list.
                              ? NarrowedWindow.of(context) != null
                                    ? Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 12,
                                        ),
                                        child: _DuoStageCard(
                                          order: home.workOrder!,
                                        ),
                                      )
                                    : _FoldStageCard(order: home.workOrder!)
                              : _DynamicCard(home: home, lang: lang),
                        // Fold_Open: the quick actions as rows in one card.
                        _DashTiles(home: home, lang: lang, rows: true),
                      ],
                    ),
                  ),
                ],
              ),
              end: SafeArea(
                bottom: false,
                child: ListView(
                  padding: const EdgeInsetsDirectional.fromSTEB(0, 8, 0, 40),
                  children: [
                    _TodayHeader(home: home, lang: lang),
                    // Fold_Open «اليوم»: «بانتظار موافقتك · رفض | موافقة»
                    // and the advisor (flags off → nothing).
                    if (home.cardKind == 'workorder' &&
                        home.workOrder != null)
                      _HomeLiveCards(
                        order: home.workOrder!,
                        twoButtons: true,
                      ),
                    if (home.car != null)
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          16,
                          12,
                          16,
                          0,
                        ),
                        child: _ActiveCarCard(home: home, lang: lang),
                      ),
                    if (home.car != null)
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          16,
                          12,
                          16,
                          0,
                        ),
                        child: ServiceHistoryRow(home: home),
                      ),
                    KeepAliveSection(
                      child: _OffersTabs(home: home, lang: lang, stacked: true),
                    ),
                  ],
                ),
              ),
            );
          }
          // iPad portrait beside the rail (iPad_Portrait_Home): one ~674
          // area — greeting, the full-width hero, then the quick tiles and
          // offer beside the «اليوم» column (270 at the end).
          if (layout == AppLayout.tabletPortrait && box.maxWidth >= 600) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsetsDirectional.fromSTEB(0, 16, 0, 40),
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(22, 0, 24, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      main[0],
                      const SizedBox(height: 18),
                      recall,
                      ?carCard,
                      ?payCard,
                    ],
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(start: 22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Level with the first «اليوم» card.
                            const SizedBox(height: 58),
                            _DashTiles(home: home, lang: lang, roomy: true),
                            const SizedBox(height: 12),
                            main.last,
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: SizedBox(
                        width: 302,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: side,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          }
          // Side column whenever the main column keeps ≥ ~400 px.
          if (box.maxWidth < 660) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
              children: [...main, ...side],
            );
          }
          final sideWidth = box.maxWidth >= 1000
              ? 320.0
              : box.maxWidth >= 740
              ? 300.0
              : 280.0;
          final columns = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsetsDirectional.fromSTEB(
                    16,
                    16,
                    8,
                    railless ? 120 : 40,
                  ),
                  children: main,
                ),
              ),
              SizedBox(
                width: sideWidth,
                child: ListView(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    0,
                    // iPad boards: «اليوم» sits ~20px under the greeting;
                    // Duo_Land_Home: the logos ~37 pt from the top.
                    columnNav ? 33 : 34,
                    0,
                    railless ? 120 : 40,
                  ),
                  children: side,
                ),
              ),
            ],
          );
          if (!railless) return columns;
          return Column(
            children: [
              const AppHeader(showMenu: false, flat: true),
              Expanded(child: columns),
            ],
          );
        },
      ),
    );
  }
}

/// The car in the dashboard card (the brand's garage) that the live work
/// order is for — VIN, else plate; null without a live order or a match
/// (never the first car: owner report, an invoice under the wrong car).
GarageCar? dashCarForOrder(HomeState home, String brandKey) {
  final order = home.cardKind == 'workorder' ? home.workOrder : null;
  if (order == null) return null;
  return OrderPresenter.workOrder(
    order,
    garage: garageForBrand(home.garage, brandKey),
  ).car;
}

/// [offers] then the «آخر فاتورة» card when FeatureFlags.homeLastInvoice is
/// on and home-state carries `lastInvoice`; otherwise [offers] itself.
Widget _withLastInvoice(
  HomeState home,
  String lang,
  Widget offers, {
  bool sideBySide = false,
}) {
  final inv = home.lastInvoice;
  if (!FeatureSwitches.homeLastInvoice || inv == null) return offers;
  if (sideBySide) {
    // No intrinsic sizing: the offer card may hold scrollables.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: offers),
        const SizedBox(width: 12),
        Expanded(child: DashLastInvoiceCard(invoice: inv, lang: lang)),
      ],
    );
  }
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      offers,
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: DashLastInvoiceCard(invoice: inv, lang: lang),
      ),
    ],
  );
}

/// iPad_Portrait_Home «آخر فاتورة · صيانة 40,000 / 12 أغسطس · ⃀ 745» —
/// opens the job card (the itemised tax invoice).
final class DashLastInvoiceCard extends StatelessWidget {
  const DashLastInvoiceCard({
    super.key,
    required this.invoice,
    required this.lang,
    this.onTap,
  });

  final LastInvoice invoice;
  final String lang;

  /// Test seam; the app opens the job card sheet.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final title = invoice.title(lang);
    final date = invoice.date == null
        ? null
        : formatDate(invoice.date!, DatePatterns.dayMonth, lang);
    return Material(
      color: scheme.surface,
      borderRadius: Corners.card,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap ??
            () => showJobCardPaySheet(context, guid: invoice.jobOrderGuid),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 12, 14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title.isEmpty ? t.dashLastInvoiceTitle : t.dashLastInvoice(title),
                        maxLines: context.lines(1),
                        overflow: context.clip,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.bodyLarge),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text.rich(
                        TextSpan(
                          children: [
                            if (date != null) TextSpan(text: '$date · '),
                            TextSpan(text: formatPrice(invoice.amount!)),
                            const TextSpan(text: ' '),
                            riyalSpan(
                              fontSize: context.rf(TypeScale.small),
                              color: scheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "مساء الخير، حسن" + today's date; the bell lives in the side rail.
final class _DashGreeting extends StatelessWidget {
  const _DashGreeting({required this.home, required this.lang});

  final HomeState home;
  final String lang;

  // Planned live extras (FeatureFlags.liveTrackingDetails /
  // workshopDecisions): flags off → built with kNoHomeLive, no request.
  @override
  Widget build(BuildContext context) => HomeLiveBuilder(
    order: home.cardKind == 'workorder' ? home.workOrder : null,
    builder: (context, hl) => PackBackdrop(
      // Occasion pack: the header backdrop on every dashboard.
      slot: 'homeHero',
      fadeDown: true,
      radius: Corners.card,
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _build(context, hl),
        // Remote config under the greeting on every dashboard (iPad, Fold,
        // Duo): notice, soft update, seasonal artwork + greeting, popups.
        RemoteScreenTop(
          screen: 'home',
          padding: const EdgeInsetsDirectional.only(top: 16),
          carModels: homeCarModels(home),
        ),
      ],
    ),
    ),
  );

  Widget _build(BuildContext context, HomeLive hl) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final user = context.select((AuthBloc b) => b.state.user);
    // Saudi time (UTC+3) — same rule as the phone greeting.
    final now = DateTime.now().toUtc().add(const Duration(hours: 3));
    final greeting = now.hour < 12
        ? t.acGoodMorning
        : now.hour < 17
        ? t.acGoodAfternoon
        : t.acGoodEvening;
    final first = (user?.displayName(lang) ?? '').split(' ').firstOrNull ?? '';
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 4, top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              first.isEmpty
                  ? greeting
                  : '$greeting${lang == 'ar' ? '،' : ','} $first',
              style: const TextStyle(fontSize: TypeScale.hero, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            // Boards iPad_Home / Duo_Inner_Home: «… · سيارتك جاهزة اليوم
            // 4:30 م» (FeatureFlags.liveTrackingDetails; date only off).
            [
              todayDateLabel(now, lang),
              ?homeReadySentence(t, hl, lang),
            ].join(' · '),
            style: TextStyle(fontSize: TypeScale.body, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// The dark "stage" card: model + year, plate · km, the car, and two
/// stats; swipes through the brand's garage and keeps ActiveCarCubit in
/// step, exactly like the phone hero.
final class _DashCarCard extends StatefulWidget {
  const _DashCarCard({
    required this.home,
    required this.lang,
    this.height = 300,
    this.withStrip = false,
    this.stats = true,
    this.maxShare = 0.66,
  });

  /// Fold_Open: a 200-tall card with the car only (no stat column).
  final bool stats;

  /// The most of the window's height the card may take.
  final double maxShare;

  final HomeState home;
  final String lang;

  /// Card height (iPad boards: 404 at 1180x820, 420 in portrait).
  final double height;

  /// iPad: the live work order's five-step strip sits inside the card on
  /// the car in the workshop (mockup iPad_Home) instead of a side card.
  final bool withStrip;

  @override
  State<_DashCarCard> createState() => _DashCarCardState();
}

final class _DashCarCardState extends State<_DashCarCard> {
  int _page = 0;

  /// Opens on the car in the workshop: the work order's strip rides on its
  /// own car's page, so a card that opened on another car (the active one)
  /// hid the order behind a swipe — and its side card is not shown then.
  late final PageController _pages;

  /// The page of the car the live work order is for, else null.
  int? _orderPage() {
    if (!widget.withStrip) return null;
    final brandKey = context.read<settings.ThemeCubit>().state.brandKey;
    final car = dashCarForOrder(widget.home, brandKey);
    if (car == null) return null;
    final i = garageForBrand(
      widget.home.garage,
      brandKey,
    ).indexWhere((c) => identical(c, car));
    return i < 0 ? null : i;
  }

  @override
  void initState() {
    super.initState();
    _page = _orderPage() ?? 0;
    _pages = PageController(initialPage: _page);
  }

  @override
  void didUpdateWidget(covariant _DashCarCard old) {
    super.didUpdateWidget(old);
    // A work order that starts (or moves to another car) while the home is
    // open brings its car's page forward.
    if (old.home.workOrder?.orderId == widget.home.workOrder?.orderId) return;
    final i = _orderPage();
    if (i != null && i != _page && _pages.hasClients) {
      _pages.jumpToPage(i);
      _page = i;
    }
  }

  HeroBackdrops? _backdrops;

  void _onBackdrop() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final b = HeroBackdrops.of(
      context.read<settings.ThemeCubit>().state.brandKey,
    );
    if (!identical(b, _backdrops)) {
      _backdrops?.removeListener(_onBackdrop);
      _backdrops = b..addListener(_onBackdrop);
    }
  }

  @override
  void dispose() {
    _backdrops?.removeListener(_onBackdrop);
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final brandKey = context.watch<settings.ThemeCubit>().state.brandKey;
    final cars = garageForBrand(widget.home.garage, brandKey);
    if (cars.isEmpty) return const SizedBox.shrink();
    // Board iPad_Home: the light grey stage with ink in light mode (like
    // the phone hero), the raised surface in dark.
    final bg = isDark ? scheme.surfaceContainerHighest : MediaInk.heroLightEdge;
    // Owner (build 35): the server's showroom backdrop behind the car, as
    // on the phone hero; over it the card's text is white (both themes).
    final backdrops = HeroBackdrops.of(brandKey);
    final photoUrl = backdrops.forCar(
      cars[_page.clamp(0, cars.length - 1)],
      widget.lang,
    );
    final fg = photoUrl != null ? MediaInk.onMedia : scheme.onSurface;
    // Accents: the brand's DARK identity on the dark card (board
    // --acc-dark: Toyota red, Lexus champagne), the theme brand on the
    // light one.
    final darkAccent = context.select(
      (settings.ThemeCubit c) => c.state.brand.colorFor(Brightness.dark),
    );
    final accent = isDark ? darkAccent : scheme.primary;
    final muted = fg.withValues(alpha: 0.72);
    // The car the live work order is for (VIN, else plate), or none.
    final orderCar = dashCarForOrder(widget.home, brandKey);

    Widget stat(String value, String label) => Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          value,
          style: TextStyle(
            color: fg,
            fontSize: TypeScale.display,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(label, style: TextStyle(color: muted, fontSize: TypeScale.small)),
      ],
    );

    final order = widget.home.cardKind == 'workorder'
        ? widget.home.workOrder
        : null;
    // The strip goes on the car the order is for — never the first car
    // when the order can't be matched (its side card shows instead).
    bool stripOn(int i) =>
        widget.withStrip &&
        order != null &&
        orderCar != null &&
        identical(cars[i], orderCar);
    final stripShown = List.generate(cars.length, stripOn).any((x) => x);
    // Large text: the card grows with the type instead of clipping it
    // (title, plate line and the strip's labels all scale), and the stats
    // column — the km and year the plate line and title already carry —
    // steps aside so the car keeps its stage.
    final textScale = (MediaQuery.textScalerOf(context).scale(10) / 10).clamp(
      1.0,
      3.0,
    );
    // A short window (phone landscape): the card stays above the floating
    // navigation's band (no tab over the car) and the km moves back into
    // the plate line, so the title band stays one line deep.
    final screenH = MediaQuery.sizeOf(context).height;
    final short = screenH < 480;
    final showStats = widget.stats && textScale <= 1.35 && !short;
    final baseHeight =
        (short ? math.min(widget.height, screenH - 140) : widget.height) +
        (textScale - 1) * (stripShown ? 300 : 150) +
        // r31 #40: names and labels wrap instead of «…» at the
        // accessibility sizes — room for their extra lines.
        (context.largeText ? 40 * textScale : 0);
    // The dots' band under the car (Fold_Open / Fold_Open_Narrow show them
    // there; the iPad boards have none).
    final dotsBand = cars.length > 1 && !widget.withStrip && !stripShown
        ? 26.0
        : 0.0;
    final pad = NarrowedWindow.of(context) != null ? 20.0 : 24.0;

    return LayoutBuilder(builder: (context, box) {
    // The card grows until the car's band holds the shared hero rule: the
    // title rows above, the strip and the dots below, the car between.
    final carAreaWidth = box.maxWidth.isFinite ? box.maxWidth : 600.0;
    // Generous bands (an over-estimate only centres the car in more room).
    final titleBand =
        ((widget.height < 240 ? 76.0 : 100.0) + (showStats ? 24 : 0)) *
        textScale;
    final stripBand = stripShown ? 156.0 * textScale : 0.0;
    // Never taller than most of the window: in a short window (phone
    // landscape) the card would run under the floating navigation.
    final cap = math.max(baseHeight, short ? 0.0 : screenH * widget.maxShare);
    final height = math.min(
      cap,
      math.max(
        baseHeight,
        2 * pad + titleBand + stripBand + heroCarBand(carAreaWidth) + dotsBand,
      ),
    );

    return Container(
      height: height,
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        // With a backdrop the title and strip bands are the photo's dark
        // stage colour, so their light text keeps its contrast.
        color: photoUrl != null ? MediaInk.photoDark : bg,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Stack(
        children: [
          // The model's backdrop photo fills the whole card behind the title,
          // the car and the strip (owner, 2026-11-14: «كانت كذا» — the
          // full-card backdrop is the approved look).
          if (photoUrl != null)
            Positioned.fill(
              child: HeroBackdropLayer(
                url: photoUrl,
                decodeWidth: 700,
                bottomScrim: true,
              ),
            ),
          PageView.builder(
            controller: _pages,
            itemCount: cars.length,
            onPageChanged: (i) {
              setState(() => _page = i);
              final vin = cars[i].vin;
              if ((vin ?? '').isNotEmpty) sl<ActiveCarCubit>().select(vin);
            },
            itemBuilder: (context, i) {
              final car = cars[i];
              final meter = car.meterReading;
              final title = car.carTitle(widget.lang);
              final modelLine = car.carSubtitle(widget.lang);
              return Semantics(
                button: true,
                label: [title, ?modelLine].join(', '),
                child: InkWell(
                  onTap: () {
                    sl<ActiveCarCubit>().select(car.vin);
                    showVehicleHubSheet(
                      context,
                      car: car,
                      onChanged: context.read<RegisteredHomeCubit>().load,
                    );
                  },
                  child: Padding(
                    // Fold_Open_Narrow: a 20px inset gives the title and the
                    // «في الورشة» pill a clear gap in the small card.
                    padding: EdgeInsets.all(
                      NarrowedWindow.of(context) != null ? 20 : 24,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Large text: the «في الورشة» status goes under
                        // the name, which keeps the card's full width.
                        Flex(
                          direction: context.largeText
                              ? Axis.vertical
                              : Axis.horizontal,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            expandedUnless(
                              context.largeText,
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Small cards (Fold_Open_Narrow, Duo
                                  // cover / book): a smaller name that may
                                  // wrap instead of «كراون...».
                                  WordSafeText(
                                    title,
                                    maxLines: context.lines(2),
                                    style: TextStyle(
                                      color: fg,
                                      // Fold_Open_Narrow: the narrowed
                                      // window's card is small too.
                                      fontSize:
                                          widget.height < 240 ||
                                              NarrowedWindow.of(context) !=
                                                  null
                                          ? 24
                                          : 30,
                                      fontWeight: FontWeight.w800,
                                      height: 1.2,
                                    ),
                                  ),
                                  // Nicknamed car: «model year» under it.
                                  if (modelLine != null)
                                    Text(
                                      modelLine,
                                      maxLines: context.lines(1),
                                      overflow: context.clip,
                                      style: TextStyle(
                                        color: muted,
                                        fontSize: TypeScale.body,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  // FeatureFlags.recalls: «استدعاء».
                                  RecallTag(car: car),
                                ],
                              ),
                            ),
                            if (orderCar != null && identical(orderCar, car)) ...[
                              const SizedBox(width: 10, height: 6),
                              Row(
                                children: [
                                  Icon(
                                    Icons.circle,
                                    size: 8,
                                    color: accent,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    // Fold_Open / Fold_Open_Narrow: the
                                    // short «في الورشة» leaves the title
                                    // and plate line room.
                                    isFoldOpen(context) ||
                                            NarrowedWindow.of(context) != null
                                        ? t.dashInWorkshopShort
                                        : t.dashInWorkshop,
                                    style: TextStyle(
                                      color: fg,
                                      fontSize: TypeScale.label,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                        // L_Fold_Open_Narrow: the plate / km line runs the
                        // card's full width under the title row (not beside
                        // the «في الورشة» pill), so it is not cut short.
                        // Then the stats (km, warranty or
                        // model year) at its end in the title band: the car
                        // below takes the card's full width (owner 11-02:
                        // the car is the hero; nothing beside or over it).
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                // Each part isolated (km stays with
                                // its number, the plate in order).
                                bidiJoin([
                                  if (car.plate(widget.lang).isNotEmpty)
                                    car.maskedPlate(widget.lang),
                                  // iPad_Home «ABC 12•• · فضي معدني»
                                  // (planned garage colour); the km
                                  // then lives in the stats only.
                                  if (car.color(widget.lang).isNotEmpty)
                                    car.color(widget.lang),
                                  if (meter != null &&
                                      meter > 0 &&
                                      (car.color(widget.lang).isEmpty ||
                                          !showStats))
                                    '${formatNumber(meter)} ${t.acKm}',
                                ]),
                                maxLines: context.lines(1),
                                overflow: context.clip,
                                style: TextStyle(
                                  color: muted,
                                  fontSize: TypeScale.label,
                                ),
                              ),
                            ),
                            if (showStats) ...[
                              const SizedBox(width: 16),
                              if (meter != null && meter > 0) ...[
                                stat(formatNumber(meter), t.acKm),
                                const SizedBox(width: 20),
                              ],
                              // iPad_Home: «حتى 2028 / الضمان» when the
                              // garage row carries the warranty end;
                              // otherwise the model year.
                              if (car.warrantyUntil != null)
                                stat(
                                  t.dashWarrantyUntil(
                                    '${car.warrantyUntil!.year}',
                                  ),
                                  t.dashWarranty,
                                )
                              else if ((car.year ?? '').isNotEmpty)
                                stat(car.year!, t.dashModelYear),
                            ],
                          ],
                        ),
                        // The car's stage spans the card's full width (the
                        // title and strip keep the card's inset): the 8:3
                        // box then takes kHeroCarWidthFactor of the card.
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, inner) => OverflowBox(
                              minWidth: inner.maxWidth + 2 * pad,
                              maxWidth: inner.maxWidth + 2 * pad,
                              // The shared home-hero rule: the 8:3 car box
                              // takes kHeroCarWidthFactor of its band, the
                              // dots keep their own band under it — nothing
                              // is drawn over the car.
                              child: CarStageBox(
                                bottom: dotsBand,
                                shadow: (car.image ?? '').trim().isNotEmpty,
                                photo: AppMedia(
                                  kind: isDark
                                      ? MediaKind.carHeroDark
                                      : MediaKind.carHero,
                                  url: car.image,
                                  decodeWidth: 520,
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (stripOn(i))
                          _DashStageStrip(order: order!, fg: fg, muted: muted),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          // iPad boards: no page dots on the hero (cars still swipe);
          // Fold_Open / Fold_Open_Narrow show them under the car.
          if (cars.length > 1 && !widget.withStrip)
            Positioned(
              // Dots move to the top edge while the strip owns the bottom.
              top: stripShown ? 12 : null,
              bottom: stripShown ? null : 12,
              left: 0,
              right: 0,
              child: Center(
                child: PageDots(
                  count: cars.length.clamp(0, 10),
                  index: _page.clamp(0, 9),
                  activeColor: accent,
                ),
              ),
            ),
        ],
      ),
    );
    });
  }
}

/// The work order inside the iPad car card (mockup iPad_Home): order
/// number + «التتبع الكامل», then the five ERP stages as dots on a line —
/// done = filled, current = brand ring, still to come = outline.
final class _DashStageStrip extends StatelessWidget {
  const _DashStageStrip({
    required this.order,
    required this.fg,
    required this.muted,
  });

  final WorkOrder order;
  final Color fg;
  final Color muted;

  // Planned live extras (FeatureFlags.liveTrackingDetails /
  // workshopDecisions): flags off → built with kNoHomeLive, no request.
  @override
  Widget build(BuildContext context) => HomeLiveBuilder(
    order: order,
    builder: (context, hl) => _build(context, hl),
  );

  Widget _build(BuildContext context, HomeLive hl) {
    final t = AppLocalizations.of(context);
    // The strip sits on the dash car card: the brand's DARK identity on
    // the dark card (board --acc-dark), the theme brand on the light one.
    final darkAccent = context.select(
      (settings.ThemeCubit c) => c.state.brand.colorFor(Brightness.dark),
    );
    final accent = Theme.of(context).brightness == Brightness.dark
        ? darkAccent
        : Theme.of(context).colorScheme.primary;
    // The strip's five columns keep the short «الدفع» (one line even at
    // large text); the full «بانتظار الدفع» is read out below.
    final p = OrderPresenter.workOrder(order);
    final labels = p.trackLabels(t, StageVocabulary.boardShort);
    final idx = p.stageIndex;
    final faint = fg.withValues(alpha: 0.24);
    final no = order.orderId ?? '';
    final lang = Localizations.localeOf(context).languageCode;
    // Boards iPad_Home / Duo_Inner_Home: «· فرع الخبر» and a time under each
    // stage (null → old layout, FeatureFlags.liveTrackingDetails off).
    final branch = hl.details?.branch(lang) ?? '';
    final times = [
      for (var i = 0; i < labels.length; i++)
        homeStageTime(t, hl, order, i, lang),
    ];
    return Semantics(
      container: true,
      label: '${no.isEmpty ? '' : t.todayWorkOrder(no)} · ${p.title(t, StageVocabulary.board)}',
      child: Container(
        margin: const EdgeInsets.only(top: 8),
        // Narrow side padding: «الفحص النهائي» fits one line at 13 pt.
        padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 8, 14),
        decoration: BoxDecoration(
          color: fg.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    [
                      no.isEmpty
                          ? p.title(t, StageVocabulary.boardShort)
                          : t.todayWorkOrder(no),
                      if (branch.isNotEmpty) branch,
                    ].join(' · '),
                    maxLines: context.lines(1),
                    overflow: context.clip,
                    style: TextStyle(
                      color: fg,
                      fontSize: TypeScale.bodyLarge,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: fg,
                    minimumSize: const Size(44, 44),
                  ),
                  onPressed: () => (order.guid ?? '').isNotEmpty
                      ? showJobCardPaySheet(context, guid: order.guid!)
                      : context.go(Routes.tracking),
                  child: Text(
                    t.dashFullTracking,
                    style: const TextStyle(
                      fontSize: TypeScale.body,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            // Stage labels stay on one line: step 13 → 11, then give the
            // current stage a double share (narrow iPad portrait beside the
            // rail). Large text may still wrap — nothing clips.
            LayoutBuilder(builder: (context, box) {
              final base = DefaultTextStyle.of(context).style;
              final scaler = MediaQuery.textScalerOf(context);
              final dir = Directionality.of(context);
              double widthOf(String text, double size) {
                final tp = TextPainter(
                  text: TextSpan(
                    text: text,
                    style: base.copyWith(
                        fontSize: size, fontWeight: FontWeight.w700),
                  ),
                  textDirection: dir,
                  textScaler: scaler,
                  maxLines: 1,
                )..layout();
                return tp.width;
              }

              bool fits(double size, int share) {
                final parts = labels.length - 1 + share;
                for (var i = 0; i < labels.length; i++) {
                  final col = box.maxWidth * (i == idx ? share : 1) / parts;
                  if (widthOf(labels[i], size) > col - 4) return false;
                }
                return true;
              }

              var size = 11.0;
              var share = 2;
              var found = false;
              search:
              for (final sh in const [1, 2]) {
                for (final s in const [13.0, 12.0, 11.0]) {
                  if (fits(s, sh)) {
                    size = s;
                    share = sh;
                    found = true;
                    break search;
                  }
                }
              }
              // 2× text: no column share keeps a stage word whole, so the
              // stages run down as a list (dot, word, time) at 13 pt.
              // 2× text: no column share keeps a stage word whole, so the
              // strip shows the current stage and «المرحلة n من N» only
              // (a five-row list ran over the car photo).
              if (!found && context.largeText) {
                return Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration:
                          BoxDecoration(shape: BoxShape.circle, color: accent),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: WordSafeText(
                        '${labels[idx]} · ${t.foldStageOf(idx + 1, labels.length)}',
                        style: TextStyle(
                          fontSize: TypeScale.label,
                          fontWeight: FontWeight.w700,
                          color: fg,
                        ),
                      ),
                    ),
                  ],
                );
              }
              return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < labels.length; i++)
                  Expanded(
                    flex: i == idx ? share : 1,
                    child: Column(
                      children: [
                        // Full column width: a loose Stack would size to the
                        // 16pt dot and clip the connector to it.
                        SizedBox(
                          height: 16,
                          width: double.infinity,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              if (i < labels.length - 1)
                                PositionedDirectional(
                                  start: 0,
                                  end: 0,
                                  child: FractionallySizedBox(
                                    alignment: AlignmentDirectional.centerEnd,
                                    widthFactor: 0.5,
                                    child: Container(
                                      height: 2,
                                      color: i < idx ? fg : faint,
                                    ),
                                  ),
                                ),
                              if (i > 0)
                                PositionedDirectional(
                                  start: 0,
                                  end: 0,
                                  child: FractionallySizedBox(
                                    alignment: AlignmentDirectional.centerStart,
                                    widthFactor: 0.5,
                                    child: Container(
                                      height: 2,
                                      color: i <= idx ? fg : faint,
                                    ),
                                  ),
                                ),
                              Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: i < idx
                                      ? fg
                                      : i == idx
                                      ? accent
                                      : Colors.transparent,
                                  border: Border.all(
                                    color: i < idx
                                        ? fg
                                        : i == idx
                                        ? accent
                                        : faint,
                                    width: 2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          labels[i],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: size,
                            // Board: one weight; the dot carries «now».
                            fontWeight: FontWeight.w700,
                            color: i <= idx ? fg : muted,
                          ),
                        ),
                        if ((times[i] ?? '').isNotEmpty)
                          Text(
                            times[i]!,
                            textAlign: TextAlign.center,
                            // Boards Duo_Inner_Home / iPad_Home: every
                            // time (and «الآن») in the same muted 12 pt;
                            // the dot alone marks the current stage.
                            style: TextStyle(
                              fontSize: size - 1,
                              color: muted,
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            );
            }),
          ],
        ),
      ),
    );
  }
}

/// Four service tiles under the car (mockup): book maintenance, parts for
/// my car, protection, my orders.
final class _DashTiles extends StatelessWidget {
  const _DashTiles({
    required this.home,
    required this.lang,
    this.subtitles = true,
    this.roomy = false,
    this.rows = false,
    this.centered = false,
  });

  /// Duo_Cover_Home: compact tiles — the brand-coloured icon centred over
  /// a one-line title (no subtitles).
  final bool centered;

  /// Fold_Open: the three actions as rows (icon, title + line, chevron)
  /// in one card instead of tiles.
  final bool rows;

  /// iPad_Portrait_Home (~121 px tiles under the hero): the full tile
  /// type and spacing instead of the narrow fallback.
  final bool roomy;

  final HomeState home;
  final String lang;

  /// iPad_Rail_Home: the tiles carry their titles only.
  final bool subtitles;

  // FeatureFlags.homeTileDetails: the kit / branch second lines; off →
  // built exactly as before, no request.
  @override
  Widget build(BuildContext context) {
    if (!FeatureSwitches.homeTileDetails) return _build(context, null);
    final brandKey = context.watch<settings.ThemeCubit>().state.brandKey;
    final active = resolveActiveCar(
      home.garage,
      brandKey,
      context.watch<ActiveCarCubit>().state,
    );
    return FutureBuilder<PartsMaintenanceKit?>(
      future: HomeTileKit.load(
        active?.modelCode,
        active?.vin,
        brandKey == 'lexus' ? 2 : 1,
      ),
      builder: (context, snap) => _build(context, snap.data),
    );
  }

  Widget _build(BuildContext context, PartsMaintenanceKit? kit) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final brandKey = context.watch<settings.ThemeCubit>().state.brandKey;
    final active = resolveActiveCar(
      home.garage,
      brandKey,
      context.watch<ActiveCarCubit>().state,
    );
    final carName = active == null
        ? ''
        : active.carTitle(lang);

    // Boards iPad_Home / Duo: «فرع الخبر» under the due service and
    // «⃀ 520 بدل 612» under the kit (FeatureFlags.homeTileDetails).
    final details = FeatureSwitches.homeTileDetails;
    final branch = details ? home.serviceBranch(lang) : '';
    final partsSub = details && kit != null
        ? t.homeTileKit(formatPrice(kit.km.toDouble()))
        : carName;
    final capStyle = TextStyle(fontSize: TypeScale.small, color: scheme.onSurfaceVariant);
    final Widget? branchLine =
        branch.isEmpty ? null : Text(branch, maxLines: context.lines(1), style: capStyle);
    final Widget? kitLine = !details || kit == null
        ? null
        : Text.rich(
            TextSpan(
              children: [
                TextSpan(text: formatPrice(kit.price)),
                const TextSpan(text: ' '),
                riyalSpan(fontSize: TypeScale.small, color: scheme.onSurfaceVariant),
                if (kit.priceBefore != null)
                  TextSpan(
                    text: ' ${t.homeTileInstead} '
                        '${formatPrice(kit.priceBefore!)}',
                  ),
              ],
            ),
            maxLines: context.lines(1),
            style: capStyle,
          );

    Widget tile(
      Object icon,
      String title,
      String sub,
      VoidCallback onTap,
      double tileWidth, {
      Widget? extra,
    }) =>
        Expanded(
          child: Material(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(22),
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: onTap,
              child: Builder(
                builder: (context) {
                  final box = BoxConstraints.tightFor(width: tileWidth);
                  // Below ~150 px (iPad portrait / fold beside the rail):
                  // tighter padding and a title stepped down until it
                  // fits one line — «قطع لسيارتي» never breaks mid-phrase.
                  // Large text may still wrap; nothing clips.
                  final narrow = !roomy && box.maxWidth < 150;
                  final pad = centered
                      ? 6.0
                      : narrow
                      ? 10.0
                      : roomy
                      ? 14.0
                      : 18.0;
                  final base = DefaultTextStyle.of(context).style;
                  final scaler = MediaQuery.textScalerOf(context);
                  final dir = Directionality.of(context);
                  double widthOf(double size) => (TextPainter(
                    text: TextSpan(
                      text: title,
                      style: base.copyWith(
                        fontSize: size,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    textDirection: dir,
                    textScaler: scaler,
                    maxLines: 1,
                  )..layout()).width;
                  final room = box.maxWidth - 2 * pad - 2;
                  var titleSize = narrow || centered ? 13.0 : 17.0;
                  for (final s in centered
                      ? const [14.0, 13.0]
                      : narrow
                      ? const [15.0, 14.0, 13.0]
                      : const [17.0, 16.0, 15.0, 14.0, 13.0]) {
                    if (widthOf(s) <= room) {
                      titleSize = s;
                      break;
                    }
                  }
                  // Board Duo_Cover_Home: 14×6 padding, the 24 pt icon in
                  // the brand colour centred 8 pt over a 14 pt title.
                  if (centered) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 16,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          HjIcon(icon, size: 24, color: scheme.primary),
                          const SizedBox(height: 8),
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: titleSize,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  return Padding(
                    padding: EdgeInsets.all(pad),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Align(
                          alignment: AlignmentDirectional.topStart,
                          child: HjIcon(
                            icon,
                            size: narrow ? 22 : 24,
                            color: scheme.onSurface,
                          ),
                        ),
                        SizedBox(height: narrow ? 10 : roomy ? 20 : 24),
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: titleSize,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (subtitles && sub.isNotEmpty)
                          _tileSub(context, sub, narrow, tileWidth, room,
                              scheme.onSurfaceVariant),
                        if (subtitles && extra != null) extra,
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        );

    if (rows) {
      final items = [
        (
          HjGlyph.calendar,
          t.wdBookService,
          home.nextPm?.nextServiceName(lang) ?? '',
          () => showMaintenanceBookingSheet(context, car: active),
        ),
        (
          HjGlyph.parts,
          t.hmPartsForMyCar,
          partsSub,
          () => context.push(Routes.parts),
        ),
        (
          HjIcons.chat,
          t.contactTitle,
          t.dashContactSub,
          () => context.push(Routes.contact),
        ),
      ];
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Material(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final (i, (icon, title, sub, onTap)) in items.indexed) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    indent: 16,
                    endIndent: 16,
                    color: scheme.outlineVariant.withValues(alpha: 0.6),
                  ),
                Semantics(
                  button: true,
                  child: InkWell(
                    onTap: onTap,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 60),
                      child: Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          16,
                          10,
                          12,
                          10,
                        ),
                        child: Row(
                          children: [
                            HjIcon(icon, size: 22, color: scheme.onSurface),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    title,
                                    style: const TextStyle(
                                      fontSize: TypeScale.bodyLarge,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  if (sub.isNotEmpty)
                                    Text(
                                      sub,
                                      style: TextStyle(
                                        fontSize: TypeScale.small,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Icon(
                              Directionality.of(context) == TextDirection.rtl
                                  ? Icons.chevron_left_rounded
                                  : Icons.chevron_right_rounded,
                              size: IconSizes.m,
                              color: scheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    List<Widget> tilesFor(double tw) => <Widget>[
      tile(
        HjGlyph.calendar,
        t.wdBookService,
        // Boards: the due service under «احجز صيانة».
        home.nextPm?.nextServiceName(lang) ?? '',
        () => showMaintenanceBookingSheet(context, car: active),
        tw,
        extra: branchLine,
      ),
      tile(
        HjGlyph.parts,
        t.hmPartsForMyCar,
        partsSub,
        () => context.push(Routes.parts),
        tw,
        extra: kitLine,
      ),
      // Boards iPad_Home / iPad_Rail_Home / Duo_Inner_Home: two tiles —
      // contact is the dashboard's own contact card beside them.
    ];
    Widget row(List<Widget> ts) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, w) in ts.indexed) ...[
            if (i > 0) const SizedBox(width: 12),
            w,
          ],
        ],
      ),
    );
    // Two across (iPad_Home / iPad_Rail_Home); the tile width (measured
    // outside the IntrinsicHeight row) sizes each title.
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: LayoutBuilder(
        builder: (context, box) =>
            row(tilesFor((box.maxWidth - 12) / 2)),
      ),
    );
  }
}

/// Contact card (mockup's advisor card): branches + message the team.
final class _DashContactCard extends StatelessWidget {
  const _DashContactCard({this.order});

  /// The car in the workshop, when there is one: once its advisor is known
  /// (FeatureFlags.liveTrackingDetails) the advisor card next to the
  /// approval card stands in for this generic card (boards iPad_Home,
  /// Duo_*_Home), so it is not shown twice.
  final WorkOrder? order;

  @override
  Widget build(BuildContext context) {
    final o = order;
    if (o == null || !HomeLiveData.enabled) return _card(context);
    return HomeLiveBuilder(
      order: o,
      builder: (context, hl) {
        final lang = Localizations.localeOf(context).languageCode;
        final a = hl.details?.advisor;
        if (a != null && a.name(lang).isNotEmpty) {
          return const SizedBox.shrink();
        }
        return _card(context);
      },
    );
  }

  Widget _card(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: softCardDecoration(context, radius: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: scheme.surfaceContainerHighest,
                child: Icon(
                  Icons.support_agent_rounded,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.contactTitle,
                      style: const TextStyle(
                        fontSize: TypeScale.bodyLarge,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      t.dashContactSub,
                      style: TextStyle(
                        fontSize: TypeScale.small,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Owner 11-02: side by side while both labels fit one line, else
          // stacked (the shared ActionPair rule).
          ActionPair(
            secondaryLabel: t.dashMessage,
            primaryLabel: t.a11yBranches,
            labelStyle:
                Theme.of(context).textTheme.labelLarge ?? const TextStyle(),
            // 8 pt padding, the 18 pt icon and its 8 pt gap.
            hPadding: 8 + 18 + 8,
            gap: 10,
            primaryStart: true,
            secondary: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              onPressed: () => context.push(Routes.contact),
              icon: const ChatBubbleIcon(size: 18),
              label: Text(t.dashMessage),
            ),
            primary: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              onPressed: () => showBranchesSheet(context),
              icon: const Icon(Icons.location_on_outlined, size: 18),
              label: Text(t.a11yBranches),
            ),
          ),
        ],
      ),
    );
  }
}

/// The mockup's iPad «اليوم» column beside every page (signed-in only):
/// the live workshop / booking card, next maintenance and contact. It
/// shares the registered-home payload (memory cache first, so opening a
/// page never waits on it).
final class TodayPanel extends StatelessWidget {
  const TodayPanel({super.key});

  /// Width of the column; the shell reserves it beside the page.
  static const double width = 320;

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthBloc b) => b.state.user);
    if (user == null) return const SizedBox.shrink();
    // The shell's shared registered-home cubit — no request of its own.
    return const _SharedHomeProvider(child: _TodayBody());
  }
}

final class _TodayBody extends StatelessWidget {
  const _TodayBody();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RegisteredHomeCubit>().state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    if (state.status != RegisteredHomeStatus.ready) {
      return const SizedBox.shrink();
    }
    final home = state.home;
    final live = home.cardKind == 'workorder' || home.cardKind == 'booking';
    return SafeArea(
      child: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(0, 12, 0, 40),
        children: [
          _TodayHeader(home: home, lang: lang),
          if (live) _DynamicCard(home: home, lang: lang),
          if (home.car != null)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 0),
              child: _ActiveCarCard(home: home, lang: lang),
            ),
          const Padding(
            padding: EdgeInsetsDirectional.fromSTEB(16, 12, 16, 0),
            child: _DashContactCard(),
          ),
        ],
      ),
    );
  }
}

/// "Today, Tuesday 20 October" — weekday + day + month, Western digits
/// (mockup), no comma in Arabic.
String todayDateLabel(DateTime d, String lang) => latinDigits(
  lang == 'ar'
      ? formatDate(d, DatePatterns.weekdayDayMonth, 'ar')
      : formatDate(d, DatePatterns.weekdayMonthDay, lang),
);

/// The «اليوم» column heading (mockup iPad_Home / iPad_Tracking): title at
/// the start, a muted line at the end — the live work order number while
/// the car is in the workshop, else today's date.
final class _TodayHeader extends StatelessWidget {
  const _TodayHeader({required this.home, required this.lang});

  final HomeState home;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now().toUtc().add(const Duration(hours: 3));
    // Boards: «اليوم» + today's date (the order number rides in the strip).
    final sub = todayDateLabel(now, lang);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Semantics(
            header: true,
            child: Text(
              t.notifToday,
              style: const TextStyle(fontSize: TypeScale.headline, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              sub,
              textAlign: TextAlign.end,
              style: TextStyle(fontSize: TypeScale.small, color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

/// iPad_Home bottom row: the top offer for the user's car as one compact
/// card — title, «لسيارتك · متبقٍ N يومًا», chevron — opening the offer.
final class _DashOfferCard extends StatelessWidget {
  const _DashOfferCard({
    required this.offer,
    required this.now,
    required this.lang,
    this.eyebrow = false,
    this.forCar = true,
    this.banner = true,
  });

  /// Boards iPad_Home / iPad_Rail_Home: a compact text row (title, «عرض
  /// لسيارتك · متبقٍ N يومًا», chevron) — no banner image.
  final bool banner;

  final SiteOffer offer;
  final DateTime now;
  final String lang;

  /// False for a brand offer with no car match (no «لسيارتك» line).
  final bool forCar;

  /// Fold_Open: the red «عرض لسيارتك» line above the title.
  final bool eyebrow;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final days = offerDaysLeft(offer.endDate, now);
    final sub = [
      if (forCar) t.offersForYourCar else if (offer.typeName(lang).isNotEmpty)
        offer.typeName(lang),
      if (days != null && days >= 0) t.storeOfferDaysLeft(days),
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Material(
        color: scheme.surface,
        borderRadius: Corners.card,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => showOfferDetailSheet(context, offer.slug),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Owner W11: the offer's full image as a wide banner
                  // (was a 56 pt thumbnail) — except the iPad dashboard's
                  // compact row (boards iPad_Home / iPad_Rail_Home).
                  if (banner) ...[
                    OfferBanner.of(offer, lang),
                    const SizedBox(height: 10),
                  ] else
                    const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(10, 0, 6, 6),
                    child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (eyebrow)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              t.homeOfferForCar,
                              style: TextStyle(
                                fontSize: TypeScale.small,
                                fontWeight: FontWeight.w700,
                                color: scheme.primary,
                              ),
                            ),
                          ),
                        Text(
                          offer.title(lang),
                          style: const TextStyle(
                            fontSize: TypeScale.bodyLarge,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          sub,
                          style: TextStyle(
                            fontSize: TypeScale.small,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(
                    // Mirrors itself in RTL, so it points to the start edge there.
                    Icons.chevron_right_rounded,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Test hooks for the iPad dashboard pieces (private to this library).
@visibleForTesting
Widget debugWideDashCarCard({
  required HomeState home,
  required String lang,
  double height = 404,
  bool withStrip = true,
}) =>
    _DashCarCard(home: home, lang: lang, height: height, withStrip: withStrip);

@visibleForTesting
Widget debugWideDashOfferCard({
  required SiteOffer offer,
  required DateTime now,
  required String lang,
}) => _DashOfferCard(offer: offer, now: now, lang: lang);

/// Half-open foldable, tabletop posture (mockup Fold_Half): the
/// glanceable part above the horizontal fold — the live workshop status
/// on a dark stage (live line, car, current stage, stage track). With no
/// job in the workshop it shows the «اليوم» column instead. Signed-in
/// only; shares the registered-home payload like [TodayPanel].
final class TabletopGlance extends StatelessWidget {
  const TabletopGlance({super.key, this.bars = false});

  /// Duo_Half_Tabletop_Home: the stages as five bars with the start / end
  /// labels (Orders and Fold_Half keep the dotted track).
  final bool bars;

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthBloc b) => b.state.user);
    if (user == null) return const SizedBox.shrink();
    // Shares the shell's registered-home cubit: flipping into tabletop
    // never fires another request.
    return _SharedHomeProvider(child: _GlanceBody(bars: bars));
  }
}

final class _GlanceBody extends StatelessWidget {
  const _GlanceBody({required this.bars});

  final bool bars;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RegisteredHomeCubit>().state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    if (state.status != RegisteredHomeStatus.ready) {
      return const SizedBox.shrink();
    }
    final home = state.home;
    final order = home.cardKind == 'workorder' ? home.workOrder : null;
    if (order == null) return const _TodayBody();
    // The phone home's short name («كامري 2024»), never the catalogue
    // description; the car's photo (silhouette when missing).
    // The order's own car (VIN, else plate) — never the active car.
    final p = OrderPresenter.homeWorkOrder(home, order);
    return TabletopWorkshopStatus(
      order: order,
      carName: p.carHeadline(lang),
      imageUrl: p.car?.image,
      showCar: true,
      // Duo_Half_Tabletop_Home: bars; Fold_Half: the dotted track.
      bars: bars && ShellNav.kindOf(context) == ShellNavKind.column,
    );
  }
}

/// The dark live-status stage of Fold_Half, from the work order alone:
/// the live line with the order number, the car, the current stage in
/// large type with "stage n of 5", and the five stages as a track.
/// Times per stage are not in the payload, so none are shown.
/// The workshop glance's car (Duo_Half_Tabletop_*, Fold_Half,
/// Duo_Land_Orders): the shared home-hero rule in a [width] band — the
/// 8:3 box at kHeroCarWidthFactor with its contact shadow, beside the
/// stage words, never under them.
final class _GlanceCar extends StatelessWidget {
  const _GlanceCar({required this.width, required this.url});

  final double width;
  final String? url;

  @override
  Widget build(BuildContext context) => SizedBox(
    key: const ValueKey('glance-car'),
    width: width,
    height: heroCarBand(width),
    child: CarStageBox(
      shadow: (url ?? '').trim().isNotEmpty,
      photo: AppMedia(
        kind: MediaKind.carHeroDark,
        url: url,
        decodeWidth: 340,
      ),
    ),
  );
}

final class TabletopWorkshopStatus extends StatelessWidget {
  const TabletopWorkshopStatus({
    super.key,
    required this.order,
    required this.carName,
    this.imageUrl,
    this.showCar = false,
    this.bars = false,
  });

  final WorkOrder order;
  final String carName;

  /// The car's photo between the stage and the end edge (a faint sedan
  /// when missing) — shown when [showCar].
  final String? imageUrl;
  final bool showCar;

  /// Five bars with start / end labels instead of the dotted track.
  final bool bars;

  // Planned live extras (FeatureFlags.liveTrackingDetails /
  // workshopDecisions): flags off → built with kNoHomeLive, no request.
  @override
  Widget build(BuildContext context) => HomeLiveBuilder(
    order: order,
    builder: (context, hl) => _build(context, hl),
  );

  Widget _build(BuildContext context, HomeLive hl) {
    final t = AppLocalizations.of(context);
    // Phase, stage words and action: the shared presenter.
    final p = OrderPresenter.workOrder(order);
    final labels = p.trackLabels(t, StageVocabulary.boardShort);
    final idx = p.stageIndex;
    // Boards Duo_Half_Tabletop_* / Fold_Half: in light mode the stage is
    // the phone hero's light grey with ink (like iPad_Home's car card); the
    // dark stage only in dark mode.
    final scheme = Theme.of(context).colorScheme;
    final light = Theme.of(context).brightness == Brightness.light;
    final ink = light ? scheme.onSurface : MediaInk.onMedia;
    final muted = light
        ? scheme.onSurfaceVariant
        : MediaInk.onMedia.withValues(alpha: 0.7);
    final orderNo = (order.orderId ?? '').trim();
    final lang = Localizations.localeOf(context).languageCode;
    final branch = hl.details?.branch(lang) ?? '';
    final live = [
      t.trackLive,
      if (orderNo.isNotEmpty) t.todayWorkOrder(orderNo),
      // Duo_Half_Tabletop_Home «· فرع الخبر» (liveTrackingDetails).
      if (branch.isNotEmpty) branch,
    ].join(' · ');
    // Duo_Half_Tabletop_*: beside a side system column the stage is an
    // inset rounded card; Fold_Half keeps it full-bleed.
    final inset = ShellNav.kindOf(context) == ShellNavKind.column;
    final stage = Container(
      decoration: BoxDecoration(
        gradient: light
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [MediaInk.heroLightCenter, MediaInk.heroLightEdge],
              )
            : const RadialGradient(
                center: Alignment(0, -0.4),
                radius: 1.2,
                colors: [MediaInk.panelHigh, MediaInk.stage],
              ),
      ),
      child: SafeArea(
        bottom: false,
        // Large text scrolls inside the half instead of overflowing it.
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            // Duo_Land_Orders (a ~490 card): 24 pt sides give the five
            // stage labels room for one line each.
            padding: box.maxWidth < 640
                ? const EdgeInsets.fromLTRB(24, 20, 24, 16)
                : const EdgeInsets.fromLTRB(40, 20, 40, 16),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (box.maxHeight - 36).clamp(0, double.infinity),
              ),
              child: IntrinsicHeight(
                child: _glanceColumn(
                  context,
                  hl,
                  live,
                  labels,
                  idx,
                  ink,
                  muted,
                  // Duo_Land_Orders: the card in a ~490 column.
                  compact: box.maxWidth < 640,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (!inset) return stage;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: MediaQuery.removePadding(
          context: context,
          removeTop: true,
          child: stage,
        ),
      ),
    );
  }

  Widget _glanceColumn(
    BuildContext context,
    HomeLive hl,
    String live,
    List<String> labels,
    int idx,
    Color ink,
    Color muted, {
    bool compact = false,
  }) {
    final t = AppLocalizations.of(context);
    final p = OrderPresenter.workOrder(order);
    final lang = Localizations.localeOf(context).languageCode;
    // Board --acc-dark on the dark stage: Toyota red, Lexus champagne (the
    // brand's dark identity) — never a hard-coded Toyota red.
    final darkAccent = context.select(
      (settings.ThemeCubit c) => c.state.brand.colorFor(Brightness.dark),
    );
    final accent = Theme.of(context).brightness == Brightness.light
        ? Theme.of(context).colorScheme.primary
        : darkAccent;
    // Duo_Half_Tabletop_Home / _Tracking (an inset card beside the side
    // column): a 34 pt one-line stage, the car mid-card, the ready time
    // («جاهزة / 4:30 م / اليوم») at the far end.
    // Large text: no car beside the stage title, which takes the row.
    final sideCar = showCar && !context.largeText;
    final duo =
        !compact && sideCar && ShellNav.kindOf(context) == ShellNavKind.column;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Duo_Land_Orders (compact): no live line — the order number and
        // branch are on the selected list row beside it.
        if (!compact)
        Row(
          children: [
            LiveDot(color: accent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                live,
                style: TextStyle(
                  color: ink,
                  fontSize: TypeScale.body,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            // Duo_Half_Tabletop_* / Fold_Half: the logos ride in the
            // stage's top row.
            if (!compact) ...[
              const SizedBox(width: 12),
              const _GlanceLogos(),
            ],
          ],
        ),
        const Spacer(),
        Row(
          children: [
            Expanded(
              flex: duo ? 3 : 1,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (carName.isNotEmpty || compact)
                    Text(
                      // Duo_Land_Orders: the eyebrow stays when the car's
                      // name is unknown («سيارتك الآن في»).
                      carName.isEmpty
                          ? t.hmYourCarNowIn
                          : t.hmCarNowIn(carName),
                      style: TextStyle(color: muted, fontSize: duo ? 14 : 15),
                    ),
                  Semantics(
                    header: true,
                    liveRegion: true,
                    child: Text(
                      p.title(t, StageVocabulary.board),
                      style: TextStyle(
                        color: ink,
                        fontSize: compact ? 30 : (duo ? 34 : 40),
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                  ),
                  if (!compact)
                    Text(
                      t.foldStageOf(idx + 1, labels.length),
                      style: TextStyle(color: muted, fontSize: TypeScale.body),
                    ),
                ],
              ),
            ),
            if (duo) ...[
              const SizedBox(width: 16),
              _GlanceCar(width: 280, url: imageUrl),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: hl.details?.etaAt == null
                      ? const SizedBox.shrink()
                      : HomeReadyAt(
                          eta: hl.details!.etaAt!,
                          color: ink,
                          muted: muted,
                          size: 34,
                          showDay: true,
                        ),
                ),
              ),
            ]
            // Fold_Half: the car sits between the stage title and the
            // ready time.
            else if (sideCar && !bars && !compact) ...[
              const SizedBox(width: 16),
              _GlanceCar(width: 320, url: imageUrl),
              const SizedBox(width: 16),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: hl.details?.etaAt == null
                      ? const SizedBox.shrink()
                      : HomeReadyAt(
                          eta: hl.details!.etaAt!,
                          color: ink,
                          muted: muted,
                          size: 40,
                          // Fold_Half: «اليوم» under the time.
                          showDay: true,
                        ),
                ),
              ),
            ] else if (hl.details?.etaAt != null) ...[
              const SizedBox(width: 12),
              HomeReadyAt(
                eta: hl.details!.etaAt!,
                color: ink,
                muted: muted,
                // Duo_Land_Orders: «جاهزة / 4:30 م» as large as the stage.
                size: compact ? 30 : 26,
              ),
            ],
            if (!duo && sideCar && bars && !compact) ...[
              const SizedBox(width: 16),
              _GlanceCar(width: 280, url: imageUrl),
            ],
          ],
        ),
        // Duo_Land_Orders (the card in a ~490 column): the car centred
        // under the stage line, clear of the title.
        // Large text: the car stays on the stage, centred under the title
        // (beside it the title broke into letters).
        if (showCar && (compact || context.largeText))
          Center(
            child: _GlanceCar(width: compact ? 260 : 240, url: imageUrl),
          ),
        const Spacer(),
        if (bars)
          _GlanceBars(order: order, labels: labels, accent: accent)
        else
        // The stage track: done = filled, now = brand ring, next =
        // outline — the label and weight carry the state too. 2× text: a
        // stage word too wide for its column runs the stages down instead
        // (no LayoutBuilder: the stage card is measured intrinsically).
        Builder(builder: (context) {
          // Large text: the current stage only (the title above) and a
          // compact «المرحلة n من N» — no five-word track to clip or break.
          if (context.largeText) {
            return compact
                ? Text(
                    t.foldStageOf(idx + 1, labels.length),
                    style: TextStyle(color: muted, fontSize: TypeScale.body),
                  )
                : const SizedBox.shrink();
          }
          return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, label) in labels.indexed)
              Expanded(
                child: Semantics(
                  label: label,
                  selected: i == idx,
                  excludeSemantics: true,
                  child: Column(
                    children: [
                      // Duo_Half_Tabletop_*: the dots sit on a connector
                      // (done segments solid, the rest faint).
                      SizedBox(
                        height: 22,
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
                                        : i <= idx
                                        ? ink
                                        : muted.withValues(alpha: 0.35),
                                  ),
                                ),
                                Expanded(
                                  child: Container(
                                    height: 2,
                                    color: i == labels.length - 1
                                        ? Colors.transparent
                                        : i < idx
                                        ? ink
                                        : muted.withValues(alpha: 0.35),
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                // Opaque so the connector stops at the ring.
                                color: i < idx
                                    ? ink
                                    : MediaInk.photoDark,
                                border: Border.all(
                                  color: i == idx
                                      ? accent
                                      : i < idx
                                      ? ink
                                      : muted,
                                  width: i == idx ? 3 : 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: i <= idx ? ink : muted,
                          // Duo_Land_Orders (~490 card): 12.5 pt keeps
                          // «الفحص النهائي» on one line.
                          fontSize: compact ? 12.5 : 14,
                          fontWeight: i == idx
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                      ),
                      // Stage times (FeatureFlags.liveTrackingDetails;
                      // null while off → nothing).
                      if ((homeStageTime(t, hl, order, i, lang) ?? '')
                          .isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          homeStageTime(t, hl, order, i, lang)!,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: muted, fontSize: TypeScale.small),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        );
        }),
      ],
    );
  }
}

/// Fold_Open: the car in the workshop as a vertical stage list — «سيارتك
/// الآن في» + the current stage, then the five stages on a track. Stage
/// times are not in the payload, so none are shown.
final class _FoldStageCard extends StatelessWidget {
  const _FoldStageCard({required this.order});

  final WorkOrder order;

  // Planned live extras (FeatureFlags.liveTrackingDetails /
  // workshopDecisions): flags off → built with kNoHomeLive, no request.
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
    final labels = p.trackLabels(t, StageVocabulary.boardShort);
    final idx = p.stageIndex;
    final faint = scheme.outline;
    final lang = Localizations.localeOf(context).languageCode;
    // Fold_Open: stage times and «جاهزة 4:30 م» (liveTrackingDetails).
    final times = [
      for (var i = 0; i < labels.length; i++)
        homeStageTime(t, hl, order, i, lang),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Material(
        color: scheme.surface,
        borderRadius: Corners.card,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.go(Routes.tracking),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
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
                                fontSize: 24,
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
                const SizedBox(height: 6),
                for (final (i, label) in labels.indexed)
                  Semantics(
                    label: label,
                    selected: i == idx,
                    excludeSemantics: true,
                    child: SizedBox(
                      height: 44,
                      child: Row(
                        children: [
                          SizedBox(
                            width: 16,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                // The track joins the dots.
                                Column(
                                  children: [
                                    Expanded(
                                      child: Container(
                                        width: 2,
                                        color: i == 0
                                            ? Colors.transparent
                                            : i <= idx
                                            ? scheme.onSurface
                                            : faint,
                                      ),
                                    ),
                                    Expanded(
                                      child: Container(
                                        width: 2,
                                        color: i == labels.length - 1
                                            ? Colors.transparent
                                            : i < idx
                                            ? scheme.onSurface
                                            : faint,
                                      ),
                                    ),
                                  ],
                                ),
                                Container(
                                  width: 16,
                                  height: 16,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: i < idx
                                        ? scheme.onSurface
                                        : scheme.surface,
                                    border: Border.all(
                                      color: i == idx
                                          ? scheme.primary
                                          : i < idx
                                          ? scheme.onSurface
                                          : faint,
                                      width: i == idx ? 3 : 2,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: TypeScale.body,
                              fontWeight: i == idx
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: i <= idx
                                  ? scheme.onSurface
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                          if ((times[i] ?? '').isNotEmpty) ...[
                            const Spacer(),
                            Text(
                              times[i]!,
                              style: TextStyle(
                                fontSize: TypeScale.label,
                                fontWeight: i == idx
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                                color: i == idx
                                    ? scheme.primary
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                // Awaiting payment: «الفاتورة جاهزة للدفع», the amount due
                // and «ادفع الآن» (nothing otherwise).
                OrderActionPanel(presentation: p),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


/// A dashboard tile's subtitle. Under ~110 px tiles (fold beside the rail)
/// it stays on one line: the full text if it fits, else the short form
/// without the leading word when what remains carries the number
/// («صيانة 45,000 كم» → «45,000 كم»), else nothing. Screen readers always
/// get the full text.
Widget _tileSub(
  BuildContext context,
  String sub,
  bool narrow,
  double tileWidth,
  double room,
  Color color,
) {
  // iPad_Portrait_Home's ~120 pt tiles: 12 pt keeps «صيانة 45,000 كم» and
  // «الفرع ومستشارك» on one line, as the board does.
  final style = TextStyle(
    fontSize: narrow
        ? 11
        : tileWidth < 150
        ? 12
        : 13,
    color: color,
  );
  if (tileWidth >= 110) return Text(sub, style: style);
  final base = DefaultTextStyle.of(context).style.merge(style);
  bool fits(String text) => (TextPainter(
    text: TextSpan(text: text, style: base),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout()).width <= room;
  if (fits(sub)) return Text(sub, style: style);
  final space = sub.indexOf(' ');
  final short = space > 0 ? sub.substring(space + 1).trim() : '';
  final shown = short.isNotEmpty &&
          RegExp(r'[0-9\u0660-\u0669]').hasMatch(short) &&
          fits(short)
      ? short
      : null;
  return Semantics(
    label: sub,
    child: ExcludeSemantics(
      child: shown == null ? const SizedBox.shrink() : Text(shown, style: style),
    ),
  );
}

/// Duo_Half_Tabletop_Home: the five stages as bars (done = white, now =
/// brand, next = faint) with «الاستلام <time>» at the start and the last
/// stage at the end. The stage name above carries the state in words.
final class _GlanceBars extends StatelessWidget {
  const _GlanceBars({
    required this.order,
    required this.labels,
    required this.accent,
  });

  final WorkOrder order;
  final List<String> labels;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final idx = OrderPresenter.workOrder(order).stageIndex;
    // Light mode: the stage is the light grey hero, so the bars and their
    // labels take ink (white on it read at ~1.3:1); dark: white on media.
    final scheme = Theme.of(context).colorScheme;
    final light = Theme.of(context).brightness == Brightness.light;
    final ink = light ? scheme.onSurface : MediaInk.onMedia;
    final muted = light
        ? scheme.onSurfaceVariant
        : MediaInk.onMedia.withValues(alpha: 0.7);
    final inAt = order.dateIn;
    final start = [
      labels.first,
      if (inAt != null && (inAt.hour != 0 || inAt.minute != 0))
        twelveHour(
          '${inAt.hour.toString().padLeft(2, '0')}:'
          '${inAt.minute.toString().padLeft(2, '0')}',
          lang,
        ),
    ].join(' ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Row(
            children: [
              for (var i = 0; i < labels.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: Container(
                    height: 5,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      color: i < idx
                          ? ink
                          : i == idx
                          ? accent
                          : ink.withValues(alpha: 0.25),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(start, style: TextStyle(color: muted, fontSize: TypeScale.label)),
            ),
            Text(labels.last, style: TextStyle(color: muted, fontSize: TypeScale.label)),
          ],
        ),
      ],
    );
  }
}

/// White roundel | dealer logo for the dark tabletop card.
final class _GlanceLogos extends StatelessWidget {
  const _GlanceLogos();

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final brandKey = context.watch<settings.ThemeCubit>().state.brandKey;
    final light = Theme.of(context).brightness == Brightness.light;
    final ink = Theme.of(context).colorScheme.onSurface;
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            brandKey == 'lexus'
                ? 'assets/logos/lexus-ico.png'
                : 'assets/logos/toyota-ico.png',
            height: 20,
            color: light ? null : MediaInk.onMedia,
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 8),
            width: 1,
            height: 16,
            color: (light ? ink : MediaInk.onMedia).withValues(alpha: 0.5),
          ),
          // Light stage: the dark wordmark (white was invisible on grey).
          Image.asset(
            'assets/logos/logo-${isRtl ? 'right' : 'left'}-${light ? 'black' : 'white'}.png',
            height: 20,
          ),
        ],
      ),
    );
  }
}
