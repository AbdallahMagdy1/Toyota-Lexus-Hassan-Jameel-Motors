import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../profile/presentation/widgets/profile_bits.dart' show showPhotoViewer;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/config/feature_switches.dart';
import '../../core/di/injector.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/theme_factory.dart' show kAppFontFamily;
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/navigation/sheet_routes.dart';
import '../../shared/widgets/app_states.dart';
import '../../shared/widgets/back_header.dart';
import '../auth/bloc/auth_bloc.dart';
import '../home/presentation/widgets/home_bits.dart';
import '../settings/bloc/locale_cubit.dart';
import 'complaints_models.dart';
import 'complaints_repository.dart';
import '../../shared/widgets/copyable_value.dart';
import '../../shared/widgets/app_media.dart';
import '../../core/format/app_dates.dart';
import '../../core/design/tokens.dart';

/// Opens the "متابعة الشكاوى" sheet — the website's complaint tracker
/// (status, stage timeline, conversation and customer replies) on mobile.
Future<void> showComplaintTrackerSheet(BuildContext context) {
  return showAppModalSheet<void>(
    context,
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    builder: (_) => const FractionallySizedBox(
        heightFactor: 0.92, child: _TrackerSheetBody()),
  );
}


final class _TrackerSheetBody extends StatefulWidget {
  const _TrackerSheetBody();

  @override
  State<_TrackerSheetBody> createState() => _TrackerSheetBodyState();
}

final class _TrackerSheetBodyState extends State<_TrackerSheetBody> {
  List<Complaint>? _items;
  bool _loading = true;
  bool _failed = false;

  int? _userId;
  String? _phone;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Signed-in users track by userId; guests track by the phone remembered
  /// at submit time (the app's counterpart of the website cookie).
  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _failed = false;
      });
    }
    final user = sl<AuthBloc>().state.user;
    _userId = user?.userId;
    _phone = (user?.phone ?? '').isNotEmpty
        ? ComplaintsRepository.normalizePhone(user!.phone!)
        : await ComplaintsRepository.storedPhone();
    final list = await ComplaintsRepository(sl<ApiClient>())
        .myComplaints(userId: _userId, phone: _phone);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _failed = list == null;
      if (list != null) _items = list;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = context.watch<LocaleCubit>().state.languageCode;

    return Column(children: [
      const SheetHandle(),
      Padding(
        padding: EdgeInsets.fromLTRB(
            context.rs(20), context.rs(6), context.rs(20), 0),
        child: Row(children: [
          Expanded(
            child: Text(t.cmpTrack,
                style: TextStyle(
                    fontSize: context.rf(TypeScale.title), fontWeight: FontWeight.w700)),
          ),
          InkWell(
            customBorder: const CircleBorder(),
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              // 44px target, the board's grey close disc.
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.close_rounded,
                size: IconSizes.m,
                semanticLabel:
                    MaterialLocalizations.of(context).closeButtonTooltip,
              ),
            ),
          ),
        ]),
      ),
      SizedBox(height: context.rs(6)),
      Expanded(child: _body(t, scheme, lang)),
    ]);
  }

  Widget _body(AppLocalizations t, ColorScheme scheme, String lang) {
    if (_loading) {
      return SkeletonList(itemCount: 3, itemHeight: context.rs(96));
    }

    if (_failed && (_items == null || _items!.isEmpty)) {
      // Error + retry — tappable, comfortably above the 44pt target.
      return Center(
        child: InkWell(
          borderRadius: Corners.tile,
          onTap: _load,
          child: Padding(
            padding: EdgeInsets.all(context.rs(24)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.refresh_rounded,
                  size: 34, color: scheme.onSurface.withValues(alpha: 0.35)),
              SizedBox(height: context.rs(10)),
              Text(t.homeErrorRetry,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: context.rf(12.5),
                      color: scheme.onSurfaceVariant)),
            ]),
          ),
        ),
      );
    }

    final items = _items ?? const <Complaint>[];
    if (items.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.inbox_outlined,
              size: 44, color: scheme.onSurface.withValues(alpha: 0.25)),
          SizedBox(height: context.rs(10)),
          Text(t.cmpEmpty,
              style: TextStyle(
                  fontSize: context.rf(TypeScale.label),
                  color: scheme.onSurfaceVariant)),
        ]),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _load(silent: true),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
            context.rs(16),
            context.rs(8),
            context.rs(16),
            context.rs(24) + MediaQuery.viewInsetsOf(context).bottom),
        itemCount: items.length,
        itemBuilder: (context, i) => Padding(
          padding: EdgeInsets.only(bottom: context.rs(14)),
          child: _ComplaintRow(
            complaint: items[i],
            lang: lang,
            onTap: () => Navigator.of(context, rootNavigator: true).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => ComplaintTicketPage(
                  complaint: items[i],
                  userId: _userId,
                  phone: _phone,
                ),
              ),
            ).then((_) {
              if (mounted) _load(silent: true);
            }),
          ),
        ).animate(delay: (35 * (i % 5)).ms).fadeIn(duration: 240.ms),
      ),
    );
  }
}

String _typeLabel(AppLocalizations t, String type) => switch (type) {
  'Sales' => t.cmpTypeSales,
  'SpareParts' => t.cmpTypeParts,
  'Maintenance' => t.cmpTypeMaintenance,
  _ => t.cmpTypeOther,
};

/// «الأحد 18 أكتوبر، 9:12 ص» — Western digits like the rest of the app
/// (intl's `ar` would print Arabic-Indic ones).
String complaintStamp(DateTime d, String lang) {
  final l = d.toLocal();
  if (lang != 'ar') return formatDate(l, DatePatterns.stamp, lang);
  final h = l.hour % 12 == 0 ? 12 : l.hour % 12;
  final m = l.minute.toString().padLeft(2, '0');
  return '${formatDate(l, DatePatterns.weekday, 'ar')} ${l.day} '
      '${formatDate(l, DatePatterns.month, 'ar')}، $h:$m ${l.hour < 12 ? 'ص' : 'م'}';
}

/// Whether the ticket page shows «المحادثة»: only when the thread holds a
/// message beyond the latest staff reply (already in «رد الفرع») — the
/// complaint text alone is not repeated as a conversation.
bool complaintHasThread(List<ComplaintEvent> events, ComplaintEvent? lastReply) =>
    events.any((e) => !identical(e, lastReply));

/// The pending-resolution caption (FeatureFlags.complaintEscalation):
/// «متوقع قبل الإثنين 19 أكتوبر، 5:00 م» from `expectedResolutionAt`, else
/// «متوقع خلال يوم عمل» from `slaBusinessDays`; null when neither is sent.
String? complaintExpectation(AppLocalizations t, Complaint c, String lang) {
  if (c.expectedResolutionAt != null) {
    return t.cmpExpectedBy(complaintStamp(c.expectedResolutionAt!, lang));
  }
  final d = c.slaBusinessDays;
  return d != null && d > 0 ? t.cmpExpectedWithin(d) : null;
}

/// One ticket in the tracker list (board Complaints → ComplaintTracker):
/// ticket number, title, status chip; opens [ComplaintTicketPage].
final class _ComplaintRow extends StatelessWidget {
  const _ComplaintRow({
    required this.complaint,
    required this.lang,
    required this.onTap,
  });

  final Complaint complaint;
  final String lang;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final c = complaint;
    final statusLabel = switch (c.status) {
      'Solved' => t.cmpStatusSolved,
      'Updated' => t.cmpStatusUpdated,
      _ => t.cmpStatusNew,
    };
    final statusColor = switch (c.status) {
      'Solved' => scheme.onSurface,
      'Updated' => scheme.primary,
      _ => scheme.onSurfaceVariant,
    };
    return Semantics(
      button: true,
      hint: t.cmpOpenTicket,
      child: DecoratedBox(
        decoration: softCardDecoration(context, radius: 20),
        child: Material(
          color: Colors.transparent,
          borderRadius: Corners.card,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _TicketNo(no: c.ticketNo),
                        const SizedBox(height: 4),
                        Text(
                          (c.subject ?? '').trim().isNotEmpty
                              ? c.subject!.trim()
                              : _typeLabel(t, c.complaintType),
                          style: const TextStyle(
                            fontSize: TypeScale.bodyLarge,
                            height: 1.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (c.createdDate != null)
                          Text(
                            complaintStamp(c.createdDate!, lang),
                            style: TextStyle(
                              fontSize: TypeScale.small,
                              height: 1.5,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Status: text in a tinted capsule (never colour alone).
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: Corners.pill,
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        fontSize: TypeScale.small,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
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
      ),
    );
  }
}

/// «رقم التذكرة C-20418» — the label in Arabic, the number isolated LTR.
final class _TicketNo extends StatelessWidget {
  const _TicketNo({required this.no, this.copyable = false});

  final String no;

  /// The ticket page: the shared copy button; the list card (whose tap
  /// opens the ticket) copies on long-press.
  final bool copyable;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    if (copyable && no.trim().isNotEmpty) {
      return CopyableValue(
        label: t.cpyTicketNo,
        value: no,
        showLabel: false,
        leading: t.cmpTicketLabel,
        style: TextStyle(
          fontSize: TypeScale.small,
          height: 1.5,
          fontWeight: FontWeight.w400,
          color: muted,
        ),
      );
    }
    return LongPressCopy(
      label: t.cpyTicketNo,
      value: no,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: '${t.cmpTicketLabel} '),
            TextSpan(text: '\u2066$no\u2069'),
          ],
        ),
        style: TextStyle(fontSize: TypeScale.small, height: 1.5, color: muted),
      ),
    );
  }
}

/// One step of the ticket timeline.
enum _StepState { done, current, pending }

/// Board ComplaintTracker: one ticket as a page — the ticket card (number,
/// title, context line), a vertical timeline built only from what the
/// backend sends (created → staff reply/updated → solved; the board's
/// «مع مدير الفرع» assignee step has no field yet and is not shown), the
/// latest branch reply, the message thread, and a sticky «رد على الفرع»
/// while the ticket is waiting for the customer.
final class ComplaintTicketPage extends StatefulWidget {
  const ComplaintTicketPage({
    super.key,
    required this.complaint,
    this.userId,
    this.phone,
  });

  final Complaint complaint;
  final int? userId;
  final String? phone;

  @override
  State<ComplaintTicketPage> createState() => _ComplaintTicketPageState();
}

final class _ComplaintTicketPageState extends State<ComplaintTicketPage> {
  late Complaint _c = widget.complaint;
  final _reply = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final list = await ComplaintsRepository(
      sl<ApiClient>(),
    ).myComplaints(userId: widget.userId, phone: widget.phone);
    if (!mounted || list == null) return;
    final fresh = list.where((x) => x.guid == _c.guid);
    if (fresh.isNotEmpty) setState(() => _c = fresh.first);
  }

  Future<bool> _send() async {
    final t = AppLocalizations.of(context);
    final message = _reply.text.trim();
    if (message.isEmpty || _busy) return false;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await ComplaintsRepository(sl<ApiClient>()).reply(
      guid: _c.guid,
      webUserId: widget.userId,
      phone: widget.phone,
      message: message,
    );
    if (!mounted) return false;
    setState(() => _busy = false);
    if (ok) {
      _reply.clear();
      await _refresh();
    } else {
      messenger.showSnackBar(SnackBar(content: Text(t.offersSubmitFailed)));
    }
    return ok;
  }

  /// «رد على الفرع» → a small composer sheet over the ticket.
  Future<void> _compose() async {
    final t = AppLocalizations.of(context);
    await showAppModalSheet<void>(
      context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (sheet) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          20 + MediaQuery.viewInsetsOf(sheet).bottom,
        ),
        child: StatefulBuilder(
          builder: (sheet, setSheet) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SheetHandle(),
              const SizedBox(height: 8),
              Text(
                t.cmpReplyToBranch,
                style: const TextStyle(
                  fontSize: TypeScale.title,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _reply,
                autofocus: true,
                minLines: 3,
                maxLines: 6,
                decoration: InputDecoration(hintText: t.cmpReplyHint),
              ),
              const SizedBox(height: 14),
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: _busy
                    ? null
                    : () async {
                        setSheet(() {});
                        final nav = Navigator.of(sheet);
                        final ok = await _send();
                        if (ok && nav.mounted) nav.pop();
                      },
                child: Text(t.cmpReplySend),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final c = _c;
    final muted = scheme.onSurfaceVariant;

    // Hide the customer's first event when it just repeats the body.
    final events = <ComplaintEvent>[];
    var skippedEcho = false;
    for (final e in c.events) {
      if (!skippedEcho && !e.isStaff && (e.note ?? '').trim() == c.body.trim()) {
        skippedEcho = true;
        continue;
      }
      events.add(e);
    }
    final staff = [
      for (final e in events)
        if (e.isStaff && (e.note ?? '').trim().isNotEmpty) e,
    ];
    final lastReply = staff.isEmpty ? null : staff.last;
    // Board ComplaintTracker: no thread when it would only repeat the
    // complaint and the reply already shown in «رد الفرع»; the complaint's
    // photos then sit on the ticket card.
    final showThread = complaintHasThread(events, lastReply);
    final firstReplyAt = staff.isEmpty ? null : staff.first.createdAt;

    // FeatureFlags.complaintEscalation: the board's «مع مدير الفرع» step
    // (only once the ticket carries `assignedAt`) and the expected-
    // resolution caption. Off → exactly the three backend steps.
    final escalated =
        FeatureSwitches.complaintEscalation && c.assignedAt != null;
    final expectation =
        FeatureSwitches.complaintEscalation && c.status != 'Solved'
        ? complaintExpectation(t, c, lang)
        : null;

    // Timeline from the backend statuses: New → Updated → Solved.
    final steps = <(String, String?, _StepState)>[
      (
        t.cmpTlReceived,
        c.createdDate == null ? null : complaintStamp(c.createdDate!, lang),
        c.status == 'New' && !escalated
            ? _StepState.current
            : _StepState.done,
      ),
      if (escalated)
        (
          t.cmpTlWith(c.assigneeRole(lang) ?? t.cmpBranchManager),
          complaintStamp(c.assignedAt!, lang),
          c.status == 'New' ? _StepState.current : _StepState.done,
        ),
      (
        t.cmpTlResolve,
        expectation ??
        switch (c.status) {
          'Updated' || 'Solved' =>
            (firstReplyAt ?? c.updatedDate) == null
                ? null
                : complaintStamp((firstReplyAt ?? c.updatedDate)!, lang),
          _ => null,
        },
        switch (c.status) {
          'Updated' => _StepState.current,
          'Solved' => _StepState.done,
          _ => _StepState.pending,
        },
      ),
      (
        t.cmpTlClose,
        c.status == 'Solved' && c.solvedDate != null
            ? complaintStamp(c.solvedDate!, lang)
            : null,
        c.status == 'Solved' ? _StepState.done : _StepState.pending,
      ),
    ];

    Widget dot(_StepState s) => Container(
      width: 14,
      height: 14,
      margin: const EdgeInsets.only(top: 4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: switch (s) {
          _StepState.done => scheme.onSurface,
          _StepState.current => scheme.primary,
          _StepState.pending => Colors.transparent,
        },
        border: s == _StepState.pending
            ? Border.all(color: scheme.outline, width: 2)
            : null,
        boxShadow: s == _StepState.current
            ? [
                BoxShadow(
                  color: scheme.primary.withValues(alpha: 0.12),
                  spreadRadius: 4,
                ),
              ]
            : null,
      ),
    );

    Widget card(Widget child, {EdgeInsets? padding}) => Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: softCardDecoration(context, radius: 20),
      child: child,
    );

    final context2 = [
      _typeLabel(t, c.complaintType),
      c.department.trim(),
    ].where((s) => s.isNotEmpty).join(' · ');

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BackHeader(
              title: t.cmpTrackOne,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                  children: [
                    // Ticket: number, title, context line (8px apart).
                    card(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _TicketNo(no: c.ticketNo, copyable: true),
                          const SizedBox(height: 8),
                          Text(
                            (c.subject ?? '').trim().isNotEmpty
                                ? c.subject!.trim()
                                : _typeLabel(t, c.complaintType),
                            style: const TextStyle(
                              fontSize: TypeScale.title,
                              height: 1.45,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (context2.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              context2,
                              style: TextStyle(
                                fontSize: TypeScale.small,
                                height: 1.5,
                                color: muted,
                              ),
                            ),
                          ],
                          // Without the «المحادثة» thread the customer's own
                          // text would be nowhere on the page: keep it here.
                          if (!showThread && c.body.trim().isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(
                              c.body.trim(),
                              style: const TextStyle(fontSize: TypeScale.body, height: 1.6),
                            ),
                          ],
                          if (!showThread && c.attachments.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            _ThumbRow(urls: c.attachments, size: 56),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Timeline: 14px dots (ink done, brand + ring current,
                    // hollow pending) — state also in the label weight.
                    card(
                      Column(
                        children: [
                          for (final (label, stamp, state) in steps)
                            Semantics(
                              container: true,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: 52,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    dot(state),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            label,
                                            style: TextStyle(
                                              fontSize: TypeScale.label,
                                              height: 1.5,
                                              fontWeight: FontWeight.w700,
                                              color:
                                                  state == _StepState.pending
                                                  ? muted
                                                  : scheme.onSurface,
                                            ),
                                          ),
                                          if (stamp != null)
                                            Text(
                                              stamp,
                                              style: TextStyle(
                                                fontSize: TypeScale.small,
                                                height: 1.5,
                                                color: muted,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                    ),
                    if (lastReply != null) ...[
                      const SizedBox(height: 14),
                      card(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.cmpBranchReply,
                              style: const TextStyle(
                                fontSize: TypeScale.label,
                                height: 1.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              lastReply.note!.trim(),
                              style: const TextStyle(
                                fontSize: TypeScale.bodyLarge,
                                height: 1.65,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              // FeatureFlags.complaintEscalation: the
                              // author «سلطان · مدير فرع الخبر» when sent.
                              (FeatureSwitches.complaintEscalation
                                      ? lastReply.author(lang)
                                      : null) ??
                                  [
                                    t.cmpStaff,
                                    if (lastReply.createdAt != null)
                                      complaintStamp(
                                        lastReply.createdAt!,
                                        lang,
                                      ),
                                  ].join(' · '),
                              style: TextStyle(
                                fontSize: TypeScale.small,
                                height: 1.5,
                                color: muted,
                              ),
                            ),
                            if (lastReply.attachments.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              _ThumbRow(
                                urls: lastReply.attachments,
                                size: 56,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    // The whole thread: the complaint itself, then every
                    // message.
                    if (showThread) ...[
                    const SizedBox(height: 22),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        t.cmpConversation,
                        style: const TextStyle(
                          fontSize: TypeScale.title,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _EventBubble(
                      event: ComplaintEvent(
                        authorType: 'Customer',
                        note: c.body,
                        createdAt: c.createdDate,
                        attachments: c.attachments,
                      ),
                      lang: lang,
                    ),
                    for (final e in events) ...[
                      const SizedBox(height: 8),
                      _EventBubble(event: e, lang: lang),
                    ],
                    ],
                  ],
                ),
              ),
            ),
            if (c.canReply)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.surface.withValues(alpha: 0.86),
                  border: Border(top: BorderSide(color: scheme.outline)),
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    12,
                    16,
                    math.max(MediaQuery.viewPaddingOf(context).bottom, 34),
                  ),
                  // Board `.btn.btn-s`: white, line border, 17px bold.
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      backgroundColor: scheme.surface,
                      foregroundColor: scheme.onSurface,
                      side: BorderSide(color: scheme.outline),
                      shape: RoundedRectangleBorder(
                        borderRadius: Corners.control,
                      ),
                      textStyle: const TextStyle(
                        fontFamily: kAppFontFamily,
                        fontSize: TypeScale.title,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: _busy ? null : _compose,
                    child: Text(t.cmpReplyToBranch),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

final class _EventBubble extends StatelessWidget {
  const _EventBubble({required this.event, required this.lang});

  final ComplaintEvent event;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final e = event;
    final staff = e.isStaff;
    // Western digits like the rest of the tracker («الأحد 18 أكتوبر، 9:12 ص»).
    final when = e.createdAt == null ? '' : complaintStamp(e.createdAt!, lang);

    return Align(
      // Staff start-aligned, customer end-aligned — RTL flips naturally.
      alignment:
          staff ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.72),
        child: Container(
          padding: EdgeInsets.all(context.rs(10)),
          decoration: BoxDecoration(
            color: staff
                ? scheme.onSurface.withValues(alpha: 0.05)
                : scheme.surfaceContainerHighest,
            borderRadius: BorderRadiusDirectional.only(
              topStart: const Radius.circular(14),
              topEnd: const Radius.circular(14),
              bottomStart: Radius.circular(staff ? 4 : 14),
              bottomEnd: Radius.circular(staff ? 14 : 4),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Author + stamp; the stamp wraps under the author when the
              // bubble is narrow (large text) instead of overflowing.
              Wrap(
                spacing: context.rs(7),
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(
                      staff ? Icons.headset_mic_rounded : Icons.person_rounded,
                      size: 13,
                      color: staff
                          ? scheme.onSurfaceVariant
                          : scheme.primary,
                    ),
                    SizedBox(width: context.rs(5)),
                    Flexible(
                      child: Text(
                        staff ? t.cmpStaff : t.cmpYou,
                        style: TextStyle(
                            fontSize: context.rf(9.5),
                            fontWeight: FontWeight.w700,
                            color: staff
                                ? scheme.onSurfaceVariant
                                : scheme.primary),
                      ),
                    ),
                  ]),
                  if (when.isNotEmpty)
                    Text(when,
                        style: TextStyle(
                            fontSize: context.rf(8.5),
                            color: scheme.onSurfaceVariant)),
                ],
              ),
              if ((e.note ?? '').trim().isNotEmpty) ...[
                SizedBox(height: context.rs(5)),
                Text(e.note!.trim(),
                    style:
                        TextStyle(fontSize: context.rf(11.5), height: 1.5)),
              ],
              if (e.attachments.isNotEmpty) ...[
                SizedBox(height: context.rs(7)),
                _ThumbRow(urls: e.attachments, size: 44),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A wrap of tappable image thumbnails; tap opens a full-screen viewer.
final class _ThumbRow extends StatelessWidget {
  const _ThumbRow({required this.urls, required this.size});

  final List<String> urls;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: context.rs(7),
      runSpacing: context.rs(7),
      children: [
        for (final (i, url) in urls.indexed)
          Semantics(
            button: true,
            label: urls.length > 1
                ? AppLocalizations.of(context).cmpPhotoOf(i + 1, urls.length)
                : AppLocalizations.of(context).cmpPhoto,
            excludeSemantics: true,
            child: InkWell(
            borderRadius: Corners.control,
            onTap: () => _openViewer(context, url),
            child: SizedBox.square(
              dimension: context.rs(size),
              child: AppMedia(
                kind: MediaKind.photo,
                url: url,
                framed: true,
                decodeWidth: context.rs(size),
              ),
            ),
          ),
          ),
      ],
    );
  }

  /// Mockup ComplaintPhoto: shared dark viewer with «صورة مرفقة · n من m»
  /// and the pinch / tap-to-close hint.
  void _openViewer(BuildContext context, String url) {
    final t = AppLocalizations.of(context);
    showPhotoViewer(
      context,
      mediaProvider(url, optimize: false)!,
      caption: urls.length > 1
          ? t.cmpPhotoOf(urls.indexOf(url) + 1, urls.length)
          : t.cmpPhoto,
    );
  }
}
