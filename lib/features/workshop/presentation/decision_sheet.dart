import '../../../shared/widgets/segment_style.dart';
import 'package:flutter/material.dart';
import 'package:hj_mobile/shared/widgets/action_pair.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/platform/haptics.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/navigation/sheet_routes.dart';
import '../../home/presentation/widgets/home_bits.dart' show PriceText;
import '../bloc/workshop_decision_cubit.dart';
import '../data/workshop_decisions_repository.dart';
import '../domain/workshop_decision_models.dart';
import 'workshop_bits.dart';
import '../../../shared/widgets/copyable_value.dart';
import '../../../shared/widgets/app_media.dart';
import '../../../core/design/tokens.dart';

/// Header facts of the job order shown at the top of the sheet.
final class DecisionSheetHeader {
  const DecisionSheetHeader({
    required this.orderNo,
    this.branch = '',
    required this.stageIndex,
    this.advisorPhone,
  });

  final String orderNo;
  final String branch;
  final int stageIndex;
  final String? advisorPhone;
}

/// One car in the sheet's switcher («كامري · 4:30 م»).
final class DecisionCarTab {
  const DecisionCarTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
}

/// TrackSheet: opens over the live tracking page; resolves to the decision
/// taken (null when closed without deciding).
Future<ItemDecision?> showWorkshopDecisionSheet(
  BuildContext context, {
  required WorkshopDecisionCubit cubit,
  required DecisionSheetHeader header,
  List<DecisionCarTab> tabs = const [],
  ValueChanged<String>? onCall,
}) {
  return showAppModalSheet<ItemDecision>(
    context,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: _DecisionSheet(header: header, tabs: tabs, onCall: onCall),
    ),
  );
}

final class _DecisionSheet extends StatelessWidget {
  const _DecisionSheet({required this.header, required this.tabs, this.onCall});

  final DecisionSheetHeader header;
  final List<DecisionCarTab> tabs;
  final ValueChanged<String>? onCall;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<WorkshopDecisionCubit>().state;
    final cubit = context.read<WorkshopDecisionCubit>();
    final t = AppLocalizations.of(context);
    Future<void> decide(bool approve) async {
      final item = state.pending;
      if (item == null) return;
      final nav = Navigator.of(context);
      final messenger = ScaffoldMessenger.maybeOf(context);
      final ok = await (approve ? cubit.approve(item) : cubit.reject(item));
      if (ok) {
        approve ? Haptics.success() : Haptics.light();
        nav.pop(approve ? ItemDecision.approved : ItemDecision.rejected);
      } else {
        Haptics.error();
        messenger?.showSnackBar(
          SnackBar(
            content: WsText(
              cubit.state.failure == DecisionFailure.conflict
                  ? t.wsdConflict
                  : t.wsdError,
            ),
          ),
        );
      }
    }

    return DecisionSheetView(
      state: state,
      header: header,
      tabs: tabs,
      onApprove: () => decide(true),
      onReject: () => decide(false),
      onClose: () => Navigator.of(context).maybePop(),
      onCall: header.advisorPhone == null || onCall == null
          ? null
          : () => onCall!(header.advisorPhone!),
    );
  }
}

/// Pure TrackSheet layout (pumped directly by tests and the preview).
final class DecisionSheetView extends StatelessWidget {
  const DecisionSheetView({
    super.key,
    required this.state,
    required this.header,
    this.tabs = const [],
    required this.onApprove,
    required this.onReject,
    required this.onClose,
    this.onCall,
  });

  final WorkshopDecisionState state;
  final DecisionSheetHeader header;
  final List<DecisionCarTab> tabs;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onClose;
  final VoidCallback? onCall;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final scheme = Theme.of(context).colorScheme;
    final data = state.data;
    final item = state.pending;
    final stages = wsStageLabels(t);
    final stage = header.stageIndex.clamp(0, stages.length - 1);
    final height = MediaQuery.sizeOf(context).height - 64;

    return SizedBox(
      height: height,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              children: [
                // Drag handle centred, close button at the end.
                SizedBox(
                  height: 44,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 40,
                        height: 5,
                        decoration: BoxDecoration(
                          color: scheme.outlineVariant,
                          borderRadius: Corners.pill,
                        ),
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: WsIconButton(
                          icon: Icons.close_rounded,
                          tooltip: t.wsdClose,
                          onPressed: onClose,
                        ),
                      ),
                    ],
                  ),
                ),
                if (tabs.length > 1) ...[
                  const SizedBox(height: 12),
                  _CarSegment(tabs: tabs, label: t.wsdCarSeg),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // The job card number copies.
                          CopyableValue(
                            label: t.cpyJobCardNo,
                            value: header.orderNo,
                            display: [
                              t.trlOrderNo(header.orderNo),
                              if (header.branch.isNotEmpty) header.branch,
                            ].join(' · '),
                            showLabel: false,
                            style: WsType.cap(context)
                                .copyWith(fontWeight: FontWeight.w400),
                          ),
                          WsText(stages[stage], style: WsType.title(context)),
                        ],
                      ),
                    ),
                    if (onCall != null)
                      WsIconButton(
                        icon: Icons.phone_outlined,
                        tooltip: t.trlCallAdvisor,
                        onPressed: onCall,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                StageSegments(current: stage),
                const SizedBox(height: 12),
                if (data != null && data.lines.isNotEmpty) ...[
                  OrderLinesCard(
                    data: data,
                    lang: lang,
                    showDecided: false,
                    emphasiseStatus: true,
                  ),
                  const SizedBox(height: 12),
                ],
                if (item != null && data != null)
                  _ItemCard(item: item, data: data, lang: lang)
                else if (state.load == DecisionLoad.loading)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
              ],
            ),
          ),
          // Sticky footer: the promise + decline / approve.
          Container(
            padding: EdgeInsets.fromLTRB(16, 14, 16, wsBottomInset(context)),
            decoration: BoxDecoration(
              color: scheme.surface,
              border: Border(top: BorderSide(color: scheme.outlineVariant)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                WsText(
                  t.wsdFootnote,
                  textAlign: TextAlign.center,
                  style: WsType.cap(context),
                ),
                const SizedBox(height: 10),
                // Side by side when both labels fit on one line, stacked
                // otherwise (2× on 320 squeezed «وافق · ﷼ 1,250» to 18%).
                ActionPair(
                  secondary: WsButton(
                    primary: false,
                    onPressed: item == null || state.submitting
                        ? null
                        : onReject,
                    child: WsText(t.wsdReject),
                  ),
                  primary: WsButton(
                    onPressed: item == null || state.submitting
                        ? null
                        : onApprove,
                    child: item == null
                        ? WsText(t.wsdApprove('').replaceAll(' · ', ''))
                        : wsLabelWithAmount(
                            context,
                            t.wsdApprove,
                            item.amount,
                            size: context.rf(17),
                            color: scheme.onPrimary,
                          ),
                  ),
                  secondaryLabel: t.wsdReject,
                  primaryLabel: item == null
                      ? t.wsdApprove('').replaceAll(' · ', '')
                      : t.wsdApprove('${item.amount}'),
                  labelStyle: TextStyle(
                    fontSize: context.rf(TypeScale.title),
                    fontWeight: FontWeight.w700,
                  ),
                  hPadding: 16,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The highlighted extra item: name, technician note, photo, price and the
/// order total either way.
final class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.item, required this.data, required this.lang});

  final AdditionalItem item;
  final WorkshopDecisions data;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final note = item.note(lang);
    Widget total(String label, double? v) => v == null
        ? const SizedBox.shrink()
        : Row(
            children: [
              Expanded(child: WsText(label, style: WsType.cap(context))),
              PriceText(
                price: v,
                currency: '',
                contactForPrice: '',
                fontSize: context.rf(TypeScale.label),
              ),
            ],
          );

    return WsCard(
      padding: const EdgeInsets.all(14),
      outline: scheme.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WsText(
            t.wsdSheetLabel,
            style: WsType.cap(
              context,
            ).copyWith(color: brandInk(context), fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              if ((item.photoUrl ?? '').isNotEmpty) ...[
                _Photo(url: item.photoUrl!, label: t.wsdPhoto),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WsText(
                      item.name(lang),
                      style: WsType.body(context, bold: true),
                    ),
                    if (note.isNotEmpty)
                      WsText(note, style: WsType.cap(context)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              PriceText(
                price: item.amount,
                currency: '',
                contactForPrice: t.wsdFree,
                fontSize: context.rf(TypeScale.bodyLarge),
              ),
            ],
          ),
          if (data.totalIfApproved != null || data.totalIfRejected != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: scheme.outlineVariant)),
              ),
              child: total(t.wsdTotalIfApproved, data.totalIfApproved),
            ),
            const SizedBox(height: 10),
            total(t.wsdTotalIfRejected, data.totalIfRejected),
          ],
        ],
      ),
    );
  }
}

/// Technician photo thumbnail; tap opens it full size.
final class _Photo extends StatelessWidget {
  const _Photo({required this.url, required this.label});

  final String url;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      image: true,
      label: label,
      child: InkWell(
        borderRadius: Corners.control,
        onTap: () => showDialog<void>(
          context: context,
          builder: (ctx) => Dialog(
            clipBehavior: Clip.antiAlias,
            child: InteractiveViewer(
              // Screen-sized decode, 2× headroom for pinch-zoom.
              child: AppMedia(
                kind: MediaKind.viewer,
                url: url,
                decodeWidth: MediaQuery.sizeOf(ctx).width * 2,
              ),
            ),
          ),
        ),
        child: SizedBox.square(
          dimension: 48,
          child: AppMedia(
            kind: MediaKind.photo,
            url: url,
            framed: true,
            decodeWidth: 48,
          ),
        ),
      ),
    );
  }
}

/// The board's segmented control (iOS style, 44pt segments).
final class _CarSegment extends StatelessWidget {
  const _CarSegment({required this.tabs, required this.label});

  final List<DecisionCarTab> tabs;
  final String label;

  /// The shared segmented control (raised thumb + check + bold,
  /// `selected`); stacks when a label would wrap in its share.
  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    container: true,
    child: SegmentTrack(
      labels: [for (final tab in tabs) tab.label],
      selected: tabs.indexWhere((tab) => tab.selected),
      hPadding: 6,
      onSelected: (i) => tabs[i].onTap(),
    ),
  );
}
