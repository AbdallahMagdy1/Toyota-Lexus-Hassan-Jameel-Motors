import 'package:flutter/material.dart';
import 'package:hj_mobile/core/theme/theme_factory.dart' show kAppFontFamily;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/format/app_dates.dart';
import '../../../../core/format/app_numbers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/navigation/sheet_routes.dart';
import '../../../home/presentation/widgets/home_bits.dart'
    show softCardDecoration;
import '../../../../core/di/injector.dart' show sl;
import '../../../../app/router/routes.dart';
import '../../../notifications/local_reminders.dart';
import '../../../settings/bloc/theme_cubit.dart';
import '../../bloc/active_car_cubit.dart';
import '../../domain/account_models.dart';
import '../../domain/garage_expiry.dart';

/// Backlog #70 — «تذكيرات سيارتك»: the paperwork dates (Istimara,
/// insurance, Fahas) that end within [expiryLeadDays] days, or ended in
/// the last [expiryGraceDays], for the person's cars; plus «تعديل
/// التواريخ», which opens [showGarageExpirySheet]. With no date due the
/// card shrinks to that one row, so the dates can be set at all.
///
/// The reminder itself is a local notification scheduled on save
/// ([syncExpiryReminders] → LocalReminders); this card is the in-app view.
final class GarageExpiryCard extends StatefulWidget {
  const GarageExpiryCard({
    super.key,
    required this.userId,
    required this.cars,
    required this.lang,
    this.now,
    this.dueOnly = false,
    this.margin = EdgeInsets.zero,
  });

  /// Around the card (nothing when the card is hidden).
  final EdgeInsetsGeometry margin;

  /// Home: only when a date is due (no «تواريخ الانتهاء» row otherwise —
  /// the dates are set from «سياراتي»).
  final bool dueOnly;

  final int userId;
  final List<GarageCar> cars;
  final String lang;

  /// Today (tests); defaults to the clock.
  final DateTime? now;

  @override
  State<GarageExpiryCard> createState() => _GarageExpiryCardState();
}

final class _GarageExpiryCardState extends State<GarageExpiryCard> {
  Map<String, GarageExpiry> _dates = const {};
  final _store = GarageExpiryStore.instance;

  @override
  void initState() {
    super.initState();
    _store.changes.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _store.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final d = await _store.load(widget.userId);
    if (!mounted) return;
    setState(() => _dates = d);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final cars = [
      for (final c in widget.cars)
        if (garageCarKey(c) != null) c,
    ];
    if (cars.isEmpty) return const SizedBox.shrink();
    final due = dueExpiryReminders(
      cars,
      _dates,
      now: widget.now ?? DateTime.now(),
    );
    if (due.isEmpty && widget.dueOnly) return const SizedBox.shrink();
    // Board AS_MyCars «وثائق السيارة والتذكير»: «سياراتي» lists the
    // paperwork of the active car (the first) — each date with its
    // reminder, or «أضف» — kept on this phone.
    if (!widget.dueOnly) return _documents(context, cars);
    return Container(
      margin: widget.margin,
      decoration: softCardDecoration(context, radius: 20),
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (due.isNotEmpty) ...[
            Semantics(
              header: true,
              child: Text(
                t.expiryCardTitle,
                style: const TextStyle(
                  fontSize: TypeScale.subtitle,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 6),
            for (final r in due)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      r.expired
                          ? Icons.error_outline_rounded
                          : Icons.event_outlined,
                      size: IconSizes.m,
                      color: r.expired ? scheme.error : scheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        (r.expired ? t.expiryPast : t.expiryDue)(
                          expiryLabel(t, r.kind),
                          r.car.carTitle(widget.lang),
                          formatDate(
                            r.date,
                            DatePatterns.dayMonthYear,
                            widget.lang,
                          ),
                        ),
                        style: TextStyle(
                          fontSize: TypeScale.body,
                          color: r.expired ? scheme.error : scheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              style: TextButton.styleFrom(
                minimumSize: const Size(TapTarget.min, TapTarget.min),
              ),
              onPressed: () => showGarageExpirySheet(
                context,
                userId: widget.userId,
                cars: cars,
                lang: widget.lang,
                dates: _dates,
              ),
              icon: const Icon(Icons.edit_calendar_outlined),
              label: Text(due.isEmpty ? t.expiryTitle : t.expiryEdit),
            ),
          ),
        ],
      ),
    );
  }
}

extension on _GarageExpiryCardState {
  Widget _documents(BuildContext context, List<GarageCar> cars) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    // The selected car («السيارة الحالية»), as offers and protection
    // resolve it; with no selection, the brand's first car.
    String? vin;
    var brand = 'toyota';
    try {
      vin = sl<ActiveCarCubit>().state;
    } catch (_) {}
    try {
      brand = context.read<ThemeCubit>().state.brandKey;
    } catch (_) {}
    final car = resolveActiveCar(cars, brand, vin)!;
    final dates = _dates[garageCarKey(car)!] ?? const GarageExpiry();
    void edit() => showGarageExpirySheet(
      context,
      userId: widget.userId,
      cars: cars,
      lang: widget.lang,
      dates: _dates,
    );
    Widget row(ExpiryKind kind, IconData icon) {
      final d = dates.of(kind);
      final caption = d != null
          ? t.docsEndsOn(formatDate(d, DatePatterns.dayMonthYear, widget.lang))
          : kind == ExpiryKind.inspection
          ? t.docsAddInspection
          : t.docsAddHint;
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Row(
          children: [
            Icon(icon, size: IconSizes.m, color: scheme.onSurfaceVariant),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expiryLabel(t, kind),
                    style: const TextStyle(
                      fontSize: TypeScale.label,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    caption,
                    style: TextStyle(
                      fontSize: TypeScale.small,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (d != null)
              Text(
                t.docsReminderOn,
                style: TextStyle(
                  fontSize: TypeScale.small,
                  color: scheme.onSurfaceVariant,
                ),
              )
            else
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(TapTarget.min, TapTarget.min),
                  foregroundColor: scheme.onSurface,
                  textStyle: const TextStyle(fontFamily: kAppFontFamily, 
                    fontSize: TypeScale.label,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: edit,
                child: Text(t.docsAdd),
              ),
          ],
        ),
      );
    }

    return Semantics(
      container: true,
      label: t.docsTitle,
      explicitChildNodes: true,
      child: Container(
        key: const ValueKey('garage-documents'),
        margin: widget.margin,
        decoration: softCardDecoration(context, radius: 20),
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: edit,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  t.docsTitle,
                  style: const TextStyle(
                    fontSize: TypeScale.label,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            row(ExpiryKind.registration, Icons.badge_outlined),
            row(ExpiryKind.insurance, Icons.policy_outlined),
            row(ExpiryKind.inspection, Icons.fact_check_outlined),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                t.docsLocalNote,
                style: TextStyle(
                  fontSize: TypeScale.small,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The reminder key of [kind] for [car] of user [userId] — per user, so a
/// sign-out can drop that user's reminders ([cancelExpiryReminders]).
String expiryReminderKey(int userId, String carKey, ExpiryKind kind) =>
    'car:$userId:$carKey:${kind.name}';

/// Schedules the paperwork reminders of [car] on this phone (LocalReminders),
/// replacing any earlier ones: 10:00 Riyadh, [expiryLeadDays] days before
/// each date («نذكّرك قبلها بشهر»), or the day before when the date is
/// already closer than that. A cleared date cancels its reminder.
/// [askPermission]: prompt for notifications (only from a tap).
/// Returns false when notifications are off for the app.
Future<bool> syncExpiryReminders({
  required AppLocalizations t,
  required String lang,
  required int userId,
  required GarageCar car,
  required GarageExpiry dates,
  bool askPermission = true,
}) async {
  final carKey = garageCarKey(car);
  if (carKey == null) return true;
  var allowed = true;
  var ask = askPermission;
  for (final kind in ExpiryKind.values) {
    final key = expiryReminderKey(userId, carKey, kind);
    final d = dates.of(kind);
    if (d == null) {
      await LocalReminders.cancel(key);
      continue;
    }
    final month = DateTime(d.year, d.month, d.day - expiryLeadDays, 10);
    final early = month.isAfter(DateTime.now());
    final item = expiryLabel(t, kind);
    final name = car.carTitle(lang);
    final r = await LocalReminders.schedule(
      key: key,
      at: early ? month : DateTime(d.year, d.month, d.day - 1, 10),
      title: early
          ? t.docsReminderMonthTitle(item, name)
          : t.docsReminderSoonTitle(item, name),
      body: t.docsReminderBody(
        formatDate(d, DatePatterns.dayMonthYear, lang),
      ),
      route: Routes.home,
      askPermission: ask,
    );
    if (r == ReminderResult.permissionDenied) {
      allowed = false;
      ask = false; // one prompt per save, not three
    }
  }
  return allowed;
}

/// Drops every paperwork reminder of user [userId] on this phone (sign-out).
Future<void> cancelExpiryReminders(int userId) =>
    LocalReminders.cancelWhere((k) => k.startsWith('car:$userId:'));

/// The label of [kind] («الاستمارة» / «التأمين» / «الفحص الدوري»).
String expiryLabel(AppLocalizations t, ExpiryKind kind) => switch (kind) {
  ExpiryKind.registration => t.expiryRegistration,
  ExpiryKind.insurance => t.expiryInsurance,
  ExpiryKind.inspection => t.expiryInspection,
};

/// «تواريخ الانتهاء»: per car, the three dates with a date picker each
/// and a clear; saved on this phone on «حفظ».
Future<void> showGarageExpirySheet(
  BuildContext context, {
  required int userId,
  required List<GarageCar> cars,
  required String lang,
  required Map<String, GarageExpiry> dates,
}) => showAppModalSheet<void>(
  context,
  builder: (_) =>
      _ExpirySheet(userId: userId, cars: cars, lang: lang, dates: dates),
);

final class _ExpirySheet extends StatefulWidget {
  const _ExpirySheet({
    required this.userId,
    required this.cars,
    required this.lang,
    required this.dates,
  });

  final int userId;
  final List<GarageCar> cars;
  final String lang;
  final Map<String, GarageExpiry> dates;

  @override
  State<_ExpirySheet> createState() => _ExpirySheetState();
}

final class _ExpirySheetState extends State<_ExpirySheet> {
  late final Map<String, GarageExpiry> _draft = Map.of(widget.dates);
  bool _saving = false;

  Future<void> _pick(String key, ExpiryKind kind) async {
    final now = DateTime.now();
    final current = _draft[key]?.of(kind);
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 10),
    );
    if (picked == null || !mounted) return;
    setState(
      () => _draft[key] = (_draft[key] ?? const GarageExpiry()).withDate(
        kind,
        picked,
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final t = AppLocalizations.of(context);
    var allowed = true;
    for (final car in widget.cars) {
      final key = garageCarKey(car)!;
      final dates = _draft[key] ?? const GarageExpiry();
      await GarageExpiryStore.instance.save(widget.userId, key, dates);
      // «نذكّرك قبلها بشهر» is now a real notification on this phone.
      final ok = await syncExpiryReminders(
        t: t,
        lang: widget.lang,
        userId: widget.userId,
        car: car,
        dates: dates,
        // Ask at most once per save.
        askPermission: allowed,
      );
      if (!ok) allowed = false;
    }
    if (!mounted) return;
    nav.pop();
    if (!allowed) {
      messenger?.showSnackBar(SnackBar(content: Text(t.rmdDenied)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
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
              padding: const EdgeInsets.fromLTRB(20, 4, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        t.expiryTitle,
                        style: const TextStyle(
                          fontSize: TypeScale.title,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SheetCloseButton(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 8),
              child: Text(
                t.expiryHint(formatNumber(expiryLeadDays)),
                style: TextStyle(
                  fontSize: TypeScale.small,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final car in widget.cars) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
                      child: Text(
                        car.carTitle(widget.lang),
                        style: const TextStyle(
                          fontSize: TypeScale.bodyLarge,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    for (final kind in ExpiryKind.values)
                      _dateRow(t, scheme, garageCarKey(car)!, kind),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: _saving ? null : _save,
                child: Text(t.expirySave),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dateRow(
    AppLocalizations t,
    ColorScheme scheme,
    String key,
    ExpiryKind kind,
  ) {
    final d = _draft[key]?.of(kind);
    final label = expiryLabel(t, kind);
    final value = d == null
        ? t.expiryNotSet
        : formatDate(d, DatePatterns.dayMonthYear, widget.lang);
    return ListTile(
      minTileHeight: TapTarget.min,
      contentPadding: const EdgeInsetsDirectional.only(start: 8),
      title: Text(label),
      subtitle: Text(
        value,
        style: TextStyle(
          color: d == null ? scheme.onSurfaceVariant : scheme.onSurface,
        ),
      ),
      onTap: () => _pick(key, kind),
      trailing: d == null
          ? const Icon(Icons.calendar_today_outlined)
          : IconButton(
              tooltip: '${t.expiryClear} $label',
              constraints: const BoxConstraints(
                minWidth: TapTarget.min,
                minHeight: TapTarget.min,
              ),
              onPressed: () => setState(
                () => _draft[key] = _draft[key]!.withDate(kind, null),
              ),
              icon: const Icon(Icons.close_rounded),
            ),
    );
  }
}
