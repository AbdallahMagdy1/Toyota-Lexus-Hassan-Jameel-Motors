import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/analytics/analytics.dart';
import '../../core/design/tokens.dart';
import '../../core/remote_config/remote_config.dart';
import '../../core/remote_config/remote_config_cubit.dart';
import '../../core/remote_config/remote_config_rules.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/seasonal_overlay.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../motion/motion_tokens.dart';
import '../widgets/app_media.dart';
import 'occasion_moments.dart' show OccasionGreetingSlot;
import 'remote_popups.dart';
import 'remote_update.dart';

/// Rebuilds with the app's [RemoteConfigCubit]; `null` when the app (or a
/// test host) has none — every remote slot then draws nothing.
final class RemoteConfigBuilder extends StatelessWidget {
  const RemoteConfigBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, RemoteConfigState? state) builder;

  @override
  Widget build(BuildContext context) {
    final cubit = RemoteConfigCubit.instance;
    if (cubit == null || cubit.isClosed) return builder(context, null);
    return BlocBuilder<RemoteConfigCubit, RemoteConfigState>(
      bloc: cubit,
      builder: builder,
    );
  }
}

/// The active occasion theme PACK (restyles the app), or null: in its
/// window, for this brand and platform, and carrying token roles or decor
/// (a theme with only the greeting strip's roles stays a Home strip).
SeasonalTheme? activeThemePack(RemoteConfigState? s, {required String brand}) {
  final t = offeredThemePack(s, brand: brand);
  // A pack the customer switched away from (a standard mode in Settings ›
  // المظهر) = the standard look; staff preview still shows it.
  return t != null && s!.packAllowed(t.id) ? t : null;
}

/// The live occasion pack the appearance picker offers (whether or not the
/// customer picked it), or null.
SeasonalTheme? offeredThemePack(RemoteConfigState? s, {required String brand}) {
  final cubit = RemoteConfigCubit.instance;
  if (s == null || cubit == null) return null;
  final t = s.config.activeTheme(
    cubit.clock(),
    brand: brand,
    platform: defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
  );
  return t != null && t.isPack ? t : null;
}

String brandOf(BuildContext context) =>
    Theme.of(context).extension<MotionTheme>()?.brandKey ?? 'toyota';

/// Lays the active seasonal theme over the brand theme as a
/// [SeasonalOverlay] extension. With no active theme the child gets the
/// ambient theme unchanged (the tree's shape never changes, so no state is
/// lost when a theme starts or ends).
final class SeasonalThemeHost extends StatelessWidget {
  const SeasonalThemeHost({super.key, required this.child});

  final Widget child;

  static final Set<String> _reported = {};

  @override
  Widget build(BuildContext context) => RemoteConfigBuilder(
    builder: (context, s) {
      final base = Theme.of(context);
      final cubit = RemoteConfigCubit.instance;
      final theme = s == null || cubit == null
          ? null
          : s.config.activeTheme(
              cubit.clock(),
              brand: brandOf(context),
              platform: defaultTargetPlatform == TargetPlatform.iOS
                  ? 'ios'
                  : 'android',
            );
      var data = base;
      if (theme != null && s!.packAllowed(theme.id)) {
        final overlay = SeasonalOverlay.resolve(
          theme,
          base,
          brand: brandOf(context),
          lang: Localizations.maybeLocaleOf(context)?.languageCode ?? 'ar',
        );
        data = base.copyWith(extensions: [...base.extensions.values, overlay]);
        final key = '${theme.id}:${base.brightness.name}';
        if (_reported.add(key)) {
          Analytics.track('theme_applied', {
            'theme_id': theme.id,
            'mode': base.brightness.name,
            'fallback_roles': overlay.fallbackRoles,
          });
        }
      }
      return Theme(data: data, child: child);
    },
  );
}

/// The seasonal header slot on Home (every layout): the artwork strip and
/// the greeting line. Draws nothing without an active theme.
final class SeasonalHeaderStrip extends StatelessWidget {
  const SeasonalHeaderStrip({super.key, this.padding = EdgeInsets.zero});

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final o = SeasonalOverlay.of(context);
    if (o == null || (o.artworkUrl == null && o.greeting == null)) {
      return const SizedBox.shrink();
    }
    final lang = Localizations.localeOf(context).languageCode;
    final greeting = o.greeting?.of(lang);
    return Padding(
      padding: padding,
      child: ClipRRect(
        key: const ValueKey('seasonal-strip'),
        borderRadius: Corners.scaled(Radii.card, context.uiScale),
        child: ColoredBox(
          color: o.accentSoft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (o.artworkUrl != null)
                // Decorative: the greeting carries the meaning.
                ExcludeSemantics(
                  child: AspectRatio(
                    aspectRatio: 21 / 5,
                    child: LayoutBuilder(
                      builder: (context, box) => AppMedia(
                        kind: MediaKind.backdrop,
                        url: o.artworkUrl,
                        decodeWidth: box.maxWidth,
                      ),
                    ),
                  ),
                ),
              Container(height: context.rs(3), color: o.accent),
              if (greeting != null)
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.rs(Space.l),
                    vertical: context.rs(Space.m),
                  ),
                  child: Text(
                    greeting,
                    key: const ValueKey('seasonal-greeting'),
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.bodyLarge),
                      fontWeight: FontWeight.w700,
                      color: o.accentText,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The seasonal badge beside the dealer logo. Draws nothing without an
/// active theme with a badge.
final class SeasonalLogoBadge extends StatelessWidget {
  const SeasonalLogoBadge({super.key, this.height = 26});

  final double height;

  @override
  Widget build(BuildContext context) {
    final o = SeasonalOverlay.of(context);
    final url = o?.badgeUrl;
    if (o == null || url == null) return const SizedBox.shrink();
    final lang = Localizations.localeOf(context).languageCode;
    final h = context.rs(height);
    return Padding(
      key: const ValueKey('seasonal-badge'),
      padding: EdgeInsetsDirectional.only(start: context.rs(Space.s)),
      child: SizedBox(
        width: h,
        height: h,
        child: AppMedia(
          kind: MediaKind.payLogo,
          url: url,
          aspectRatio: 1,
          decodeWidth: h,
          semanticLabel: o.badgeAlt?.of(lang),
        ),
      ),
    );
  }
}

/// Dismissed notice ids (per device).
final class _Dismissed {
  static const _key = 'hj_rc_dismissed';
  static final Set<String> _session = {};

  static Future<Set<String>> read() async {
    try {
      final p = await SharedPreferences.getInstance();
      return {...?p.getStringList(_key), ..._session};
    } catch (_) {
      return {..._session};
    }
  }

  static Future<void> add(String id) async {
    _session.add(id);
    try {
      final p = await SharedPreferences.getInstance();
      final all = {...?p.getStringList(_key), id}.toList();
      await p.setStringList(
        _key,
        all.length > 40 ? all.sublist(all.length - 40) : all,
      );
    } catch (_) {}
  }
}

/// The global notice line (scheduled maintenance…): `content.notice`.
final class RemoteNoticeLine extends StatefulWidget {
  const RemoteNoticeLine({super.key, required this.notice});

  final RemoteNotice notice;

  @override
  State<RemoteNoticeLine> createState() => _RemoteNoticeLineState();
}

final class _RemoteNoticeLineState extends State<RemoteNoticeLine> {
  bool? _hidden;

  @override
  void initState() {
    super.initState();
    unawaited(
      _Dismissed.read().then((d) {
        if (mounted) setState(() => _hidden = d.contains(widget.notice.id));
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_hidden != false) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final n = widget.notice;
    final tone = n.warning ? p.warning : p.info;
    final link = n.deepLink;
    final text = Text(
      n.text.of(lang),
      style: TextStyle(
        fontSize: context.rf(TypeScale.body),
        color: scheme.onSurface,
      ),
    );
    return Semantics(
      key: const ValueKey('remote-notice'),
      container: true,
      liveRegion: true,
      label: t.rcNoticeA11y,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Color.alphaBlend(tone.withValues(alpha: .12), scheme.surface),
          borderRadius: Corners.scaled(Radii.tile, context.uiScale),
          border: BorderDirectional(start: BorderSide(color: tone, width: 3)),
        ),
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            context.rs(Space.m),
            context.rs(Space.xs),
            context.rs(Space.xs),
            context.rs(Space.xs),
          ),
          child: Row(
            children: [
              Icon(
                n.warning
                    ? Icons.warning_amber_rounded
                    : Icons.info_outline_rounded,
                size: IconSizes.m,
                color: tone,
              ),
              SizedBox(width: context.rs(Space.s)),
              Expanded(
                child: link == null
                    ? Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: context.rs(Space.s),
                        ),
                        child: text,
                      )
                    : InkWell(
                        onTap: () => context.push(link),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: TapTarget.min,
                          ),
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: text,
                          ),
                        ),
                      ),
              ),
              if (n.dismissible)
                IconButton(
                  tooltip: t.rcNoticeDismiss,
                  constraints: const BoxConstraints(
                    minWidth: TapTarget.min,
                    minHeight: TapTarget.min,
                  ),
                  icon: Icon(
                    Icons.close_rounded,
                    size: IconSizes.m,
                    color: scheme.onSurfaceVariant,
                  ),
                  onPressed: () {
                    unawaited(_Dismissed.add(n.id));
                    setState(() => _hidden = true);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The top of Home / the store: notice, soft update, the seasonal strip
/// (Home) and the popup slot. Draws nothing (a zero-size box) when none of
/// them applies, so the page below is laid out exactly as without it.
final class RemoteScreenTop extends StatelessWidget {
  const RemoteScreenTop({
    super.key,
    required this.screen,
    this.padding = EdgeInsets.zero,
    this.seasonal = true,
    this.carModels = const {},
  });

  /// The garage's model names (popup audience `carModels`).
  final Set<String> carModels;

  /// 'home' | 'store' (§3.4 screens).
  final String screen;
  final EdgeInsetsGeometry padding;

  /// Home shows the seasonal strip here; the store does not.
  final bool seasonal;

  @override
  Widget build(BuildContext context) => RemoteConfigBuilder(
    builder: (context, s) {
      final cubit = RemoteConfigCubit.instance;
      if (s == null || cubit == null) return const SizedBox.shrink();
      final now = cubit.clock();
      final notice = s.config.activeNotice(now);
      final soft = SoftUpdateLine.shows(s.config);
      final strip = seasonal && SeasonalOverlay.of(context) != null;
      final popups = s.config.popups.any((p) => p.screens.contains(screen));
      final pack = screen == 'home'
          ? activeThemePack(s, brand: brandOf(context))
          : null;
      final greet = pack?.greetingSheet != null;
      if (notice == null && !soft && !strip && !popups && !greet) {
        return const SizedBox.shrink();
      }
      final gap = SizedBox(height: context.rs(Space.m));
      final children = <Widget>[
        if (notice != null)
          RemoteNoticeLine(key: ValueKey('n-${notice.id}'), notice: notice),
        if (soft) const SoftUpdateLine(),
        if (strip) const SeasonalHeaderStrip(),
        if (popups) PopupSlot(screen: screen, carModels: carModels),
        if (greet)
          OccasionGreetingSlot(key: ValueKey('greet-${pack!.id}'), pack: pack),
      ];
      return Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0 &&
                  children[i] is! PopupSlot &&
                  children[i] is! OccasionGreetingSlot)
                gap,
              children[i],
            ],
          ],
        ),
      );
    },
  );
}

/// The parsed `content.contact` / `content.legal` values, with the app's
/// own constants as the fallback.
abstract final class RemoteContentValues {
  static RemoteContent get _c =>
      RemoteConfigCubit.instance?.state.config.content ?? const RemoteContent();

  static String hotline(String fallback) => _c.hotline ?? fallback;

  static String whatsapp(String fallback) => _c.whatsapp ?? fallback;

  static String termsUrl(String lang, String fallback) =>
      _c.termsUrl?.of(lang) ?? fallback;

  static String privacyUrl(String lang, String fallback) =>
      _c.privacyUrl?.of(lang) ?? fallback;

  /// Whether [url] is a legal link the app accepts (tests).
  static bool allowedWeb(String url) =>
      allowedUrl(url, RemoteConfigRules.webHosts) != null;
}

/// Home section order and visibility from `home.sections` (§3.5). With no
/// config: the default order, everything visible.
abstract final class RemoteHomeSections {
  static RemoteConfig get _c =>
      RemoteConfigCubit.instance?.state.config ?? RemoteConfig.empty;

  /// The visible ids in display order.
  static List<String> order() => [
    for (final r in _c.orderedHomeSections)
      if (r.visible) r.id,
  ];

  static bool visible(String id) => _c.homeSectionVisible(id);
}

/// Lower-cased model / group names of garage cars, both languages (popup
/// audience).
Set<String> carModelKeys(Iterable<List<String?>> names) => {
  for (final n in names)
    for (final v in n)
      if (v != null && v.trim().isNotEmpty) v.trim().toLowerCase(),
};
