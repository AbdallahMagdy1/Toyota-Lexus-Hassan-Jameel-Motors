import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/config/feature_flags.dart';
import '../../../core/design/tokens.dart';
import '../../../core/di/injector.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/icons/hj_icons.dart';
import '../../../shared/widgets/hj_car_icon.dart' show iconGlyph;
import '../../../shared/widgets/app_media.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/back_header.dart';
import '../data/usage_repository.dart';
import '../domain/usage_models.dart';
import 'usage_emblem.dart';

/// The repository when the feature can run: flag on and one registered
/// (tests). Release builds have neither — nothing calls the network.
UsageProfilesRepository? usageRepo() =>
    FeatureFlags.usageProfiles && sl.isRegistered<UsageProfilesRepository>()
    ? sl<UsageProfilesRepository>()
    : null;

/// Card surface used by every usage screen (padding 16, radius 20).
Widget _card(BuildContext context, {required Widget child, Key? key}) =>
    Container(
      key: key,
      padding: EdgeInsets.all(context.rs(16)),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: Corners.card,
      ),
      child: child,
    );

TextStyle _title(BuildContext c) =>
    TextStyle(fontSize: c.rf(TypeScale.title), fontWeight: FontWeight.w700);
TextStyle _body(BuildContext c) => TextStyle(fontSize: c.rf(TypeScale.body));
TextStyle _meta(BuildContext c) => TextStyle(
  fontSize: c.rf(TypeScale.small),
  color: Theme.of(c).colorScheme.onSurfaceVariant,
);

/// Owner placeholder for a value only the service department sets
/// (`[من جدول قسم الخدمة]`): the app invents no interval and no price.
final class ServiceTablePlaceholder extends StatelessWidget {
  const ServiceTablePlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: Corners.badge,
        border: Border.all(color: scheme.outline),
      ),
      child: Text(
        AppLocalizations.of(context).usFromTable,
        style: _meta(context),
      ),
    );
  }
}

/// «ملفات الاستخدام» for one car (board UsageProfiles / UsageProfiles_Error).
final class UsageProfilesScreen extends StatefulWidget {
  const UsageProfilesScreen({
    super.key,
    required this.carId,
    required this.carName,
    this.carLine = '',
    this.carImage,
    this.repository,
  });

  final String carId;
  final String carName;
  final String carLine;
  final String? carImage;
  final UsageProfilesRepository? repository;

  @override
  State<UsageProfilesScreen> createState() => _UsageProfilesScreenState();
}

final class _UsageProfilesScreenState extends State<UsageProfilesScreen> {
  UsageProfilesSnapshot? _data;
  bool _failed = false;

  UsageProfilesRepository? get _repo => widget.repository ?? usageRepo();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    final r = await _repo?.load(widget.carId);
    if (!mounted) return;
    setState(() {
      _data = r;
      _failed = r == null;
    });
  }

  Future<void> _toggle(UsageProfileKey k, bool on) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final before = _data;
    setState(() => _data = _data?.toggled(k, on: on));
    final ok = await _repo?.setActive(widget.carId, k, on: on) ?? false;
    if (!mounted) return;
    if (!ok) {
      setState(() => _data = before);
      return;
    }
    if (on) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(t.usActivated(usageCare(t, k))),
          action: SnackBarAction(
            label: t.usUndo,
            onPressed: () => _toggle(k, false),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final data = _data;
    final body = _failed
        ? AppErrorState(
            title: t.usErrTitle,
            message: t.usErrBody,
            retryLabel: t.usRetry,
            onRetry: _load,
          )
        : data == null
        ? const Center(child: CircularProgressIndicator.adaptive())
        : ListView(
            padding: EdgeInsets.fromLTRB(
              context.rs(16),
              context.rs(8),
              context.rs(16),
              context.rs(32) + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              _card(
                context,
                child: Row(
                  children: [
                    SizedBox(
                      width: 64,
                      height: 40,
                      child: AppMedia(
                        kind: MediaKind.carThumb,
                        url: widget.carImage,
                      ),
                    ),
                    SizedBox(width: context.rs(12)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.carName, style: _title(context)),
                          if (widget.carLine.isNotEmpty)
                            Text(widget.carLine, style: _meta(context)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (data.autoNote.isNotEmpty) ...[
                SizedBox(height: context.rs(12)),
                _card(
                  context,
                  key: const ValueKey('usage-auto-note'),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: IconSizes.m,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      SizedBox(width: context.rs(8)),
                      Expanded(
                        child: Text(data.autoNote, style: _body(context)),
                      ),
                    ],
                  ),
                ),
              ],
              if (data.scheduleBasis.isNotEmpty) ...[
                SizedBox(height: context.rs(12)),
                _card(
                  context,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${t.usNextMaint} · ${t.usBasis(data.scheduleBasis)}',
                        style: _meta(context),
                      ),
                    ],
                  ),
                ),
              ],
              _Section(
                title: t.usActiveSection,
                count: data.active.length,
                children: [
                  for (final a in data.active)
                    _ProfileRow(
                      profile: a.key,
                      subtitle: a.reason,
                      state: EmblemState.on,
                      trailing: Switch.adaptive(
                        value: true,
                        onChanged: (v) => _toggle(a.key, v),
                      ),
                      onTap: () => _openDetail(a.key),
                    ),
                ],
              ),
              _Section(
                title: t.usAvailableSection,
                children: [
                  for (final s in data.suggested)
                    _ProfileRow(
                      profile: s.key,
                      subtitle: s.reason,
                      state: EmblemState.suggested,
                      trailing: _AddButton(onTap: () => _openDetail(s.key)),
                      onTap: () => _openDetail(s.key),
                    ),
                  for (final k in data.available)
                    if (!data.isActive(k) &&
                        !data.suggested.any((s) => s.key == k))
                      _ProfileRow(
                        profile: k,
                        state: EmblemState.off,
                        trailing: _AddButton(onTap: () => _openDetail(k)),
                        onTap: () => _openDetail(k),
                      ),
                ],
              ),
            ],
          );
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            BackHeader(title: t.usTitle),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  // iPad / Duo inner (boards iPad_UsageProfiles,
                  // Duo_Inner_UsageProfiles): the list and the selected
                  // profile side by side.
                  _twoPane = box.maxWidth >= 700;
                  final sel = _selected ?? _firstSelectable();
                  if (!_twoPane || data == null || sel == null) {
                    return body;
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: body),
                      Expanded(
                        child: UsageProfileDetailScreen(
                          key: const ValueKey('usage-detail-pane'),
                          carId: widget.carId,
                          carName: widget.carName,
                          profile: sel,
                          active: data.isActive(sel),
                          reason: _reasonOf(sel),
                          repository: _repo,
                          embedded: true,
                          onDecision: (on) => _toggle(sel, on),
                        ),
                      ),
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

  UsageProfileKey? _selected;

  /// Set by the LayoutBuilder from the space this page really gets (a Fold
  /// / Duo pane, not the window): a row tap shows the detail pane then.
  bool _twoPane = false;

  UsageProfileKey? _firstSelectable() {
    final d = _data;
    if (d == null) return null;
    if (d.suggested.isNotEmpty) return d.suggested.first.key;
    if (d.active.isNotEmpty) return d.active.first.key;
    return d.available.firstOrNull;
  }

  String _reasonOf(UsageProfileKey k) =>
      [
        ...?_data?.suggested.where((s) => s.key == k).map((s) => s.reason),
        ...?_data?.active.where((a) => a.key == k).map((a) => a.reason),
      ].firstOrNull ??
      '';

  Future<void> _openDetail(UsageProfileKey k) async {
    if (_twoPane) {
      setState(() => _selected = k);
      return;
    }
    final on = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => UsageProfileDetailScreen(
          carId: widget.carId,
          carName: widget.carName,
          profile: k,
          active: _data?.isActive(k) ?? false,
          reason:
              [
                ...?_data?.suggested
                    .where((s) => s.key == k)
                    .map((s) => s.reason),
                ...?_data?.active.where((a) => a.key == k).map((a) => a.reason),
              ].firstOrNull ??
              '',
          repository: _repo,
        ),
      ),
    );
    if (on != null && mounted) await _toggle(k, on);
  }
}

final class _AddButton extends StatelessWidget {
  const _AddButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      minimumSize: const Size(TapTarget.min, TapTarget.min),
    ),
    child: Text(AppLocalizations.of(context).usAdd),
  );
}

final class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children, this.count});

  final String title;
  final int? count;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(top: context.rs(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.only(bottom: context.rs(8)),
            child: Semantics(
              header: true,
              child: Text(
                count == null ? title : '$title · $count',
                style: _title(context),
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: Corners.card,
            ),
            child: Column(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: scheme.outlineVariant),
                  children[i],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// ProfileRow (USAGE_SPEC §4): emblem 40, name, reason, toggle / «أضف».
final class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.profile,
    required this.state,
    required this.trailing,
    required this.onTap,
    this.subtitle = '',
  });

  final UsageProfileKey profile;
  final EmblemState state;
  final String subtitle;
  final Widget trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return InkWell(
      key: ValueKey('usage-row-${profile.name}'),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 68),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: context.rs(16),
            vertical: context.rs(10),
          ),
          child: Row(
            children: [
              UsageEmblem(profile: profile, size: 40, state: state),
              SizedBox(width: context.rs(12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      usageName(t, profile),
                      style: _body(
                        context,
                      ).copyWith(fontWeight: FontWeight.w600),
                    ),
                    if (subtitle.isNotEmpty)
                      Text(subtitle, style: _meta(context)),
                  ],
                ),
              ),
              trailing,
            ],
          ),
        ),
      ),
    );
  }
}

/// One profile (board UsageProfileDetail): why, what changes in the
/// schedule (service-table values only), the season checks, then «فعّل».
/// Pops with true (turn on) / false (turn off) / null.
final class UsageProfileDetailScreen extends StatefulWidget {
  const UsageProfileDetailScreen({
    super.key,
    required this.carId,
    required this.carName,
    required this.profile,
    this.active = false,
    this.reason = '',
    this.repository,
    this.onDecision,
    this.embedded = false,
  });

  final String carId;
  final String carName;
  final UsageProfileKey profile;
  final bool active;
  final String reason;
  final UsageProfilesRepository? repository;

  /// Two-pane (iPad / Duo inner): the decision goes to the list instead of
  /// popping a route.
  final ValueChanged<bool>? onDecision;
  final bool embedded;

  @override
  State<UsageProfileDetailScreen> createState() =>
      _UsageProfileDetailScreenState();
}

final class _UsageProfileDetailScreenState
    extends State<UsageProfileDetailScreen> {
  UsagePreview? _preview;

  void _decide(bool on) => widget.onDecision != null
      ? widget.onDecision!(on)
      : Navigator.of(context).pop(on);

  @override
  void didUpdateWidget(UsageProfileDetailScreen old) {
    super.didUpdateWidget(old);
    if (old.profile != widget.profile) _fetch();
  }

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  void _fetch() {
    final asked = widget.profile;
    _preview = null; // rebuilt by initState / didUpdateWidget
    (widget.repository ?? usageRepo())?.preview(widget.carId, asked).then((p) {
      // A reply for a profile the pane no longer shows is dropped.
      if (mounted && widget.profile == asked) {
        setState(() => _preview = p);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final k = widget.profile;
    final scheme = Theme.of(context).colorScheme;
    final p = _preview;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (!widget.embedded) BackHeader(title: usageName(t, k)),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  context.rs(16),
                  context.rs(8),
                  context.rs(16),
                  context.rs(24),
                ),
                children: [
                  Center(
                    child: UsageEmblem(
                      profile: k,
                      size: 72,
                      state: widget.active
                          ? EmblemState.on
                          : EmblemState.suggested,
                    ),
                  ),
                  SizedBox(height: context.rs(12)),
                  Text(
                    usageName(t, k),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.display),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (widget.reason.isNotEmpty)
                    Text(
                      widget.reason,
                      textAlign: TextAlign.center,
                      style: _meta(context),
                    ),
                  if (p != null && p.scheduleChanges.isNotEmpty) ...[
                    SizedBox(height: context.rs(16)),
                    Text(t.usWhatChanges, style: _title(context)),
                    SizedBox(height: context.rs(8)),
                    _card(
                      context,
                      child: Column(
                        children: [
                          for (final c in p.scheduleChanges)
                            ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 52),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(c.item, style: _body(context)),
                                  ),
                                  Text(t.usNearer, style: _meta(context)),
                                  SizedBox(width: context.rs(8)),
                                  if ((c.withProfile ?? '').isEmpty)
                                    const ServiceTablePlaceholder()
                                  else
                                    Text(c.withProfile!, style: _body(context)),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  if (p != null && p.seasonalChecks.isNotEmpty) ...[
                    SizedBox(height: context.rs(16)),
                    Text(t.usSeasonChecks, style: _title(context)),
                    SizedBox(height: context.rs(8)),
                    for (final c in p.seasonalChecks)
                      Padding(
                        padding: EdgeInsets.only(bottom: context.rs(8)),
                        child: _card(
                          context,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                c.name,
                                style: _body(
                                  context,
                                ).copyWith(fontWeight: FontWeight.w700),
                              ),
                              if (c.window.isNotEmpty)
                                Text(c.window, style: _meta(context)),
                              if (c.items.isNotEmpty)
                                Text(c.items, style: _meta(context)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(
                context.rs(16),
                context.rs(12),
                context.rs(16),
                context.rs(12),
              ),
              decoration: BoxDecoration(
                color: scheme.surface,
                border: Border(top: BorderSide(color: scheme.outlineVariant)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.active)
                    OutlinedButton(
                      onPressed: () => _decide(false),
                      child: Text(t.usStop),
                    )
                  else
                    FilledButton(
                      key: const ValueKey('usage-activate'),
                      onPressed: () => _decide(true),
                      child: Text(t.usActivate(usageCare(t, k))),
                    ),
                  SizedBox(height: context.rs(6)),
                  Text(
                    t.usConsent,
                    textAlign: TextAlign.center,
                    style: _meta(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Home season card (board Home_Season): takes the slot of the maintenance
/// card it replaces — headline, three benefits, «فعّل …» and «لاحقًا».
final class SeasonCard extends StatelessWidget {
  const SeasonCard({
    super.key,
    required this.season,
    required this.carName,
    required this.onActivate,
    required this.onLater,
    required this.onDetails,
  });

  final UsageSeason season;
  final String carName;
  final VoidCallback onActivate;
  final VoidCallback onLater;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final k = season.profile;
    final head = k == UsageProfileKey.sport
        ? t.usHomeHeadSport(carName)
        : t.usHomeHeadOffroad(carName);
    return _card(
      context,
      key: const ValueKey('season-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onDetails,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${season.name} · ${t.usSuggestedFor}',
                        style: _meta(context),
                      ),
                      Text(head, style: _title(context)),
                    ],
                  ),
                ),
                SizedBox(width: context.rs(8)),
                UsageEmblem(profile: k, size: 48, state: EmblemState.suggested),
              ],
            ),
          ),
          SizedBox(height: context.rs(12)),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  key: const ValueKey('season-activate'),
                  onPressed: onActivate,
                  child: Text(t.usActivate(usageCare(t, k))),
                ),
              ),
              SizedBox(width: context.rs(8)),
              OutlinedButton(onPressed: onLater, child: Text(t.usLater)),
            ],
          ),
        ],
      ),
    );
  }
}

/// SeasonSheet: the benefits behind the card's headline.
Future<bool?> showSeasonSheet(
  BuildContext context, {
  required UsageSeason season,
  required String carName,
}) {
  final t = AppLocalizations.of(context);
  final k = season.profile;
  return showModalBottomSheet<bool>(
    useRootNavigator: true,
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheet) => SafeArea(
      // Scrolls at large text instead of overflowing the sheet.
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${season.name} · $carName', style: _meta(sheet)),
              Text(
                k == UsageProfileKey.sport
                    ? t.usHomeHeadSport(carName)
                    : t.usHomeHeadOffroad(carName),
                style: _title(sheet),
              ),
              const SizedBox(height: 12),
              for (final (g, s) in [
                (HjGlyph.calendar, t.usBenefitTrip),
                (
                  Icons.event_note_outlined,
                  t.usBenefitSchedule(
                    brandName(Localizations.localeOf(sheet).languageCode),
                  ),
                ),
                (HjGlyph.tag, t.usBenefitOffers),
              ])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: iconGlyph(g, size: IconSizes.m),
                  title: Text(s, style: _body(sheet)),
                ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => Navigator.of(sheet).pop(true),
                child: Text(t.usActivate(usageCare(t, k))),
              ),
              TextButton(
                onPressed: () => Navigator.of(sheet).pop(false),
                child: Text(t.usLater),
              ),
              Text(
                t.usConsent,
                textAlign: TextAlign.center,
                style: _meta(sheet),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// «جاهزة للموسم» certificate (board SeasonReady): the seal, season and
/// check, the car photo (no text on it), results per item, the
/// technician's photos, «شارك الشهادة» as an image only.
final class SeasonReadyScreen extends StatefulWidget {
  const SeasonReadyScreen({super.key, required this.certificate});

  final SeasonCertificate certificate;

  @override
  State<SeasonReadyScreen> createState() => _SeasonReadyScreenState();
}

final class _SeasonReadyScreenState extends State<SeasonReadyScreen> {
  final _shot = GlobalKey();

  Future<void> _share(BuildContext anchor) async {
    final ro = _shot.currentContext?.findRenderObject();
    if (ro is! RenderRepaintBoundary) return;
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    if (bytes == null || !mounted) return;
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            bytes.buffer.asUint8List(),
            mimeType: 'image/png',
            name: 'season.png',
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = widget.certificate;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            BackHeader(title: t.usCertTitle),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  RepaintBoundary(
                    key: _shot,
                    child: _card(
                      context,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${t.usCertTitle} · ${c.seasonName}',
                                      style: _meta(context),
                                    ),
                                    Text(
                                      usageSeal(t, c.profile),
                                      style: TextStyle(
                                        fontSize: context.rf(TypeScale.display),
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(c.carName, style: _meta(context)),
                                  ],
                                ),
                              ),
                              SeasonSeal(profile: c.profile, size: 72),
                            ],
                          ),
                          const SizedBox(height: 12),
                          AspectRatio(
                            aspectRatio: 16 / 9,
                            child: AppMedia(
                              kind: MediaKind.carCard,
                              url: c.carImage,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${c.checkName} · ${c.date} · ${c.branch}',
                            style: _meta(context),
                          ),
                          for (final r in c.results)
                            ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 44),
                              child: Row(
                                children: [
                                  Icon(
                                    r.status == CertificateStatus.ok
                                        ? Icons.check_circle_outline_rounded
                                        : Icons.info_outline_rounded,
                                    size: IconSizes.m,
                                    color: scheme.onSurface,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(r.item, style: _body(context)),
                                  ),
                                  Flexible(
                                    child: Text(
                                      r.note.isNotEmpty
                                          ? r.note
                                          : r.status == CertificateStatus.ok
                                          ? t.usOk
                                          : t.usWatch,
                                      style: _meta(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(t.usCertPrivacy, style: _meta(context)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Builder(
                builder: (anchor) => FilledButton.icon(
                  key: const ValueKey('season-share'),
                  onPressed: () => _share(anchor),
                  icon: const Icon(Icons.ios_share_rounded, size: IconSizes.m),
                  label: Text(t.usShareCert),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The home slot of the next-maintenance card (board Home_Season): during
/// an open season the season card takes exactly that slot; otherwise — or
/// with the flag off / no repository — the normal [fallback] card.
final class SeasonSlot extends StatefulWidget {
  const SeasonSlot({
    super.key,
    required this.carId,
    required this.carName,
    required this.fallback,
    this.repository,
  });

  final String carId;
  final String carName;
  final Widget fallback;
  final UsageProfilesRepository? repository;

  @override
  State<SeasonSlot> createState() => _SeasonSlotState();
}

final class _SeasonSlotState extends State<SeasonSlot> {
  UsageSeason? _season;
  bool _hidden = false;

  UsageProfilesRepository? get _repo => widget.repository ?? usageRepo();

  @override
  void initState() {
    super.initState();
    final r = _repo;
    if (r == null || widget.carId.isEmpty) return;
    Future.wait([r.currentSeason(widget.carId), r.load(widget.carId)]).then((
      v,
    ) {
      final season = v[0] as UsageSeason?;
      final snap = v[1] as UsageProfilesSnapshot?;
      if (!mounted || season == null) return;
      // Only a suggestion: an already active profile shows the normal card.
      if (snap?.isActive(season.profile) ?? false) return;
      setState(() => _season = season);
    });
  }

  void _activate() {
    final s = _season;
    final r = _repo;
    if (s == null || r == null) return;
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _hidden = true);
    r.setActive(widget.carId, s.profile, on: true);
    messenger.showSnackBar(
      SnackBar(
        content: Text(t.usActivated(usageCare(t, s.profile))),
        action: SnackBarAction(
          label: t.usUndo,
          onPressed: () {
            r.setActive(widget.carId, s.profile, on: false);
            if (mounted) setState(() => _hidden = false);
          },
        ),
      ),
    );
  }

  void _later() {
    final s = _season;
    final r = _repo;
    if (s == null || r == null) return;
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _hidden = true);
    r.dismiss(widget.carId, s.profile, s.id);
    messenger.showSnackBar(
      SnackBar(
        content: Text(t.usDismissed),
        action: SnackBarAction(
          label: t.usUndo,
          onPressed: () {
            if (mounted) setState(() => _hidden = false);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = _season;
    if (s == null || _hidden) return widget.fallback;
    return SeasonCard(
      season: s,
      carName: widget.carName,
      onActivate: _activate,
      onLater: _later,
      onDetails: () async {
        final on = await showSeasonSheet(
          context,
          season: s,
          carName: widget.carName,
        );
        if (!mounted) return;
        if (on == true) _activate();
        if (on == false) _later();
      },
    );
  }
}
