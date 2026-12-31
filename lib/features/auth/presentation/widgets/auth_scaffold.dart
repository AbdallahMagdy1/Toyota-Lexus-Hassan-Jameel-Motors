import '../../../../core/theme/app_palette.dart' show MediaInk;
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import '../../../../shared/layout/text_lines.dart' show noOrphan;
import '../../../../shared/widgets/sedan_illustration.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/di/injector.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/brand_logo.dart';
import '../../../../shared/widgets/back_header.dart' show BackDisc, duoTopGap;
import '../../../../core/theme/brand_states.dart';
import '../../../../core/utils/media_url.dart';
import '../../../../core/utils/responsive.dart';
import '../../../onboarding/data/onboarding_repository.dart';
import '../../../onboarding/domain/onboarding_slide.dart';
import '../../../settings/bloc/theme_cubit.dart';
import '../../../../shared/layout/fold_layout.dart' show wideLayoutAt;
import '../../../../shared/widgets/side_safe_area.dart' show SideStripTint;
import '../../../../core/design/tokens.dart';

/// Dashboard-controlled auth banner (placement = 'auth'): image OR video.
final class AuthBannerState extends Equatable {
  const AuthBannerState({this.slide, this.videoReady = false});

  final OnboardingSlide? slide;
  final bool videoReady;

  @override
  List<Object?> get props => [slide, videoReady];
}

final class AuthBannerCubit extends Cubit<AuthBannerState> {
  AuthBannerCubit(
    this._repo, {
    required String brandKey,
    String placement = 'auth',
  }) : super(const AuthBannerState()) {
    _load(brandKey, placement);
  }

  final OnboardingRepository _repo;
  VideoPlayerController? video;

  Future<void> _load(String brandKey, String placement) async {
    // Per-screen background (sign_in / sign_up), 'auth' as the fallback.
    var slides = await _repo.fetch(brandKey, placement: placement);
    if (slides.isEmpty && placement != 'auth') {
      slides = await _repo.fetch(brandKey, placement: 'auth');
    }
    if (isClosed) return;
    final slide = slides.isEmpty ? null : slides.first;
    emit(AuthBannerState(slide: slide));

    // Video banners play muted + looped, like the website's hero videos.
    final url = cleanMediaUrl(slide?.mediaUrl);
    if (slide?.mediaType == 'video' && url != null) {
      try {
        video = VideoPlayerController.networkUrl(Uri.parse(url));
        await video!.initialize();
        if (isClosed) return;
        await video!.setLooping(true);
        await video!.setVolume(0);
        await video!.play();
        emit(AuthBannerState(slide: slide, videoReady: true));
      } catch (_) {
        // Fall back to the gradient banner.
      }
    }
  }

  @override
  Future<void> close() {
    video?.dispose();
    return super.close();
  }
}

/// The reference auth layout: media banner on top with the centered
/// underlined title, then a surface panel whose top edge sweeps up in a
/// wave — the form renders inside the panel.
final class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.child,
    this.placement = 'auth',
    this.onBack,
    this.subtitle,
    this.footer,
    this.barTitle,
    this.showLogo = true,
    this.compactSubtitle = false,
    this.header,
    this.formPage = false,
  });

  final String title;
  final Widget child;

  /// Mockup SignUp / ForgotPassword: the grey app background with white
  /// controls, and [footer] in a white sticky bar (hairline on top) that
  /// runs to the bottom edge. Phone layout only.
  final bool formPage;

  /// Mockup top bar title, centred between the back button and a 44px
  /// spacer (e.g. «حساب جديد», «استعادة الدخول»).
  final String? barTitle;

  /// The brand wordmark above the title (SignIn only on the boards).
  final bool showLogo;

  /// Optional block above the title (e.g. a step bar).
  final Widget? header;

  /// 13px helper line (SignUp / Forgot) instead of the 15px body line.
  final bool compactSubtitle;

  /// Optional muted line under the title (mockup: SignIn / Otp boards).
  final String? subtitle;

  /// Optional block pinned to the bottom of the page when there is room
  /// (mockup: "No account? / Create account / Browse as guest"). It scrolls
  /// with the form when the keyboard or large text leaves no spare height.
  final Widget? footer;

  /// Dashboard placement controlling this screen's background.
  final String placement;

  /// When set, a frosted circular back button floats at the top start.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final brandKey = context.read<ThemeCubit>().state.brandKey;
    return BlocProvider(
      create: (_) =>
          AuthBannerCubit(sl(), brandKey: brandKey, placement: placement),
      child: _AuthScaffoldView(
        title: title,
        subtitle: subtitle,
        footer: footer,
        onBack: onBack,
        barTitle: barTitle,
        showLogo: showLogo,
        compactSubtitle: compactSubtitle,
        header: header,
        formPage: formPage,
        child: child,
      ),
    );
  }
}

final class _AuthScaffoldView extends StatelessWidget {
  const _AuthScaffoldView({
    required this.title,
    required this.child,
    this.subtitle,
    this.footer,
    this.onBack,
    this.barTitle,
    this.showLogo = true,
    this.compactSubtitle = false,
    this.header,
    this.formPage = false,
  });

  final bool formPage;
  final String? barTitle;
  final Widget? header;
  final bool showLogo;
  final bool compactSubtitle;
  final String title;
  final String? subtitle;
  final Widget? footer;
  final Widget child;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    // Mockup: a light page — round back button, the brand logo, a big
    // title + muted subtitle, the form, and the secondary actions pinned
    // to the bottom; no photo, no dark overlay. On wide windows the column
    // keeps a readable 460px width, centered.
    final scheme = Theme.of(context).colorScheme;
    // The footer leaves the page while the keyboard is up so the form keeps
    // the room it needs (no intrinsic-height layout: the OTP / slide
    // widgets inside the form cannot report intrinsics).
    // The keyboard inset a resizing Scaffold above this page consumes is not
    // visible here (and on the iPhone Duo cover the system reports none at
    // all): the page can only trust the room its parent really gives it.
    // [tight] (decided below from the constraints) marks a short page.
    final keyboardUp = MediaQuery.viewInsetsOf(context).bottom > 0;
    // [formPage]: the page bleeds to the bottom edge, so the bottom inset
    // (home indicator) is paid by the sticky bar or the scroll padding.
    final bottomInset = formPage ? MediaQuery.paddingOf(context).bottom : 0.0;
    // Mockup: SignUp / Forgot use the 16px page gutter, SignIn / Otp 24.
    final pad = context.rs(compactSubtitle ? 16 : 24);
    // Mockup auth boards: 44px top bar (back · centred title · spacer),
    // 12px gap, optional 22px wordmark, 22px bold title, a muted line.
    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Duo: the back button clears the camera / rounded corner.
        SizedBox(height: duoTopGap(context)),
        SizedBox(
          height: 44,
          child: Row(
            children: [
              if (onBack != null)
                // Mockup auth boards: the white shadowed `.iconbtn` disc.
                Semantics(
                  button: true,
                  label: MaterialLocalizations.of(context).backButtonTooltip,
                  excludeSemantics: true,
                  child: BackDisc(onTap: onBack!),
                )
              else
                const SizedBox(width: 44),
              Expanded(
                child: Text(
                  barTitle ?? '',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: TypeScale.title,
                    height: 1.45,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 44),
            ],
          ),
        ),
        SizedBox(height: context.rs(12)),
      ],
    );
    final brandKey = context.select((ThemeCubit c) => c.state.brandKey);
    Widget buildBody(bool tight) => Padding(
      padding: EdgeInsets.symmetric(horizontal: pad - context.rs(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?header,
          if (showLogo && !tight) ...[
            Align(
              alignment: AlignmentDirectional.centerStart,
              // Mockup L_SignIn: the Lexus roundel (not the wordmark).
              child: brandKey == 'lexus'
                  ? Image.asset(
                      'assets/logos/lexus-ico.png',
                      height: context.rs(22),
                      color: BrandStates.markTint(
                        'lexus',
                        onDark: Theme.of(context).brightness == Brightness.dark,
                      ),
                    )
                  : BrandLogo(height: context.rs(22)),
            ),
            SizedBox(height: context.rs(20)),
          ],
          Text(
            title,
            style: TextStyle(
              fontSize: context.rf(TypeScale.display),
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
          if (subtitle != null && !tight) ...[
            SizedBox(height: context.rs(compactSubtitle ? 16 : 6)),
            Text(
              subtitle!,
              style: TextStyle(
                fontSize: context.rf(compactSubtitle ? 13 : 15),
                height: compactSubtitle ? 1.5 : 1.65,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          SizedBox(
            height: context.rs(tight ? 12 : (compactSubtitle ? 16 : 24)),
          ),
          child,
        ],
      ),
    );
    Widget buildColumn(bool tight) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsetsDirectional.fromSTEB(
                  context.rs(8),
                  context.rs(8),
                  context.rs(8),
                  context.rs(16) +
                      (footer != null && (formPage || !keyboardUp)
                          ? 0
                          : bottomInset),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    form,
                    buildBody(tight),
                    if (footer != null &&
                        !formPage &&
                        tight &&
                        !keyboardUp) ...[
                      SizedBox(height: context.rs(16)),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: pad - context.rs(8),
                        ),
                        child: footer,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            // Mockup SignUp / Forgot: a white sticky bar (hairline on top,
            // 12 above the CTA, the 34px home-indicator band below it).
            if (formPage && footer != null)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.surface,
                  border: Border(top: BorderSide(color: scheme.outlineVariant)),
                ),
                child: Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    pad,
                    tight ? 8 : 12,
                    pad,
                    keyboardUp || tight
                        ? 12
                        : (bottomInset > 34 ? bottomInset : 34),
                  ),
                  child: footer,
                ),
              )
            else if (footer != null && !keyboardUp && !tight)
              Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  pad,
                  0,
                  pad,
                  context.rs(30),
                ),
                child: footer,
              ),
          ],
        ),
      ),
    );
    final pageColor = formPage
        ? Theme.of(context).scaffoldBackgroundColor
        : scheme.surface;
    // On the iPhone Duo the system column beside the page would stay the app
    // background grey next to a white form page (and under the keyboard's
    // edge): paint it the page's own colour so the screen reads as one.
    return SideStripTint(
      color: pageColor,
      child: ColoredBox(
        color: pageColor,
        child: SafeArea(
          // [formPage] pays the bottom inset itself (see [bottomInset]).
          bottom: !formPage,
          // Mockup iPad_ / Fold_ auth boards: the brand panel beside the form
          // (520px on iPad, half the window on an open foldable).
          child: LayoutBuilder(
            builder: (context, box) {
              if (!wideLayoutAt(context, box.maxWidth)) {
                return buildColumn(box.maxHeight < 620);
              }
              final panel = box.maxWidth >= 1000 ? 520.0 : box.maxWidth / 2;
              // Mockup iPad_/Fold_ auth: the form centred in its pane, 56px
              // sides, a 28px title, no wordmark (the panel carries it).
              // The back button has its own row above the form, so a long
              // headline (sign-up) never runs under it on short / medium
              // windows (phone landscape, Duo inner, a half fold, Fold).
              final wideForm = Column(
                children: [
                  if (onBack != null)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        top: 12,
                        start: 16,
                      ),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Semantics(
                          button: true,
                          label: MaterialLocalizations.of(
                            context,
                          ).backButtonTooltip,
                          excludeSemantics: true,
                          child: BackDisc(onTap: onBack!),
                        ),
                      ),
                    ),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                          horizontal: box.maxWidth >= 1000 ? 56 : 20,
                          vertical: 24,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ?header,
                            Text(
                              title,
                              style: const TextStyle(
                                fontSize: TypeScale.hero,
                                height: 1.35,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (subtitle != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                subtitle!,
                                style: TextStyle(
                                  fontSize: TypeScale.bodyLarge,
                                  height: 1.65,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                            const SizedBox(height: 20),
                            child,
                            if (footer != null) ...[
                              const SizedBox(height: 16),
                              footer!,
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
              // The page sits as a 32-radius card inset 16 on the app
              // background (mockup iPad_ auth boards).
              final fold = box.maxWidth < 1000;
              // Fold_ boards: the page grey (#F4F5F7) behind both halves.
              return ColoredBox(
                color: Theme.of(context).scaffoldBackgroundColor,
                child: Padding(
                  // Fold_ boards: two plain halves, no inset card.
                  padding: EdgeInsets.all(
                    fold ? 0 : 16,
                  ).copyWith(bottom: (fold ? 0 : 16) + bottomInset),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(fold ? 0 : 32),
                    child: ColoredBox(
                      color: fold
                          ? Theme.of(context).scaffoldBackgroundColor
                          : scheme.surface,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Board: the 520px column holds the panel with a 16px
                          // start/top/bottom gutter and none toward the form.
                          SizedBox(
                            width: panel,
                            child: Padding(
                              padding: fold
                                  // Fold_ boards: the dark panel inset ~20
                                  // from the top, the hinge and the screen
                                  // edge (40 at the foot).
                                  ? const EdgeInsetsDirectional.fromSTEB(
                                      20,
                                      20,
                                      20,
                                      40,
                                    )
                                  : const EdgeInsetsDirectional.fromSTEB(
                                      16,
                                      16,
                                      0,
                                      16,
                                    ),
                              child: const AuthBrandPanel(),
                            ),
                          ),
                          Expanded(child: wideForm),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Mockup wide auth panel: dark stage, white wordmark at the top, then the
/// headline and a muted line at the bottom.
final class AuthBrandPanel extends StatelessWidget {
  const AuthBrandPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, 0.84),
            radius: 1.1,
            colors: [MediaInk.heroTop, MediaInk.stage],
            stops: [0, 0.72],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(30),
          // A short window (a phone held sideways, 390 tall) has no room
          // for the sedan: the logo and the headline only, no overflow.
          child: LayoutBuilder(
            builder: (context, box) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const DarkDualLogo(),
              const Spacer(),
              // Mockup: the sedan above the headline (86% wide).
              if (box.maxHeight >= 420) ...[
                const Center(
                  child: FractionallySizedBox(
                    widthFactor: 0.86,
                    child: SedanIllustration(),
                  ),
                ),
                const SizedBox(height: 26),
              ],
              Text(
                // The last two words stay together: no one-word orphan
                // («واحد») on the headline's last line.
                noOrphan(t.authPanelTitle),
                style: const TextStyle(
                  color: MediaInk.onMedia,
                  fontSize: TypeScale.hero,
                  height: 1.3,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                t.authPanelBody,
                style: const TextStyle(
                  color: MediaInk.onMediaStrong,
                  fontSize: TypeScale.bodyLarge,
                  height: 1.6,
                ),
              ),
            ],
          ),
          ),
        ),
      ),
    );
  }
}

/// Mockup dark-stage logo: the brand roundel in white, a hairline, and the
/// white HJ wordmark (per reading direction).
final class DarkDualLogo extends StatelessWidget {
  const DarkDualLogo({super.key, this.height = 26, this.onLight = false});

  final double height;

  /// On a light stage (the light theme's onboarding / «الجديد» page): the
  /// brand roundel in its own colours and the black HJ lockup.
  final bool onLight;

  @override
  Widget build(BuildContext context) {
    final brandKey = context.watch<ThemeCubit>().state.brandKey;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Semantics(
      image: true,
      label: brandKey == 'lexus' ? 'Lexus' : 'Toyota',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            brandKey == 'lexus'
                ? 'assets/logos/lexus-ico.png'
                : 'assets/logos/toyota-ico.png',
            height: height,
            color: onLight
                ? BrandStates.markTint(brandKey, onDark: false)
                : MediaInk.onMedia,
          ),
          const SizedBox(width: 10),
          Container(
            width: 1,
            height: height - 4,
            color: onLight
                ? Theme.of(context).colorScheme.outlineVariant
                : MediaInk.onMediaSoft,
          ),
          const SizedBox(width: 10),
          Image.asset(
            'assets/logos/logo-${rtl ? 'right' : 'left'}-${onLight ? 'black' : 'white'}.png',
            height: height + 2,
          ),
        ],
      ),
    );
  }
}
