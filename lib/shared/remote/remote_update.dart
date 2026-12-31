import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/design/tokens.dart';
import '../../core/remote_config/remote_config.dart';
import '../../core/remote_config/remote_config_cubit.dart';
import '../../core/remote_config/remote_config_rules.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../widgets/app_states.dart';
import 'remote_slots.dart';

/// Version facts the update rules need, set once at bootstrap.
abstract final class AppVersionInfo {
  /// The store build's `major.minor.patch` (PackageInfo); '' until known —
  /// no update rule applies before it is.
  static String version = '';

  /// The own brand's store URL when the config has none (store links).
  static String? Function()? fallbackStoreUrl;

  /// Opens the store (test seam).
  static Future<bool> Function(Uri uri) launch = (u) =>
      launchUrl(u, mode: LaunchMode.externalApplication);
}

/// Whether [config] forces an update for [version] (§3.2).
bool forceUpdateRequired(RemoteConfig config, String version) {
  final min = config.minVersion;
  return version.isNotEmpty && min != null && compareVersions(version, min) < 0;
}

/// Whether [config] recommends an update for [version] (and it is not forced).
bool softUpdateSuggested(RemoteConfig config, String version) {
  final rec = config.recommendedVersion;
  return version.isNotEmpty &&
      rec != null &&
      compareVersions(version, rec) < 0 &&
      !forceUpdateRequired(config, version);
}

Future<void> _openStore(BuildContext context, RemoteConfig config) async {
  final t = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final url = config.storeUrl ?? AppVersionInfo.fallbackStoreUrl?.call();
  final ok =
      url != null &&
      allowedUrl(url, RemoteConfigRules.storeHosts) != null &&
      await AppVersionInfo.launch(Uri.parse(url));
  if (!ok) {
    messenger?.showSnackBar(SnackBar(content: Text(t.rcStoreOpenFailed)));
  }
}

/// Over every route: the blocking «حدّث التطبيق للمتابعة» page when the
/// running version is under `minVersion`. Otherwise the app as is (same
/// tree shape, so nothing is rebuilt when the rule appears or goes).
final class ForceUpdateGate extends StatelessWidget {
  const ForceUpdateGate({super.key, required this.child});

  final Widget child;

  /// True while the page is up (popups never open then).
  static bool blocking = false;

  @override
  Widget build(BuildContext context) => RemoteConfigBuilder(
    builder: (context, s) {
      final force =
          s != null && forceUpdateRequired(s.config, AppVersionInfo.version);
      blocking = force;
      return Stack(
        fit: StackFit.expand,
        children: [
          // The app stays mounted (state kept) but out of reach.
          Offstage(
            offstage: force,
            child: TickerMode(enabled: !force, child: child),
          ),
          if (force) ForceUpdatePage(config: s.config),
        ],
      );
    },
  );
}

/// The blocking update page (no back, no dismiss).
final class ForceUpdatePage extends StatelessWidget {
  const ForceUpdatePage({super.key, required this.config});

  final RemoteConfig config;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final scheme = Theme.of(context).colorScheme;
    return PopScope(
      canPop: false,
      child: Material(
        key: const ValueKey('force-update'),
        color: Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(context.rs(Space.xxl)),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: ReadableWidth.column,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.system_update_rounded,
                      size: IconSizes.xl,
                      color: scheme.primary,
                    ),
                    SizedBox(height: context.rs(Space.l)),
                    Semantics(
                      header: true,
                      child: Text(
                        t.rcUpdateTitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.display),
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    SizedBox(height: context.rs(Space.s)),
                    Text(
                      config.updateMessage?.of(lang) ?? t.rcUpdateBody,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.body),
                        height: 1.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    SizedBox(height: context.rs(Space.xxl)),
                    FilledButton(
                      key: const ValueKey('force-update-cta'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(
                          ControlHeights.button,
                        ),
                      ),
                      onPressed: () => _openStore(context, config),
                      child: Text(t.rcUpdateNow),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The dismissible «يتوفر إصدار أحدث» line on Home. Hidden for a
/// recommended version once dismissed.
final class SoftUpdateLine extends StatefulWidget {
  const SoftUpdateLine({super.key});

  static const _key = 'hj_rc_soft_dismissed';

  /// Dismissed recommended version (memory mirror of the saved value).
  static String? _dismissed;
  static bool _loaded = false;

  static bool shows(RemoteConfig config) {
    if (!softUpdateSuggested(config, AppVersionInfo.version)) return false;
    return _dismissed != config.recommendedVersion;
  }

  /// Reads the saved dismissal once (bootstrap).
  static Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      _dismissed = (await SharedPreferences.getInstance()).getString(_key);
    } catch (_) {}
  }

  @visibleForTesting
  static void debugReset() {
    _dismissed = null;
    _loaded = false;
  }

  @override
  State<SoftUpdateLine> createState() => _SoftUpdateLineState();
}

final class _SoftUpdateLineState extends State<SoftUpdateLine> {
  @override
  Widget build(BuildContext context) {
    final cubit = RemoteConfigCubit.instance;
    if (cubit == null) return const SizedBox.shrink();
    final config = cubit.state.config;
    if (!SoftUpdateLine.shows(config)) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      key: const ValueKey('soft-update'),
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: Corners.scaled(Radii.tile, context.uiScale),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            context.rs(Space.m),
            context.rs(Space.xs),
            context.rs(Space.xs),
            context.rs(Space.xs),
          ),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(vertical: context.rs(Space.s)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.system_update_rounded,
                      size: IconSizes.m,
                      color: scheme.primary,
                    ),
                    SizedBox(width: context.rs(Space.s)),
                    Flexible(
                      child: Text(
                        t.rcUpdateSoft,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.body),
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(TapTarget.min, TapTarget.min),
                    ),
                    onPressed: () {
                      final v = config.recommendedVersion;
                      SoftUpdateLine._dismissed = v;
                      if (v != null) {
                        unawaited(
                          SharedPreferences.getInstance().then(
                            (p) => p.setString(SoftUpdateLine._key, v),
                          ),
                        );
                      }
                      setState(() {});
                    },
                    child: Text(t.rcUpdateSoftDismiss),
                  ),
                  FilledButton(
                    key: const ValueKey('soft-update-cta'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(TapTarget.min, TapTarget.min),
                    ),
                    onPressed: () => _openStore(context, config),
                    child: Text(t.rcUpdateSoftAction),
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

/// A feature the control panel switched off (§3.1 kill switch): a calm
/// page with the way home.
final class FeatureUnavailableScreen extends StatelessWidget {
  const FeatureUnavailableScreen({super.key});

  static const path = '/unavailable';

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(context.rs(Space.xl)),
          child: AppEmptyState(
            key: const ValueKey('feature-unavailable'),
            icon: Icons.pause_circle_outline_rounded,
            title: t.rcUnavailableTitle,
            message: t.rcUnavailableBody,
            actionLabel: t.rcUnavailableHome,
            onAction: () => context.go('/home'),
          ),
        ),
      ),
    );
  }
}

/// The «معاينة» badge over every screen while a staff preview token is set.
final class PreviewBadgeOverlay extends StatelessWidget {
  const PreviewBadgeOverlay({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => RemoteConfigBuilder(
    builder: (context, s) {
      final on = s?.previewMode ?? false;
      return Stack(
        fit: StackFit.expand,
        children: [
          child,
          if (on)
            // Centred just under the header row (logos at the start,
            // actions at the end): clear of both, never blocking a tap.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: IgnorePointer(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: EdgeInsets.only(
                        top: context.rs(ControlHeights.listRow - Space.xs),
                      ),
                      child: const PreviewBadge(),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

final class PreviewBadge extends StatelessWidget {
  const PreviewBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      key: const ValueKey('preview-badge'),
      label: t.rcPreviewBadgeA11y,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.inverseSurface,
          borderRadius: Corners.pill,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: context.rs(Space.s),
            vertical: context.rs(Space.xxs),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.visibility_outlined,
                size: IconSizes.s,
                color: scheme.onInverseSurface,
              ),
              SizedBox(width: context.rs(Space.xs)),
              Text(
                t.rcPreviewBadge,
                style: TextStyle(
                  fontSize: TypeScale.small,
                  fontWeight: FontWeight.w700,
                  color: scheme.onInverseSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// `/staff-preview?token=…` (REMOTE_CONFIG_SPEC §8.7): a staff device
/// starts preview mode. The token never leaves the device except as the
/// config request's `preview` parameter.
abstract final class StaffPreviewLink {
  static const path = '/staff-preview';

  static void open(BuildContext context, String? token) {
    final cubit = RemoteConfigCubit.instance;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final t = Localizations.of<AppLocalizations>(context, AppLocalizations);
    void say(String Function(AppLocalizations t) text) {
      if (t == null || messenger == null) return;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => messenger.showSnackBar(SnackBar(content: Text(text(t)))),
      );
    }

    if (cubit == null || !StaffPreviewStore.valid(token)) {
      say((t) => t.rcPreviewInvalid);
      return;
    }
    unawaited(
      cubit.enterPreview(token!).then(
        (ok) => say((t) => ok ? t.rcPreviewStarted : t.rcPreviewInvalid),
      ),
    );
  }
}
