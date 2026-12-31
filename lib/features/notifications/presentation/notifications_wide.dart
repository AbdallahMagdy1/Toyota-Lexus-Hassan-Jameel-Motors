import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/config/feature_flags.dart';
import '../../../core/utils/digits.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/layout/fold_layout.dart';
import '../../../shared/layout/fold_posture.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/back_header.dart';
import '../../home/presentation/widgets/home_bits.dart' show RiyalText;
import '../../settings/bloc/locale_cubit.dart';
import '../notifications.dart';
import 'notification_kind.dart';
import '../../../shared/widgets/copyable_value.dart';
import '../../../core/format/app_dates.dart';
import '../../../core/design/tokens.dart';

/// The inbox kind of a server row (its type, both titles and bodies, its
/// target).
InboxKind inboxKindOfServer(ServerNotification n) => inboxKindOf(
  type: n.type,
  texts: [n.titleAr, n.titleEn, n.contentAr, n.contentEn],
  route: n.targetRoute,
);

/// The board-style action of a server row, or null (nowhere to go).
InboxAction? inboxActionOfServer(ServerNotification n) => inboxActionOf(
  inboxKindOfServer(n),
  n.targetRoute,
  decisionsEnabled: FeatureFlags.workshopDecisions,
);

/// Whether the inbox lays out as list + detail (pure, for tests).
///
/// [page] is the size the page lays out in; [window] the real window when
/// the shell narrowed it (NarrowedWindow — the iPhone Duo inner screen
/// gives the page 585 of its 669 beside its own nav column); [book] a
/// half-open book posture (one pane each side of the crease).
///
/// Wide: a book posture; any page ≥ 680 wide and ≥ 600 tall (iPad
/// portrait / landscape, the open Fold, the Duo inner landscape); or a
/// page ≥ 520 wide inside a book / fold window (the Duo inner portrait,
/// a 690-wide fold beside the rail). Phones, phones in landscape and the
/// Duo cover (382 beside its column) keep the phone list.
bool notificationsWideFor({
  required Size page,
  Size? window,
  bool book = false,
}) {
  if (book) return true;
  if (page.height < kSideNavMinHeight) return false;
  if (page.width >= kWideLayoutMinWidth) return true;
  final win = window ?? page;
  return page.width >= 520 &&
      (isBookWindow(win) || appLayoutFor(win) == AppLayout.fold);
}

/// The selection shared by the inbox list (rows) and the detail pane.
final class NotificationsSelection extends ChangeNotifier {
  List<ServerNotification> _items = const [];
  int? _selectedId;
  bool _ready = false;

  /// The rows the list currently shows (after the filter chip).
  List<ServerNotification> get items => _items;

  /// The first page has arrived (before that the detail shows a spinner).
  bool get ready => _ready;

  /// The selected row: the one tapped while it is still listed, else the
  /// first row (the default), null when the list is empty.
  ServerNotification? get selected {
    for (final n in _items) {
      if (n.id == _selectedId) return n;
    }
    return _items.isEmpty ? null : _items.first;
  }

  bool isSelected(ServerNotification n) => selected?.id == n.id;

  /// The user picked a row (not the default first one): it stays open
  /// when the window narrows (NAV_AUDIT #18) — as a full page there.
  bool get pinned =>
      _selectedId != null && _items.any((n) => n.id == _selectedId);

  void select(ServerNotification n) {
    if (_selectedId == n.id) return;
    _selectedId = n.id;
    notifyListeners();
  }

  /// Back from the narrow detail page: the phone list again.
  void unpin() {
    if (_selectedId == null) return;
    _selectedId = null;
    notifyListeners();
  }

  /// Called by the list from its build: takes the shown rows after the
  /// frame (never notifies mid-build), only when they changed.
  void publish(List<ServerNotification> shown, {required bool ready}) {
    final ids = [for (final n in shown) n.id];
    final same =
        ready == _ready &&
        ids.length == _items.length &&
        Iterable<int>.generate(ids.length).every((i) => ids[i] == _items[i].id);
    if (same) return;
    final copy = List<ServerNotification>.unmodifiable(shown);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed) return;
      _items = copy;
      _ready = ready;
      notifyListeners();
    });
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// The selection of the wide inbox around [context]; null on the phone
  /// layout (rows then open their target directly).
  static NotificationsSelection? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SelectionScope>()?.notifier;

  /// Wide inbox: a row selects itself (highlight + a start-edge bar, and
  /// `selected` for screen readers) instead of opening its target — the
  /// detail pane carries the action.
  Widget row(BuildContext context, ServerNotification n, Widget tile) {
    final scheme = Theme.of(context).colorScheme;
    final on = isSelected(n);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      selected: on,
      button: true,
      child: Material(
        color: on
            ? Color.alphaBlend(
                scheme.primary.withValues(alpha: 0.07),
                scheme.surface,
              )
            : scheme.surface,
        child: InkWell(
          onTap: () => select(n),
          child: Stack(
            children: [
              tile,
              if (on)
                PositionedDirectional(
                  start: 0,
                  top: 0,
                  bottom: 0,
                  child: Container(width: 3, color: scheme.primary),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _SelectionScope extends InheritedNotifier<NotificationsSelection> {
  const _SelectionScope({required super.notifier, required super.child});
}

/// The inbox filter chips: one scrolling row on the phone (board), and
/// wrapped onto as many rows as needed in the narrower wide list column,
/// so no chip is ever cut.
final class NotificationChipsRow extends StatelessWidget {
  const NotificationChipsRow({
    super.key,
    required this.padding,
    required this.children,
  });

  final EdgeInsetsGeometry padding;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (NotificationsSelection.maybeOf(context) != null) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: Padding(
          padding: padding,
          child: Wrap(
            runSpacing: context.rs(8),
            // A chip fills its slot on the phone row; here each one keeps
            // its own width.
            children: [for (final c in children) IntrinsicWidth(child: c)],
          ),
        ),
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(children: children),
    );
  }
}

/// The row action under a phone row's text (board: «راجع البند»); none
/// in the wide list, where the detail pane carries it.
final class NotificationRowAction extends StatelessWidget {
  const NotificationRowAction({super.key, required this.n});

  final ServerNotification n;

  @override
  Widget build(BuildContext context) {
    if (NotificationsSelection.maybeOf(context) != null) {
      return const SizedBox.shrink();
    }
    final action = inboxActionOfServer(n);
    if (action == null) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(top: context.rs(10)),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: NotificationActionButton(action: action),
      ),
    );
  }
}

/// The label of [kind]'s action.
String inboxActionLabel(AppLocalizations t, InboxActionKind kind) =>
    switch (kind) {
      InboxActionKind.reviewItem => t.hmReviewItem,
      InboxActionKind.trackCar => t.notifActionTrackCar,
      InboxActionKind.viewBooking => t.notifActionViewBooking,
      InboxActionKind.viewOffer => t.notifActionViewOffer,
      InboxActionKind.viewInvoice => t.notifActionViewInvoice,
      InboxActionKind.viewReply => t.notifActionViewReply,
      InboxActionKind.rateVisit => t.notifActionRateVisit,
      InboxActionKind.viewModel => t.notifActionViewModel,
      InboxActionKind.bookRecall => t.notifActionBookRecall,
    };

/// The eyebrow naming [kind] in the detail pane.
String inboxKindLabel(AppLocalizations t, InboxKind kind) => switch (kind) {
  InboxKind.approval => t.notifKindApproval,
  InboxKind.carStatus => t.notifKindCarStatus,
  InboxKind.carReceived => t.notifKindCarReceived,
  InboxKind.feedbackReply => t.notifKindReply,
  InboxKind.booking => t.notifKindBooking,
  InboxKind.rating => t.notifKindRating,
  InboxKind.offer => t.notifKindOffer,
  InboxKind.payment => t.notifKindPayment,
  InboxKind.launch => t.notifKindLaunch,
  InboxKind.season => t.usReminders,
  InboxKind.greeting => t.notifKindGreeting,
  InboxKind.recall => t.notifKindRecall,
  InboxKind.general => t.notifKindGeneral,
};

/// The row action button (compact under a phone row, full width in the
/// detail pane). The decision is the filled brand button; the other
/// actions are outlined.
final class NotificationActionButton extends StatelessWidget {
  const NotificationActionButton({
    super.key,
    required this.action,
    this.expand = false,
  });

  final InboxAction action;

  /// Full width (the detail pane).
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    // In a phone row: a compact 36 pt pill-ish button (13 pt) under the
    // text; the detail pane's full-width one keeps 48 / 15 pt.
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(expand ? 12 : 10),
    );
    final textStyle = TextStyle(
      fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
      fontSize: context.rf(expand ? 15 : 13),
      fontWeight: expand ? FontWeight.w700 : FontWeight.w600,
    );
    final min = Size(expand ? double.infinity : 44, expand ? 48 : 36);
    final pad = EdgeInsets.symmetric(horizontal: context.rs(expand ? 16 : 14));
    void open() {
      Navigator.of(context).maybePop();
      PushService.openRoute(action.route);
    }

    final label = Text(inboxActionLabel(t, action.kind));
    if (action.primary) {
      return FilledButton(
        style: FilledButton.styleFrom(
          minimumSize: min,
          padding: pad,
          shape: shape,
          textStyle: textStyle,
        ),
        onPressed: open,
        child: label,
      );
    }
    final scheme = Theme.of(context).colorScheme;
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: min,
        padding: pad,
        shape: shape,
        textStyle: textStyle,
        foregroundColor: scheme.onSurface,
        side: BorderSide(color: scheme.outline),
      ),
      onPressed: open,
      child: label,
    );
  }
}

/// The inbox page, list + detail on wide windows: the page itself (back,
/// title, settings, chips, grouped rows) on the start side, the selected
/// notification on the end side. A half-open book splits at the crease.
/// Phones (and the Duo cover) get [master] alone.
final class NotificationsMasterDetail extends StatefulWidget {
  const NotificationsMasterDetail({super.key, required this.master});

  final Widget master;

  @override
  State<NotificationsMasterDetail> createState() =>
      _NotificationsMasterDetailState();
}

final class _NotificationsMasterDetailState
    extends State<NotificationsMasterDetail> {
  final _selection = NotificationsSelection();

  /// Keeps the page's state (loaded rows, filter, scroll) when the window
  /// switches between phone and wide (fold / unfold, rotate).
  final _masterKey = GlobalKey();

  @override
  void dispose() {
    _selection.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final posture = FoldPosture.of(context);
    final wide = notificationsWideFor(
      page: MediaQuery.sizeOf(context),
      window: NarrowedWindow.of(context),
      book: posture.isBook,
    );
    final master = KeyedSubtree(key: _masterKey, child: widget.master);
    if (!wide) {
      // NAV_AUDIT #18: a notification the user opened in the detail pane
      // stays open when the window narrows (fold, Split View, rotate) —
      // as its own page over the list, which keeps its state below.
      return ListenableBuilder(
        listenable: _selection,
        builder: (context, _) {
          if (!_selection.pinned) return master;
          return Stack(
            fit: StackFit.expand,
            children: [
              Offstage(child: TickerMode(enabled: false, child: master)),
              PopScope(
                canPop: false,
                onPopInvokedWithResult: (didPop, _) {
                  if (!didPop) _selection.unpin();
                },
                child: _SelectionScope(
                  notifier: _selection,
                  child: NotificationDetailPage(onBack: _selection.unpin),
                ),
              ),
            ],
          );
        },
      );
    }
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final Widget body;
    if (posture.isBook) {
      body = BookPanes(
        crease: posture.crease!,
        start: master,
        end: const NotificationDetailPane(),
      );
    } else {
      body = LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          final listW = w < 700 ? w * 0.52 : (w * 0.42).clamp(340.0, 420.0);
          final scheme = Theme.of(context).colorScheme;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: listW,
                child: MediaQuery.removePadding(
                  context: context,
                  removeLeft: rtl,
                  removeRight: !rtl,
                  child: master,
                ),
              ),
              VerticalDivider(
                width: 1,
                thickness: 1,
                color: scheme.outlineVariant,
              ),
              Expanded(
                child: MediaQuery.removePadding(
                  context: context,
                  removeLeft: !rtl,
                  removeRight: rtl,
                  child: const NotificationDetailPane(),
                ),
              ),
            ],
          );
        },
      );
    }
    return _SelectionScope(notifier: _selection, child: body);
  }
}

/// The pinned notification as a phone page (a window narrowed under the
/// open detail pane): back header, then the same detail card.
final class NotificationDetailPage extends StatelessWidget {
  const NotificationDetailPage({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: BackHeader(title: t.notifTitle, onBack: onBack),
          ),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              child: const NotificationDetailPane(),
            ),
          ),
        ],
      ),
    );
  }
}

/// The selected notification: glyph, kind, title, date and time, the
/// full text, its reference and its action. Empty-state when nothing is
/// selected.
final class NotificationDetailPane extends StatelessWidget {
  const NotificationDetailPane({super.key});

  @override
  Widget build(BuildContext context) {
    final sel = NotificationsSelection.maybeOf(context);
    final t = AppLocalizations.of(context);
    final n = sel?.selected;
    final Widget child;
    if (sel == null || !sel.ready) {
      child = const Center(
        key: ValueKey('loading'),
        child: SizedBox(
          width: 26,
          height: 26,
          child: CircularProgressIndicator(strokeWidth: 2.6),
        ),
      );
    } else if (n == null) {
      child = Center(
        key: const ValueKey('empty'),
        child: AppEmptyState(
          icon: Icons.notifications_none_rounded,
          title: t.notifDetailEmpty,
          compact: true,
        ),
      );
    } else {
      child = _Detail(key: ValueKey(n.id), n: n);
    }
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        bottom: false,
        child: AnimatedSwitcher(
          duration: reduce ? Duration.zero : const Duration(milliseconds: 180),
          // Top-aligned and full size: the card starts under the top
          // edge, the empty / loading states centre themselves.
          layoutBuilder: (current, previous) => Stack(
            fit: StackFit.expand,
            children: [...previous, ?current],
          ),
          child: child,
        ),
      ),
    );
  }
}

final class _Detail extends StatelessWidget {
  const _Detail({super.key, required this.n});

  final ServerNotification n;

  /// «الأحد 25 أكتوبر 2026 · 3:42 م».
  static String when(DateTime d, String lang) => latinDigits(
    '${formatDate(d, DatePatterns.weekdayDayMonthYear, lang)} · '
    '${formatDate(d, DatePatterns.jm, lang)}',
  );

  /// A reference the target carries (`ref=`, `refNo=`, `orderId=`).
  static String? reference(String? route) {
    final r = (route ?? '').trim();
    if (!r.startsWith('/')) return null;
    final q = Uri.tryParse(r)?.queryParameters ?? const {};
    for (final k in const ['ref', 'refNo', 'orderId']) {
      final v = q[k]?.trim() ?? '';
      if (v.isNotEmpty) return v;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final kind = inboxKindOfServer(n);
    final action = inboxActionOfServer(n);
    final ref = reference(n.targetRoute);
    final body = n.body(lang);
    final muted = TextStyle(
      fontSize: context.rf(TypeScale.label),
      color: scheme.onSurfaceVariant,
    );
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        context.rs(16),
        context.rs(12),
        context.rs(16),
        context.rs(24) + MediaQuery.paddingOf(context).bottom,
      ),
      child: Container(
        padding: EdgeInsets.all(context.rs(20)),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(context.rs(20)),
          border: Border.all(color: scheme.outlineVariant, width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: context.rs(48),
                  height: context.rs(48),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    shape: BoxShape.circle,
                  ),
                  child: InboxKindIcon(
                    kind: kind,
                    size: context.rs(24),
                    color: scheme.onSurface,
                  ),
                ),
                SizedBox(width: context.rs(12)),
                Expanded(
                  child: Text(
                    inboxKindLabel(t, kind),
                    style: muted.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            SizedBox(height: context.rs(16)),
            Semantics(
              header: true,
              child: RiyalText(
                n.title(lang),
                style: TextStyle(
                  fontSize: context.rf(TypeScale.headline),
                  height: 1.4,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (n.date != null) ...[
              SizedBox(height: context.rs(6)),
              Text(when(n.date!, lang), style: muted),
            ],
            if (body.isNotEmpty) ...[
              SizedBox(height: context.rs(14)),
              Divider(height: 1, color: scheme.outlineVariant),
              SizedBox(height: context.rs(14)),
              RiyalText(
                body,
                style: TextStyle(fontSize: context.rf(TypeScale.bodyLarge), height: 1.6),
              ),
            ],
            if (ref != null) ...[
              SizedBox(height: context.rs(14)),
              Row(
                children: [
                  Text(t.notifDetailRef, style: muted),
                  SizedBox(width: context.rs(8)),
                  Flexible(
                    child: CopyableValue(
                      label: t.cpyReference,
                      value: ref,
                      showLabel: false,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.body),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (action != null) ...[
              SizedBox(height: context.rs(20)),
              NotificationActionButton(action: action, expand: true),
            ],
          ],
        ),
      ),
    );
  }
}
