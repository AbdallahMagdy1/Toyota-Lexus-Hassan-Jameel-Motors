import '../../../shared/layout/text_lines.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/network/connectivity_status.dart';
import '../../../shared/widgets/offline_state.dart'
    show OfflineAwareError, OfflineStaleBanner;
import '../../../core/utils/motion.dart';
import '../../online_store/presentation/widgets/online_store_states.dart';
import 'dart:async';
import 'dart:convert';
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;

import 'package:dio/dio.dart';
import 'widgets/order_car_line.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import '../../../core/format/app_dates.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/api_paths.dart';
import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/bidi.dart' show bidiJoin;
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/navigation/nav_model.dart';
import '../../../shared/layout/fold_layout.dart';
import '../../../shared/layout/fold_posture.dart';
import 'registered_home_view.dart'
    show
        OrdersLiveSplit,
        OrdersSplitScope,
        TabletopOrdersBottom,
        TodayPanel,
        isLiveJob;
import '../../../shared/navigation/shell_nav.dart';
import '../../../shared/widgets/app_header.dart';
import '../../../shared/widgets/segment_style.dart';
import '../../../shared/widgets/app_states.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../home/presentation/widgets/home_bits.dart';
import '../../settings/bloc/locale_cubit.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../jobcard/data/jobcard_events.dart';
import '../../jobcard/presentation/jobcard_pay_sheet.dart';
import '../../workshop/presentation/live_tracking_screen.dart';
import '../../workshop/presentation/work_order_pay_panel.dart';
import '../../../shared/widgets/time_pills.dart' show twelveHour;
import '../data/account_repository.dart';
import '../domain/account_models.dart';
import '../domain/order_presentation.dart';
import '../../online_store/data/online_store_repository.dart';
import '../../online_store/domain/pending_car_order.dart' show UserOrderRow;
import 'service_evaluation_sheet.dart';
import 'finance_requests_screen.dart' show FinanceRequest;
import '../../bookings/presentation/booking_bits.dart' show BookingsEntryCard;
import '../../../shared/motion/live_dot.dart';
import '../../../shared/motion/workshop_progress.dart';
import '../../../shared/motion/stagger_in.dart';
import '../../../shared/widgets/hj_car_icon.dart';
import '../../../shared/widgets/copyable_value.dart';
import '../../../core/design/tokens.dart';
import '../../../shared/contact/need_help_link.dart';
import '../../../shared/icons/hj_icons.dart';

/// Live service tracking — the old app's cycle rebuilt: initial snapshot
/// from /account/work-orders, then a live SSE stream (SQL trigger →
/// broadcaster → this screen). Falls back to a 30s refresh if the stream
/// drops; the backend stays the single source of state.
final class ServiceTrackingScreen extends StatelessWidget {
  const ServiceTrackingScreen({
    super.key,
    this.initialKind,
    this.initialRef,
    this.initialDone = false,
  });

  /// Opens on «المكتملة» (the home «سجل الصيانة» entry).
  final bool initialDone;

  /// Push deep link (/tracking?kind=&ref=): open the hub on this kind's chip
  /// (maintenance | protection | order | finance) …
  final String? initialKind;

  /// … and scroll to + highlight the order whose RefNo (or reservation /
  /// reception / job-order no. / GUID) matches.
  final String? initialRef;

  @override
  Widget build(BuildContext context) {
    // Tabletop posture (Duo_Half_Tabletop_Tracking): the shell shows the
    // live status above the crease; below it, the job's actions instead
    // of the order list.
    final signedIn = context.select(
      (AuthBloc b) => b.state.status == AuthStatus.authenticated,
    );
    final list = BlocProvider(
      create: (_) => _TrackingCubit(),
      child: _View(
        initialKind: initialKind,
        initialRef: initialRef,
        initialDone: initialDone,
      ),
    );
    if (signedIn && FoldPosture.of(context).isTabletop) {
      return TabletopOrdersBottom(list: list);
    }
    // Duo_Land_Orders: ≥ 840 wide with the navigation in the side system
    // column — the car in the workshop beside the list.
    if (signedIn &&
        ShellNav.kindOf(context) == ShellNavKind.column &&
        MediaQuery.sizeOf(context).width >= 840) {
      return OrdersLiveSplit(list: list);
    }
    // iPad portrait and an unfolded fold narrowed beside the rail
    // (Fold 690): the list and «اليوم» one pane each, like Fold 820
    // (where the shell already splits).
    if (signedIn && ordersTodaySplitFor(
          window: MediaQuery.sizeOf(context),
          narrowedFrom: NarrowedWindow.of(context),
        )) {
      return LayoutBuilder(
        builder: (context, box) =>
            box.maxWidth >= ordersTodaySplitMinWidth(context)
                ? FoldPanes(start: list, end: const TodayPanel())
                : list,
      );
    }
    return list;
  }

  /// The narrowest page that still gets the two panes: a fold narrowed
  /// beside the rail (~580 at 690) splits; an iPad-portrait page needs
  /// the wide-layout width (the shell's 600 column stays one list).
  static double ordersTodaySplitMinWidth(BuildContext context) =>
      NarrowedWindow.of(context) != null ? 540 : kWideLayoutMinWidth;
}

/// Whether Orders splits into the list + «اليوم» itself: an iPad-portrait
/// window, or an open fold (not a book window) that the shell narrowed
/// beside the rail. Fold 820 is split by the shell, phones and book
/// windows (Duo inner) keep the list. Window sizes only.
@visibleForTesting
bool ordersTodaySplitFor({required Size window, Size? narrowedFrom}) {
  if (narrowedFrom != null) return FoldWindowRestore.restores(narrowedFrom);
  return appLayoutFor(window) == AppLayout.tabletPortrait;
}

final class _TrackingState extends Equatable {
  const _TrackingState({
    this.loading = true,
    this.orders = const [],
    this.live = false,
  });

  final bool loading;
  final List<WorkOrder> orders;
  final bool live; // SSE stream connected

  @override
  List<Object?> get props => [loading, orders, live];
}

/// Bumped on every live SSE event so the orders-tracking hub refetches.
final ValueNotifier<int> _hubRefresh = ValueNotifier(0);

final class _TrackingCubit extends Cubit<_TrackingState> {
  _TrackingCubit() : super(const _TrackingState()) {
    _custId = sl<AuthBloc>().state.user?.custId ?? '';
    _userId = sl<AuthBloc>().state.user?.userId ?? 0;
    _load();
    _listen();
    // A job card paid in the app: re-pull the work orders and the hub.
    JobCardEvents.paid.addListener(_onPaid);
    // Safety net: refresh the snapshot periodically if the stream is down.
    _poll = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!state.live && !isClosed) _load();
    });
  }

  late final String _custId;
  late final int _userId;
  Timer? _poll;
  CancelToken? _sse;

  Future<void> _load() async {
    if (_custId.isEmpty) {
      emit(const _TrackingState(loading: false));
      return;
    }
    try {
      final res = await sl<ApiClient>().get<List<dynamic>>(
        '/api/app/account/work-orders',
        query: {'custId': _custId},
      );
      if (isClosed) return;
      emit(
        _TrackingState(
          loading: false,
          orders: (res.data ?? [])
              .whereType<Map<String, dynamic>>()
              .map(WorkOrder.fromJson)
              .toList(),
          live: state.live,
        ),
      );
    } on DioException {
      if (!isClosed) emit(_TrackingState(loading: false, live: state.live));
    }
  }

  /// SSE: parse `data: {...}` lines; each update refreshes the snapshot so
  /// the card always renders authoritative backend state.
  Future<void> _listen() async {
    if (_custId.isEmpty) return;
    while (!isClosed) {
      _sse = CancelToken();
      try {
        final res = await sl<ApiClient>().dio.get<ResponseBody>(
          ApiPaths.trackingStream,
          queryParameters: {
            'custId': _custId,
            if (_userId > 0) 'userId': _userId,
          },
          cancelToken: _sse,
          options: Options(
            responseType: ResponseType.stream,
            receiveTimeout: Duration.zero,
          ),
        );
        if (isClosed) return;
        emit(_TrackingState(loading: false, orders: state.orders, live: true));
        final stream = utf8.decoder
            .bind(res.data!.stream)
            .transform(const LineSplitter());
        await for (final line in stream) {
          if (isClosed) return;
          if (!line.startsWith('data:')) continue;
          try {
            final j =
                jsonDecode(line.substring(5).trim()) as Map<String, dynamic>;
            final kind = (j['kind'] ?? 'workorder').toString();
            // Any cycle event refreshes the tracking hub live.
            _hubRefresh.value++;
            if (kind == 'workorder') {
              // Re-pull the snapshot (authoritative), then ack the update.
              await _load();
              final orderId = j['maintenanceOrderId']?.toString();
              if (orderId != null) {
                await sl<ApiClient>().dio.post<Map<String, dynamic>>(
                  '/api/app/tracking/ack',
                  queryParameters: {'custId': _custId, 'orderId': orderId},
                );
              }
            }
          } catch (_) {}
        }
      } catch (_) {
        // stream dropped — retry with backoff
      }
      if (isClosed) return;
      emit(_TrackingState(loading: false, orders: state.orders, live: false));
      await Future<void>.delayed(const Duration(seconds: 8));
    }
  }

  /// Pull-to-refresh on Orders: the job snapshot and the tracking hub
  /// («is my car ready / did my payment land»), on demand.
  Future<void> refresh() async {
    _hubRefresh.value++;
    await _load();
  }

  void _onPaid() {
    if (!isClosed) refresh();
  }

  @override
  Future<void> close() {
    JobCardEvents.paid.removeListener(_onPaid);
    _poll?.cancel();
    _sse?.cancel();
    return super.close();
  }
}

final class _View extends StatelessWidget {
  const _View({this.initialKind, this.initialRef, this.initialDone = false});

  final bool initialDone;

  final String? initialKind;
  final String? initialRef;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final state = context.watch<_TrackingCubit>().state;

    final guest = context.select(
        (AuthBloc b) => b.state.status != AuthStatus.authenticated);
    // v49: طلباتي is a tab — brand header + a large page title, no back.
    // Duo_Inner_Orders: the page starts at the window top (the app's
    // column carries the status), the title centred in a 52 pt row 22 down.
    final title = Padding(
      padding: EdgeInsets.fromLTRB(context.rs(20),
          context.rs(ShellNav.appColumnOf(context) ? 31 : 10),
          context.rs(20), context.rs(ShellNav.appColumnOf(context) ? 22 : 12)),
      child: Semantics(
        header: true,
        container: true,
        child: Text(t.pfMyOrders,
            style: TextStyle(
                fontSize: context.rf(30),
                fontWeight: FontWeight.w800,
                height: 1.1)),
      ),
    );
    if (guest) {
      final fold = isFoldOpen(context);
      final guestChildren = <Widget>[
              // Mockup GuestOrders: list disc, «سجّل الدخول لمتابعة
              // طلباتك», the short promise, sign-in and create-account.
              // Board GuestOrders: the 76 pt grey disc with an ink glyph and
              // a 17 pt title (the shared state block).
              StoreStateMessage(
                icon: Icons.format_list_bulleted_rounded,
                title: t.ordGuestTitle,
                message: t.ordGuestBody,
              ),
              SizedBox(height: context.rs(18)),
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: Size.fromHeight(context.rs(52)),
                  shape: RoundedRectangleBorder(
                      borderRadius: Corners.control),
                  textStyle: TextStyle(
                    fontFamily: kAppFontFamily,
                    fontSize: context.rf(TypeScale.title),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: () => context.push(Routes.signIn),
                child: Text(t.iaSignIn),
              ),
              SizedBox(height: context.rs(8)),
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: Size.fromHeight(context.rs(48)),
                  foregroundColor: Theme.of(context).colorScheme.onSurface,
                  textStyle: TextStyle(
                    fontFamily: kAppFontFamily,
                    fontSize: context.rf(TypeScale.title),
                  ),
                ),
                onPressed: () => context.push(Routes.signUp),
                child: Text(t.ordGuestSignUp),
              ),
      ];
      final guestState = ListView(
        padding: EdgeInsets.fromLTRB(context.rs(16),
            context.rs(fold ? 76 : 110), context.rs(16), context.rs(120)),
        children: guestChildren,
      );
      // Fold_GuestOrders: the dealer logo, title and sign-in state in the
      // start pane; «ما ستتابعه هنا» (what the tab will track) beyond it.
      if (fold) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Column(children: [
                const SafeArea(bottom: false, child: DealerLogoHeader()),
                SizedBox(height: context.rs(22)),
                Align(alignment: AlignmentDirectional.centerStart, child: title),
                Expanded(child: guestState),
              ]),
            ),
            const Expanded(child: _GuestTrackList()),
          ],
        );
      }
      // iPad_GuestOrders (beside the sidebar): the sign-in state centred in
      // a 364 pt card, «ما ستتابعه هنا» beyond it.
      if (appLayoutOf(context).hasSideNav &&
          MediaQuery.sizeOf(context).width >= 1100) {
        final scheme = Theme.of(context).colorScheme;
        // Board: two equal columns under a title row that sits ~20 pt
        // lower than the page title elsewhere.
        return Column(children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.only(top: 20, bottom: 18),
              child: Align(
                  alignment: AlignmentDirectional.centerStart, child: title),
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                  context.rs(16), 0, 0, context.rs(16)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Container(
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: Corners.card,
                    ),
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ...guestChildren,
                          ],
                        ),
                      ),
                    ),
                  ),
                  ),
                  const Expanded(child: _GuestTrackList(topPad: 0)),
                ],
              ),
            ),
          ),
        ]);
      }
      return Column(children: [
        const AppHeader(showMenu: false),
        Align(alignment: AlignmentDirectional.centerStart, child: title),
        Expanded(child: guestState),
      ]);
    }

    // Inside the Duo_Land_Orders split the title row spans both panes.
    final split = OrdersSplitScope.of(context);
    return Column(
      children: [
        if (!split) ...[
          const AppHeader(showMenu: false),
          Align(alignment: AlignmentDirectional.centerStart, child: title),
        ],
        // r31 #29: orders are never cached, so offline says only that —
        // what is listed is from this session, not live.
        OfflineStaleBanner(
          padding: EdgeInsets.fromLTRB(
            context.rs(Space.l),
            0,
            context.rs(Space.l),
            context.rs(Space.m),
          ),
          onRetry: () {
            ConnectivityStatus.instance.retry();
            context.read<_TrackingCubit>().refresh();
          },
        ),
        Expanded(
          child: state.loading
              ? SkeletonList(itemCount: 4, itemHeight: context.rs(110))
              : RefreshIndicator(
                  onRefresh: context.read<_TrackingCubit>().refresh,
                  child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    context.rs(16),
                    0,
                    context.rs(16),
                    context.rs(110),
                  ),
                  children: [
                    // «حجوزاتي»: offer bookings (never in this hub) and
                    // the maintenance bookings' own tracking. Shows only
                    // once the customer has a booking.
                    const BookingsEntryCard(),
                    // The workshop job order is no longer listed separately
                    // here: it is one stage of the merged service journey
                    // below (App_ServiceJourney_View), so rendering it twice
                    // would show the same visit as two unrelated cards.
                    // WorkOrderCard still drives the home-screen hero card.
                    _OrdersTrackingSection(
                      initialKind: initialKind,
                      initialRef: initialRef,
                      initialDone: initialDone,
                      workOrders: state.orders,
                    ),
                  ],
                ),
                ),
        ),
      ],
    );
  }
}

/// Fold_GuestOrders end pane: «ما ستتابعه هنا» and the four cycles the
/// tab tracks once signed in (maintenance, purchase, finance, parts).
final class _GuestTrackList extends StatelessWidget {
  const _GuestTrackList({this.topPad = 108});

  /// Space above «ما ستتابعه هنا» (Fold: under the start pane's header;
  /// iPad: level with the sign-in card).
  final double topPad;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final rows = [
      (Icons.calendar_today_outlined, t.ordGuestMaint, t.ordGuestMaintSub),
      (HjGlyph.store, t.ordGuestBuy, t.ordGuestBuySub),
      (Icons.description_outlined, t.ordGuestFin, t.ordGuestFinSub),
      (HjGlyph.tool, t.ordGuestParts, t.ordGuestPartsSub),
    ];
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
            context.rs(16), context.rs(topPad), context.rs(16), context.rs(24)),
        children: [
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
                context.rs(4), 0, context.rs(4), context.rs(14)),
            child: Semantics(
              header: true,
              container: true,
              child: Text(t.ordGuestWhatTitle,
                  style: TextStyle(
                      fontSize: context.rf(TypeScale.title), fontWeight: FontWeight.w700)),
            ),
          ),
          Material(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(22),
            clipBehavior: Clip.antiAlias,
            child: Column(children: [
              for (final (i, (icon, label, sub)) in rows.indexed) ...[
                if (i > 0)
                  Divider(
                      height: 1,
                      indent: context.rs(16),
                      endIndent: context.rs(52),
                      color: scheme.outlineVariant.withValues(alpha: 0.6)),
                MergeSemantics(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                        horizontal: context.rs(16), vertical: context.rs(12)),
                    child: Row(children: [
                      iconGlyph(icon, size: 22, color: scheme.onSurfaceVariant),
                      SizedBox(width: context.rs(14)),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(label,
                                style: TextStyle(
                                    fontSize: context.rf(TypeScale.bodyLarge),
                                    fontWeight: FontWeight.w700)),
                            Text(sub,
                                style: TextStyle(
                                    fontSize: context.rf(TypeScale.small),
                                    color: scheme.onSurfaceVariant)),
                          ],
                        ),
                      ),
                    ]),
                  ),
                ),
              ],
            ]),
          ),
        ],
      ),
    );
  }
}

/// متابعة الطلبات — the unified tracker over the three cycles
/// (App_Orders_TrackingSnapshot): kind filter chips, stage progress per
/// order, status chip and payment shortcuts (Sadad / pay URL).
final class _OrdersTrackingSection extends StatefulWidget {
  const _OrdersTrackingSection({
    this.initialKind,
    this.initialRef,
    this.initialDone = false,
    this.workOrders = const [],
  });

  final bool initialDone;

  /// The open work orders (App_User_ActiveWorkOrders, the snapshot the
  /// screen's cubit already loads). One that no active journey row covers
  /// is listed under «الحالية» on its own — an order awaiting payment must
  /// never leave the tab empty.
  final List<WorkOrder> workOrders;

  final String? initialKind;
  final String? initialRef;

  @override
  State<_OrdersTrackingSection> createState() => _OrdersTrackingSectionState();
}

final class _OrdersTrackingSectionState extends State<_OrdersTrackingSection> {
  Future<List<TrackedOrder>>? _future;
  Future<List<FinanceRequest>>? _finFuture;

  /// Car purchase orders (GET /api/app/account/orders): the online car
  /// reservations / deposits the tracking list does not carry.
  Future<List<UserOrderRow>>? _carFuture;

  /// The customer's garage, to name each order's car by its VIN. Loaded
  /// once (the same GET the home uses); empty → the car line hides.
  List<GarageCar> _garage = const [];
  int _tab = 0; // legacy kind filter (deep links)
  bool _done = false; // mockup segment: active | completed

  // Deep-link target (push tap): the matching card gets this key, is scrolled
  // into view once, and stays highlighted for a few seconds.
  final _targetKey = GlobalKey();
  bool _scrolledToTarget = false;
  bool _highlight = false;
  Timer? _highlightTimer;

  @override
  void initState() {
    super.initState();
    _done = widget.initialDone;
    _tab = switch ((widget.initialKind ?? '').toLowerCase()) {
      'maintenance' => 1,
      'protection' => 2,
      'order' => 3,
      'finance' => 4,
      _ => 0,
    };
    _refetch();
    _loadGarage();
    // Live SSE events bump this — the hub refetches instantly.
    _hubRefresh.addListener(_refetch);
    JobCardEvents.paid.addListener(_refetch);
  }

  @override
  void dispose() {
    _highlightTimer?.cancel();
    _hubRefresh.removeListener(_refetch);
    JobCardEvents.paid.removeListener(_refetch);
    super.dispose();
  }

  /// True when [o] is the order the push pointed at — the RefNo the backend
  /// sends, or any of the card's other identifiers.
  bool _isTarget(TrackedOrder o) {
    final ref = (widget.initialRef ?? '').trim().toLowerCase();
    if (ref.isEmpty) return false;
    return [
      o.refNo,
      o.guid,
      o.reservationNo,
      o.receptionNo,
      o.jobOrderNo,
    ].any((v) => (v ?? '').trim().toLowerCase() == ref);
  }

  /// Once the target card is laid out: scroll to it and pulse the highlight.
  void _revealTarget() {
    if (_scrolledToTarget) return;
    _scrolledToTarget = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _targetKey.currentContext;
      if (ctx == null || !mounted) return;
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
        alignment: 0.15,
      );
      setState(() => _highlight = true);
      _highlightTimer = Timer(const Duration(seconds: 4), () {
        if (mounted) setState(() => _highlight = false);
      });
    });
  }

  /// Background enrichment of the Orders tab (the «تمويل» chip): a failed
  /// load hides the finance rows only; «طلبات التمويل» has its own error +
  /// retry (r31 #28).
  static Future<List<FinanceRequest>> _fetchFinance() async {
    final user = sl<AuthBloc>().state.user;
    if (user == null) return const [];
    try {
      final res = await sl<ApiClient>().get<List<dynamic>>(
        ApiPaths.financeRequests,
        query: {
          'userId': user.userId,
          if ((user.phone ?? '').isNotEmpty) 'phone': user.phone,
        },
      );
      return (res.data ?? [])
          .whereType<Map<String, dynamic>>()
          .map(FinanceRequest.fromJson)
          .toList();
    } on DioException {
      return const [];
    }
  }

  /// Background enrichment: car names on the order cards (r31 #28).
  Future<void> _loadGarage() async {
    final user = sl<AuthBloc>().state.user;
    if (user == null || user.userId <= 0) return;
    final g = await AccountRepository(sl<ApiClient>()).garage(user.userId);
    if (mounted && g.isNotEmpty) setState(() => _garage = g);
  }

  void _refetch() {
    final user = sl<AuthBloc>().state.user;
    if (user == null) return;
    setState(() {
      _future = AccountRepository(
        sl<ApiClient>(),
      ).ordersTracking(
        userId: user.userId,
        custId: user.custId,
        strict: true,
      );
      _finFuture = _fetchFinance();
      _carFuture = OnlineStoreRepository(sl<ApiClient>()).myOrders(user.userId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;
    if (_future == null) return const SizedBox.shrink();

    return FutureBuilder<List<FinanceRequest>>(
      future: _finFuture,
      builder: (context, finSnap) => FutureBuilder<List<TrackedOrder>>(
      future: _future,
      builder: (context, snap) {
        final all = snap.data ?? const <TrackedOrder>[];
        // Every row through the shared presenter: its own car, phase,
        // action and tab («الحالية» / «المكتملة»).
        final rows = [
          for (final o in all)
            (order: o, p: OrderPresenter.tracked(o, garage: _garage)),
        ];
        // Finance applications follow the same tab rule (a rejected one is
        // finished, never «الحالية»).
        final fin = [
          for (final r in finSnap.data ?? const <FinanceRequest>[])
            if (OrderPresenter.finance(r).listedActive != _done) r,
        ];
        OrderType? typeOfTab(int tab) => switch (tab) {
          1 => OrderType.serviceBooking,
          2 => OrderType.protection,
          3 => OrderType.carDeposit,
          5 => OrderType.partsOrder,
          _ => null,
        };
        final tabType = typeOfTab(_tab);
        final byKind = tabType == null
            ? rows
            : rows.where((r) => r.p.type == tabType).toList();
        // v49 type chips — client-side over the data that exists; a chip
        // with nothing behind it is hidden (finance has no "completed").
        // Open work orders no active journey row covers (they are active by
        // definition: the proc returns only open ERP statuses).
        final jobs = _done
            ? const <WorkOrder>[]
            : uncoveredWorkOrders(widget.workOrders, all);
        final showJobs = jobs.isNotEmpty && (_tab == 0 || _tab == 1);
        bool has(OrderType type) =>
            rows.any((r) => r.p.type == type && r.p.listedActive != _done) ||
            (type == OrderType.serviceBooking && jobs.isNotEmpty);
        final allCount =
            rows.where((r) => r.p.listedActive != _done).length +
            jobs.length +
            fin.length;
        final chips = <(int, String)>[
          (0, allCount > 0 ? t.iaOrdAllCount(allCount) : t.iaOrdAll),
          if (has(OrderType.serviceBooking) || _tab == 1) (1, t.iaOrdMaint),
          if (has(OrderType.protection) || _tab == 2) (2, t.ghSvcProtection),
          if (has(OrderType.carDeposit) || _tab == 3) (3, t.iaOrdPurchase),
          if (fin.isNotEmpty || _tab == 4) (4, t.iaOrdFinance),
          if (has(OrderType.partsOrder) || _tab == 5) (5, t.iaOrdParts),
        ];
        final filtered = [
          for (final r in byKind)
            if (r.p.listedActive != _done) r,
        ];
        // Duo_Land_Orders: the job shown in the live pane beside the list.
        final split = OrdersSplitScope.of(context);
        final liveJob = split ? OrdersSplitScope.workOrderOf(context) : null;
        // Show the first 20 — plus the deep-linked order if it sits further down.
        final shown = filtered.take(20).toList();
        final target = filtered.where((r) => _isTarget(r.order)).firstOrNull;
        if (target != null && !shown.contains(target)) shown.add(target);
        if (target != null && snap.connectionState == ConnectionState.done) {
          _revealTarget();
        }

        // iPad_Orders «تصفية الطلبات»: the same filters as the side
        // navigation's CONTEXT group — active, completed, then the kinds.
        final kindChips = [for (final c in chips) if (c.$1 != 0) c];
        Object kindIcon(int k) => switch (k) {
          1 => HjGlyph.tool,
          2 => HjGlyph.shieldCheck,
          3 => Icons.shopping_bag_outlined,
          4 => Icons.account_balance_outlined,
          _ => HjGlyph.parts,
        };
        final navGroup = NavContextGroup(
          title: t.navCtxOrdersFilter,
          icon: Icons.tune_rounded,
          selected: _tab == 0
              ? (_done ? 1 : 0)
              : 2 + kindChips.indexWhere((c) => c.$1 == _tab),
          items: [
            NavContextItem(
              label: t.trkTabActive,
              icon: Icons.assignment_outlined,
              onTap: () => setState(() {
                _done = false;
                _tab = 0;
              }),
            ),
            NavContextItem(
              label: t.trkTabDone,
              icon: Icons.check_circle_outline_rounded,
              onTap: () => setState(() {
                _done = true;
                _tab = 0;
              }),
            ),
            for (final (k, label) in kindChips)
              NavContextItem(
                label: label,
                icon: kindIcon(k),
                onTap: () => setState(() => _tab = k),
              ),
          ],
        );

        return ProvideNavContext(
          group: navGroup,
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Mockup: one segmented control — active | completed.
            // Mockup .seg: iOS segmented control — 10px radius, 3px inset,
            // the selected segment white with a hairline shadow.
            // Duo_Inner_Orders (a page ≥ 520 wide): the type chips share the
            // control's row, at its end; phones keep them on their own row.
            LayoutBuilder(builder: (context, box) {
              // The shared segmented look: systemFill track, the raised
              // thumb with a check and a bold label, `selected` semantics.
              final seg = SegmentTrack(
                labels: [t.trkTabActive, t.trkTabDone],
                selected: _done ? 1 : 0,
                onSelected: (i) => setState(() {
                  _done = i == 1;
                  if (_tab == 4) _tab = 0;
                }),
              );
              final chipRow =
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  for (final (k, label) in chips)
                    Padding(
                      padding: EdgeInsetsDirectional.only(end: context.rs(8)),
                      // Mockup .chip: 44 tall, 14px side padding, 14px text;
                      // the shared choice chip when picked.
                      child: SegmentOption(
                        label: label,
                        selected: _tab == k,
                        onTrack: false,
                        radius: Corners.pill,
                        hPadding: 14,
                        onTap: () => setState(() => _tab = k),
                      ),
                    ),
                ]),
              );
              // Duo_Land_Orders: beside the live job the list column shows
              // the segmented control only (a deep-linked filter keeps its
              // chips so it can be cleared).
              final showChips = chips.length > 1 && (!split || _tab != 0);
              if (box.maxWidth >= 520 && showChips) {
                // Duo_Inner_Orders: the chips sit beside the control when
                // they all fit; otherwise they wrap whole onto their own
                // row under it — never clipped mid-chip at the edge.
                return Padding(
                  padding: EdgeInsets.only(bottom: context.rs(12)),
                  child: SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      spacing: context.rs(12),
                      runSpacing: context.rs(12),
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(width: 240, child: seg),
                        chipRow,
                      ],
                    ),
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  seg,
                  SizedBox(height: context.rs(split ? 10 : 12)),
                  if (showChips) ...[
                    chipRow,
                    SizedBox(height: context.rs(12)),
                  ],
                ],
              );
            }),
            if (showJobs)
              for (final job in jobs)
                Padding(
                  key: ValueKey('wo-${job.guid ?? job.orderId}'),
                  padding: EdgeInsets.only(bottom: context.rs(10)),
                  child: _WorkOrderRow(order: job, lang: lang),
                ),
            if (_tab == 4)
              _FinanceMiniList(future: _finFuture, done: _done)
            else if (snap.connectionState != ConnectionState.done)
              SkeletonList(itemCount: 3, itemHeight: context.rs(90))
            // r31 #28: couldn't load ≠ «لا توجد طلبات».
            else if (snap.hasError)
              Padding(
                key: const ValueKey('orders-error'),
                padding: EdgeInsets.only(top: context.rs(48)),
                child: OfflineAwareError(
                  offlineTitle: t.stateErrorTitle,
                  onRetry: _refetch,
                  fallback: AppErrorState(
                    title: t.stateErrorTitle,
                    message: t.stateErrorBody,
                    retryLabel: t.stateRetry,
                    onRetry: _refetch,
                    compact: true,
                  ),
                ),
              )
            else if (filtered.isEmpty &&
                !showJobs &&
                (_tab != 0 || fin.isEmpty))
              // Mockup State_EmptyOrders: list icon disc, title, a short
              // explanation, "book a service" and a link to the other tab.
              Padding(
                padding: EdgeInsets.only(top: context.rs(96)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Board empty block: 76px neutral disc, ink icon.
                    StoreStateMessage(
                      icon: Icons.format_list_bulleted_rounded,
                      title: _done
                          ? t.trkEmptyDoneTitle
                          : t.trkEmptyActiveTitle,
                      message: _done
                          ? t.trkEmptyDoneBody
                          : t.trkEmptyActiveBody,
                    ),
                    if (!_done) ...[
                      SizedBox(height: context.rs(18)),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: Size.fromHeight(context.rs(52)),
                          shape: RoundedRectangleBorder(
                            borderRadius: Corners.control,
                          ),
                          textStyle: TextStyle(
                            fontFamily: kAppFontFamily,
                            fontSize: context.rf(TypeScale.title),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: () => context.push(Routes.maintenance),
                        child: Text(t.trkEmptyBook),
                      ),
                      SizedBox(height: context.rs(8)),
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: Size.fromHeight(context.rs(48)),
                          foregroundColor: scheme.onSurface,
                          textStyle: TextStyle(
                            fontFamily: kAppFontFamily,
                            fontSize: context.rf(TypeScale.title),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        onPressed: () => setState(() => _done = true),
                        child: Text(t.trkEmptyShowDone),
                      ),
                    ],
                  ],
                ),
              )
            else
              // First appearance staggers in (once per mount, plain Column).
              for (final (i, (order: o, p: p)) in shown.indexed)
                Padding(
                  key: identical(o, target?.order) ? _targetKey : null,
                  padding: EdgeInsets.only(bottom: context.rs(10)),
                  child: AnimatedContainer(
                    duration: context.motion(const Duration(milliseconds: 350)),
                    decoration: BoxDecoration(
                      borderRadius: Corners.card,
                      // Duo_Land_Orders: the order open in the live pane
                      // carries a 1.5 pt ink ring.
                      border: identical(o, target?.order) && _highlight
                          ? Border.all(width: 2, color: scheme.primary)
                          : isLiveJob(o, liveJob)
                          ? Border.all(width: 1.5, color: scheme.onSurface)
                          : Border.all(width: 2, color: Colors.transparent),
                    ),
                    child: StaggerIn(
                      index: i,
                      child: _TrackedOrderCard(
                        order: o,
                        presentation: p,
                        lang: lang,
                      ),
                    ),
                  ),
                ),
            if (_tab == 0 || _tab == 3)
              CarOrdersMiniList(
                future: _carFuture,
                done: _done,
                // A car order the tracking list already shows stays once.
                known: {
                  for (final r in rows)
                    if (r.p.type == OrderType.carDeposit) r.p.reference,
                },
              ),
            if (_tab == 0) _FinanceMiniList(future: _finFuture, done: _done),
          ],
        ),
        );
      },
    ),
    );
  }
}

/// Car purchase orders inside «طلباتي» (the «الشراء» chip and «الكل»),
/// from /api/app/account/orders through [OrderPresenter.userOrder]: the
/// order, its phase title and, while a deposit awaits payment, the amount.
@visibleForTesting
final class CarOrdersMiniList extends StatelessWidget {
  const CarOrdersMiniList({
    required this.future,
    this.done = false,
    this.known = const {},
    super.key,
  });

  final Future<List<UserOrderRow>>? future;
  final bool done;

  /// References already listed by the tracking rows.
  final Set<String> known;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final scheme = Theme.of(context).colorScheme;
    return FutureBuilder<List<UserOrderRow>>(
      future: future,
      builder: (context, snap) {
        final items =
            [
                  for (final r in snap.data ?? const <UserOrderRow>[])
                    (r: r, p: OrderPresenter.userOrder(r)),
                ]
                .where(
                  (x) =>
                      x.p.listedActive != done &&
                      (x.p.reference.isEmpty || !known.contains(x.p.reference)),
                )
                .toList();
        if (items.isEmpty) return const SizedBox.shrink();
        return Column(
          children: [
            for (final (r: r, p: p) in items.take(10))
              Padding(
                key: ValueKey('car-order-${p.reference}'),
                padding: EdgeInsets.only(bottom: context.rs(10)),
                child: Container(
                  padding: EdgeInsets.all(context.rs(16)),
                  decoration: softCardDecoration(context, radius: Radii.card),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (lang == 'ar'
                                      ? r.descriptionAr
                                      : r.descriptionEn) ??
                                  r.descriptionAr ??
                                  t.iaOrdPurchase,
                              maxLines: context.lines(2),
                              overflow: context.clip,
                              style: TextStyle(
                                fontSize: context.rf(TypeScale.bodyLarge),
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (p.reference.isNotEmpty) ...[
                              SizedBox(height: context.rs(4)),
                              Text(
                                p.reference,
                                textDirection: TextDirection.ltr,
                                style: TextStyle(
                                  fontSize: context.rf(TypeScale.small),
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      SizedBox(width: context.rs(10)),
                      Text(
                        p.title(t, StageVocabulary.tracking),
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          fontWeight: FontWeight.w700,
                          color: scheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Compact finance-request cards inside the tracking hub (التمويل chip).
/// Tapping opens the full finance tracker screen.
final class _FinanceMiniList extends StatelessWidget {
  const _FinanceMiniList({required this.future, this.done = false});

  final Future<List<FinanceRequest>>? future;

  /// «المكتملة»: the finished applications (approved stays active until
  /// the purchase; a rejected one is finished).
  final bool done;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;

    return FutureBuilder<List<FinanceRequest>>(
      future: future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return SkeletonList(itemCount: 2, itemHeight: context.rs(90));
        }
        final items = [
          for (final r in snap.data ?? const <FinanceRequest>[])
            (r: r, p: OrderPresenter.finance(r)),
        ].where((x) => x.p.listedActive != done).toList();
        if (items.isEmpty) return const SizedBox.shrink();
        return Column(
          children: [
            for (final (r: r, p: p) in items.take(10))
              Padding(
                padding: EdgeInsets.only(bottom: context.rs(10)),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => context.push(Routes.financeRequests),
                  // Mockup row: "طلب تمويل · الراجحي" + status at the end,
                  // the car under it.
                  child: Container(
                    padding: EdgeInsets.all(context.rs(16)),
                    decoration: softCardDecoration(context, radius: 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t.trkFinanceTitle(r.bankName(lang)),
                                maxLines: context.lines(1),
                                overflow: context.clip,
                                style: TextStyle(
                                  fontSize: context.rf(TypeScale.bodyLarge),
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(height: context.rs(4)),
                              Text(
                                // Orders board: while the bank decides, the
                                // row says what happens next instead of
                                // the car.
                                p.phase ==
                                        const OrderInProgress(
                                          OrderWorkStep.atBank,
                                        )
                                    ? t.ordFinAtBankSub
                                    : r.vehicleName(lang),
                                maxLines: context.lines(1),
                                overflow: context.clip,
                                style: TextStyle(
                                  fontSize: context.rf(TypeScale.small),
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: context.rs(10)),
                        // Orders board: «لدى البنك» (short) on the row;
                        // an unknown status is «قيد المعالجة».
                        Text(
                          p.title(t, StageVocabulary.financeRow),
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            fontWeight: FontWeight.w600,
                            color: r.rejected
                                ? scheme.error
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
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

/// The stage rail: one dot per stage, filled up to the current one, with the
/// reached stages joined by a solid connector. Canceled journeys render the
/// whole rail muted — the car never got further than where it stopped.
/// The Orders boards (Toyota and Lexus alike) draw a service journey as
/// five segments — received, in progress, final check, ready, handed over —
/// like the home live card.
const int kBoardStageCount = 5;

/// Maps the backend's seven journey stages (booked, received, agreement,
/// in progress, quality, ready, delivered) onto the boards' five segments.
@visibleForTesting
int boardStageOf(int journeyStage) =>
    const [0, 0, 1, 1, 2, 3, 4][journeyStage.clamp(0, 6)];

final class _StageRail extends StatelessWidget {
  const _StageRail({required this.order, required this.presentation});

  final TrackedOrder order;
  final OrderPresentation presentation;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final active = order.isCanceled
        ? scheme.onSurface.withValues(alpha: 0.35)
        : scheme.primary;
    final idle = scheme.onSurface.withValues(alpha: 0.15);

    final idx = boardStageOf(presentation.stageIndex);

    // Mockup: a segmented bar — done segments in ink, the current one in
    // brand, the rest on the hairline colour. The fill sweeps up to the
    // current stage when shown / when the stage advances.
    // MOTION_V49 #8: a quiet stepped line (400 ms fill, nothing repeats).
    return WorkshopProgress(
      segmented: true,
      count: kBoardStageCount,
      current: idx,
      trackColor: order.isCanceled ? idle : scheme.outlineVariant,
      colorOf: (i) => order.isCanceled
          ? active
          : i < idx
          ? scheme.onSurface
          : scheme.primary,
    );
  }
}

final class _TrackedOrderCard extends StatelessWidget {
  const _TrackedOrderCard({
    required this.order,
    required this.presentation,
    required this.lang,
  });

  final TrackedOrder order;

  /// [order] through the shared presenter: its car, phase, title, amount,
  /// plate and action.
  final OrderPresentation presentation;
  final String lang;

  /// [child] with a long-press copy of the order's job order / reference
  /// number (none: [child] as is).
  static Widget _refCopy(TrackedOrder o, AppLocalizations t, Widget child) {
    final job = (o.jobOrderNo ?? '').trim();
    final ref = (o.refNo ?? '').trim();
    if (job.isEmpty && ref.isEmpty) return child;
    return LongPressCopy(
      label: job.isNotEmpty ? t.cpyJobCardNo : t.cpyOrderNo,
      value: job.isNotEmpty ? job : ref,
      child: child,
    );
  }

  /// Rsrv-… → Rec-… → JobOrd-… so the customer can quote whichever number
  /// the branch asks for.
  Widget _chain(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final refs = [
      order.reservationNo,
      order.receptionNo,
      order.jobOrderNo,
    ].where((r) => (r ?? '').isNotEmpty).cast<String>().toList();
    if (refs.length < 2) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(top: context.rs(8)),
      child: Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          for (final r in refs)
            // Long-press copies the number the branch asks for.
            LongPressCopy(
              label: AppLocalizations.of(context).cpyReference,
              value: r,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: context.rs(7),
                  vertical: context.rs(3),
                ),
                decoration: BoxDecoration(
                  color: scheme.onSurface.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  r,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.caption),
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final o = order;
    final p = presentation;
    // «12 أغسطس 2026» in the UI language, never the raw «2026-08-12».
    final date = o.orderDate == null
        ? ''
        : formatDate(o.orderDate!.toLocal(), DatePatterns.dayMonthYear, lang);
    final live = p.type == OrderType.serviceBooking && !o.isTerminal;
    // The server's status words, except that an order awaiting payment says
    // so (never «تم التسليم» while unpaid); none sent → the phase's title.
    final serverStatus = o.status(lang).trim();
    final statusText = p.awaitingPayment || serverStatus.isEmpty
        ? p.title(t, StageVocabulary.journey)
        : serverStatus;

    return _liveTap(context, o, p, Container(
      padding: EdgeInsets.all(context.rs(16)),
      decoration: softCardDecoration(context, radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Mockup: bold title, status at the end (red dot while live),
          // then the segmented bar and a muted detail line. Large text: the
          // status goes under the title, whole («الفحص / النهائي» wrapped).
          if (context.largeText)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  o.title(lang),
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.bodyLarge),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: context.rs(4)),
                Row(
                  children: [
                    if (live)
                      Padding(
                        padding: EdgeInsetsDirectional.only(end: context.rs(6)),
                        child: LiveDot(size: 7, color: scheme.primary),
                      ),
                    Expanded(
                      child: Text(
                        statusText,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.label),
                          fontWeight: FontWeight.w700,
                          color: live
                              ? _brandInk(context)
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            )
          else
          Row(
            children: [
              Expanded(
                // r31 #40: the order's name wraps; never cut.
                child: Text(
                  o.title(lang),
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.bodyLarge),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              SizedBox(width: context.rs(10)),
              // Mockup .pill: live workshop = brand-ink with a live dot;
              // the other cycles (purchase, parts, finance) = muted.
              if (live)
                Padding(
                  padding: EdgeInsetsDirectional.only(end: context.rs(6)),
                  child: LiveDot(size: 7, color: scheme.primary),
                ),
              Flexible(
                child: Text(
                  statusText,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.label),
                    fontWeight: FontWeight.w700,
                    color: live ? _brandInk(context) : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          // Which of the customer's cars this is (garage match by VIN).
          OrderCarLine(presentation: p, lang: lang),
          // A maintenance journey gets the seven-stage rail (and keeps it when
          // canceled, so the customer sees where it stopped); the simpler
          // cycles keep the plain bar.
          if (o.isJourney) ...[
            SizedBox(height: context.rs(12)),
            _StageRail(order: o, presentation: p),
          ],
          SizedBox(height: context.rs(8)),
          // Mockup: «الفحص النهائي · متوقع 4:30 م · أمر عمل 58213» while
          // live; plate · ref · date once it is done. Long-press copies the
          // order reference (the card's tap opens the order).
          _refCopy(
            o,
            t,
            Text(
            // Each part isolated: a plate's digits never reverse in RTL
            // («2345» on home showed as «5432» here).
            bidiJoin(o.isTerminal
                    ? [
                        // Partly hidden, like the car line above.
                        if (p.maskedPlate.isNotEmpty) p.maskedPlate,
                        if ((o.jobOrderNo ?? '').isNotEmpty)
                          t.jcOrderNo(o.jobOrderNo!)
                        else if ((o.refNo ?? '').isNotEmpty)
                          readableOrderRef(t, o.refNo!),
                        date,
                      ]
                    : [
                        // Awaiting payment: say so, never «التسليم».
                        if (o.isJourney) p.title(t, StageVocabulary.journey),
                        if (o.etaDate != null)
                          t.trlExpected(
                              _etaLabel(o.etaDate!.toLocal(), lang)),
                        if ((o.jobOrderNo ?? '').isNotEmpty)
                          t.jcOrderNo(o.jobOrderNo!)
                        else if ((o.refNo ?? '').isNotEmpty)
                          readableOrderRef(t, o.refNo!),
                      ]),
            maxLines: context.lines(1),
            overflow: context.clip,
            style: TextStyle(
              fontSize: context.rf(TypeScale.small),
              color: scheme.onSurfaceVariant,
            ),
          ),
          ),
          // Live journeys open the tracking page on tap (it carries the
          // references); the list card stays as compact as the mockup.
          if (o.isJourney && !_opensLive(o, p)) _chain(context),
          // The repair agreement is the one thing the workshop cannot proceed
          // without — same short link the reception SMS carries.
          if (o.needsAgreement && (o.agreementUrl ?? '').isNotEmpty) ...[
            SizedBox(height: context.rs(12)),
            Container(
              padding: EdgeInsets.all(context.rs(11)),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: Corners.control,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.draw_outlined,
                        size: 15,
                        color: scheme.primary,
                      ),
                      SizedBox(width: context.rs(6)),
                      Expanded(
                        child: Text(
                          t.trkAgreementTitle,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.label),
                            fontWeight: FontWeight.w700,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: context.rs(4)),
                  Text(
                    t.trkAgreementBody,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.small),
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  SizedBox(height: context.rs(9)),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                      textStyle: TextStyle(
                        fontFamily: kAppFontFamily,
                        fontSize: context.rf(11.5),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: () => launchUrl(
                      Uri.parse(o.agreementUrl!),
                      mode: LaunchMode.externalApplication,
                    ),
                    icon: const Icon(Icons.open_in_new_rounded, size: 15),
                    label: Text(t.trkAgreementCta),
                  ),
                ],
              ),
            ),
          ],
          if (p.amountDue != null || p.sadadNumber.isNotEmpty) ...[
            SizedBox(height: context.rs(10)),
            Row(
              children: [
                if (p.sadadNumber.isNotEmpty)
                  Expanded(
                    child: CopyableValue(
                      label: t.cpySadadNo,
                      value: p.sadadNumber,
                      showLabel: false,
                      leading: '${t.acSadad}:',
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        fontWeight: FontWeight.w400,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  const Spacer(),
                if (p.amountDue != null)
                  PriceText(
                    price: p.amountDue,
                    currency: '',
                    contactForPrice: '',
                    fontSize: context.rf(TypeScale.label),
                  ),
              ],
            ),
          ],
          // Delivered and paid, but the ERP rating is still open — the last
          // step of the journey. Same questionnaire the website serves at
          // /ServiceEvaluation/{guid}, opened in-app so the customer never
          // has to go hunting for the SMS link.
          if (o.needsEvaluation && (o.evaluationGuid ?? '').isNotEmpty) ...[
            SizedBox(height: context.rs(12)),
            Container(
              padding: EdgeInsets.all(context.rs(11)),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: Corners.control,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.star_rounded, size: IconSizes.s, color: scheme.primary),
                      SizedBox(width: context.rs(6)),
                      Expanded(
                        child: Text(
                          t.trkRateTitle,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.label),
                            fontWeight: FontWeight.w700,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: context.rs(4)),
                  Text(
                    t.trkRateBody,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.small),
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  SizedBox(height: context.rs(9)),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                      textStyle: TextStyle(
                        fontFamily: kAppFontFamily,
                        fontSize: context.rf(11.5),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: () async {
                      await showServiceEvaluationSheet(
                        context,
                        guid: o.evaluationGuid!,
                      );
                      // The rating closes the PSFU row, so refetch to drop
                      // the CTA once it is done.
                      _hubRefresh.value++;
                    },
                    icon: const Icon(Icons.rate_review_outlined, size: 15),
                    label: Text(t.trkRateCta),
                  ),
                ],
              ),
            ),
          ],
          // Awaiting payment: the shared pay action (the job card by GUID —
          // every gateway —, else the order's payment link or Sadad bill).
          if (OrderActionPanel.shows(p))
            OrderActionPanel(presentation: p, style: OrderActionStyle.button)
          // Workshop cycle: the job card IS the invoice. Shown for any
          // journey that has reached a job order — reading the bill before
          // it is payable is half the point.
          else if ((o.jobOrderGuid ?? '').isNotEmpty && !_opensLive(o, p)) ...[
            SizedBox(height: context.rs(10)),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(42),
                shape: RoundedRectangleBorder(
                  borderRadius: Corners.control,
                ),
                textStyle: TextStyle(
                  fontFamily: kAppFontFamily,
                  fontSize: context.rf(TypeScale.small),
                  fontWeight: FontWeight.w700,
                ),
                backgroundColor: scheme.surface,
                foregroundColor: scheme.primary,
                side: BorderSide(color: scheme.primary.withValues(alpha: 0.35)),
              ),
              onPressed: () =>
                  showJobCardPaySheet(context, guid: o.jobOrderGuid!),
              icon: const Icon(Icons.receipt_long_rounded, size: IconSizes.s),
              label: Text(t.acJobCard),
            ),
          ],
          if (helpRefOf(o) case final ref?) ...[
            SizedBox(height: context.rs(6)),
            NeedHelpLink(topic: t.helpOrderRef(ref)),
          ],
        ],
      ),
    ));
  }
}

/// Whether the card opens the live tracking page (see [_liveTap]).
bool _opensLive(TrackedOrder o, OrderPresentation p) =>
    p.type == OrderType.serviceBooking &&
    !o.isTerminal &&
    (o.jobOrderGuid ?? '').isNotEmpty;

/// A live workshop journey (job order open) opens the dedicated live
/// tracking page on tap (docs/integration/workshop_tracking_and_packages.md); other cards stay as they are.
Widget _liveTap(
  BuildContext context,
  TrackedOrder o,
  OrderPresentation p,
  Widget card,
) {
  final guid = o.jobOrderGuid ?? '';
  if (!_opensLive(o, p)) return card;
  return Semantics(
    button: true,
    hint: AppLocalizations.of(context).trlTitle,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => context.push(LiveTrackingScreen.location(guid)),
      child: card,
    ),
  );
}

/// "4:30 م" today, otherwise "20/10 · 4:30 م" — ETA in the reading
/// direction with a 12-hour time (mockup Orders: «متوقع 4:30 م»).
String _etaLabel(DateTime d, String lang) {
  final hhmm =
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  final now = DateTime.now();
  final today = d.year == now.year && d.month == now.month && d.day == now.day;
  return today
      ? twelveHour(hhmm, lang)
      : '${d.day}/${d.month} · ${twelveHour(hhmm, lang)}';
}

/// Mockup --brand-ink: brand red darkened for small text on light
/// surfaces (≥ 4.5:1); dark surfaces keep the brand colour.
Color _brandInk(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return Theme.of(context).brightness == Brightness.light
      ? Color.alphaBlend(MediaInk.scrim.withValues(alpha: 0.17), scheme.primary)
      : scheme.primary;
}

/// The number customer care will ask for: the job order, else the
/// reception / reservation / order reference. Null when there is none.
@visibleForTesting
String? helpRefOf(TrackedOrder o) => [
  o.jobOrderNo,
  o.receptionNo,
  o.reservationNo,
  o.refNo,
].firstWhere((r) => (r ?? '').trim().isNotEmpty, orElse: () => null)?.trim();

/// The open [jobs] that no active maintenance row of [tracked] stands for
/// (same match as the Duo_Land_Orders live pane: job order number or job
/// card GUID, case- and space-insensitive). Rows without a status or
/// number are dropped.
@visibleForTesting
List<WorkOrder> uncoveredWorkOrders(
  List<WorkOrder> jobs,
  List<TrackedOrder> tracked,
) => [
  for (final j in jobs)
    if (((j.orderId ?? '').trim().isNotEmpty ||
            (j.guid ?? '').trim().isNotEmpty) &&
        !tracked.any((o) => !o.isTerminal && isLiveJob(o, j)))
      j,
];

/// An open work order in «الحالية»: what it is, its ERP stage (the home
/// live card's wording), the five-segment bar, the work order number, and
/// while it awaits payment «الفاتورة جاهزة للدفع» · amount due · «ادفع
/// الآن». The card opens the live tracking page.
final class _WorkOrderRow extends StatelessWidget {
  const _WorkOrderRow({required this.order, required this.lang});

  final WorkOrder order;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final o = order;
    // Phase, stage words, plate and action: the shared presenter.
    final p = OrderPresenter.workOrder(o);
    final idx = p.stageIndex;
    final status = p.title(t, StageVocabulary.headline);
    final title = o.description(lang).trim();
    final ref = (o.guid ?? '').trim().isNotEmpty ? o.guid! : (o.orderId ?? '');
    // bidiJoin: the plate's digits keep their order in RTL.
    final line = bidiJoin([
      if ((o.orderId ?? '').trim().isNotEmpty) t.jcOrderNo(o.orderId!.trim()),
      if (p.maskedPlate.isNotEmpty) p.maskedPlate,
    ]);
    return Semantics(
      container: true,
      button: true,
      explicitChildNodes: true,
      hint: t.trlTitle,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: ref.isEmpty
            ? null
            : () => context.push(LiveTrackingScreen.location(ref)),
        child: Container(
          padding: EdgeInsets.all(context.rs(16)),
          decoration: softCardDecoration(context, radius: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title.isEmpty ? t.iaOrdMaint : title,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.bodyLarge),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  SizedBox(width: context.rs(10)),
                  Padding(
                    padding: EdgeInsetsDirectional.only(end: context.rs(6)),
                    child: LiveDot(size: 7, color: scheme.primary),
                  ),
                  Flexible(
                    child: Text(
                      status,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.label),
                        fontWeight: FontWeight.w700,
                        color: _brandInk(context),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: context.rs(12)),
              WorkshopProgress(
                segmented: true,
                count: kBoardStageCount,
                current: idx,
                trackColor: scheme.outlineVariant,
                colorOf: (i) => i < idx ? scheme.onSurface : scheme.primary,
              ),
              if (line.isNotEmpty) ...[
                SizedBox(height: context.rs(8)),
                Text(
                  line,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
              OrderActionPanel(presentation: p),
            ],
          ),
        ),
      ),
    );
  }
}

/// An order reference as the customer reads it: «Rsrv-45000» → «حجز
/// 45000», «Rec-…» → «استقبال …», «JobOrd-…» → «أمر عمل …»; anything
/// else as sent. The number itself is never changed.
@visibleForTesting
String readableOrderRef(AppLocalizations t, String ref) {
  final m = RegExp(r'^\s*(Rsrv|Rec|JobOrd)[-_ ]?(\S+)\s*$', caseSensitive: false)
      .firstMatch(ref);
  if (m == null) return ref;
  final no = m[2]!;
  return switch (m[1]!.toLowerCase()) {
    'rsrv' => t.refBookingNo(no),
    'rec' => t.refReceptionNo(no),
    _ => t.jcOrderNo(no),
  };
}
