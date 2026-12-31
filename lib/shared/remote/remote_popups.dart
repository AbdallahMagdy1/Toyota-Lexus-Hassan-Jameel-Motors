import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/analytics/analytics.dart';
import '../../core/design/tokens.dart';
import '../../core/remote_config/popup_rules.dart';
import '../../core/remote_config/remote_config.dart';
import '../../core/remote_config/remote_config_cubit.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../navigation/tab_nav.dart';
import '../widgets/app_media.dart';
import 'remote_update.dart';
import 'sensitive_flow.dart';

/// The one place remote popups are shown (docs/REMOTE_CONFIG_SPEC.md §3.4):
/// a queue by priority, at most `maxPerSession` modals / sheets per app
/// session, frequency caps on the device, audience from data the app
/// already has, CTA links from the route allow-list only — and never over a
/// payment / checkout page, the OTP code, the purchase wizard, an open
/// sheet or a page pushed over the tab.
final class PopupPresenter {
  PopupPresenter._();

  static final PopupPresenter instance = PopupPresenter._();

  /// The person, from data the app already holds (wired in DI).
  static PopupAudienceContext Function()? audience;

  PopupFrequencyStore? _store;
  int _shownThisSession = 0;
  bool _showing = false;

  /// Banners closed this launch.
  final Set<String> _closedBanners = {};

  /// The garage models last seen on Home (the store slot reuses them).
  Set<String> lastCarModels = const {};

  /// Routes that never get a popup, even when a slot is under them.
  static const blockedRoutes = {
    '/parts/cart',
    '/parts/checkout',
    '/cart',
    '/pay-methods',
    '/sign-in',
    '/sign-up',
    '/forgot-password',
    '/onboarding',
    '/welcome',
  };

  /// The tab route each popup screen lives on.
  static const screenRoutes = {'home': '/home', 'store': '/store'};

  Future<PopupFrequencyStore> _frequency() async =>
      _store ??= PopupFrequencyStore(await SharedPreferences.getInstance());

  @visibleForTesting
  void debugReset({PopupFrequencyStore? store}) {
    _store = store;
    _shownThisSession = 0;
    _showing = false;
    _closedBanners.clear();
    lastCarModels = const {};
  }

  /// Why a modal / sheet may not open over [context] right now (null = it
  /// may). Checked again right before showing.
  String? blockedReason(BuildContext context, String screen) {
    if (SensitiveFlow.active) return 'sensitive';
    if (TabNav.modalsOpen.value > 0) return 'modal';
    if (ForceUpdateGate.blocking) return 'update';
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return 'covered';
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      final onScreen = TabNav.onScreen(router);
      if (onScreen == null) return 'no-route';
      final path = Uri.tryParse(onScreen)?.path ?? onScreen;
      if (blockedRoutes.contains(path)) return 'blocked-route';
      if (path != screenRoutes[screen]) return 'other-screen';
    }
    return null;
  }

  PopupAudienceContext _audience(Set<String> models) {
    final base = audience?.call();
    return PopupAudienceContext(
      signedIn: base?.signedIn ?? false,
      carModels: models.isNotEmpty
          ? models
          : (base?.carModels ?? lastCarModels),
      cityId: base?.cityId,
      brand: base?.brand ?? 'toyota',
      platform: base?.platform ?? 'android',
      appVersion: base?.appVersion ?? '0.0.0',
    );
  }

  /// The ordered candidates for [screen] now.
  Future<List<RemotePopup>> candidates(
    String screen,
    Set<String> models,
  ) async {
    final cubit = RemoteConfigCubit.instance;
    if (cubit == null) return const [];
    return popupCandidates(
      cubit.state.config,
      now: cubit.clock(),
      screen: screen,
      audience: _audience(models),
      store: await _frequency(),
    );
  }

  /// The banner to draw inline on [screen], or null.
  Future<RemotePopup?> banner(String screen, Set<String> models) async {
    for (final p in await candidates(screen, models)) {
      if (p.type == PopupType.banner && !_closedBanners.contains(p.id)) {
        return p;
      }
    }
    return null;
  }

  /// Opens the top modal / sheet candidate for [screen] when allowed.
  Future<void> maybeShow(
    BuildContext context,
    String screen,
    Set<String> models,
  ) async {
    final cubit = RemoteConfigCubit.instance;
    if (cubit == null || _showing) return;
    if (_shownThisSession >= cubit.state.config.maxPopupsPerSession) return;
    final list = await candidates(screen, models);
    final next = list.where((p) => p.type != PopupType.banner).firstOrNull;
    if (next == null || !context.mounted) return;
    if (blockedReason(context, screen) != null) return;

    _showing = true;
    _shownThisSession++;
    final store = await _frequency();
    final now = cubit.clock();
    await store.recordShown(next, now);
    _track('popup_shown', next, screen);
    if (!context.mounted) {
      _showing = false;
      return;
    }
    final router = GoRouter.maybeOf(context);
    final String? result;
    if (next.type == PopupType.bottomSheet) {
      result = await showModalBottomSheet<String>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => PopupCard(popup: next, sheet: true),
      );
    } else {
      result = await showDialog<String>(
        context: context,
        useRootNavigator: true,
        builder: (_) => Dialog(
          insetPadding: EdgeInsets.all(context.rs(Space.xxl)),
          clipBehavior: Clip.antiAlias,
          child: PopupCard(popup: next),
        ),
      );
    }
    _showing = false;
    _finish(next, screen, result, router);
  }

  void _finish(RemotePopup p, String screen, String? result, GoRouter? router) {
    final link = p.ctaLink;
    if (result == 'cta' && link != null) {
      _track(
        'popup_clicked',
        p,
        screen,
        route: Uri.tryParse(link)?.path ?? link,
      );
      router?.push(link);
    } else {
      _track('popup_dismissed', p, screen);
    }
  }

  Future<void> bannerShown(RemotePopup p, String screen) async {
    final cubit = RemoteConfigCubit.instance;
    if (cubit == null) return;
    final store = await _frequency();
    // Once per launch per banner (the slot can rebuild).
    if (store.shownThisLaunch.contains(p.id)) return;
    await store.recordShown(p, cubit.clock());
    _track('popup_shown', p, screen);
  }

  void bannerClosed(
    RemotePopup p,
    String screen, {
    GoRouter? router,
    bool cta = false,
  }) {
    _closedBanners.add(p.id);
    _finish(p, screen, cta ? 'cta' : null, router);
  }

  void _track(String event, RemotePopup p, String screen, {String? route}) =>
      Analytics.track(event, {
        'popup_id': p.id,
        'type': switch (p.type) {
          PopupType.modal => 'modal',
          PopupType.bottomSheet => 'bottom_sheet',
          PopupType.banner => 'banner',
        },
        'screen': screen,
        'route': ?route,
      });
}

/// Placed on Home and the store: draws a banner popup inline, and
/// asks [PopupPresenter] to open a modal / sheet once the screen has been
/// on screen for a moment. Zero size when there is nothing to draw.
final class PopupSlot extends StatefulWidget {
  const PopupSlot({super.key, required this.screen, this.carModels = const {}});

  final String screen;
  final Set<String> carModels;

  /// How long the screen must be shown before a modal / sheet may open.
  static Duration settle = const Duration(milliseconds: 1200);

  @override
  State<PopupSlot> createState() => _PopupSlotState();
}

final class _PopupSlotState extends State<PopupSlot> {
  Timer? _timer;
  RemotePopup? _banner;

  @override
  void initState() {
    super.initState();
    if (widget.carModels.isNotEmpty) {
      PopupPresenter.instance.lastCarModels = widget.carModels;
    }
    _timer = Timer(PopupSlot.settle, _check);
    unawaited(_loadBanner());
  }

  @override
  void didUpdateWidget(PopupSlot old) {
    super.didUpdateWidget(old);
    if (widget.carModels.isNotEmpty) {
      PopupPresenter.instance.lastCarModels = widget.carModels;
    }
  }

  Future<void> _loadBanner() async {
    final b = await PopupPresenter.instance.banner(
      widget.screen,
      widget.carModels,
    );
    if (!mounted) return;
    setState(() => _banner = b);
    if (b != null) {
      unawaited(PopupPresenter.instance.bannerShown(b, widget.screen));
    }
  }

  void _check() {
    if (!mounted) return;
    unawaited(
      PopupPresenter.instance.maybeShow(
        context,
        widget.screen,
        widget.carModels,
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = _banner;
    if (b == null) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(top: context.rs(Space.m)),
      child: PopupCard(
        popup: b,
        banner: true,
        onClose: (cta) {
          PopupPresenter.instance.bannerClosed(
            b,
            widget.screen,
            router: GoRouter.maybeOf(context),
            cta: cta,
          );
          setState(() => _banner = null);
        },
      ),
    );
  }
}

/// The popup's content (modal, bottom sheet or inline banner): image,
/// title, body, CTA and close. Plain text only; grows with the system text
/// size (the content scrolls, nothing is cut).
final class PopupCard extends StatelessWidget {
  const PopupCard({
    super.key,
    required this.popup,
    this.sheet = false,
    this.banner = false,
    this.onClose,
  });

  final RemotePopup popup;
  final bool sheet;
  final bool banner;

  /// Banner only: closed (false) or its CTA tapped (true).
  final ValueChanged<bool>? onClose;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final p = popup;
    final media = MediaQuery.sizeOf(context);

    void close(bool cta) {
      if (banner) {
        onClose?.call(cta);
      } else {
        Navigator.of(context).pop(cta ? 'cta' : null);
      }
    }

    final closeLabel = p.dismissLabel?.of(lang) ?? t.rcPopupClose;
    final closeButton = IconButton(
      key: const ValueKey('popup-close'),
      tooltip: t.rcPopupClose,
      constraints: const BoxConstraints(
        minWidth: TapTarget.min,
        minHeight: TapTarget.min,
      ),
      icon: Icon(
        Icons.close_rounded,
        size: IconSizes.l,
        color: scheme.onSurfaceVariant,
      ),
      onPressed: () => close(false),
    );
    final body = p.body?.of(lang);
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (p.imageUrl != null && !banner)
          ExcludeSemantics(
            child: AppMedia(
              kind: MediaKind.contentCover,
              url: p.imageUrl,
              framed: true,
              decodeWidth: media.width,
            ),
          ),
        if (p.imageUrl != null && !banner)
          SizedBox(height: context.rs(Space.l)),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: context.rs(Space.s)),
                child: Semantics(
                  header: true,
                  child: Text(
                    p.title.of(lang),
                    key: const ValueKey('popup-title'),
                    style: TextStyle(
                      fontSize: context.rf(
                        banner ? TypeScale.subtitle : TypeScale.headline,
                      ),
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ),
            ),
            closeButton,
          ],
        ),
        if (body != null) ...[
          SizedBox(height: context.rs(Space.s)),
          Text(
            body,
            style: TextStyle(
              fontSize: context.rf(TypeScale.body),
              height: 1.5,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
        SizedBox(height: context.rs(Space.l)),
        if (p.ctaLabel != null)
          FilledButton(
            key: const ValueKey('popup-cta'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(TapTarget.min),
            ),
            onPressed: () => close(true),
            child: Text(p.ctaLabel!.of(lang), textAlign: TextAlign.center),
          ),
        if (!banner || p.dismissLabel != null)
          TextButton(
            key: const ValueKey('popup-dismiss'),
            style: TextButton.styleFrom(
              minimumSize: const Size.fromHeight(TapTarget.min),
            ),
            onPressed: () => close(false),
            child: Text(closeLabel, textAlign: TextAlign.center),
          ),
      ],
    );
    final padded = Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        context.rs(Space.l),
        context.rs(sheet ? 0 : Space.l),
        context.rs(Space.xs),
        context.rs(Space.l),
      ),
      child: content,
    );
    if (banner) {
      return Semantics(
        key: ValueKey('popup-banner-${p.id}'),
        container: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: Corners.scaled(Radii.card, context.uiScale),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: padded,
        ),
      );
    }
    // Modal / sheet: never taller than 85 % of the window; the content
    // scrolls at large text sizes.
    return ConstrainedBox(
      key: ValueKey('popup-${p.id}'),
      constraints: BoxConstraints(
        maxHeight: media.height * .85,
        maxWidth: ReadableWidth.form,
      ),
      child: SingleChildScrollView(child: padded),
    );
  }
}
