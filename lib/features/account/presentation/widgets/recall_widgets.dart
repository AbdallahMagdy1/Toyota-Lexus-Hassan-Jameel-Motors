import 'dart:async';

import 'package:flutter/material.dart';
import '../../../../shared/widgets/hj_car_icon.dart' show iconGlyph;
import '../../../../shared/icons/hj_icons.dart';

import '../../../../core/config/feature_switches.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/di/injector.dart';
import '../../../../core/format/app_dates.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/navigation/sheet_routes.dart';
import '../../../../shared/widgets/copyable_value.dart';
import '../../../auth/bloc/auth_bloc.dart';
import '../../bloc/recalls_controller.dart';
import '../../domain/account_models.dart';
import '../../domain/vehicle_recall.dart';
import '../maintenance_booking_sheet.dart';

/// Recall UI (FeatureFlags.recalls, docs/integration/vehicle_recalls.md):
/// the car-card tag, the detail sheet, the home banner and the deep-link
/// handler. Every entry point ends in the same booking:
/// [RecallBooking.open] → the maintenance booking for THAT car with the
/// campaign code in its notes. All of it renders nothing while the flag is
/// off.

int _signedInUserId() {
  try {
    if (!sl.isRegistered<AuthBloc>()) return 0;
    return sl<AuthBloc>().state.user?.userId ?? 0;
  } catch (_) {
    return 0;
  }
}

String _lang(BuildContext context) =>
    Localizations.localeOf(context).languageCode;

/// Opens the existing maintenance booking for [car] from a recall.
abstract final class RecallBooking {
  /// Tests: replaces [showMaintenanceBookingSheet].
  @visibleForTesting
  static void Function(
    BuildContext context, {
    required GarageCar car,
    String? note,
    ValueChanged<DateTime>? onBooked,
  })?
  opener;

  static void open(
    BuildContext context, {
    required GarageCar car,
    required VehicleRecall recall,
  }) {
    final note = recallBookingNote(recall, _lang(context));
    void booked(DateTime d) =>
        unawaited(RecallsController.instance.markBooked(recall, d));
    final o = opener;
    if (o != null) {
      o(context, car: car, note: note, onBooked: booked);
      return;
    }
    showMaintenanceBookingSheet(
      context,
      car: car,
      note: note,
      onBooked: booked,
    );
  }
}

/// «استدعاء» (open) / «مجدول · 12 نوفمبر» (scheduled) on a garage car
/// card: icon + text (never colour alone). Tapping opens the recall sheet.
/// Asks for the car's recalls once per session when first shown.
final class RecallTag extends StatefulWidget {
  const RecallTag({super.key, required this.car, this.userId, this.padding});

  final GarageCar car;

  /// Defaults to the signed-in user.
  final int? userId;

  /// Around the tag when it shows (nothing otherwise).
  final EdgeInsetsGeometry? padding;

  @override
  State<RecallTag> createState() => _RecallTagState();
}

final class _RecallTagState extends State<RecallTag> {
  @override
  void initState() {
    super.initState();
    _ensure();
  }

  @override
  void didUpdateWidget(RecallTag old) {
    super.didUpdateWidget(old);
    if (old.car.vin != widget.car.vin) _ensure();
  }

  void _ensure() {
    if (!FeatureSwitches.recalls) return;
    unawaited(
      RecallsController.instance.ensure([
        widget.car,
      ], userId: widget.userId ?? _signedInUserId()),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!FeatureSwitches.recalls) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: RecallsController.instance,
      builder: (context, _) {
        final c = RecallsController.instance;
        final recalls = c.recallsFor(widget.car);
        final kind = recallTagOf(recalls);
        final lead = leadRecall(recalls);
        if (kind == null || lead == null) return const SizedBox.shrink();
        final tag = RecallPill(kind: kind, scheduledAt: lead.scheduledAt);
        final t = AppLocalizations.of(context);
        final button = Semantics(
          button: true,
          hint: t.recallTagHint,
          child: InkWell(
            borderRadius: Corners.pill,
            onTap: () =>
                showRecallSheet(context, car: widget.car, recall: lead),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: TapTarget.min,
                minWidth: TapTarget.min,
              ),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: 1,
                child: tag,
              ),
            ),
          ),
        );
        final p = widget.padding;
        return p == null ? button : Padding(padding: p, child: button);
      },
    );
  }
}

/// The tag's look alone (also used in the sheet): red filled «استدعاء»
/// with a warning glyph; tonal «مجدول» with a calendar check.
final class RecallPill extends StatelessWidget {
  const RecallPill({super.key, required this.kind, this.scheduledAt});

  final RecallTagKind kind;
  final DateTime? scheduledAt;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final open = kind == RecallTagKind.open;
    final at = scheduledAt;
    final label = open
        ? t.recallTag
        : at == null
        ? t.recallTagScheduled
        : t.recallTagScheduledOn(
            formatDate(at, DatePatterns.dayMonth, _lang(context)),
          );
    final bg = open ? scheme.error : scheme.secondaryContainer;
    final fg = open ? scheme.onError : scheme.onSecondaryContainer;
    return DecoratedBox(
      key: ValueKey('recall-pill-${kind.name}'),
      decoration: BoxDecoration(color: bg, borderRadius: Corners.pill),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.s + Space.xxs,
          vertical: Space.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              open
                  ? Icons.warning_amber_rounded
                  : Icons.event_available_rounded,
              size: IconSizes.s,
              color: fg,
            ),
            const SizedBox(width: Space.xs),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  color: fg,
                  fontSize: TypeScale.small,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The recall detail: title, description, «إصلاح مجاني», status, the
/// campaign code (copyable) and «احجز الإصلاح المجاني», which closes the
/// sheet and opens the booking for [car].
Future<void> showRecallSheet(
  BuildContext context, {
  required GarageCar car,
  required VehicleRecall recall,
}) {
  if (!FeatureSwitches.recalls) return Future.value();
  return showAppModalSheet<void>(
    context,
    builder: (_) => RecallSheet(car: car, recall: recall, host: context),
  );
}

final class RecallSheet extends StatelessWidget {
  const RecallSheet({
    super.key,
    required this.car,
    required this.recall,
    required this.host,
  });

  final GarageCar car;
  final VehicleRecall recall;

  /// The context that opened the sheet; the booking opens from it once
  /// the sheet is closed.
  final BuildContext host;

  void _book(BuildContext context) {
    Navigator.of(context).maybePop();
    final from = host.mounted ? host : context;
    RecallBooking.open(from, car: car, recall: recall);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = _lang(context);
    // Re-read so a booking made meanwhile shows «مجدول».
    return ListenableBuilder(
      listenable: RecallsController.instance,
      builder: (context, _) {
        final r =
            RecallsController.instance
                .recallsFor(car)
                .where((x) => x.id == recall.id)
                .firstOrNull ??
            recall;
        final title = r.title(lang).isEmpty
            ? (r.isSafety ? t.recallSafety : t.recallService)
            : r.title(lang);
        final desc = r.description(lang);
        final at = r.scheduledAt;
        final cta = r.freeRepair ? t.recallBookFree : t.recallBook;
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.85,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SheetHandle(),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    Space.xl,
                    Space.xs,
                    Space.s,
                    0,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: Space.xs),
                        child: HjGlyphIcon(
                          r.isSafety ? HjGlyph.alertTriangle : HjGlyph.tool,
                          size: IconSizes.l,
                          color: r.isSafety ? scheme.error : scheme.primary,
                        ),
                      ),
                      const SizedBox(width: Space.m),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: TypeScale.title,
                              fontWeight: FontWeight.w700,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ),
                      const SheetCloseButton(),
                    ],
                  ),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(
                      Space.xl,
                      Space.s,
                      Space.xl,
                      0,
                    ),
                    children: [
                      Text(
                        car.carLine(lang),
                        style: TextStyle(
                          fontSize: TypeScale.label,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: Space.m),
                      Wrap(
                        spacing: Space.s,
                        runSpacing: Space.s,
                        children: [
                          _Chip(
                            icon: r.isSafety
                                ? HjGlyph.alertTriangle
                                : HjGlyph.tool,
                            label: r.isSafety
                                ? t.recallSafety
                                : t.recallService,
                            bg: r.isSafety
                                ? scheme.errorContainer
                                : scheme.surfaceContainerHighest,
                            fg: r.isSafety
                                ? scheme.onErrorContainer
                                : scheme.onSurface,
                          ),
                          if (r.freeRepair)
                            _Chip(
                              key: const ValueKey('recall-free'),
                              icon: Icons.verified_outlined,
                              label: t.recallFreeRepair,
                              bg: scheme.primaryContainer,
                              fg: scheme.onPrimaryContainer,
                            ),
                          if (r.isOpen || r.isScheduled)
                            RecallPill(
                              kind: r.isOpen
                                  ? RecallTagKind.open
                                  : RecallTagKind.scheduled,
                              scheduledAt: at,
                            ),
                        ],
                      ),
                      const SizedBox(height: Space.m),
                      Text(
                        r.isScheduled && at != null
                            ? t.recallStatusScheduled(
                                formatDate(
                                  at,
                                  DatePatterns.weekdayDayMonth,
                                  lang,
                                ),
                              )
                            : t.recallStatusOpen,
                        style: const TextStyle(
                          fontSize: TypeScale.body,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (desc.isNotEmpty) ...[
                        const SizedBox(height: Space.s),
                        Text(
                          desc,
                          style: const TextStyle(
                            fontSize: TypeScale.body,
                            height: 1.6,
                          ),
                        ),
                      ],
                      if ((r.campaignCode ?? '').isNotEmpty) ...[
                        const SizedBox(height: Space.m),
                        CopyableValue(
                          label: t.recallCampaignCode,
                          value: r.campaignCode!,
                        ),
                      ],
                      if (r.announcedAt case final a?) ...[
                        const SizedBox(height: Space.s),
                        Text(
                          t.recallAnnounced(
                            formatDate(a, DatePatterns.dayMonthYear, lang),
                          ),
                          style: TextStyle(
                            fontSize: TypeScale.small,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (!r.remedyAvailable && r.isOpen) ...[
                        const SizedBox(height: Space.m),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: IconSizes.m,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: Space.s),
                            Expanded(
                              child: Text(
                                t.recallRemedyPending,
                                style: TextStyle(
                                  fontSize: TypeScale.small,
                                  height: 1.5,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Space.xl,
                    Space.m,
                    Space.xl,
                    Space.l,
                  ),
                  child: r.isScheduled
                      ? OutlinedButton(
                          key: const ValueKey('recall-book'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                          ),
                          onPressed: () => _book(context),
                          child: Text(t.recallBookAgain),
                        )
                      : FilledButton.icon(
                          key: const ValueKey('recall-book'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                          ),
                          onPressed: () => _book(context),
                          icon: const Icon(Icons.event_outlined),
                          label: Text(cta),
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

final class _Chip extends StatelessWidget {
  const _Chip({
    super.key,
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
  });

  final Object icon;
  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: bg, borderRadius: Corners.pill),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.s + Space.xxs,
        vertical: Space.xs,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          iconGlyph(icon, size: IconSizes.s, color: fg),
          const SizedBox(width: Space.xs),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                color: fg,
                fontSize: TypeScale.small,
                fontWeight: FontWeight.w700,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Home, top: one card per car with an open safety recall (or a recall
/// this user sees for the first time), with «احجز الإصلاح المجاني»,
/// «التفاصيل» and «إخفاء» (for this session). Never covers the car.
final class RecallHomeBanner extends StatefulWidget {
  const RecallHomeBanner({
    super.key,
    required this.cars,
    this.userId,
    this.margin = EdgeInsets.zero,
  });

  final List<GarageCar> cars;
  final int? userId;
  final EdgeInsetsGeometry margin;

  @override
  State<RecallHomeBanner> createState() => _RecallHomeBannerState();
}

final class _RecallHomeBannerState extends State<RecallHomeBanner> {
  @override
  void initState() {
    super.initState();
    _ensure();
  }

  @override
  void didUpdateWidget(RecallHomeBanner old) {
    super.didUpdateWidget(old);
    if (!identical(old.cars, widget.cars)) _ensure();
  }

  void _ensure() {
    if (!FeatureSwitches.recalls) return;
    unawaited(
      RecallsController.instance.ensure(
        widget.cars,
        userId: widget.userId ?? _signedInUserId(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!FeatureSwitches.recalls) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: RecallsController.instance,
      builder: (context, _) {
        final items = RecallsController.instance.bannerItems(widget.cars);
        if (items.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: widget.margin,
          child: Column(
            children: [
              for (final (i, (car, r)) in items.indexed) ...[
                if (i > 0) const SizedBox(height: Space.s),
                _BannerCard(car: car, recall: r),
              ],
            ],
          ),
        );
      },
    );
  }
}

final class _BannerCard extends StatelessWidget {
  const _BannerCard({required this.car, required this.recall});

  final GarageCar car;
  final VehicleRecall recall;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = _lang(context);
    final safety = recall.isSafety;
    final bg = safety ? scheme.errorContainer : scheme.secondaryContainer;
    final fg = safety ? scheme.onErrorContainer : scheme.onSecondaryContainer;
    final head = safety
        ? t.recallBannerSafety(car.carTitle(lang))
        : t.recallBannerNew(car.carTitle(lang));
    final sub = recall.title(lang);
    return Semantics(
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        key: ValueKey('recall-banner-${car.vin}'),
        decoration: BoxDecoration(color: bg, borderRadius: Corners.card),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            Space.l,
            Space.m,
            Space.xs,
            Space.s,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: Space.xxs),
                    child: Icon(
                      safety
                          ? Icons.warning_amber_rounded
                          : Icons.campaign_outlined,
                      size: IconSizes.l,
                      color: safety ? scheme.error : fg,
                    ),
                  ),
                  const SizedBox(width: Space.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          head,
                          style: TextStyle(
                            color: fg,
                            fontSize: TypeScale.bodyLarge,
                            fontWeight: FontWeight.w700,
                            height: 1.4,
                          ),
                        ),
                        if (sub.isNotEmpty)
                          Text(
                            sub,
                            style: TextStyle(
                              color: fg,
                              fontSize: TypeScale.label,
                              height: 1.5,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: t.recallHide,
                    constraints: const BoxConstraints(
                      minWidth: TapTarget.min,
                      minHeight: TapTarget.min,
                    ),
                    color: fg,
                    onPressed: () => RecallsController.instance.dismiss(car),
                    icon: const Icon(Icons.close_rounded, size: IconSizes.m),
                  ),
                ],
              ),
              const SizedBox(height: Space.s),
              Wrap(
                spacing: Space.s,
                runSpacing: Space.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton.icon(
                    key: ValueKey('recall-banner-book-${car.vin}'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(TapTarget.min, TapTarget.min),
                      backgroundColor: safety ? scheme.error : null,
                      foregroundColor: safety ? scheme.onError : null,
                    ),
                    onPressed: () =>
                        RecallBooking.open(context, car: car, recall: recall),
                    icon: const Icon(Icons.event_outlined, size: IconSizes.m),
                    label: Text(
                      recall.freeRepair ? t.recallBookFree : t.recallBook,
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(TapTarget.min, TapTarget.min),
                      foregroundColor: fg,
                    ),
                    onPressed: () =>
                        showRecallSheet(context, car: car, recall: recall),
                    child: Text(t.recallDetails),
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

/// Opens the recall sheet for a pending [RecallLinks] deep link (push tap,
/// inbox row) once the home has the garage. Draws nothing.
final class RecallLinkHandler extends StatefulWidget {
  const RecallLinkHandler({
    super.key,
    required this.cars,
    required this.ready,
    this.userId,
  });

  final List<GarageCar> cars;

  /// The home finished loading (the garage is the real one).
  final bool ready;
  final int? userId;

  @override
  State<RecallLinkHandler> createState() => _RecallLinkHandlerState();
}

final class _RecallLinkHandlerState extends State<RecallLinkHandler> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    RecallLinks.pending.addListener(_try);
    WidgetsBinding.instance.addPostFrameCallback((_) => _try());
  }

  @override
  void didUpdateWidget(RecallLinkHandler old) {
    super.didUpdateWidget(old);
    if (widget.ready && !old.ready) _try();
  }

  @override
  void dispose() {
    RecallLinks.pending.removeListener(_try);
    super.dispose();
  }

  Future<void> _try() async {
    final link = RecallLinks.pending.value;
    if (link == null || _busy || !mounted) return;
    if (!FeatureSwitches.recalls) {
      RecallLinks.pending.value = null;
      return;
    }
    if (!widget.ready) return;
    _busy = true;
    try {
      final c = RecallsController.instance;
      final vin = (link.vin ?? '').trim().toUpperCase();
      final cars = vin.isEmpty
          ? widget.cars
          : [
              for (final car in widget.cars)
                if ((car.vin ?? '').trim().toUpperCase() == vin) car,
            ];
      await c.ensure(cars, userId: widget.userId ?? _signedInUserId());
      if (!mounted) return;
      if (!identical(RecallLinks.pending.value, link)) return;
      RecallLinks.pending.value = null;
      for (final car in cars) {
        final r = c.recallById(car, link.recallId);
        if (r == null) continue;
        if (link.book) {
          RecallBooking.open(context, car: car, recall: r);
        } else {
          await showRecallSheet(context, car: car, recall: r);
        }
        return;
      }
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
