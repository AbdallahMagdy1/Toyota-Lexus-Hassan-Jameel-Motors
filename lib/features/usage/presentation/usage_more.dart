import 'package:flutter/material.dart';

import '../../../core/design/tokens.dart';
import '../../account/domain/account_models.dart' show GarageCar;
import '../../account/presentation/maintenance_booking_sheet.dart'
    show showMaintenanceBookingSheet;
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/app_media.dart';
import '../../../shared/widgets/back_header.dart';
import '../data/usage_repository.dart';
import '../domain/usage_models.dart';
import 'usage_emblem.dart';
import 'usage_screens.dart' show usageRepo;

TextStyle _title(BuildContext c) =>
    TextStyle(fontSize: c.rf(TypeScale.title), fontWeight: FontWeight.w700);
TextStyle _body(BuildContext c) => TextStyle(fontSize: c.rf(TypeScale.body));
TextStyle _meta(BuildContext c) => TextStyle(
  fontSize: c.rf(TypeScale.small),
  color: Theme.of(c).colorScheme.onSurfaceVariant,
);

BoxDecoration _cardDeco(BuildContext c) => BoxDecoration(
  color: Theme.of(c).colorScheme.surface,
  borderRadius: Corners.card,
);

/// Add-car step 2/2 (board AddCar_Usage): «كيف تستخدم سيارتك غالبًا؟»,
/// multi-select tiles; the model-fit tile is outlined with «يناسب موديلك»
/// but never pre-selected; the automatic profiles are one line; «تخطَّ».
final class AddCarUsageStep extends StatefulWidget {
  const AddCarUsageStep({super.key, required this.onDone, this.modelFit});

  /// The chosen profiles (empty = skipped).
  final ValueChanged<Set<UsageProfileKey>> onDone;
  final UsageProfileKey? modelFit;

  static const choices = [
    UsageProfileKey.offroad,
    UsageProfileKey.sport,
    UsageProfileKey.tow,
    UsageProfileKey.low,
  ];

  @override
  State<AddCarUsageStep> createState() => _AddCarUsageStepState();
}

final class _AddCarUsageStepState extends State<AddCarUsageStep> {
  final _picked = <UsageProfileKey>{};

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.all(context.rs(16)),
            children: [
              Text(t.usAddCarStep, style: _meta(context)),
              SizedBox(height: context.rs(12)),
              Text(
                t.usAddCarQ,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.display),
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(t.usAddCarHint, style: _meta(context)),
              SizedBox(height: context.rs(16)),
              // Min-height tiles in a Wrap (2 per row): they grow with the
              // text size instead of overflowing a fixed aspect ratio.
              LayoutBuilder(
                builder: (context, box) {
                  final gap = context.rs(Space.m);
                  final w = (box.maxWidth - gap) / 2;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final k in AddCarUsageStep.choices)
                        SizedBox(
                          width: w,
                          child: _Tile(
                            profile: k,
                            selected: _picked.contains(k),
                            fits: k == widget.modelFit,
                            onTap: () => setState(
                              () => _picked.contains(k)
                                  ? _picked.remove(k)
                                  : _picked.add(k),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              SizedBox(height: context.rs(16)),
              Container(
                padding: EdgeInsets.all(context.rs(12)),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: Corners.control,
                ),
                child: Row(
                  children: [
                    const UsageEmblem(profile: UsageProfileKey.heat, size: 20),
                    SizedBox(width: context.rs(Space.xs)),
                    const UsageEmblem(profile: UsageProfileKey.coast, size: 20),
                    SizedBox(width: context.rs(Space.s)),
                    Expanded(child: Text(t.usAutoLine, style: _meta(context))),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            context.rs(16),
            context.rs(8),
            context.rs(16),
            context.rs(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                key: const ValueKey('usage-addcar-continue'),
                onPressed: () => widget.onDone({..._picked}),
                child: Text(t.usContinue),
              ),
              TextButton(
                onPressed: () => widget.onDone(const {}),
                child: Text(t.usSkip),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

final class _Tile extends StatelessWidget {
  const _Tile({
    required this.profile,
    required this.selected,
    required this.fits,
    required this.onTap,
  });

  final UsageProfileKey profile;
  final bool selected;
  final bool fits;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: Corners.card,
          side: BorderSide(
            color: selected || fits ? scheme.onSurface : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          key: ValueKey('usage-tile-${profile.name}'),
          customBorder: RoundedRectangleBorder(borderRadius: Corners.card),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 120),
            child: Padding(
              padding: EdgeInsets.all(context.rs(Space.m)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Icon(
                        selected
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: IconSizes.m,
                        color: scheme.onSurface,
                      ),
                      const Spacer(),
                      UsageEmblem(
                        profile: profile,
                        size: 40,
                        state: selected ? EmblemState.on : EmblemState.off,
                      ),
                    ],
                  ),
                  SizedBox(height: context.rs(Space.m)),
                  Text(
                    usageName(t, profile),
                    style: _body(context).copyWith(fontWeight: FontWeight.w700),
                  ),
                  if (fits) Text(t.usFitsModel, style: _meta(context)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Technician evidence in the inspection report (board
/// Job_Inspection_Suggest): the note, the photos and the suggested profile.
final class TechnicianSuggestionCard extends StatelessWidget {
  const TechnicianSuggestionCard({
    super.key,
    required this.suggestion,
    required this.onActivate,
    required this.onLater,
  });

  final SuggestedUsageProfile suggestion;
  final VoidCallback onActivate;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final ev = suggestion.evidence;
    final k = suggestion.key;
    return Container(
      key: const ValueKey('usage-tech-suggestion'),
      padding: EdgeInsets.all(context.rs(16)),
      decoration: _cardDeco(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.usTechTitle, style: _meta(context)),
                    Text(usageCare(t, k), style: _title(context)),
                  ],
                ),
              ),
              UsageEmblem(profile: k, size: 48, state: EmblemState.suggested),
            ],
          ),
          if ((ev?.note ?? '').isNotEmpty) ...[
            SizedBox(height: context.rs(8)),
            Text(ev!.note, style: _body(context)),
          ],
          if (ev != null && ev.photos.isNotEmpty) ...[
            SizedBox(height: context.rs(8)),
            Text(t.usTechPhotos2, style: _meta(context)),
            SizedBox(height: context.rs(6)),
            SizedBox(
              height: context.rs(64),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: ev.photos.length,
                separatorBuilder: (_, _) =>
                    SizedBox(width: context.rs(Space.s)),
                itemBuilder: (_, i) => SizedBox(
                  width: context.rs(88),
                  child: AppMedia(kind: MediaKind.photo, url: ev.photos[i]),
                ),
              ),
            ),
          ],
          SizedBox(height: context.rs(12)),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: onActivate,
                  child: Text(t.usActivate(usageCare(t, k))),
                ),
              ),
              SizedBox(width: context.rs(Space.s)),
              OutlinedButton(onPressed: onLater, child: Text(t.usLater)),
            ],
          ),
          SizedBox(height: context.rs(6)),
          Text(t.usConsent, style: _meta(context)),
        ],
      ),
    );
  }
}

/// SeasonBookDone: the check is booked; the season reminder stops for
/// this car; the certificate follows the check.
final class SeasonBookDoneScreen extends StatelessWidget {
  const SeasonBookDoneScreen({super.key, required this.profile});

  final UsageProfileKey profile;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            BackHeader(title: t.usBookDoneTitle),
            Expanded(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(context.rs(24)),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SeasonSeal(profile: profile, size: 72),
                      SizedBox(height: context.rs(16)),
                      Text(
                        t.usBookDoneTitle,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.display),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: context.rs(8)),
                      Text(
                        t.usBookDoneBody,
                        textAlign: TextAlign.center,
                        style: _meta(context),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Guest: the season's checks as ordinary services + a sign-in nudge
/// (board GuestSeason); profiles stay for signed-in customers.
final class GuestSeasonCard extends StatelessWidget {
  const GuestSeasonCard({
    super.key,
    required this.checks,
    required this.onBook,
    required this.onSignIn,
  });

  final List<SeasonalCheck> checks;
  final ValueChanged<SeasonalCheck> onBook;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      key: const ValueKey('usage-guest-season'),
      padding: EdgeInsets.all(context.rs(16)),
      decoration: _cardDeco(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(t.usGuestTitle, style: _title(context)),
          // Each row wraps its button under the name at large text (a
          // ListTile's trailing cannot).
          for (final c in checks)
            Padding(
              padding: EdgeInsets.only(top: context.rs(Space.s)),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.name, style: _body(context)),
                      if (c.window.isNotEmpty)
                        Text(c.window, style: _meta(context)),
                    ],
                  ),
                  TextButton(
                    onPressed: () => onBook(c),
                    child: Text(t.usBookCheck),
                  ),
                ],
              ),
            ),
          const Divider(),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(t.usGuestNudge, style: _meta(context)),
              TextButton(onPressed: onSignIn, child: Text(t.usSignIn)),
            ],
          ),
        ],
      ),
    );
  }
}

/// The inspection report's slot for the technician's suggestion (board
/// Job_Inspection_Suggest): the first suggested profile that carries
/// technician evidence for [carId] (the VIN), with «فعّل» / «مو الحين»
/// and an undo. Nothing while the feature is off (no repository in
/// release: FeatureFlags.usageProfiles), without a VIN, or without such a
/// suggestion. [repository] overrides the injector (tests).
final class InspectionUsageSuggestion extends StatefulWidget {
  const InspectionUsageSuggestion({
    super.key,
    required this.carId,
    this.repository,
  });

  final String carId;
  final UsageProfilesRepository? repository;

  @override
  State<InspectionUsageSuggestion> createState() =>
      _InspectionUsageSuggestionState();
}

final class _InspectionUsageSuggestionState
    extends State<InspectionUsageSuggestion> {
  SuggestedUsageProfile? _s;
  bool _hidden = false;

  UsageProfilesRepository? get _repo => widget.repository ?? usageRepo();

  @override
  void initState() {
    super.initState();
    final r = _repo;
    if (r == null || widget.carId.isEmpty) return;
    r.load(widget.carId).then((snap) {
      if (!mounted || snap == null) return;
      final s = snap.suggested.where((s) => s.evidence != null).firstOrNull;
      if (s != null) setState(() => _s = s);
    });
  }

  void _act({required bool activate}) {
    final s = _s;
    final r = _repo;
    if (s == null || r == null) return;
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _hidden = true);
    if (activate) {
      r.setActive(widget.carId, s.key, on: true);
    } else {
      r.dismiss(widget.carId, s.key, s.seasonId);
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          activate ? t.usActivated(usageCare(t, s.key)) : t.usDismissed,
        ),
        action: SnackBarAction(
          label: t.usUndo,
          onPressed: () {
            if (activate) r.setActive(widget.carId, s.key, on: false);
            if (mounted) setState(() => _hidden = false);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    if (s == null || _hidden) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: context.rs(Space.m)),
      child: TechnicianSuggestionCard(
        suggestion: s,
        onActivate: () => _act(activate: true),
        onLater: () => _act(activate: false),
      ),
    );
  }
}

/// Guest home's season slot (USAGE_SPEC GuestSeason): this season's checks
/// as normal services plus the sign-in nudge. Nothing while the feature is
/// off (no repository in release) or when the season has no checks.
/// [repository] overrides the injector (tests).
final class GuestSeasonSlot extends StatefulWidget {
  const GuestSeasonSlot({
    super.key,
    required this.onBook,
    required this.onSignIn,
    this.repository,
  });

  final ValueChanged<SeasonalCheck> onBook;
  final VoidCallback onSignIn;
  final UsageProfilesRepository? repository;

  @override
  State<GuestSeasonSlot> createState() => _GuestSeasonSlotState();
}

final class _GuestSeasonSlotState extends State<GuestSeasonSlot> {
  List<SeasonalCheck> _checks = const [];

  @override
  void initState() {
    super.initState();
    final r = widget.repository ?? usageRepo();
    if (r == null) return;
    r.guestSeasonalChecks().then((c) {
      if (mounted && c.isNotEmpty) setState(() => _checks = c);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_checks.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.rs(Space.l),
        context.rs(Space.m),
        context.rs(Space.l),
        0,
      ),
      child: GuestSeasonCard(
        checks: _checks,
        onBook: widget.onBook,
        onSignIn: widget.onSignIn,
      ),
    );
  }
}

/// «منشأة» (board FleetUsage): the fleet profile (automatic, admin-approved),
/// one combined notification, groups by model, a pending branch suggestion.
final class FleetUsageScreen extends StatelessWidget {
  const FleetUsageScreen({
    super.key,
    required this.fleet,
    required this.onApprove,
  });

  final FleetUsage fleet;
  final ValueChanged<UsageProfileKey> onApprove;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            BackHeader(title: t.usTitle),
            Expanded(
              child: ListView(
                padding: EdgeInsets.all(context.rs(16)),
                children: [
                  Container(
                    padding: EdgeInsets.all(context.rs(16)),
                    decoration: _cardDeco(context),
                    child: Row(
                      children: [
                        const UsageEmblem(
                          profile: UsageProfileKey.fleet,
                          size: 48,
                        ),
                        SizedBox(width: context.rs(12)),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(t.usFleetTitle, style: _title(context)),
                              if (fleet.approvedBy.isNotEmpty)
                                Text(
                                  t.usFleetApproved(fleet.approvedBy),
                                  style: _meta(context),
                                ),
                              Text(
                                '${t.usFleetOne} · ${t.usFleetDue(fleet.due)}',
                                style: _meta(context),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: context.rs(16)),
                  Container(
                    decoration: _cardDeco(context),
                    child: Column(
                      children: [
                        for (final g in fleet.groups)
                          ListTile(
                            title: Text(g.model, style: _body(context)),
                            subtitle: Text(
                              t.usFleetGroup(g.count, g.due),
                              style: _meta(context),
                            ),
                          ),
                      ],
                    ),
                  ),
                  for (final k in fleet.pending) ...[
                    SizedBox(height: context.rs(16)),
                    Container(
                      key: ValueKey('usage-fleet-pending-${k.name}'),
                      padding: EdgeInsets.all(context.rs(16)),
                      decoration: _cardDeco(context),
                      child: Row(
                        children: [
                          UsageEmblem(
                            profile: k,
                            size: 40,
                            state: EmblemState.suggested,
                          ),
                          SizedBox(width: context.rs(12)),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(usageName(t, k), style: _body(context)),
                                Text(t.usFleetPending, style: _meta(context)),
                              ],
                            ),
                          ),
                          OutlinedButton(
                            onPressed: () => onApprove(k),
                            child: Text(t.usFleetApprove),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The seasonal booking (board SeasonBook): the existing booking flow,
/// prefilled with the car and the season check (in the request's existing
/// free-text note — payload shape unchanged), then SeasonBookDone.
void openSeasonBooking(
  BuildContext context, {
  required GarageCar car,
  required SeasonalCheck check,
  required UsageProfileKey profile,
}) {
  final nav = Navigator.of(context);
  showMaintenanceBookingSheet(
    context,
    car: car,
    note: check.name,
    onBooked: (_) => nav.push(
      MaterialPageRoute<void>(
        builder: (_) => SeasonBookDoneScreen(profile: profile),
      ),
    ),
  );
}

/// Add-car step «متابعة»: switches the chosen profiles on for [carId] (the
/// customer's own choice is the consent); «تخطَّ» passes none. No endpoint
/// yet — [repo] is null in release (flag off), so nothing is sent.
Future<void> persistAddCarUsage(
  UsageProfilesRepository? repo,
  String carId,
  Set<UsageProfileKey> picked,
) async {
  if (repo == null || carId.isEmpty) return;
  for (final k in picked) {
    await repo.setActive(carId, k, on: true);
  }
}
