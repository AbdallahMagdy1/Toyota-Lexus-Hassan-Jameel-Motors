import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/utils/bidi.dart' show bidiJoin;

import '../../../shared/layout/text_lines.dart' show ButtonText, TextLines, WordSafeText;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design/tokens.dart';
import '../../../core/di/injector.dart';
import '../../../core/format/app_dates.dart';
import '../../../core/format/app_numbers.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/app_media.dart';
import '../../../shared/widgets/price_text.dart' show riyalSpan;
import '../../account/data/account_repository.dart';
import '../../account/domain/account_models.dart';
import '../../account/presentation/service_history_sheet.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../home/presentation/widgets/home_bits.dart' show softCardDecoration;
import '../../settings/bloc/locale_cubit.dart';

/// Board AS_Hub / AS_Hub_NoPM: the active car and its next service first.
///
/// One card: the car on its light photo stage (name · plate chip, «تغيير»),
/// then either the server's next service («صيانة 45,000 كم», km left, the
/// bar, the last odometer reading with «حدّثها») and the book button, or —
/// when App_Vehicle_NextPM has no next step — «لا نعرف موعد صيانتها
/// القادمة بعد» with «أدخل قراءة العداد» (the app never guesses a km).
///
/// Server data only: the usage-profile basis (FeatureFlags.usageProfiles),
/// the package price row (maintenancePackageTiers), the coupon row
/// (couponWallet) and the earliest slot are not shown (flags off / not
/// fetched here).
///
/// Four type sizes: title (17), headline (20, the due km), button / row
/// title (15) and label (13).
@visibleForTesting
final class MaintenanceCarHeader extends StatelessWidget {
  const MaintenanceCarHeader({
    super.key,
    required this.home,
    required this.onPackage,
    this.onChangeCar,
    this.onUpdateReading,
    this.onBook,
    this.onSchedule,
    this.visits,
  });

  final HomeState? home;

  /// The car's service history (the same request «سجل الصيانة» shows).
  /// «لا يوجد لها سجل صيانة لدينا» only when it came back empty; with
  /// visits, or unknown (loading / failed / not given), a neutral line.
  final Future<List<ServiceVisit>?>? visits;

  /// «ماذا تشمل الباقة؟» — the due package's items.
  final VoidCallback onPackage;
  final VoidCallback? onChangeCar;

  /// «حدّثها» / «أدخل قراءة العداد» — the odometer sheet.
  final VoidCallback? onUpdateReading;

  /// «احجز» / «احجز صيانة واختر الخدمة بنفسك» — the booking sheet.
  final VoidCallback? onBook;

  /// «جدول الصيانة لسيارتك» — the car's plan steps.
  final VoidCallback? onSchedule;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final car = home?.car;
    if (car == null) return const SizedBox.shrink();
    final pm = home?.nextPm;
    final next = pm?.nextPmkm;
    final gutter = EdgeInsets.fromLTRB(
      context.rs(16),
      context.rs(6),
      context.rs(16),
      0,
    );
    return Padding(
      padding: gutter,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: softCardDecoration(context, radius: 24),
            padding: EdgeInsets.all(context.rs(8)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _PhotoStage(
                  car: car,
                  lang: lang,
                  // Board AS_Hub_NoPM: «أضفتها بنفسك» on a car the user
                  // added (fetchType user), not one bought with us.
                  selfAdded:
                      next == null &&
                      (car.fetchType ?? '').toLowerCase() == 'user',
                  onChange: onChangeCar,
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    context.rs(8),
                    context.rs(14),
                    context.rs(8),
                    context.rs(8),
                  ),
                  child: next != null
                      ? _NextDue(
                          pm: pm!,
                          lang: lang,
                          onUpdate: onUpdateReading,
                          onBook: onBook,
                        )
                      : FutureBuilder<List<ServiceVisit>?>(
                          future: visits,
                          builder: (context, snap) => _NoNextPm(
                            noHistory:
                                snap.connectionState == ConnectionState.done &&
                                snap.data != null &&
                                snap.data!.isEmpty,
                            onReading: onUpdateReading,
                            onBook: onBook,
                          ),
                        ),
                ),
              ],
            ),
          ),
          if (next != null) ...[
            SizedBox(height: context.rs(14)),
            _HubRows(
              rows: [
                (
                  t.mhWhatsIncluded,
                  t.mhDueService(formatNumber(next)),
                  onPackage,
                ),
                (t.mhCarSchedule, t.mhNextKm(formatNumber(next)), onSchedule),
              ],
            ),
          ] else ...[
            SizedBox(height: context.rs(14)),
            const _WhyNoDate(),
          ],
        ],
      ),
    );
  }
}

TextStyle _label(BuildContext context, {Color? color, FontWeight? weight}) =>
    TextStyle(
      fontSize: context.rf(TypeScale.label),
      height: 1.5,
      fontWeight: weight,
      color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
    );

/// The car on the light stage; the name chip at the start, «تغيير» at the
/// end (boards: white pills on the stage, nothing over the car).
final class _PhotoStage extends StatelessWidget {
  const _PhotoStage({
    required this.car,
    required this.lang,
    required this.selfAdded,
    this.onChange,
  });

  final GarageCar car;
  final String lang;
  final bool selfAdded;
  final VoidCallback? onChange;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    // Plates are shown masked (owner rule; order_presentation policy).
    final plate = car.maskedPlate(lang);
    final pill = BoxDecoration(
      color: scheme.surface,
      borderRadius: Corners.pill,
    );
    final chipText = _label(context, color: scheme.onSurface);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: Corners.media,
        gradient: photoStageGradient(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              context.rs(10),
              context.rs(10),
              context.rs(10),
              0,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 32),
                    padding: EdgeInsets.symmetric(
                        horizontal: context.rs(12), vertical: context.rs(4)),
                    decoration: pill,
                    // Text fit: the chip never wraps — the plate (or the
                    // «added by you» note) drops when the line won't fit.
                    child: LayoutBuilder(builder: (context, box) {
                      // Each part isolated and «·»-separated: a Latin name
                      // («ES 2024») orders like an Arabic one, and the plate
                      // keeps its dots (was «••ES 2024  ABC 12»).
                      final title = TextSpan(
                        text: bidiJoin([car.carTitle(lang)]),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      );
                      final extra = selfAdded
                          ? ' · ${t.mhSelfAdded}'
                          : plate.isNotEmpty
                              ? ' · ${bidiJoin([plate])}'
                              : '';
                      final full = TextSpan(
                          style: chipText,
                          children: [title, TextSpan(text: extra)]);
                      final tp = TextPainter(
                        text: full,
                        textDirection: Directionality.of(context),
                        textScaler: MediaQuery.textScalerOf(context),
                        maxLines: 1,
                      )..layout(maxWidth: box.maxWidth);
                      final fits = !tp.didExceedMaxLines;
                      tp.dispose();
                      return Text.rich(
                        fits
                            ? full
                            : TextSpan(style: chipText, children: [title]),
                        softWrap: false,
                      );
                    }),
                  ),
                ),
                // A gap, not a Spacer: a Spacer took half the row and cut
                // the car chip («2024 ي») at large text.
                SizedBox(width: context.rs(8)),
                if (onChange != null)
                  Semantics(
                    button: true,
                    child: Material(
                      color: scheme.surface,
                      shape: const StadiumBorder(),
                      child: InkWell(
                        customBorder: const StadiumBorder(),
                        onTap: onChange,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: 32,
                            minWidth: 44,
                          ),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: context.rs(12),
                              vertical: context.rs(4),
                            ),
                            child: Text(
                              t.partsGuestChange,
                              softWrap: false,
                              style: _label(
                                context,
                                color: AppPalette.of(context).link,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: context.rs(118),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                context.rs(28),
                context.rs(4),
                context.rs(28),
                context.rs(8),
              ),
              child: AppMedia(
                kind: MediaKind.carCard,
                url: car.image,
                decodeWidth: 400,
                semanticLabel: car.carTitle(lang),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// «صيانة 45,000 كم» · «متبقٍ 300 كم», the bar, the odometer line and the
/// book button.
final class _NextDue extends StatelessWidget {
  const _NextDue({
    required this.pm,
    required this.lang,
    this.onUpdate,
    this.onBook,
  });

  final NextPm pm;
  final String lang;
  final VoidCallback? onUpdate;
  final VoidCallback? onBook;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final next = pm.nextPmkm!;
    final left = pm.remainingKM;
    final progress = pm.progress;
    final odo = pm.currentOdometer;
    final odoDate = pm.odometerDate;
    final odoLine = odo == null || odo <= 0
        ? null
        : [
            switch (pm.odometerSource) {
              'branch' => t.mhOdoBranch(formatNumber(odo)),
              'last_service' => t.svcPlanOdoFromService(formatNumber(odo)),
              _ => t.mhOdoYours(formatNumber(odo)),
            },
            if (odoDate != null)
              formatDate(odoDate, DatePatterns.dayMonth, lang),
          ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(
                t.mhDueService(formatNumber(next)),
                style: TextStyle(
                  fontSize: context.rf(TypeScale.headline),
                  height: 1.35,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (left != null) ...[
              SizedBox(width: context.rs(8)),
              Text(
                left >= 0
                    ? t.mhKmLeft(formatNumber(left))
                    : t.mhKmOverdue(formatNumber(-left)),
                style: _label(
                  context,
                  color: left >= 0 ? scheme.onSurface : scheme.error,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
        if (progress != null) ...[
          SizedBox(height: context.rs(8)),
          ClipRRect(
            borderRadius: Corners.pill,
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              color: scheme.primary,
              backgroundColor: scheme.outlineVariant,
              semanticsLabel: t.mhDueService(formatNumber(next)),
            ),
          ),
        ],
        if (odoLine != null) ...[
          SizedBox(height: context.rs(4)),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('$odoLine · ', style: _label(context)),
              if (onUpdate != null) _InkLink(t.mhUpdateIt, onUpdate!),
            ],
          ),
        ],
        SizedBox(height: context.rs(12)),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: Size.fromHeight(context.rs(50)),
            shape: RoundedRectangleBorder(borderRadius: Corners.control),
            textStyle: TextStyle(
              fontFamily: kAppFontFamily,
              fontSize: context.rf(TypeScale.button),
              fontWeight: FontWeight.w700,
            ),
          ),
          onPressed: onBook,
          child: Text(t.mhBook, textAlign: TextAlign.center),
        ),
      ],
    );
  }
}

/// Board AS_Hub_NoPM: no next step from the server — ask for a reading.
final class _NoNextPm extends StatelessWidget {
  const _NoNextPm({this.noHistory = false, this.onReading, this.onBook});

  /// The service history came back empty (not merely unknown).
  final bool noHistory;

  final VoidCallback? onReading;
  final VoidCallback? onBook;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final button = TextStyle(
      fontFamily: kAppFontFamily,
      fontSize: context.rf(TypeScale.button),
      fontWeight: FontWeight.w700,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.mhNoPmTitle,
          style: TextStyle(
            fontSize: context.rf(TypeScale.title),
            height: 1.4,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: context.rs(6)),
        Text(
          noHistory ? t.mhNoPmBody : t.mhNoPmBodyNeutral,
          style: _label(context),
        ),
        SizedBox(height: context.rs(14)),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: Size.fromHeight(context.rs(50)),
            shape: RoundedRectangleBorder(borderRadius: Corners.control),
            textStyle: button,
          ),
          onPressed: onReading,
          child: Text(t.mhEnterReading, textAlign: TextAlign.center),
        ),
        SizedBox(height: context.rs(4)),
        TextButton(
          style: TextButton.styleFrom(
            minimumSize: Size.fromHeight(math.max(48, context.rs(46))),
            foregroundColor: AppPalette.of(context).link,
            textStyle: button,
          ),
          onPressed: onBook,
          child: ButtonText(t.mhBookChooseSelf, textAlign: TextAlign.center),
        ),
      ],
    );
  }
}

/// «لماذا لا يظهر موعد؟» — why no km is shown, and who can help.
final class _WhyNoDate extends StatelessWidget {
  const _WhyNoDate();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    Widget line(IconData icon, String text) => Padding(
      padding: EdgeInsets.only(top: context.rs(8)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              icon,
              size: IconSizes.s,
              color: scheme.onSurfaceVariant,
            ),
          ),
          SizedBox(width: context.rs(8)),
          Expanded(child: Text(text, style: _label(context))),
        ],
      ),
    );
    return Container(
      padding: EdgeInsets.all(context.rs(16)),
      decoration: softCardDecoration(context, radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.mhWhyNoDate,
            style: TextStyle(
              fontSize: context.rf(TypeScale.button),
              fontWeight: FontWeight.w700,
            ),
          ),
          line(Icons.info_outline_rounded, t.mhWhyNoDate1),
          line(Icons.support_agent_rounded, t.mhWhyNoDate2),
        ],
      ),
    );
  }
}

/// A grouped white list of title + caption rows with a chevron.
final class _HubRows extends StatelessWidget {
  const _HubRows({required this.rows});

  final List<(String, String, VoidCallback?)> rows;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      borderRadius: Corners.card,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (i, (title, sub, onTap)) in rows.indexed) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: scheme.outlineVariant,
              ),
            Semantics(
              button: true,
              child: InkWell(
                onTap: onTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: TextStyle(
                                  fontSize: context.rf(TypeScale.button),
                                  height: 1.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(sub, style: _label(context)),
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
            ),
          ],
        ],
      ),
    );
  }
}

/// An inline ink link with a 44 pt tap target.
final class _InkLink extends StatelessWidget {
  const _InkLink(this.label, this.onTap);

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: Corners.thumb,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
        child: Align(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            label,
            softWrap: false,
            style: _label(
              context,
              color: AppPalette.of(context).link,
              weight: FontWeight.w700,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Board AS_Hub: «سجل الصيانة» — the car's visits with us (the same
/// service-history request as the history sheet), newest first, three at
/// most; the empty state says where visits will appear.
@visibleForTesting
final class HubServiceHistory extends StatefulWidget {
  const HubServiceHistory({super.key, required this.car, this.load});

  final GarageCar car;

  /// Test seam; defaults to AccountRepository.serviceHistory.
  final Future<List<ServiceVisit>?> Function()? load;

  @override
  State<HubServiceHistory> createState() => _HubServiceHistoryState();
}

final class _HubServiceHistoryState extends State<HubServiceHistory> {
  late final Future<List<ServiceVisit>?> _visits = (widget.load ?? _fetch)();

  Future<List<ServiceVisit>?> _fetch() async {
    final vin = (widget.car.vin ?? '').trim();
    final userId = sl<AuthBloc>().state.user?.userId;
    if (vin.isEmpty || userId == null) return const [];
    return AccountRepository(
      sl<ApiClient>(),
    ).serviceHistory(vin: vin, userId: userId);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    return FutureBuilder<List<ServiceVisit>?>(
      future: _visits,
      builder: (context, snap) {
        // Loading or failed: the history sheet carries its own retry.
        if (snap.connectionState != ConnectionState.done || snap.data == null) {
          return const SizedBox.shrink();
        }
        final visits = [...snap.data!]
          ..sort(
            (a, b) => (b.date ?? DateTime(0)).compareTo(a.date ?? DateTime(0)),
          );
        return Padding(
          padding: EdgeInsets.fromLTRB(
            context.rs(16),
            context.rs(18),
            context.rs(16),
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsetsDirectional.only(
                  start: context.rs(4),
                  bottom: context.rs(6),
                ),
                child: Text(
                  t.hmServiceHistory,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.title),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (visits.isEmpty)
                Container(
                  padding: EdgeInsets.all(context.rs(16)),
                  decoration: softCardDecoration(context, radius: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.mhNoVisitsTitle,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.button),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(t.mhNoVisitsBody, style: _label(context)),
                    ],
                  ),
                )
              else
                Material(
                  color: scheme.surface,
                  borderRadius: Corners.card,
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (final (i, v) in visits.take(3).indexed) ...[
                        if (i > 0)
                          Divider(
                            height: 1,
                            indent: 16,
                            endIndent: 16,
                            color: scheme.outlineVariant,
                          ),
                        _VisitRow(
                          visit: v,
                          lang: lang,
                          onTap: () =>
                              showServiceHistorySheet(context, car: widget.car),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

final class _VisitRow extends StatelessWidget {
  const _VisitRow({required this.visit, required this.lang, this.onTap});

  final ServiceVisit visit;
  final String lang;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final v = visit;
    final name = v.serviceName(lang);
    final title = v.pmKm != null
        ? t.acNextServiceKm(formatNumber(v.pmKm!))
        : name.isNotEmpty
        ? name
        : v.description(lang).isNotEmpty
        ? v.description(lang)
        : t.shVisit;
    final date = v.date;
    final meta = [
      if (date != null) formatDate(date, DatePatterns.dayMonthYear, lang),
      if (v.branch(lang).isNotEmpty) v.branch(lang),
      if (v.odometer != null) t.mhOdoKm(formatNumber(v.odometer!)),
    ].join(' · ');
    final total = v.grandTotal;
    final size = context.rf(TypeScale.button);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                // Large text: no leading tick (every row is a past visit;
                // the title takes its room — «40,000 كم» at 2× on 320).
                if (!context.largeText) ...[
                  Icon(
                    Icons.check_rounded,
                    size: IconSizes.s,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Wraps at spaces only («40,000 كـ/م» at 2× on 320).
                      WordSafeText(
                        title,
                        style: TextStyle(
                          fontSize: size,
                          height: 1.45,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (meta.isNotEmpty)
                        WordSafeText(meta, style: _label(context)),
                      // Large text: the total under the visit, so the
                      // title keeps the row's width («40,000 كم» at 2×).
                      if (total != null && total > 0 && context.largeText)
                        Text.rich(
                          TextSpan(
                            children: [
                              riyalSpan(fontSize: size, color: scheme.onSurface),
                              TextSpan(text: formatPrice(total)),
                            ],
                          ),
                          textDirection: TextDirection.ltr,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: size,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
                if (total != null && total > 0 && !context.largeText) ...[
                  const SizedBox(width: 8),
                  Text.rich(
                    TextSpan(
                      children: [
                        riyalSpan(fontSize: size, color: scheme.onSurface),
                        TextSpan(text: formatPrice(total)),
                      ],
                    ),
                    textDirection: TextDirection.ltr,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: size,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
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
