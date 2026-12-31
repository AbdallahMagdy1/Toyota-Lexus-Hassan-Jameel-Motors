import 'package:flutter/material.dart';

import '../../core/format/app_dates.dart';
import '../../core/network/connectivity_status.dart';
import '../../core/network/data_freshness.dart';
import '../../core/theme/theme_factory.dart' show kAppFontFamily;
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../core/design/tokens.dart';

/// State_Error board: the ink strip «لا يوجد اتصال بالإنترنت» with a
/// «أعد المحاولة» link, shown at the top of a page while the API is
/// unreachable.
final class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, this.onRetry, this.updatedAt});

  /// Defaults to [ConnectivityStatus.retry].
  final VoidCallback? onRetry;

  /// When what is on screen was last fetched (a cached copy): «آخر تحديث
  /// 10:42» under the strip's line (r31 #29). Null = nothing cached.
  final DateTime? updatedAt;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    // Inverse strip: ink background, page-colour text (both themes).
    final fg = Theme.of(context).scaffoldBackgroundColor;
    // r31 #40: at large text the retry drops under the line instead of
    // squeezing it to a word per row.
    final big = MediaQuery.textScalerOf(context).scale(10) > 13;
    final retry = TextButton(
      style: TextButton.styleFrom(
        foregroundColor: fg,
        minimumSize: const Size(44, 44),
        padding: EdgeInsets.symmetric(horizontal: context.rs(8)),
        textStyle: TextStyle(
          fontFamily: kAppFontFamily,
          fontSize: context.rf(TypeScale.body),
          fontWeight: FontWeight.w700,
        ),
      ),
      onPressed: onRetry ?? ConnectivityStatus.instance.retry,
      child: Text(t.offlineRetryShort),
    );
    final lineRow = Row(
      children: [
        Icon(Icons.wifi_off_rounded, size: IconSizes.m, color: fg),
        SizedBox(width: context.rs(12)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                t.offlineBanner,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.label),
                  height: 1.5,
                  color: fg,
                ),
              ),
              if (updatedAt != null)
                Text(
                  t.offlineUpdatedAt(
                    lastUpdatedLabel(
                      updatedAt!,
                      Localizations.localeOf(context).languageCode,
                    ),
                  ),
                  key: const ValueKey('offline-updated-at'),
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.caption),
                    height: 1.4,
                    color: fg.withValues(alpha: 0.8),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        // State_Error board: 10 px above and below the 44 px link.
        padding: EdgeInsetsDirectional.fromSTEB(
          context.rs(14),
          context.rs(10),
          context.rs(6),
          context.rs(10),
        ),
        decoration: BoxDecoration(
          color: scheme.onSurface,
          borderRadius: Corners.media,
        ),
        child: big
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  lineRow,
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: retry,
                  ),
                ],
              )
            : Row(
                children: [
                  Expanded(child: lineRow),
                  retry,
                ],
              ),
      ),
    );
  }
}

/// State_Error board body: wifi-off disc, «تعذّر تحميل …» headline, the
/// reassurance line, a full-width «إعادة المحاولة» and a «تواصل معنا» link.
final class OfflineErrorState extends StatelessWidget {
  const OfflineErrorState({
    super.key,
    required this.title,
    this.onRetry,
    this.onContact,
  });

  final String title;

  /// Defaults to [ConnectivityStatus.retry].
  final VoidCallback? onRetry;
  final VoidCallback? onContact;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      child: Padding(
        padding: EdgeInsets.fromLTRB(8, context.rs(8), 8, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: context.rs(76),
                height: context.rs(76),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.surfaceContainerHighest,
                ),
                child: Icon(
                  Icons.wifi_off_rounded,
                  size: context.rs(34),
                  color: scheme.onSurface,
                ),
              ),
            ),
            SizedBox(height: context.rs(16)),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: context.rf(TypeScale.title),
                height: 1.45,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: context.rs(10)),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: Text(
                  t.offlineBody,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.label),
                    height: 1.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            SizedBox(height: context.rs(18)),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: Size.fromHeight(context.rs(52)),
                shape: RoundedRectangleBorder(borderRadius: Corners.control),
                textStyle: TextStyle(
                  fontFamily: kAppFontFamily,
                  fontSize: context.rf(TypeScale.title),
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: onRetry ?? ConnectivityStatus.instance.retry,
              child: Text(t.stateRetry),
            ),
            if (onContact != null) ...[
              SizedBox(height: context.rs(10)),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: scheme.onSurface,
                  minimumSize: Size.fromHeight(context.rs(52)),
                  textStyle: TextStyle(
                    fontFamily: kAppFontFamily,
                    fontSize: context.rf(TypeScale.title),
                    fontWeight: FontWeight.w400,
                  ),
                ),
                onPressed: onContact,
                child: Text(t.stContactUs),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A page's load error that turns into the State_Error offline page
/// (banner + «تعذّر تحميل …» + retry + contact) while the API is
/// unreachable, and stays the generic [AppErrorState] otherwise.
final class OfflineAwareError extends StatelessWidget {
  const OfflineAwareError({
    super.key,
    required this.offlineTitle,
    required this.onRetry,
    required this.fallback,
    this.onContact,
  });

  /// e.g. «تعذّر تحميل الرئيسية».
  final String offlineTitle;

  /// Reloads the page; [ConnectivityStatus.retry] runs first.
  final VoidCallback onRetry;

  /// Shown when the failure is not a connection problem.
  final Widget fallback;
  final VoidCallback? onContact;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ConnectivityStatus.instance.offline,
      builder: (context, offline, _) {
        if (!offline) return fallback;
        void retry() {
          ConnectivityStatus.instance.retry();
          onRetry();
        }

        return ListView(
          padding: EdgeInsets.fromLTRB(
            context.rs(16),
            0,
            context.rs(16),
            MediaQuery.paddingOf(context).bottom + context.rs(24),
          ),
          children: [
            OfflineBanner(onRetry: retry),
            SizedBox(height: context.rs(78)),
            OfflineErrorState(
              title: offlineTitle,
              onRetry: retry,
              onContact: onContact,
            ),
          ],
        );
      },
    );
  }
}

/// «10:42 ص» today, «30 أكتوبر 10:42 ص» on an earlier day (the cached
/// copy's age at a glance).
String lastUpdatedLabel(DateTime at, String lang, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final sameDay = at.year == n.year && at.month == n.month && at.day == n.day;
  final clock = formatClock(at, lang);
  return sameDay
      ? clock
      : '${formatDate(at, DatePatterns.dayMonth, lang)} $clock';
}

/// The offline strip for a main tab (Home, Store, Orders, Account — r31
/// #29): nothing while online; offline → «لا يوجد اتصال بالإنترنت» +
/// «آخر تحديث …» when the tab paints a cached copy of [scope]. Tabs whose
/// data is never cached (Orders, Account) pass no scope, so they never
/// claim a time.
final class OfflineStaleBanner extends StatelessWidget {
  const OfflineStaleBanner({
    super.key,
    this.scope,
    this.padding = EdgeInsets.zero,
    this.onRetry,
  });

  final String? scope;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ConnectivityStatus.instance.offline,
      builder: (context, offline, _) {
        if (!offline) return const SizedBox.shrink();
        Widget banner(DateTime? at) => Padding(
          key: const ValueKey('offline-stale-banner'),
          padding: padding,
          child: OfflineBanner(onRetry: onRetry, updatedAt: at),
        );
        final s = scope;
        if (s == null) return banner(null);
        return ValueListenableBuilder<DateTime?>(
          valueListenable: DataFreshness.instance.of(s),
          builder: (context, at, _) => banner(at),
        );
      },
    );
  }
}

/// [child] (a tab page that pads itself under the status bar) with the
/// [OfflineStaleBanner] above it while offline: the banner takes the
/// status-bar inset, the page below loses its top inset so nothing is
/// padded twice. Online → [child] untouched.
final class OfflineStaleTop extends StatelessWidget {
  const OfflineStaleTop({
    super.key,
    required this.child,
    this.scope,
    this.onRetry,
    this.enabled = true,
  });

  final Widget child;
  final String? scope;
  final VoidCallback? onRetry;

  /// False → [child] alone (e.g. the error page already says offline).
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    return ValueListenableBuilder<bool>(
      valueListenable: ConnectivityStatus.instance.offline,
      child: child,
      builder: (context, offline, page) {
        final top = MediaQuery.paddingOf(context).top;
        // Always a Column with a keyed page slot, so the page keeps its
        // element (scroll, state) when the banner comes and goes.
        return Column(
          children: [
            if (offline)
              OfflineStaleBanner(
                scope: scope,
                onRetry: onRetry,
                padding: EdgeInsets.fromLTRB(
                  context.rs(Space.l),
                  top + context.rs(Space.s),
                  context.rs(Space.l),
                  context.rs(Space.s),
                ),
              ),
            Expanded(
              key: const ValueKey('offline-top-page'),
              child: MediaQuery.removePadding(
                context: context,
                removeTop: offline,
                child: page!,
              ),
            ),
          ],
        );
      },
    );
  }
}
