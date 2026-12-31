import 'package:flutter/material.dart';

import '../../../core/config/feature_switches.dart';
import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../l10n/app_localizations.dart';
import '../../account/domain/account_models.dart';
import '../../account/domain/order_presentation.dart';
import '../data/live_tracking_repository.dart';
import '../data/workshop_decisions_repository.dart';
import '../domain/live_tracking_models.dart';
import '../domain/workshop_decision_models.dart';
import 'workshop_bits.dart';
import '../../../shared/widgets/chat_bubble_icon.dart';
import '../../../core/format/app_dates.dart';
import '../../../core/design/tokens.dart';

/// The planned live-job extras on the home surfaces beyond the phone card
/// (iPad / Fold / Duo boards): ETA «جاهزة 4:30 م», per-stage times, the
/// branch, the pending item «بانتظار موافقتك» and the service advisor.
/// Same endpoints and flags as the tracking page — liveTrackingDetails and
/// workshopDecisions (integration/workshop_tracking_and_packages.md, home_live_extras.md).
typedef HomeLive = ({LiveTrackingDetails? details, AdditionalItem? pending});

const HomeLive kNoHomeLive = (details: null, pending: null);

/// One request per job order for every card on screen (30 s cache).
abstract final class HomeLiveData {
  /// Test seam: the fake answer for a job-order guid.
  @visibleForTesting
  static Future<HomeLive> Function(String guid)? loaderOverride;

  static final _cache = <String, (DateTime, Future<HomeLive>)>{};

  /// Whether any extra can show (else nothing is built or requested).
  static bool get enabled =>
      FeatureSwitches.liveTrackingDetails || FeatureSwitches.workshopDecisions;

  static Future<HomeLive> load(String guid) {
    if (!enabled || guid.isEmpty) return Future.value(kNoHomeLive);
    final hit = _cache[guid];
    final now = DateTime.now();
    if (hit != null && now.difference(hit.$1) < const Duration(seconds: 30)) {
      return hit.$2;
    }
    final f = (loaderOverride ?? _fetch)(guid);
    _cache[guid] = (now, f);
    return f;
  }

  static Future<HomeLive> _fetch(String guid) async {
    final api = sl<ApiClient>();
    final detailsF = FeatureSwitches.liveTrackingDetails
        ? LiveTrackingRepository(api).details(guid)
        : Future<LiveTrackingDetails?>.value();
    final decisionsF = FeatureSwitches.workshopDecisions
        ? WorkshopDecisionsRepository(api).load(guid)
        : null;
    final details = await detailsF;
    final r = await decisionsF;
    final pending = r?.data?.items
        .where((i) => i.decision == ItemDecision.pending)
        .firstOrNull;
    return (details: details, pending: pending);
  }

  @visibleForTesting
  static void clear() => _cache.clear();
}

/// Builds [builder] with the extras of [order]'s job. Flags off (or no
/// guid) → built once with [kNoHomeLive], no request.
final class HomeLiveBuilder extends StatefulWidget {
  const HomeLiveBuilder({
    super.key,
    required this.order,
    required this.builder,
  });

  final WorkOrder? order;
  final Widget Function(BuildContext context, HomeLive live) builder;

  @override
  State<HomeLiveBuilder> createState() => _HomeLiveBuilderState();
}

final class _HomeLiveBuilderState extends State<HomeLiveBuilder> {
  HomeLive _live = kNoHomeLive;

  String get _guid => (widget.order?.guid ?? '').trim();

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void didUpdateWidget(HomeLiveBuilder old) {
    super.didUpdateWidget(old);
    if ((old.order?.guid ?? '') != (widget.order?.guid ?? '')) {
      _live = kNoHomeLive;
      _fetch();
    }
  }

  void _fetch() {
    if (!HomeLiveData.enabled || _guid.isEmpty) return;
    final guid = _guid;
    HomeLiveData.load(guid).then((v) {
      if (mounted && guid == _guid) setState(() => _live = v);
    });
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _live);
}

/// «جاهزة 4:30 م» (stage cards); null without an ETA.
String? homeReadyLabel(AppLocalizations t, HomeLive live, String lang) {
  final eta = live.details?.etaAt;
  return eta == null ? null : t.trlReadyAt(wsClock(eta, lang));
}

/// Greeting line «سيارتك جاهزة اليوم 4:30 م» (or «… الأحد 4:30 م»).
String? homeReadySentence(
  AppLocalizations t,
  HomeLive live,
  String lang, {
  DateTime? now,
}) {
  final eta = live.details?.etaAt;
  if (eta == null) return null;
  final n = now ?? DateTime.now();
  final l = eta.toLocal();
  final today = l.year == n.year && l.month == n.month && l.day == n.day;
  return today
      ? t.hmCarReadyToday(wsClock(eta, lang))
      : t.hmCarReadyOn(
          formatDate(l, DatePatterns.weekday, lang),
          wsClock(eta, lang),
        );
}

/// Time under stage [i] (boards Fold_Open / Duo_Inner_Home / iPad_Home):
/// the real time for passed stages, «الآن» on the current one, the ETA on
/// «جاهزة»; '' otherwise. Null while liveTrackingDetails is off, so the
/// stage rows keep their old height.
String? homeStageTime(
  AppLocalizations t,
  HomeLive live,
  WorkOrder o,
  int i,
  String lang,
) {
  if (!FeatureSwitches.liveTrackingDetails || live.details == null) return null;
  final idx = o.stageIndex;
  if (i == idx) return t.trlNow;
  final at = live.details!.timeOf(i) ?? (i == 0 ? o.dateIn : null);
  if (i < idx) return at == null ? '' : wsClock(at, lang);
  final eta = live.details!.etaAt;
  if (i == 3 && eta != null) return wsClock(eta, lang);
  return '';
}

/// «بانتظار موافقتك» on the home boards: the item, price, technician note
/// and either «رفض» / «موافقة» ([twoButtons], Duo_Half / Fold) or one
/// «مراجعة وموافقة» (iPad / Duo inner). Every button opens the decision
/// sheet ([onReview]) where the totals and undo live.
final class HomeDecisionCard extends StatelessWidget {
  const HomeDecisionCard({
    super.key,
    required this.item,
    required this.onReview,
    this.twoButtons = false,
    this.oneRow = false,
  });

  final AdditionalItem item;
  final VoidCallback onReview;
  final bool twoButtons;

  /// Boards Fold_Half / Duo_Half_Tabletop_*: one compact row — «name ·
  /// price» over the note at the start, «رفض» and «مراجعة وموافقة» at
  /// the end. Falls back to the stacked [twoButtons] card when the row
  /// has no room (narrow window, large text).
  final bool oneRow;

  @override
  Widget build(BuildContext context) {
    if (!oneRow) return _stacked(context);
    return LayoutBuilder(
      builder: (context, box) {
        final scale = MediaQuery.textScalerOf(context).scale(1);
        if (box.maxWidth < 560 * scale) return _stacked(context);
        return _row(context);
      },
    );
  }

  Widget _row(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final note = item.note(lang);
    return WsCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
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
                Row(
                  children: [
                    Flexible(
                      child: WsText(
                        item.name(lang),
                        style: WsType.head(context),
                      ),
                    ),
                    WsText(' · ', style: WsType.head(context)),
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
            expand: false,
            onPressed: onReview,
            child: WsText(t.wsdRejectShort),
          ),
          const SizedBox(width: 10),
          WsButton(
            small: true,
            expand: false,
            onPressed: onReview,
            child: WsText(t.wsdReviewApprove),
          ),
        ],
      ),
    );
  }

  Widget _stacked(BuildContext context) {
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
          // Boards iPad_Home / Duo_*_Home: the name on its own line, the
          // price beside a compact «مراجعة وموافقة» at the foot; the
          // two-button variant keeps the price beside the name.
          if (twoButtons)
            // Fold_Open_Narrow: a name that needs the whole line pushes
            // the price under it instead of wrapping beside it.
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  WsText(item.name(lang), style: WsType.head(context)),
                  wsAmount(context, item.amount, size: 17),
                ],
              ),
            )
          else
            WsText(item.name(lang), style: WsType.head(context)),
          if (note.isNotEmpty) ...[
            const SizedBox(height: 6),
            WsText(note, style: WsType.cap(context)),
          ],
          const SizedBox(height: 14),
          if (twoButtons)
            Row(
              children: [
                Expanded(
                  child: WsButton(
                    primary: false,
                    small: true,
                    onPressed: onReview,
                    child: WsText(t.wsdRejectShort),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: WsButton(
                    small: true,
                    onPressed: onReview,
                    child: WsText(t.wsdApproveShort),
                  ),
                ),
              ],
            )
          else
            // Large text: the button drops under the price instead of
            // squeezing it.
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  wsAmount(context, item.amount, size: 17),
                  WsButton(
                    small: true,
                    expand: false,
                    onPressed: onReview,
                    child: WsText(t.wsdReviewApprove),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// «أحمد، مستشار الخدمة · يرد عادة خلال 5 دقائق» with «اتصال» / «رسالة»
/// (home boards' «اليوم» column). Built only when the advisor is known.
final class HomeAdvisorCard extends StatelessWidget {
  const HomeAdvisorCard({
    super.key,
    required this.advisor,
    required this.onCall,
    required this.onMessage,
    this.withIcons = false,
  });

  final ServiceAdvisor advisor;
  final ValueChanged<String> onCall;
  final ValueChanged<String> onMessage;

  /// Boards iPad_Home / Duo_Inner_Home: a glyph before «اتصال» / «رسالة».
  final bool withIcons;

  Widget _iconLabel(IconData icon, String label) => !withIcons
      ? WsText(label)
      : Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: WsText(label)),
            const SizedBox(width: 6),
            HjIcon(icon, size: 18),
          ],
        );

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final scheme = Theme.of(context).colorScheme;
    final phone = (advisor.phone ?? '').trim();
    final wa = (advisor.whatsapp ?? '').trim();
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
                      t.trlAdvisorRole(advisor.name(lang)),
                      style: WsType.body(context, bold: true),
                    ),
                    if (advisor.replyMinutes != null)
                      WsText(
                        t.trlAdvisorReplies(advisor.replyMinutes!),
                        style: WsType.cap(context),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (phone.isNotEmpty || wa.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (phone.isNotEmpty)
                  Expanded(
                    child: WsButton(
                      primary: false,
                      small: true,
                      onPressed: () => onCall(phone),
                      child: _iconLabel(Icons.phone_outlined, t.trlCall),
                    ),
                  ),
                if (phone.isNotEmpty && wa.isNotEmpty) const SizedBox(width: 8),
                if (wa.isNotEmpty)
                  Expanded(
                    child: WsButton(
                      primary: false,
                      small: true,
                      onPressed: () => onMessage(wa),
                      child: _iconLabel(
                        HjIcons.chat,
                        t.trlMessage,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// «جاهزة» over «4:30 م» at the end of a stage card's headline (boards
/// Duo_Cover_Home / Duo_Half_Book_Home / Fold_Open / tabletop).
final class HomeReadyAt extends StatelessWidget {
  const HomeReadyAt({
    super.key,
    required this.eta,
    required this.color,
    required this.muted,
    this.size = 17,
    this.showDay = false,
  });

  final DateTime eta;
  final Color color;
  final Color muted;
  final double size;

  /// «اليوم» under the time when the car is ready today
  /// (Duo_Half_Tabletop_*).
  final bool showDay;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final time = wsClock(eta, lang);
    return Semantics(
      label: t.trlReadyAt(time),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            orderStageTitle(t, const OrderReady(), StageVocabulary.trackingShort),
            style: TextStyle(fontSize: TypeScale.small, color: muted),
          ),
          Text(
            time,
            style: TextStyle(
              fontSize: size,
              fontWeight: FontWeight.w800,
              height: 1.3,
              color: color,
            ),
          ),
          if (showDay && _isToday(eta))
            Text(t.trlToday, style: TextStyle(fontSize: TypeScale.small, color: muted)),
        ],
      ),
    );
  }
}

bool _isToday(DateTime at) {
  final l = at.toLocal();
  final n = DateTime.now();
  return l.year == n.year && l.month == n.month && l.day == n.day;
}
