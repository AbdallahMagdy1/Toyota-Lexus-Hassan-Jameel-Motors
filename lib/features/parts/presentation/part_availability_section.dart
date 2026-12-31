import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/feature_flags.dart';
import '../../../core/design/tokens.dart';
import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/local_store.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../profile/data/profile_repository.dart';
import '../data/parts_repository.dart';
import '../domain/part_availability.dart';

/// The branch line as a status, never a raw count: «متوفر في فرع الخبر»,
/// «باقي 2 فقط في فرع الخبر» (1–3 left), «غير متوفر في …».
String branchStockLine(AppLocalizations t, PartBranchStock b, String lang) {
  final name = b.name(lang);
  if (!b.available) return t.paNotAtBranch(name);
  final few = b.fewLeft;
  return few != null ? t.paFewLeftAt(few, name) : t.paAvailableAt(name);
}

/// The headline status for a part: its first branch (selected / available
/// first), or — out of stock everywhere — «يتوفر خلال X أيام» when the
/// part carries a lead time, else «غير متوفر في الفروع حاليًا». Null when
/// the server listed no branch.
String? partStockHeadline(
  AppLocalizations t,
  PartAvailability a,
  String lang, {
  String? preferredSiteId,
  int? leadDays,
}) {
  if (a.branches.isEmpty) return null;
  if (!a.availableAnywhere) {
    return (leadDays ?? 0) > 0 ? t.paAvailableIn(leadDays!) : t.paUnavailable;
  }
  return branchStockLine(
    t,
    a.ordered(preferredSiteId: preferredSiteId).first,
    lang,
  );
}

/// «يوصلك خلال 2–3 أيام إلى الرياض».
String deliveryLine(AppLocalizations t, PartDeliveryEstimate e) {
  final min = e.minDays, max = e.maxDays;
  if (min != null && max != null) {
    return min == max
        ? t.paDeliveryDays(min, e.city)
        : t.paDeliveryRange(min, max, e.city);
  }
  return t.paDeliveryHours(e.hours ?? 0, e.city);
}

/// Pure body of the part's availability block (tests and both detail
/// layouts): the headline branch status, the other branches behind «فروع
/// أخرى», and — when [showDelivery] — the delivery estimate for [city]
/// with a city chip that opens [onPickCity].
final class PartAvailabilityView extends StatefulWidget {
  const PartAvailabilityView({
    super.key,
    required this.availability,
    required this.lang,
    this.city,
    this.leadDays,
    this.preferredSiteId,
    this.showDelivery = false,
    this.onPickCity,
  });

  final PartAvailability availability;
  final String lang;
  final String? city;
  final int? leadDays;
  final String? preferredSiteId;
  final bool showDelivery;
  final VoidCallback? onPickCity;

  @override
  State<PartAvailabilityView> createState() => _PartAvailabilityViewState();
}

final class _PartAvailabilityViewState extends State<PartAvailabilityView> {
  bool _others = false;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final a = widget.availability;
    final lang = widget.lang;
    final headline = partStockHeadline(
      t,
      a,
      lang,
      preferredSiteId: widget.preferredSiteId,
      leadDays: widget.leadDays,
    );
    final ordered = a.ordered(preferredSiteId: widget.preferredSiteId);
    final others = a.availableAnywhere ? ordered.skip(1).toList() : const [];
    final delivery = widget.showDelivery && a.delivery.isNotEmpty;
    if (headline == null && !delivery) return const SizedBox.shrink();
    final est = delivery ? a.deliveryTo(widget.city, lang) : null;
    final cap = TextStyle(
      fontSize: context.rf(TypeScale.small),
      color: scheme.onSurfaceVariant,
    );
    final body = TextStyle(
      fontSize: context.rf(TypeScale.label),
      height: 1.5,
      fontWeight: FontWeight.w700,
    );
    final ok = a.availableAnywhere;

    Widget line(IconData icon, String text, {TextStyle? style}) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: Space.xxs),
          child: Icon(icon, size: IconSizes.s, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(width: Space.s),
        Expanded(child: Text(text, style: style ?? body)),
      ],
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: Space.m,
        vertical: Space.m,
      ),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: Corners.media,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (headline != null)
            // Icon + words carry the state, not colour alone.
            line(
              ok ? Icons.check_circle_outline_rounded : Icons.schedule_rounded,
              headline,
            ),
          if (others.isNotEmpty) ...[
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, TapTarget.min),
                  padding: const EdgeInsets.symmetric(horizontal: Space.s),
                ),
                onPressed: () => setState(() => _others = !_others),
                icon: Icon(
                  _others
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  size: IconSizes.m,
                ),
                label: Text(t.paOtherBranches),
              ),
            ),
            if (_others)
              for (final b in others)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: Space.xl + Space.xs,
                    bottom: Space.xs,
                  ),
                  child: Text(branchStockLine(t, b, lang), style: cap),
                ),
          ],
          if (delivery) ...[
            if (headline != null) const SizedBox(height: Space.s),
            if (est != null)
              line(Icons.local_shipping_outlined, deliveryLine(t, est))
            else if ((widget.city ?? '').trim().isNotEmpty)
              line(
                Icons.local_shipping_outlined,
                t.paNoDeliveryTo(widget.city!.trim()),
                style: cap,
              ),
            const SizedBox(height: Space.xs),
            Semantics(
              button: true,
              label: '${t.paCityTitle}: ${widget.city ?? t.paPickCity}',
              excludeSemantics: true,
              child: ActionChip(
                avatar: Icon(Icons.place_outlined, size: IconSizes.s),
                label: Text(
                  (widget.city ?? '').trim().isEmpty
                      ? t.paPickCity
                      : est?.city ?? widget.city!.trim(),
                ),
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onPressed: widget.onPickCity,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Loads the part's availability (GET /api/app/parts/{guid}) and the
/// customer's delivery city — the one they picked here before, else the
/// city on their profile — and renders [PartAvailabilityView]. Nothing
/// while loading, on error, or when the server has neither set. The
/// delivery estimate stays off until the app can deliver parts
/// ([FeatureFlags.partsHomeDelivery]); checkout is branch pickup only.
final class PartAvailabilitySection extends StatefulWidget {
  const PartAvailabilitySection({
    super.key,
    required this.guid,
    required this.lang,
    this.leadDays,
    this.load,
    this.profileCity,
    this.showDelivery = FeatureFlags.partsHomeDelivery,
  });

  final String guid;
  final String lang;
  final int? leadDays;
  final bool showDelivery;

  /// Injectable for tests (default: [PartsRepository.availability]).
  final Future<PartAvailability?> Function(String guid)? load;

  /// Injectable for tests (default: the profile's city name).
  final Future<String?> Function(String lang)? profileCity;

  @override
  State<PartAvailabilitySection> createState() =>
      _PartAvailabilitySectionState();
}

const _cityKey = 'parts.delivery_city';

/// The live loader; nothing without an API client (previews, tests).
Future<PartAvailability?> _defaultLoad(String guid) async =>
    sl.isRegistered<ApiClient>()
    ? PartsRepository(sl<ApiClient>()).availability(guid)
    : null;

Future<String?> _profileCityName(String lang) async {
  try {
    final user = sl<AuthBloc>().state.user;
    final id = user?.cityId;
    if (id == null || id.isEmpty) return null;
    final settings = await ProfileRepository(sl<ApiClient>(), sl<LocalStore>()).settings();
    final c = settings?.cities.where((c) => c.id == id).firstOrNull;
    final n = c?.name(lang).trim() ?? '';
    return n.isEmpty ? null : n;
  } catch (_) {
    return null;
  }
}

final class _PartAvailabilitySectionState
    extends State<PartAvailabilitySection> {
  PartAvailability? _a;
  String? _city;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final load = widget.load ?? _defaultLoad;
    final a = await load(widget.guid);
    if (!mounted || a == null || a.isEmpty) return;
    String? city;
    if (widget.showDelivery && a.delivery.isNotEmpty) {
      try {
        city = (await SharedPreferences.getInstance()).getString(_cityKey);
      } catch (_) {}
      city ??= await (widget.profileCity ?? _profileCityName)(widget.lang);
    }
    if (!mounted) return;
    setState(() {
      _a = a;
      _city = city;
    });
  }

  Future<void> _pickCity() async {
    final a = _a;
    if (a == null) return;
    final t = AppLocalizations.of(context);
    final cities = a.cities(widget.lang);
    final picked = await showModalBottomSheet<String>(
      useRootNavigator: true,
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.xl,
                0,
                Space.xl,
                Space.s,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  t.paCityTitle,
                  style: TextStyle(
                    fontSize: ctx.rf(TypeScale.title),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            for (final c in cities)
              ListTile(
                minTileHeight: TapTarget.min,
                title: Text(c),
                selected: c == _city,
                trailing: c == _city ? const Icon(Icons.check_rounded) : null,
                onTap: () => Navigator.of(ctx).pop(c),
              ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _city = picked);
    try {
      await (await SharedPreferences.getInstance()).setString(_cityKey, picked);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final a = _a;
    if (a == null) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: context.rs(Space.s)),
      child: PartAvailabilityView(
        availability: a,
        lang: widget.lang,
        city: _city,
        leadDays: widget.leadDays,
        showDelivery: widget.showDelivery,
        onPickCity: _pickCity,
      ),
    );
  }
}

/// Cart line: the same branch status as the part page, from the cached
/// availability («باقي 2 فقط في فرع الخبر»). Nothing until it is known.
final class PartLineAvailability extends StatefulWidget {
  const PartLineAvailability({
    super.key,
    required this.guid,
    required this.lang,
    this.leadDays,
    this.load,
  });

  final String guid;
  final String lang;
  final int? leadDays;
  final Future<PartAvailability?> Function(String guid)? load;

  @override
  State<PartLineAvailability> createState() => _PartLineAvailabilityState();
}

final class _PartLineAvailabilityState extends State<PartLineAvailability> {
  late final Future<PartAvailability?> _f =
      (widget.load ?? _defaultLoad)(
        widget.guid,
      );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PartAvailability?>(
      future: _f,
      builder: (context, snap) {
        final a = snap.data;
        if (a == null) return const SizedBox.shrink();
        final t = AppLocalizations.of(context);
        final text = partStockHeadline(
          t,
          a,
          widget.lang,
          leadDays: widget.leadDays,
        );
        if (text == null) return const SizedBox.shrink();
        return Padding(
          padding: EdgeInsets.only(top: context.rs(Space.xxs)),
          child: Text(
            text,
            style: TextStyle(
              fontSize: context.rf(TypeScale.small),
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        );
      },
    );
  }
}
