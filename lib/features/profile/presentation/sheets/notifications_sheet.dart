import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/app_states.dart';
import '../../../../shared/widgets/hj_car_icon.dart';
import '../../../notifications/notifications.dart' hide ServerNotification;
import '../../../settings/bloc/locale_cubit.dart';
import '../../bloc/profile_cubit.dart';
import '../../domain/profile_models.dart';
import '../widgets/profile_bits.dart';
import '../../../../core/format/app_dates.dart';
import '../../../../core/design/tokens.dart';
import '../../../../shared/icons/hj_icons.dart';

/// الإشعارات — one sheet, two sections: the device push inbox (the existing
/// NotificationsCubit data) followed by the SERVER history from
/// /api/app/account/notifications/{guid} (Web_Notify, bilingual).
/// Opening the sheet reads nothing (NAV_AUDIT #16): each push row is
/// marked when it is really on screen ([ViewedOnShow]), like the inbox.
void showProfileNotificationsSheet(BuildContext context, ProfileCubit cubit) {
  sl<NotificationsCubit>().beginVisit();
  showProfileSheet<void>(
    context,
    builder: (_) => MultiBlocProvider(
      providers: [
        BlocProvider.value(value: cubit),
        BlocProvider.value(value: sl<NotificationsCubit>()),
      ],
      child: const _NotificationsSheet(),
    ),
  );
}

final class _NotificationsSheet extends StatefulWidget {
  const _NotificationsSheet();

  @override
  State<_NotificationsSheet> createState() => _NotificationsSheetState();
}

final class _NotificationsSheetState extends State<_NotificationsSheet> {
  List<ServerNotification>? _history;

  /// The server history was asked for (null after it = couldn't load).
  bool _triedHistory = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final cubit = context.read<ProfileCubit>();
    final guid = cubit.state.user?.guid;
    if (guid == null) {
      setState(() => _loading = false);
      return;
    }
    final history = await cubit.repo.notifications(guid);
    if (!mounted) return;
    setState(() {
      _triedHistory = true;
      _history = history;
      _loading = false;
    });
  }

  /// Push row [n] was on screen: it is read; the badge clears once every
  /// push row of the sheet was seen.
  Future<void> _viewed(AppNotification n, List<AppNotification> all) async {
    final c = sl<NotificationsCubit>();
    await c.markViewed(n.id, date: n.date, push: true);
    if (all.every((x) => c.wasViewed(x.id))) await c.clearBadge();
  }

  /// Mockup row icon by what the notification is about (ink, no roundel).
  static Object _iconFor(String text) {
    final s = text.toLowerCase();
    bool has(List<String> k) => k.any(s.contains);
    if (has(['موعد', 'حجز', 'booking', 'appointment'])) {
      return Icons.calendar_today_outlined;
    }
    if (has(['موافق', 'فاتور', 'دفع', 'approval', 'invoice', 'pay'])) {
      return Icons.description_outlined;
    }
    if (has(['عرض', 'خصم', 'offer', 'discount', '%'])) {
      return HjGlyph.offer;
    }
    return Icons.notifications_none_rounded;
  }

  Widget _tile({
    required BuildContext context,
    required String title,
    required String body,
    required DateTime? date,
    required String lang,
    bool unread = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final sameDay = date != null &&
        date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
    final when = date == null
        ? ''
        : sameDay
            ? formatDate(date, DatePatterns.hm24, 'en')
            : now.difference(date).inDays < 7
                ? formatDate(date, DatePatterns.weekday, lang)
                : formatDate(date, DatePatterns.numeric, 'en');
    // Mockup: flat row on white — unread dot, type icon, bold title, muted
    // body, time at the end; hairline between rows.
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: context.rs(14), vertical: context.rs(14)),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: context.rs(10),
            child: unread
                ? Padding(
                    padding: EdgeInsets.only(top: context.rs(7)),
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                          color: scheme.primary, shape: BoxShape.circle),
                    ),
                  )
                : null,
          ),
          SizedBox(width: context.rs(6)),
          iconGlyph(_iconFor('$title $body'),
              size: 22, color: scheme.onSurfaceVariant),
          SizedBox(width: context.rs(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.bodyLarge),
                        fontWeight: FontWeight.w800)),
                if (body.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.only(top: context.rs(3)),
                    child: Text(body,
                        style: TextStyle(
                            fontSize: context.rf(12.5),
                            height: 1.4,
                            color: scheme.onSurfaceVariant)),
                  ),
              ],
            ),
          ),
          if (when.isNotEmpty) ...[
            SizedBox(width: context.rs(10)),
            Text(when,
                style: TextStyle(
                    fontSize: context.rf(11.5),
                    color: scheme.onSurfaceVariant)),
          ],
        ],
      ),
    );
  }

  List<(String, List<Widget>)> _groups(
    AppLocalizations t,
    String lang,
    List<AppNotification> local,
    List<ServerNotification> history,
  ) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final rows = <(DateTime?, Widget)>[
      for (final n in local)
        (
          n.date,
          ViewedOnShow(
            key: ValueKey('push-${n.id}'),
            onShown: () => _viewed(n, local),
            child: _tile(
                context: context,
                title: n.title(lang),
                body: n.body(lang),
                date: n.date,
                lang: lang,
                unread: sl<NotificationsCubit>().isNewPush(n.id)),
          ),
        ),
      for (final n in history)
        (
          n.createdDate,
          _tile(
              context: context,
              title: n.title(lang),
              body: n.body(lang),
              date: n.createdDate,
              lang: lang),
        ),
    ]..sort((a, b) =>
        (b.$1 ?? DateTime(2000)).compareTo(a.$1 ?? DateTime(2000)));
    final g = <String, List<Widget>>{
      t.notifToday: [],
      t.notifThisWeek: [],
      t.notifEarlier: [],
    };
    for (final (d, w) in rows) {
      final key = d == null || d.isBefore(today.subtract(const Duration(days: 6)))
          ? t.notifEarlier
          : !d.isBefore(today)
              ? t.notifToday
              : t.notifThisWeek;
      g[key]!.add(w);
    }
    return [for (final e in g.entries) (e.key, e.value)];
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;
    final local = context
        .watch<NotificationsCubit>()
        .state
        .$1;
    final history = _history ?? const <ServerNotification>[];
    // r31 #28: the server history could not load (null after loading) —
    // say so with a retry; never «لا توجد إشعارات» for a failure.
    final failed = !_loading && _history == null && _triedHistory;
    final empty = !_loading && !failed && local.isEmpty && history.isEmpty;

    Widget sectionLabel(String s) => Padding(
          padding: EdgeInsetsDirectional.only(
              start: 2, top: context.rs(6), bottom: context.rs(8)),
          child: Text(
            s,
            style: TextStyle(
                fontSize: context.rf(TypeScale.caption),
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
                color: scheme.onSurfaceVariant),
          ),
        );

    return ProfileSheetShell(
      title: t.pfNotifications,
      icon: Icons.notifications_none_rounded,
      children: [
        if (failed)
          AppErrorState(
            key: const ValueKey('notifications-error'),
            title: t.stateErrorTitle,
            message: t.stateErrorBody,
            retryLabel: t.stateRetry,
            onRetry: () {
              setState(() => _loading = true);
              _load();
            },
            compact: true,
          ),
        if (empty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: context.rs(48)),
            child: Column(
              children: [
                Icon(Icons.notifications_off_outlined,
                    size: 44,
                    color: scheme.onSurface.withValues(alpha: 0.25)),
                SizedBox(height: context.rs(10)),
                Text(t.pfNoNotifications,
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.label),
                        color: scheme.onSurfaceVariant)),
              ],
            ),
          )
        else ...[
          if (_loading && local.isEmpty)
            SkeletonList(itemCount: 3, itemHeight: context.rs(64))
          else
            // Mockup: one list grouped by Today / This week / Earlier.
            for (final (label, items) in _groups(t, lang, local, history))
              if (items.isNotEmpty) ...[
                sectionLabel(label),
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Column(children: items),
                ),
                SizedBox(height: context.rs(14)),
              ],
        ],
      ],
    );
  }
}
