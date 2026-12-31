import '../../../core/theme/app_palette.dart' show MediaInk;
import '../../../shared/widgets/stage_ink.dart';
import 'dart:math' as math;

import '../../../core/utils/motion.dart';
import 'package:flutter/material.dart';
import '../../../shared/layout/text_lines.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/router/routes.dart';
import '../../../core/theme/brand_states.dart';
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import '../../../core/di/injector.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/slide_media.dart';
import '../../../shared/widgets/brand_backdrop.dart';
import '../../../shared/widgets/page_dots.dart';
import '../../../shared/widgets/sedan_illustration.dart';
import '../../../shared/widgets/side_safe_area.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../notifications/notifications.dart' show PushService;
import '../../settings/bloc/locale_cubit.dart';
import '../../settings/bloc/theme_cubit.dart';
import '../bloc/onboarding_cubit.dart';
import '../domain/onboarding_slide.dart';
import '../../welcome/presentation/whats_new_screen.dart';
import '../../../core/design/tokens.dart';

/// Dashboard-driven onboarding: full-bleed media, bottom-anchored copy,
/// badge chip, page dots, Get Started / Sign In — the structure of the
/// reference design with the HJ brand system.
/// The website policy page (same link as Settings «الشروط والأحكام»).
const _kTermsUrl = 'https://hassanjameel.com.sa/website-policy';

final class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final brandKey = context.read<ThemeCubit>().state.brandKey;
    return BlocProvider(
      create: (_) => OnboardingCubit(sl(), sl(), brandKey: brandKey),
      // After an app update, «الجديد في هذا التحديث» opens once on top.
      child: const WhatsNewLauncher(child: _OnboardingView()),
    );
  }
}

final class _OnboardingView extends StatelessWidget {
  const _OnboardingView();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OnboardingCubit>();
    final state = context.watch<OnboardingCubit>().state;
    final theme = context.watch<ThemeCubit>().state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final t = AppLocalizations.of(context);
    final slide = state.slides[state.index.clamp(0, state.slides.length - 1)];
    // Owner rule 2026-10-31: light stage in the light theme (board
    // Onboarding), the dark media stage in dark (Dark_Onboarding).
    final ink = StageInk.of(context);

    // Status-bar icons in the stage's ink: white on the dark stage, dark on
    // the light one.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: ink.light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: Stack(
      fit: StackFit.expand,
      // The backdrop runs out under a side navigation column (Duo cover).
      clipBehavior: Clip.none,
      children: [
        // Backdrop crossfades between slides' dashboard media — video slides
        // auto-play muted behind the brand overlay. On the iPhone Duo cover
        // / inner landscape it also runs under the 84 pt system column and
        // tints that column dark, so the white status text stays legible;
        // the copy below stays inside the safe area.
        SideBleedBackdrop(
          stripColor: ink.light ? ink.bg : SideStripTint.darkBackdrop,
          child: AnimatedSwitcher(
          duration: context.motion(const Duration(milliseconds: 450)),
          child: slide.mediaType == 'video' &&
                  (slide.mediaUrl ?? '').isNotEmpty
              ? Stack(
                  key: ValueKey('v${slide.id}'),
                  fit: StackFit.expand,
                  children: [
                    SlideMedia(
                        mediaType: slide.mediaType,
                        mediaUrl: slide.mediaUrl),
                    if (slide.overlay)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: ink.scrim.withValues(alpha: 0.45),
                        ),
                      ),
                  ],
                )
              : BrandBackdrop(
                  key: ValueKey(slide.id),
                  brand: theme.brand,
                  imageUrl:
                      slide.mediaType == 'image' ? slide.mediaUrl : null,
                  overlay: slide.overlay,
                ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: Builder(builder: (context) {
            final user = context.watch<AuthBloc>().state.user;
            final isRtl = Directionality.of(context) == TextDirection.rtl;
            // Signed-out → the welcome step; a returning signed-in user
            // (e.g. after an update) → home, registering this phone's push
            // token on the way (not awaited).
            void start() {
              if (user != null) PushService.ensureDeviceRegistered();
              cubit.complete();
              context.go(user != null ? Routes.home : Routes.welcome);
            }

            // «تصفّح كزائر»: onboarding is seen, and the guest goes straight
            // into the app (the guest home is the store; Routes.home before
            // the bloc emits `guest` would be redirected to /welcome).
            void browseAsGuest() {
              cubit.complete();
              context.read<AuthBloc>().add(const AuthGuestRequested());
              context.go(Routes.store);
            }

            // The stage's ink (white on the dark stage).
            final white = ink.fg;
            return Padding(
              // Board Onboarding: 24px sides, 34px under the last button
              // (the home-indicator inset, or 34 where the device has less).
              padding: EdgeInsets.fromLTRB(
                24,
                0,
                24,
                math.max(MediaQuery.viewPaddingOf(context).bottom, 34),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints:
                      BoxConstraints(maxWidth: context.maxContentWidth),
                  child: LayoutBuilder(
                    builder: (context, box) {
                      // A short window at large text (Duo half, tabletop):
                      // the whole stack scrolls and the copy gets a fixed
                      // height, instead of the buttons overflowing.
                      final short =
                          context.largeText && box.maxHeight < 640;
                      final Widget column = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Board: brand roundel | HJ logo at the start, «تخطَّ»
                      // at the end (the language toggle sits beside it).
                      // At an accessibility text size the language and
                      // «تخطَّ» buttons drop under the logos instead of
                      // overflowing a narrow phone (320 pt at 200 %).
                      if (context.largeText) ...[
                        SizedBox(
                          height: 44,
                          child: Row(
                            children: [
                            Expanded(
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: ExcludeSemantics(
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Image.asset(
                                          theme.brandKey == 'lexus'
                                              ? 'assets/logos/lexus-ico.png'
                                              : 'assets/logos/toyota-ico.png',
                                          height: 24,
                                          // Board: the Toyota roundel white on
                                          // the dark stage; Lexus keeps its
                                          // dark-stage tint. On the light
                                          // stage, the brand's own colours.
                                          color: ink.light
                                              ? BrandStates.markTint(
                                                  theme.brandKey,
                                                  onDark: false,
                                                )
                                              : theme.brandKey == 'lexus'
                                              ? BrandStates.markTint(
                                                  'lexus',
                                                  onDark: true,
                                                )
                                              : white,
                                        ),
                                        Container(
                                          margin: const EdgeInsets.symmetric(
                                            horizontal: 9,
                                          ),
                                          width: 1,
                                          height: 22,
                                          color: white.withValues(alpha: 0.3),
                                        ),
                                        Image.asset(
                                          'assets/logos/logo-${isRtl ? 'right' : 'left'}-${ink.light ? 'black' : 'white'}.png',
                                          height: 26,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Flexible(
                              child: Wrap(
                                alignment: WrapAlignment.end,
                                children: [
                            TextButton(
                              onPressed: () =>
                                  context.read<LocaleCubit>().toggle(),
                              style: TextButton.styleFrom(
                                foregroundColor: white,
                                minimumSize: const Size(44, 44),
                              ),
                              child: Text(
                                t.settingsLanguage,
                                style: const TextStyle(
                                  fontSize: TypeScale.label,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: start,
                              style: TextButton.styleFrom(
                                foregroundColor: white,
                                minimumSize: const Size(44, 44),
                              ),
                              child: Text(
                                t.wnSkip,
                                style: const TextStyle(fontSize: TypeScale.bodyLarge),
                              ),
                            ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ] else
                      SizedBox(
                        height: 44,
                        child: Row(
                          children: [
                            // The logos scale down on narrow screens so
                            // the language toggle and «تخطَّ» keep their room.
                            Expanded(
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: ExcludeSemantics(
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Image.asset(
                                          theme.brandKey == 'lexus'
                                              ? 'assets/logos/lexus-ico.png'
                                              : 'assets/logos/toyota-ico.png',
                                          height: 24,
                                          // Board: the Toyota roundel white on
                                          // the dark stage; Lexus keeps its
                                          // dark-stage tint. On the light
                                          // stage, the brand's own colours.
                                          color: ink.light
                                              ? BrandStates.markTint(
                                                  theme.brandKey,
                                                  onDark: false,
                                                )
                                              : theme.brandKey == 'lexus'
                                              ? BrandStates.markTint(
                                                  'lexus',
                                                  onDark: true,
                                                )
                                              : white,
                                        ),
                                        Container(
                                          margin: const EdgeInsets.symmetric(
                                            horizontal: 9,
                                          ),
                                          width: 1,
                                          height: 22,
                                          color: white.withValues(alpha: 0.3),
                                        ),
                                        Image.asset(
                                          'assets/logos/logo-${isRtl ? 'right' : 'left'}-${ink.light ? 'black' : 'white'}.png',
                                          height: 26,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () =>
                                  context.read<LocaleCubit>().toggle(),
                              style: TextButton.styleFrom(
                                foregroundColor: white,
                                minimumSize: const Size(44, 44),
                              ),
                              child: Text(
                                t.settingsLanguage,
                                style: const TextStyle(
                                  fontSize: TypeScale.label,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: start,
                              style: TextButton.styleFrom(
                                foregroundColor: white,
                                minimumSize: const Size(44, 44),
                              ),
                              child: Text(
                                t.wnSkip,
                                style: const TextStyle(fontSize: TypeScale.bodyLarge),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Swipeable copy — the PageView carries the text so
                      // the swipe gesture works anywhere on screen.
                      _ShortOr(
                        short: short,
                        child: PageView.builder(
                          controller: cubit.pageController,
                          itemCount: state.slides.length,
                          onPageChanged: cubit.onPageChanged,
                          itemBuilder: (context, i) =>
                              _SlideCopy(slide: state.slides[i], lang: lang),
                        ),
                      ),
                      // Board: dots at the start, 20px under the copy.
                      Padding(
                        padding: const EdgeInsets.only(top: 20),
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: PageDots(
                            count: state.slides.length,
                            index: state.index,
                          ),
                        ),
                      ),
                      SizedBox(height: context.rs(76)),
                      // Board: primary «تسجيل الدخول», then a plain
                      // «تصفّح كزائر» (52px each, 6px apart). A signed-in
                      // user gets the one «ابدأ الآن».
                      FilledButton(
                        style: FilledButton.styleFrom(
                          // Board L_Onboarding: on the dark stage a
                          // near-black brand (Lexus) inverts to a white
                          // button with ink text; Toyota stays red.
                          // By brand, not by the primary's luminance: in
                          // dark mode Lexus' primary is not near-black and
                          // the button fell to a dark fill on the dark
                          // video (seen on the Duo).
                          backgroundColor:
                              appBrand == 'lexus' && !ink.light ? white : null,
                          foregroundColor: appBrand == 'lexus' && !ink.light
                              ? MediaInk.inkOnLightChip
                              : null,
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                            borderRadius: Corners.control,
                          ),
                          textStyle: const TextStyle(
                            fontFamily: kAppFontFamily,
                            fontSize: TypeScale.title,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: user != null
                            ? start
                            : () {
                                cubit.complete();
                                context.go(Routes.signIn);
                              },
                        child: Text(
                          user != null
                              ? t.onboardingGetStarted
                              : t.onboardingSignIn,
                        ),
                      ),
                      if (user == null) ...[
                        const SizedBox(height: 6),
                        TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                            foregroundColor: white,
                            textStyle: const TextStyle(
                              fontFamily: kAppFontFamily,
                              fontSize: TypeScale.title,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          onPressed: browseAsGuest,
                          child: Text(t.authBrowseAsGuest),
                        ),
                      ],
                      // Owner: keep the terms line — 12pt muted, the
                      // link underlined with a 44pt tap height.
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            '${t.onboardingTermsLead} ',
                            style: TextStyle(
                              fontSize: TypeScale.small,
                              color: white.withValues(alpha: 0.6),
                            ),
                          ),
                          Semantics(
                            link: true,
                            child: InkWell(
                              onTap: () => launchUrl(
                                Uri.parse(_kTermsUrl),
                                mode: LaunchMode.externalApplication,
                              ),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: 44,
                                ),
                                child: Align(
                                  widthFactor: 1,
                                  child: Text(
                                    t.onboardingTermsLink,
                                    style: TextStyle(
                                      fontSize: TypeScale.small,
                                      color: white.withValues(alpha: 0.85),
                                      decoration: TextDecoration.underline,
                                      decorationColor:
                                          white.withValues(alpha: 0.85),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                      return short
                          ? SingleChildScrollView(child: column)
                          : column;
                    },
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    ),
    );
  }
}

final class _SlideCopy extends StatelessWidget {
  const _SlideCopy({required this.slide, required this.lang});

  final OnboardingSlide slide;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final badge = slide.badge(lang);
    final noMedia = (slide.mediaUrl ?? '').isEmpty;
    // Short windows (a landscape Duo / phone) can't fit the copy under the
    // header and buttons: the slide scrolls instead of overflowing; with
    // room to spare it fills the page so the hero / alignment still apply.
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: IntrinsicHeight(child: _copy(context, badge, noMedia)),
        ),
      ),
    );
  }

  Widget _copy(BuildContext context, String badge, bool noMedia) {
    final ink = StageInk.of(context);
    return Padding(
      padding: EdgeInsets.zero,
      // Mockup Welcome / Onboarding: start-aligned, heavier headline.
      child: Column(
        // No media: the hero leads from the top like the board; with media
        // the copy sits at the foot of the full-bleed backdrop.
        mainAxisAlignment: noMedia
            ? MainAxisAlignment.start
            : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Board: a slide without dashboard media shows the brand car shadow in
          // a 300px hero (32 under the header, 28 above the title); it
          // shrinks on short screens.
          if (noMedia)
            Flexible(
              child: Padding(
                padding: const EdgeInsets.only(top: 32, bottom: 28),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 300),
                  // Board: the sedan sits low in its 300px stage.
                  child: Align(
                    alignment: const Alignment(0, 0.67),
                    // The brand's car as a shadow, not the toy sedan.
                    child: SedanIllustration(
                      // The light stage needs the ink placeholder (the
                      // white one vanished on it, leaving a grey dot).
                      onDark: !ink.light,
                      tone: ink.light ? ink.tile : MediaInk.scrim,
                    ),
                  ),
                ),
              ),
            ),
          Text(
            slide.title(lang),
            style: TextStyle(
              color: ink.fg,
              // Board `.t-display`: 32px bold on 1.25 — capped at 28 beside
              // a side navigation column (the Duo cover's 382 pt page).
              fontSize: SideSafeArea.navColumnOf(context) != null
                  ? math.min(context.rf(32), 28)
                  : context.rf(32),
              height: 1.25,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: context.rs(10)),
          Text(
            slide.subtitle(lang),
            style: TextStyle(
              color: ink.fg.withValues(alpha: 0.82),
              fontSize: context.rf(TypeScale.bodyLarge),
              height: 1.65,
            ),
          ),
          if (badge.isNotEmpty) ...[
            SizedBox(height: context.rs(18)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: ink.fg.withValues(alpha: 0.1),
                borderRadius: Corners.pill,
                border: Border.all(color: ink.fg.withValues(alpha: 0.16)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: ink.fg,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      badge,
                      style: TextStyle(
                        color: ink.fg,
                        fontSize: context.rf(TypeScale.small),
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      )
          .animate(key: ValueKey(slide.id))
          .fadeIn(
              duration: context.reduceMotion ? 0.ms : 450.ms,
              curve: Curves.easeOut)
          .slideY(
              begin: context.reduceMotion ? 0 : 0.06,
              end: 0,
              duration: context.reduceMotion ? 0.ms : 450.ms,
              curve: Curves.easeOutCubic),
    );
  }
}

/// Toyota / Lexus pill switcher — swaps the whole app palette live
/// (same effect as visiting toyotahj.com vs lexushj.com).

/// The swipeable copy: fills the remaining height normally; a fixed
/// 260 pt band when the stack scrolls ([short]).
final class _ShortOr extends StatelessWidget {
  const _ShortOr({required this.short, required this.child});

  final bool short;
  final Widget child;

  @override
  Widget build(BuildContext context) => short
      ? SizedBox(height: 260, child: child)
      : Expanded(child: child);
}
