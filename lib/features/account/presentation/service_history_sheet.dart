import '../../../shared/layout/text_lines.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/navigation/sheet_routes.dart';
import '../../../shared/widgets/app_states.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../home/presentation/widgets/home_bits.dart';
import '../../jobcard/presentation/jobcard_pay_sheet.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../data/account_repository.dart';
import '../domain/account_models.dart';
import '../../../shared/widgets/copyable_value.dart';
import '../../../core/format/app_dates.dart';
import '../../../core/design/tokens.dart';
import '../../../shared/icons/hj_icons.dart';

/* ═══════════════════════════ Service history ═══════════════════════════ */

/// «سجل الصيانة»: the car's previous maintenance visits with us (closed
/// work orders, newest first) — the service done, date, branch, odometer
/// and invoice total. Tapping a visit opens its job card (line items +
/// invoice).
Future<void> showServiceHistorySheet(
  BuildContext context, {
  required GarageCar car,
}) => showHeroBottomSheet<void>(
  context,
  heightFactor: 0.92,
  builder: (_) => _ServiceHistoryView(car: car),
);

/// A sheet body that centres [child] when it fits and scrolls when it does
/// not (2× text): the viewport's height is a minimum, never a fixed size.
@visibleForTesting
Widget scrollCentered(Widget child) => LayoutBuilder(
  builder: (context, box) => SingleChildScrollView(
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: box.maxHeight),
      child: Center(child: child),
    ),
  ),
);

final class _ServiceHistoryView extends StatefulWidget {
  const _ServiceHistoryView({required this.car});

  final GarageCar car;

  @override
  State<_ServiceHistoryView> createState() => _ServiceHistoryViewState();
}

final class _ServiceHistoryViewState extends State<_ServiceHistoryView> {
  List<ServiceVisit>? _visits;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final vin = (widget.car.vin ?? '').trim();
    final userId = sl<AuthBloc>().state.user?.userId;
    final visits = vin.isEmpty || userId == null
        ? null
        : await AccountRepository(
            sl<ApiClient>(),
          ).serviceHistory(vin: vin, userId: userId);
    if (!mounted) return;
    setState(() {
      _visits = visits;
      _loading = false;
    });
  }

  void _retry() {
    setState(() => _loading = true);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;
    final visits = _visits;

    final Widget body;
    if (_loading) {
      body = SkeletonList(itemCount: 5, itemHeight: context.rs(88));
    } else if (visits == null) {
      body = scrollCentered(
        AppErrorState(
          title: t.shLoadFailed,
          retryLabel: t.stateRetry,
          onRetry: _retry,
          compact: true,
        ),
      );
    } else if (visits.isEmpty) {
      body = scrollCentered(
        Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.history_rounded,
                size: IconSizes.xl,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(height: 12),
              Text(
                t.shEmpty,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.body),
                  height: 1.5,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      body = ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: visits.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, i) =>
            _VisitCard(visit: visits[i], lang: lang, latest: i == 0),
      );
    }

    return Material(
      color: sheetSurface(context),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            const SizedBox(height: 8),
            const Center(child: SheetHandle()),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            t.hmServiceHistory,
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.headline),
                              height: 1.3,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          [
                            widget.car.carTitle(lang),
                            if (visits != null && visits.isNotEmpty)
                              t.shCount('${visits.length}'),
                          ].join(' · '),
                          maxLines: context.lines(1),
                          overflow: context.clip,
                          style: TextStyle(
                            fontSize: context.rf(12.5),
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

/// One visit: date + «الأحدث» on the newest, the service (a periodic step
/// reads «صيانة 30,000 كم»), the work description, branch · odometer, and
/// the invoice total; the chevron opens the job card.
final class _VisitCard extends StatelessWidget {
  const _VisitCard({
    required this.visit,
    required this.lang,
    required this.latest,
  });

  final ServiceVisit visit;
  final String lang;
  final bool latest;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final v = visit;
    final pm = v.pmKm;
    final name = v.serviceName(lang);
    final desc = v.description(lang);
    final title = pm != null
        ? t.acNextServiceKm(formatPrice(pm.toDouble()))
        : name.isNotEmpty
        ? name
        : (desc.isNotEmpty ? desc : t.shVisit);
    // The work description only when it adds to the title.
    final detail = desc.isNotEmpty && desc != title ? desc : null;
    final odo = v.odometer;
    final meta = [
      if (v.branch(lang).isNotEmpty) v.branch(lang),
      if (odo != null) t.svcPlanLastAtKm(formatPrice(odo.toDouble())),
      if ((v.orderId ?? '').isNotEmpty) '#${v.orderId}',
    ].join(' · ');
    final date = v.date;
    final total = v.grandTotal;
    final canOpen = (v.guid ?? '').isNotEmpty;

    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        // Long-press copies the visit's job card number («#58213»).
        onLongPress: (v.orderId ?? '').isEmpty
            ? null
            : () => copyToClipboard(
                context,
                value: v.orderId!,
                label: t.cpyJobCardNo,
              ),
        onTap: canOpen
            ? () => showJobCardPaySheet(context, guid: v.guid!)
            : null,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.12),
                  borderRadius: Corners.control,
                ),
                child: HjGlyphIcon(
                  HjGlyph.tool,
                  size: IconSizes.m,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (date != null)
                          Text(
                            formatDate(date, DatePatterns.yMMMd, lang),
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.small),
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        if (latest) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.onSurface,
                              borderRadius: Corners.pill,
                            ),
                            child: Text(
                              t.shLatest,
                              style: TextStyle(
                                fontSize: context.rf(10.5),
                                fontWeight: FontWeight.w700,
                                color: scheme.surface,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      maxLines: context.lines(2),
                      overflow: context.clip,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.bodyLarge),
                        height: 1.35,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (detail != null)
                      Text(
                        detail,
                        maxLines: context.lines(2),
                        overflow: context.clip,
                        style: TextStyle(
                          fontSize: context.rf(12.5),
                          height: 1.4,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    if (meta.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        meta,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (total != null && total > 0)
                    Text(
                      '${formatPrice(total)} ${t.shSar}',
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.label),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  if (canOpen)
                    Icon(
                      Icons.chevron_right_rounded,
                      color: scheme.onSurfaceVariant,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
