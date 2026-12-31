import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/motion/check_draw.dart';
import '../../data/vehicles_repository.dart';
import '../../../../shared/widgets/copyable_value.dart';
import '../../../../shared/widgets/app_media.dart';
import '../../../../core/design/tokens.dart';

/// ModelDetail: "Notify me when available online" card with a switch.
/// Behind `FeatureFlags.notifyWhenOnline` (the endpoint is planned).
final class NotifyWhenOnlineCard extends StatefulWidget {
  const NotifyWhenOnlineCard({super.key, required this.slug, this.repo});

  final String slug;

  /// Injected in tests; defaults to the service locator.
  final VehiclesRepository? repo;

  @override
  State<NotifyWhenOnlineCard> createState() => _NotifyWhenOnlineCardState();
}

final class _NotifyWhenOnlineCardState extends State<NotifyWhenOnlineCard> {
  bool _on = false;
  bool _busy = false;

  Future<void> _toggle(bool v) async {
    final messenger = ScaffoldMessenger.of(context);
    final t = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _on = v;
    });
    final repo = widget.repo ?? sl<VehiclesRepository>();
    final res = await repo.setOnlineAlert(widget.slug, enabled: v);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _on = res ?? !v;
    });
    if (res == null) {
      messenger.showSnackBar(SnackBar(content: Text(t.stateErrorBody)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: EdgeInsetsDirectional.fromSTEB(
        context.rs(14),
        context.rs(12),
        context.rs(14),
        context.rs(12),
      ),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: Corners.tile,
      ),
      child: Row(
        children: [
          Icon(
            Icons.notifications_none_rounded,
            size: 22,
            color: scheme.onSurfaceVariant,
          ),
          SizedBox(width: context.rs(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.modelNotifyOnline,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.body),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  t.modelNotifyOnlineSub,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Directionality(
  // Board `.toggle`: ON = knob on the physical right, in Arabic too.
  textDirection: TextDirection.ltr,
  child: Switch(value: _on, onChanged: _busy ? null : _toggle),
),
        ],
      ),
    );
  }
}

/// CallbackSent board as a full page: shown after the model "request a
/// quote" form succeeds (replaces the old snackbar).
final class QuoteSentPage extends StatelessWidget {
  const QuoteSentPage({
    super.key,
    this.reference,
    this.phone,
    this.car,
  });

  final String? reference;
  final String? phone;

  /// Board QuoteSent: the model the quote was asked for (name, year,
  /// photo). With it the page reads «وصل طلب عرض السعر», shows the model
  /// and the reference, and leads back to the models; without it it is
  /// the CallbackSent page.
  final ({String name, String? year, String? image})? car;


  static Future<void> open(
    BuildContext context, {
    String? reference,
    String? phone,
    ({String name, String? year, String? image})? car,
  }) => Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => QuoteSentPage(
        reference: reference,
        phone: phone,
        car: car,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (car != null) return _quote(context, car!);
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    // [copy] names an identifier (reference, phone): the shared copy
    // button + long-press copy; its 44 pt target replaces the padding.
    Widget row(String label, String value, {bool ltr = true, String? copy}) =>
        Padding(
      padding: EdgeInsets.symmetric(
        horizontal: context.rs(16),
        vertical: copy == null ? context.rs(16) : context.rs(4),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: TextStyle(fontSize: context.rf(TypeScale.body))),
          ),
          // Flexible: a long value (the working-hours line) wraps at the
          // end instead of overflowing.
          Flexible(
            child: copy != null
                ? CopyableValue(
                    label: copy,
                    value: value,
                    showLabel: false,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.label),
                      fontWeight: FontWeight.w400,
                    ),
                  )
                : Text(
              value,
              textAlign: TextAlign.end,
              textDirection: ltr ? TextDirection.ltr : null,
              style: TextStyle(
                fontSize: context.rf(TypeScale.label),
                fontWeight: FontWeight.w400,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
    final ref = (reference ?? '').trim();
    final tel = (phone ?? '').trim();
    final rows = [
      if (ref.isNotEmpty) row(t.csDoneRef, ref, copy: t.cpyReference),
      if (tel.isNotEmpty) row(t.csDoneCallOn, tel, copy: t.cpyPhone),
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Align(
          alignment: Alignment.topCenter,
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    context.rs(16), context.rs(104), context.rs(16), context.rs(24)),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: scheme.onSurface,
                              shape: BoxShape.circle,
                            ),
                            child: CheckDraw(size: 56, color: scheme.surface, fill: scheme.onSurface),
                          ),
                        ),
                        SizedBox(height: context.rs(18)),
                        Semantics(
                          container: true,
                          header: true,
                          liveRegion: true,
                          child: Text(
                            t.csDoneTitle,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.display),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        SizedBox(height: context.rs(6)),
                        Text(
                          t.csDoneContact,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.label),
                            height: 1.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        if (rows.isNotEmpty) ...[
                          SizedBox(height: context.rs(18)),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerLowest,
                              borderRadius: Corners.tile,
                            ),
                            child: Column(
                              children: [
                                for (var i = 0; i < rows.length; i++) ...[
                                  if (i > 0)
                                    Divider(
                                      height: 1,
                                      color: scheme.outlineVariant,
                                    ),
                                  rows[i],
                                ],
                              ],
                            ),
                          ),
                        ],
                        // Board CallbackSent: the finance hand-off note.
                        SizedBox(height: context.rs(16)),
                        Text(
                          t.csDoneFinanceHint,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            height: 1.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surface,
              border: Border(top: BorderSide(color: scheme.outlineVariant)),
            ),
            child: Padding(
            padding: EdgeInsets.fromLTRB(
                context.rs(16),
                context.rs(12),
                context.rs(16),
                context.rs(12) + MediaQuery.paddingOf(context).bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  child: Text(t.csBackToStore),
                ),
                SizedBox(height: context.rs(8)),
                // «قدّم طلب التمويل»: the existing finance hub.
                OutlinedButton(
                  onPressed: () {
                    final router = GoRouter.of(context);
                    Navigator.of(context).maybePop();
                    router.go(Routes.finance);
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    backgroundColor: scheme.surface,
                    foregroundColor: scheme.onSurface,
                    // CallbackSent board: the same label weight as the
                    // primary button above.
                    textStyle: FilledButtonTheme.of(context)
                        .style
                        ?.textStyle
                        ?.resolve(const {}),
                  ),
                  child: Text(t.csApplyFinance),
                ),
              ],
            ),
          )
            ),
          ],
        ),
      ),
    );
  }

  /// Board QuoteSent: the check, «وصل طلب عرض السعر», who calls back and
  /// when, the model card, the request number; «العودة إلى الموديلات».
  Widget _quote(
    BuildContext context,
    ({String name, String? year, String? image}) car,
  ) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final ref = (reference ?? '').trim();
    final year = (car.year ?? '').trim();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                    context.rs(24), context.rs(96), context.rs(24), context.rs(24)),
                child: Column(
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        shape: BoxShape.circle,
                      ),
                      child: CheckDraw(
                          size: 72,
                          color: scheme.onSurface,
                          fill: scheme.surfaceContainerHighest),
                    ),
                    SizedBox(height: context.rs(20)),
                    Semantics(
                      container: true,
                      header: true,
                      liveRegion: true,
                      child: Text(
                        t.qsTitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.display),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    SizedBox(height: context.rs(8)),
                    Text(
                      t.qsBody,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.body),
                        height: 1.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    SizedBox(height: context.rs(22)),
                    Container(
                      padding: EdgeInsets.all(context.rs(10)),
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: Corners.card,
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 96,
                            height: 64,
                            child: AppMedia(
                              kind: MediaKind.carThumb,
                              url: car.image,
                              decodeWidth: 96,
                              radius: 12,
                            ),
                          ),
                          SizedBox(width: context.rs(12)),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  car.name,
                                  style: TextStyle(
                                    fontSize: context.rf(TypeScale.body),
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                if (year.isNotEmpty)
                                  Text(
                                    t.qsModelYear(year),
                                    style: TextStyle(
                                      fontSize: context.rf(TypeScale.small),
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (ref.isNotEmpty) ...[
                      SizedBox(height: context.rs(14)),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            t.csDoneRef,
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.small),
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          SizedBox(width: context.rs(6)),
                          CopyableValue(
                            label: t.cpyReference,
                            value: ref,
                            showLabel: false,
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.small),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(context.rs(16), context.rs(12),
                  context.rs(16), context.rs(12)),
              child: FilledButton(
                onPressed: () => Navigator.of(context).maybePop(),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: Text(t.qsBackToModels),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
