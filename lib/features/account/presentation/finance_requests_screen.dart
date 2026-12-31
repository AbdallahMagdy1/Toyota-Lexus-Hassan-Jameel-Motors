import '../../../shared/layout/text_lines.dart';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router/routes.dart';

import '../../../core/constants/api_paths.dart';
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/back_header.dart';
import '../../../shared/widgets/app_states.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../home/presentation/widgets/home_bits.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../../../shared/motion/steps_fill.dart';
import '../../../shared/widgets/copyable_value.dart';
import '../../../core/design/tokens.dart';
import '../../../shared/uploads/doc_picker.dart';
import '../../../shared/contact/need_help_link.dart';
import 'widgets/finance_request_terms.dart';
import '../domain/finance_request.dart';
import '../domain/order_presentation.dart';

export '../domain/finance_request.dart' show FinanceRequest;

final class _State extends Equatable {
  const _State({this.loading = true, this.items = const []});

  final bool loading;
  final List<FinanceRequest> items;

  @override
  List<Object?> get props => [loading, items];
}

final class _Cubit extends Cubit<_State> {
  _Cubit() : super(const _State()) {
    load();
  }

  /// PLANNED endpoint (FeatureFlags.financeDocRequest, see
  /// docs/integration/finance.md): uploads the document the bank
  /// asked for. Returns false on any failure.
  static String documentsPath(String guid) =>
      '${ApiPaths.financeRequests}/$guid/documents';

  Future<bool> uploadRequestedDoc(
    FinanceRequest r,
    String base64,
    String fileName,
  ) async {
    if ((r.guid ?? '').isEmpty) return false;
    try {
      final res = await sl<ApiClient>().post<dynamic>(
        documentsPath(r.guid!),
        body: {
          'docType': r.requestedDocType,
          'fileName': fileName,
          'base64': base64,
        },
      );
      final code = res.statusCode ?? 0;
      final ok = code >= 200 && code < 300;
      if (ok) await load();
      return ok;
    } on DioException {
      return false;
    }
  }

  Future<void> load() async {
    emit(const _State());
    final user = sl<AuthBloc>().state.user;
    try {
      final res = await sl<ApiClient>().get<List<dynamic>>(
        ApiPaths.financeRequests,
        query: {
          'userId': ?user?.userId,
          if ((user?.phone ?? '').isNotEmpty) 'phone': user!.phone,
        },
      );
      final items = (res.data ?? [])
          .whereType<Map<String, dynamic>>()
          .map(FinanceRequest.fromJson)
          .toList();
      if (!isClosed) emit(_State(loading: false, items: items));
    } on DioException {
      if (!isClosed) emit(const _State(loading: false));
    }
  }
}

/// Finance requests tracker — the website's stepper + follow-up timeline.
final class FinanceRequestsScreen extends StatelessWidget {
  const FinanceRequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(create: (_) => _Cubit(), child: const _View());
  }
}

final class _View extends StatelessWidget {
  const _View();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final state = context.watch<_Cubit>().state;
    final cubit = context.read<_Cubit>();
    final lang = context.watch<LocaleCubit>().state.languageCode;

    return Column(
      children: [
        SafeArea(bottom: false, child: BackHeader(title: t.finReqTitle)),
        Expanded(
          child: state.loading
              ? SkeletonList(itemCount: 4, itemHeight: context.rs(110))
              : RefreshIndicator(
                  onRefresh: cubit.load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    // Board: the first card sits 6pt under the top bar.
                    padding: EdgeInsets.fromLTRB(
                      context.rs(16),
                      context.rs(6),
                      context.rs(16),
                      context.rs(110),
                    ),
                    children: [
                      if (state.items.isEmpty)
                        AppEmptyState(
                          icon: Icons.account_balance_outlined,
                          title: t.finReqEmpty,
                          message: t.finReqEmptyBody,
                          compact: true,
                        ),
                      for (final (i, r) in state.items.indexed) ...[
                        Padding(
                          padding: EdgeInsets.only(bottom: context.rs(12)),
                          child: _RequestCard(request: r, lang: lang)
                              .animate(delay: (35 * (i % 4)).ms)
                              .fadeIn(duration: 220.ms),
                        ),
                        if (OrderPresenter.finance(r).primaryAction
                                is UploadOrderAction &&
                            r.requestedDoc(lang) != null)
                          Padding(
                            padding: EdgeInsets.only(bottom: context.rs(12)),
                            child: _AttachRequestedDoc(request: r, lang: lang),
                          ),
                      ],
                      // Mockup: a quiet text action under the list.
                      SizedBox(height: context.rs(8)),
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: Size.fromHeight(context.rs(52)),
                          foregroundColor: Theme.of(
                            context,
                          ).colorScheme.onSurface,
                        ),
                        onPressed: () => context.push(Routes.finance),
                        child: Text(
                          t.finReqNew,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.bodyLarge),
                            fontWeight: FontWeight.w800,
                          ),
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

final class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.request, required this.lang});

  final FinanceRequest request;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final r = request;
    // Phase, stage words and action: the shared presenter.
    final p = OrderPresenter.finance(r);
    final stageLabels = p.trackLabels(t, StageVocabulary.finance);

    final waitingDoc =
        p.phase is OrderAwaitingDocuments && r.requestedDoc(lang) != null;
    final statusLabel = switch (p.phase) {
      OrderReady() || OrderCancelled() || OrderAwaitingDocuments() => p.title(
        t,
        StageVocabulary.finance,
      ),
      _ => t.frInReview,
    };
    final statusColor = r.rejected
        ? scheme.error
        : waitingDoc && scheme.brightness == Brightness.light
        ? scheme.primary
        : scheme.onSurface;

    // Mockup: car + year bold with the status at the end, bank · request
    // number muted, then the segmented bar (done = ink, current = brand).
    return Container(
      padding: EdgeInsets.all(context.rs(16)),
      decoration: softCardDecoration(context, radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  finReqCardTitle(
                    r.vehicleName(lang),
                    r.modelYear,
                    fallback: t.finApplyTitle,
                  ),
                  // «Toyota URBAN CRUISER GL 1…» cut at one line.
                  maxLines: context.lines(2),
                  overflow: context.clip,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.bodyLarge),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              SizedBox(width: context.rs(10)),
              // Board status: ink «قيد المراجعة» while in progress, brand
              // «بانتظار مستند» when the bank asked for a document; the
              // words carry the state, the dot only echoes it.
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: statusColor,
                ),
              ),
              SizedBox(width: context.rs(6)),
              Text(
                statusLabel,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.small),
                  fontWeight: FontWeight.w700,
                  color: statusColor,
                ),
              ),
            ],
          ),
          SizedBox(height: context.rs(6)),
          // Long-press copies the request number.
          LongPressCopy(
            label: t.cpyFinanceReqNo,
            value: '${r.orderId ?? ''}',
            child: Text(
              joinParts([
                r.bankName(lang),
                if (r.orderId != null) t.finReqNo('${r.orderId}'),
              ]),
              style: TextStyle(
                fontSize: context.rf(TypeScale.small),
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          SizedBox(height: context.rs(10)),
          // Step progress: the fill sweeps up to the current stage.
          StepsFill(
            count: stageLabels.length,
            filled: r.stageIndex + 1,
            gap: context.rs(4),
            trackColor: scheme.outlineVariant,
            colorOf: (s) => r.rejected && s == r.stageIndex
                ? scheme.error
                : s < r.stageIndex ||
                      (s == r.stageIndex && r.approved)
                ? scheme.onSurface
                : scheme.primary,
          ),
          SizedBox(height: context.rs(8)),
          Text(
            t.finReqStepOf(
              r.stageIndex + 1,
              stageLabels.length,
              p.stepTitle(t, StageVocabulary.finance),
            ),
            style: TextStyle(
              fontSize: context.rf(TypeScale.small),
              color: scheme.onSurfaceVariant,
            ),
          ),

          if (waitingDoc) ...[
            SizedBox(height: context.rs(10)),
            Text(
              t.frBankAsked(r.requestedDoc(lang)!),
              style: TextStyle(fontSize: context.rf(TypeScale.label)),
            ),
          ],
          if (r.rejected && (r.rejectReason ?? '').isNotEmpty) ...[
            SizedBox(height: context.rs(10)),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(context.rs(10)),
              decoration: BoxDecoration(
                color: scheme.error.withValues(alpha: 0.07),
                borderRadius: Corners.control,
              ),
              child: Text(
                '${t.finReqReason}: ${r.rejectReason}',
                style: TextStyle(
                  fontSize: context.rf(11.5),
                  color: scheme.error,
                ),
              ),
            ),
          ],
          if ((r.monthlyAmount ?? 0) > 0) ...[
            SizedBox(height: context.rs(10)),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  t.finEstMonthly,
                  style: TextStyle(
                    fontSize: context.rf(11.5),
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                PriceText(
                  price: r.monthlyAmount,
                  currency: '',
                  contactForPrice: '',
                  fontSize: context.rf(TypeScale.label),
                ),
              ],
            ),
          ],
          // Down payment, term and the approval note (already in the
          // payload, hidden when absent).
          FinanceRequestTerms(request: r),

          // Follow-up timeline (the website's سجل المتابعة).
          if (r.events.isNotEmpty) ...[
            SizedBox(height: context.rs(12)),
            Text(
              t.finReqTimeline,
              style: TextStyle(
                fontSize: context.rf(TypeScale.small),
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: context.rs(8)),
            for (final e in r.events)
              Padding(
                padding: EdgeInsets.only(bottom: context.rs(6)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(top: context.rs(4)),
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                    SizedBox(width: context.rs(8)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            [
                              orderStageTitle(
                                t,
                                parseOrderStatus(kFinanceStatuses, e.status),
                                StageVocabulary.finance,
                              ),
                              if ((e.note ?? '').isNotEmpty) e.note!,
                            ].join(' — '),
                            style: TextStyle(
                              fontSize: context.rf(11.5),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (e.createdAt != null)
                            Text(
                              e.createdAt!
                                  .toIso8601String()
                                  .substring(0, 16)
                                  .replaceAll('T', ' '),
                              textDirection: TextDirection.ltr,
                              style: TextStyle(
                                fontSize: context.rf(9.5),
                                color: scheme.onSurface.withValues(alpha: 0.5),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (r.orderId != null) ...[
            SizedBox(height: context.rs(6)),
            NeedHelpLink(topic: t.finReqNo('${r.orderId}')),
          ],
        ],
      ),
    );
  }
}

/// «أرفق كشف الحساب» (board FinanceRequests): picks a PDF/photo ≤ 4 MB and
/// uploads it to the planned documents endpoint.
final class _AttachRequestedDoc extends StatefulWidget {
  const _AttachRequestedDoc({required this.request, required this.lang});

  final FinanceRequest request;
  final String lang;

  @override
  State<_AttachRequestedDoc> createState() => _AttachRequestedDocState();
}

final class _AttachRequestedDocState extends State<_AttachRequestedDoc> {
  var _busy = false;

  Future<void> _attach() async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final cubit = context.read<_Cubit>();
    final doc = await pickDocument(context);
    if (doc == null || !mounted) return;
    setState(() => _busy = true);
    final ok = await cubit.uploadRequestedDoc(
      widget.request,
      base64Encode(doc.bytes),
      doc.name.isEmpty ? 'document' : doc.name,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    messenger.showSnackBar(
      SnackBar(content: Text(ok ? t.frDocSent : t.frDocFailed)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        side: BorderSide(color: scheme.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: Corners.control),
        textStyle: const TextStyle(
          fontFamily: kAppFontFamily,
          fontSize: TypeScale.title,
          fontWeight: FontWeight.w700,
        ),
      ),
      onPressed: _busy ? null : _attach,
      icon: _busy
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.photo_camera_outlined, size: IconSizes.m),
      label: Text(t.frAttachDoc(widget.request.requestedDoc(widget.lang)!)),
    );
  }
}

/// The card title: car and year; «طلب تمويل» / «Finance request» when the
/// request has no car (request 3836 showed an empty title).
@visibleForTesting
String finReqCardTitle(String? car, String? year, {required String fallback}) {
  final c = (car ?? '').trim();
  if (c.isEmpty) return fallback;
  return '$c ${(year ?? '').trim()}'.trim();
}

/// «Bank · Request no. 3836» without a leading or dangling « · » when a
/// part is missing (no bank: «Request no. 3836», not «· Request no. …»).
@visibleForTesting
String joinParts(Iterable<String?> parts, {String sep = ' · '}) => parts
    .map((p) => (p ?? '').trim())
    .where((p) => p.isNotEmpty)
    .join(sep);
