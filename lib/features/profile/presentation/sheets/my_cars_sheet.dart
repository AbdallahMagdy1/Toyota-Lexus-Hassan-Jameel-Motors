import '../../../../shared/layout/text_lines.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/network/api_client.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/app_states.dart';
import '../../../account/data/account_repository.dart';
import '../../../account/domain/account_models.dart';
import '../../../account/presentation/garage_sheets.dart';
import '../../../account/presentation/widgets/garage_car_status.dart';
import '../../../account/presentation/widgets/garage_expiry_card.dart';
import '../../../account/presentation/widgets/recall_widgets.dart';
import '../../../home/presentation/widgets/home_bits.dart';
import '../../../settings/bloc/locale_cubit.dart';
import '../../../../core/theme/theme_factory.dart' show kAppFontFamily;
import '../../../../shared/navigation/bottom_nav.dart' show AppBottomNav;
import '../../../../shared/layout/wide_split.dart';
import '../../../../shared/widgets/back_header.dart';
import '../../../../shared/widgets/app_media.dart';
import '../../../../core/format/app_numbers.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/format/app_dates.dart';
import '../../../../shared/widgets/copyable_value.dart';
import '../../../account/presentation/maintenance_booking_sheet.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../used_cars/used_cars_screen.dart' show showSellCarWizard;

/// سياراتي (board MyCars) — a page on the shell's navigator, so the tab
/// bar stays with «حسابي» lit: back + title + «+» (add a car), one card per
/// car (photo stage at the start, name, plate · km), then the add-a-car
/// card. Each car opens the SAME Vehicle Hub sheet; adding opens the SAME
/// add-car flow (garage_sheets.dart owns both).
void showMyCarsSheet(BuildContext context, {required int userId}) {
  Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (pageContext) => _MyCarsSheet(
        userId: userId,
        onOpenCar: (car) => showVehicleHubSheet(pageContext, car: car),
        onAddCar: () => showAddCarSheet(pageContext),
      ),
    ),
  );
}

final class _MyCarsSheet extends StatefulWidget {
  const _MyCarsSheet({
    required this.userId,
    required this.onOpenCar,
    required this.onAddCar,
  });

  final int userId;
  final ValueChanged<GarageCar> onOpenCar;
  final VoidCallback onAddCar;

  @override
  State<_MyCarsSheet> createState() => _MyCarsSheetState();
}

final class _MyCarsSheetState extends State<_MyCarsSheet> {
  late final AccountRepository _repo = AccountRepository(sl<ApiClient>());
  List<GarageCar>? _cars;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    // Instant paint from the registered-home cache, then refresh.
    _cars = _repo.cachedHome(widget.userId)?.garage;
    _load();
  }

  Future<void> _load() async {
    try {
      final cars = await _repo.garage(widget.userId, strict: true);
      if (!mounted) return;
      setState(() {
        _cars = cars;
        _failed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _failed = _cars == null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;
    final cars = _cars;

    final bottom =
        MediaQuery.paddingOf(context).bottom + AppBottomNav.clearance(context);

    // Board AS_MyCars: one rich card per car — the photo stage («السيارة
    // الحالية» on the active car), name + copyable plate, «بطاقة السيارة»,
    // the next maintenance (from the home's NextPM, active car only), the
    // copyable VIN, the warranty when the garage carries it, and «اعرض
    // سيارتك للبيع». Offers / packages for the car live in its card (hub).
    final home = _repo.cachedHome(widget.userId);
    final activeVin = home?.car?.vin;
    Widget carCard(GarageCar car) {
      final name = car.carTitle(lang);
      final active = activeVin != null && car.vin == activeVin;
      // Board MyCars third line (FeatureFlags.garageCarStatus; null off).
      final status = garageCarStatusLine(t, car, lang);
      final plate = car.plate(lang).trim();
      final pm = active ? home?.nextPm : null;
      final pmName = pm?.nextServiceName(lang) ?? '';
      final muted = scheme.onSurfaceVariant;
      Widget factRow(String label, Widget value) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(
          children: [
            Text(label, style: TextStyle(fontSize: TypeScale.small, color: muted)),
            const SizedBox(width: 12),
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: value,
              ),
            ),
          ],
        ),
      );
      return DecoratedBox(
        decoration: softCardDecoration(context, radius: 20),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Photo stage, the whole card width.
              Semantics(
                button: true,
                label: name,
                child: InkWell(
                  borderRadius: Corners.control,
                  onTap: () => widget.onOpenCar(car),
                  child: Container(
                    height: 132,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      borderRadius: Corners.control,
                      gradient: photoStageGradient(context),
                    ),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: AppMedia(
                            kind: MediaKind.carThumb,
                            url: car.image,
                            decodeWidth: 360,
                          ),
                        ),
                        if (active)
                          PositionedDirectional(
                            top: 0,
                            start: 0,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.surface,
                                borderRadius: Corners.pill,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.check_rounded,
                                    size: IconSizes.s,
                                    color: scheme.primary,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    t.myCarsCurrent,
                                    style: TextStyle(
                                      fontSize: TypeScale.caption,
                                      fontWeight: FontWeight.w700,
                                      color: scheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 10, 8, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Large text: «بطاقة السيارة» goes under the name, so
                    // the name keeps the full width at the reader's size.
                    Flex(
                      direction: context.largeText
                          ? Axis.vertical
                          : Axis.horizontal,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        expandedUnless(
                          context.largeText,
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Wraps at the space («كامري / 2024»), never
                              // inside a word.
                              WordSafeText(
                                name,
                                maxLines: context.lines(2),
                                style: const TextStyle(
                                  fontSize: TypeScale.title,
                                  height: 1.4,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              if (plate.isNotEmpty)
                                CopyableValue(
                                  label: t.cpyPlate,
                                  value: plate,
                                  showLabel: false,
                                  style: TextStyle(
                                    fontSize: TypeScale.label,
                                    color: muted,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(44, 44),
                            foregroundColor: AppPalette.of(context).link,
                          ),
                          onPressed: () => widget.onOpenCar(car),
                          child: Text(t.myCarsCard),
                        ),
                      ],
                    ),
                    if (status != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          status,
                          style: TextStyle(
                            fontSize: TypeScale.small,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                    // FeatureFlags.recalls: «استدعاء» / «مجدول».
                    RecallTag(car: car, userId: widget.userId),
                    if (pmName.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(top: 10),
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          12,
                          8,
                          8,
                          8,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest,
                          borderRadius: Corners.control,
                        ),
                        // «احجز» drops under the line when the text column
                        // would get narrower than a word.
                        child: Builder(
                          builder: (context) {
                            final line = (pm?.remainingKM ?? -1) >= 0
                                ? t.myCarsNextLine(
                                    pmName,
                                    formatNumber(pm!.remainingKM!),
                                  )
                                : pmName;
                            const lineStyle = TextStyle(
                              fontSize: TypeScale.body,
                              fontWeight: FontWeight.w700,
                            );
                            return TextBesideAction(
                              texts: [
                                (t.wdNextService, null),
                                (line, lineStyle),
                              ],
                              actionLabel: t.myCarsBook,
                              actionStyle: lineStyle,
                              actionPadding: 48,
                              text: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.wdNextService,
                                    style: TextStyle(
                                      fontSize: TypeScale.caption,
                                      color: muted,
                                    ),
                                  ),
                                  Text(line, style: lineStyle),
                                ],
                              ),
                              action: FilledButton(
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(44, 44),
                                ),
                                onPressed: () => showMaintenanceBookingSheet(
                                  context,
                                  car: car,
                                ),
                                child: Text(t.myCarsBook),
                              ),
                            );
                          },
                        ),
                      ),
                    if ((car.vin ?? '').isNotEmpty)
                      factRow(
                        t.cpyVin,
                        CopyableValue(
                          label: t.cpyVin,
                          value: car.vin!,
                          showLabel: false,
                          textAlign: TextAlign.end,
                        ),
                      ),
                    if (car.warrantyUntil != null)
                      factRow(
                        t.dashWarranty,
                        Text(
                          t.myCarsWarrantyUntil(
                            formatDate(
                              car.warrantyUntil!,
                              DatePatterns.dayMonthYear,
                              lang,
                            ),
                          ),
                          style: const TextStyle(
                            fontSize: TypeScale.label,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    const SizedBox(height: 6),
                    const Divider(height: 1),
                    // Board: «اعرض سيارتك للبيع» → the sell-your-car wizard.
                    InkWell(
                      onTap: () => showSellCarWizard(context),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 52),
                        child: Row(
                          children: [
                            Icon(Icons.sell_outlined, size: IconSizes.m, color: muted),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    t.myCarsSell,
                                    style: const TextStyle(
                                      fontSize: TypeScale.body,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    t.myCarsSellSub,
                                    style: TextStyle(
                                      fontSize: TypeScale.small,
                                      color: muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right_rounded, color: muted),
                          ],
                        ),
                      ),
                    ),
                    // Owner: the nickname entry, visible on each card.
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(44, 44),
                          padding: EdgeInsets.zero,
                          foregroundColor: AppPalette.of(context).link,
                        ),
                        onPressed: () => showRenameCarSheet(
                          context,
                          car: car,
                          onRenamed: (_) => _load(),
                        ),
                        icon: const Icon(Icons.edit_outlined, size: IconSizes.s),
                        label: Text(t.acNameCar),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final addCard = Container(
      padding: const EdgeInsets.all(16),
      decoration: softCardDecoration(context, radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.acAddCarQuick,
            style: const TextStyle(
              fontSize: TypeScale.bodyLarge,
              height: 1.65,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          // Boards MyCars / AddCar_Choose say «صوّر الاستمارة», but the app
          // has no registration scanner: keep the honest VIN copy until one
          // exists (acAddCarCard* hold the board copy for that day).
          Text(
            t.acAddCarSub,
            style: TextStyle(
              fontSize: TypeScale.label,
              height: 1.5,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          // Board `.btn.btn-s.btn-sm`: 44px, white with a line border.
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(44, 44),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              foregroundColor: scheme.onSurface,
              backgroundColor: scheme.surface,
              side: BorderSide(color: scheme.outline),
              shape: RoundedRectangleBorder(
                borderRadius: Corners.control,
              ),
              textStyle: const TextStyle(
                fontFamily: kAppFontFamily,
                fontSize: TypeScale.bodyLarge,
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: widget.onAddCar,
            child: Text(t.acAddCarCta),
          ),
        ],
      ),
    );

    // Backlog #70: Istimara / insurance / Fahas reminders (dates kept on
    // this phone), above the cars.
    final reminders = cars == null || cars.isEmpty
        ? null
        : GarageExpiryCard(userId: widget.userId, cars: cars, lang: lang);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            BackHeader(
              title: t.pfMyCars,
              onBack: () => Navigator.of(context).maybePop(),
              trailing: Padding(
                padding: const EdgeInsets.all(2),
                child: IconButton(
                  tooltip: t.acAddCarShort,
                  style: IconButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    backgroundColor: scheme.surface,
                  ),
                  onPressed: widget.onAddCar,
                  icon: const Icon(Icons.add_rounded),
                ),
              ),
            ),
            Expanded(
              child: cars == null && !_failed
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: SkeletonList(itemCount: 3, itemHeight: 102),
                    )
                  : cars == null
                  ? Center(
                      child: TextButton(
                        onPressed: () {
                          setState(() => _failed = false);
                          _load();
                        },
                        child: Text(
                          t.homeErrorRetry,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : LayoutBuilder(
                      builder: (context, box) {
                        // Wide windows: the cars as a grid of cards
                        // (2–3 columns, ≤ 1100 together) instead of one
                        // stretched column; phones keep the list.
                        if (WideSplit.splits(context, box.maxWidth)) {
                          final inner = math.min(box.maxWidth, 1100.0) - 32;
                          final cols = ((inner + 12) / (360 + 12))
                              .floor()
                              .clamp(2, 3);
                          final cardWidth = (inner - 12 * (cols - 1)) / cols;
                          return Align(
                            alignment: Alignment.topCenter,
                            child: SizedBox(
                              width: inner + 32,
                              child: ListView(
                                padding: EdgeInsets.fromLTRB(
                                  16,
                                  6,
                                  16,
                                  bottom + 16,
                                ),
                                children: [
                                  if (reminders != null) ...[
                                    reminders,
                                    const SizedBox(height: 12),
                                  ],
                                  Wrap(
                                    spacing: 12,
                                    runSpacing: 12,
                                    children: [
                                      for (final car in cars)
                                        SizedBox(
                                          width: cardWidth,
                                          child: carCard(car),
                                        ),
                                      SizedBox(width: cardWidth, child: addCard),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                        return ListView(
                          padding: EdgeInsets.fromLTRB(16, 6, 16, bottom + 16),
                          children: [
                            if (reminders != null) ...[
                              reminders,
                              const SizedBox(height: 12),
                            ],
                            for (final car in cars) ...[
                              carCard(car),
                              const SizedBox(height: 12),
                            ],
                            addCard,
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
