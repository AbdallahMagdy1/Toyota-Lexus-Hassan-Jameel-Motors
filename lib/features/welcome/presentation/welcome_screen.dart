import '../../../core/theme/brand_states.dart';
import '../../../core/theme/app_palette.dart' show MediaInk;
import '../../../shared/widgets/sedan_illustration.dart';
import '../../../core/utils/motion.dart';
import 'package:equatable/equatable.dart';
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/di/injector.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/slide_media.dart';
import '../../../shared/widgets/page_dots.dart';
import '../../../shared/widgets/side_safe_area.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../onboarding/data/onboarding_repository.dart';
import '../../onboarding/domain/onboarding_slide.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../../settings/bloc/theme_cubit.dart';
import '../../../core/design/tokens.dart';
import '../../../shared/layout/text_lines.dart' show TextLines;

/// Loads the dashboard-controlled welcome slides (placement = 'welcome').
final class WelcomeState extends Equatable {
  const WelcomeState({required this.slides, this.index = 0});

  final List<OnboardingSlide> slides;
  final int index;

  @override
  List<Object?> get props => [slides, index];
}

final class WelcomeCubit extends Cubit<WelcomeState> {
  WelcomeCubit(this._repo, {required String brandKey})
    : super(const WelcomeState(slides: kWelcomeFallback)) {
    _load(brandKey);
  }

  final OnboardingRepository _repo;
  final pageController = PageController();

  Future<void> _load(String brandKey) async {
    var slides = await _repo.fetch(brandKey, placement: 'welcome');
    // No welcome media on the dashboard (Lexus today): borrow the brand's
    // own onboarding media so the screen isn't a bare gradient.
    if (slides.isNotEmpty &&
        slides.every((s) => (s.mediaUrl ?? '').isEmpty)) {
      final media = (await _repo.fetch(brandKey))
          .where((s) => (s.mediaUrl ?? '').isNotEmpty)
          .firstOrNull;
      if (media != null) {
        slides = [for (final s in slides) s.withMediaOf(media)];
      }
    }
    if (!isClosed && slides.isNotEmpty) {
      emit(WelcomeState(slides: slides, index: 0));
    }
  }

  void onPage(int i) => emit(WelcomeState(slides: state.slides, index: i));

  @override
  Future<void> close() {
    pageController.dispose();
    return super.close();
  }
}

/// Pre-sign-in screen, reference style: media on top, white sheet below with
/// dots + title + subtitle, "Get Started" (= continue as guest) and Login.
/// Every slide (media/title/subtitle) is dashboard-controlled.
final class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final brandKey = context.read<ThemeCubit>().state.brandKey;
    return BlocProvider(
      create: (_) => WelcomeCubit(sl(), brandKey: brandKey),
      child: const _WelcomeView(),
    );
  }
}

final class _WelcomeView extends StatelessWidget {
  const _WelcomeView();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<WelcomeCubit>();
    final state = context.watch<WelcomeCubit>().state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;

    // Dark full-bleed media: light status-bar icons on every brand and
    // theme (the light theme's default dark icons vanish on it).
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Stack(
      fit: StackFit.expand,
      // The media runs out under a side navigation column (Duo cover).
      clipBehavior: Clip.none,
      children: [
        // Full-bleed swipeable media (reference style) under the
        // bottom-heavy dark gradient. On the iPhone Duo cover / inner
        // landscape both run under the 84 pt system column and tint it
        // dark (white status text); the copy stays in the safe area.
        SideBleedBackdrop(
          child: Stack(
            fit: StackFit.expand,
            children: [
              PageView.builder(
                controller: cubit.pageController,
                itemCount: state.slides.length,
                onPageChanged: cubit.onPage,
                itemBuilder: (context, i) {
                  final slide = state.slides[i];
                  // No dashboard media (bundled fallback slides): the
                  // brand's car hero, as on Onboarding — never a bare
                  // black stage.
                  if ((slide.mediaUrl ?? '').trim().isEmpty) {
                    // Large text: the copy grows up the screen, so the
                    // brand art moves higher and smaller, never under the
                    // headline («اعثر على سيارتك»).
                    final large = context.largeText;
                    return Align(
                      alignment: Alignment(0, large ? -0.72 : -0.3),
                      child: FractionallySizedBox(
                        widthFactor: large ? 0.6 : 1,
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 24),
                          child: SedanIllustration(),
                        ),
                      ),
                    );
                  }
                  // Image OR auto-playing muted video (dashboard-controlled).
                  return SlideMedia(
                    mediaType: slide.mediaType,
                    mediaUrl: slide.mediaUrl,
                  );
                },
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.3, 0.78],
                    colors: [Colors.transparent, MediaInk.stage.withValues(alpha: 0.94)],
                  ),
                ),
              ),
            ],
          ),
        ),
        // Mockup Onboarding: "Skip" at the top end (continues as guest).
        PositionedDirectional(
          top: 0,
          end: 0,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsetsDirectional.only(
                top: context.rs(8),
                end: context.rs(12),
              ),
              child: TextButton(
                // White on a soft dark pill: readable over any slide (a
                // light photo or the light top of a failed one).
                style: TextButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  foregroundColor: MediaInk.onMedia,
                  // 70% scrim: white text ≥ 4.5:1 even over a white slide.
                  backgroundColor: MediaInk.scrim.withValues(alpha: 0.7),
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                onPressed: () =>
                    context.read<AuthBloc>().add(const AuthGuestRequested()),
                child: Text(t.onboardingSkip),
              ),
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              context.rs(24),
              0,
              context.rs(24),
              0,
            ),
            child: SafeArea(
              top: false,
              // Keep the copy + buttons phone-width on iPad / unfolded
              // screens instead of a full-width bar.
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Mockup: start-aligned headline + body, dots under it.
                    AnimatedSwitcher(
                      duration: context.motion(
                        const Duration(milliseconds: 260),
                      ),
                      child: Column(
                        key: ValueKey(state.index),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.slides[state.index].title(lang),
                            style: TextStyle(
                              color: MediaInk.onMedia,
                              fontSize: context.rf(30),
                              height: 1.3,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: context.rs(10)),
                          Text(
                            state.slides[state.index].subtitle(lang),
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.body),
                              height: 1.6,
                              color: MediaInk.onMedia.withValues(alpha: 0.78),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: context.rs(16)),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: PageDots(
                        count: state.slides.length,
                        index: state.index,
                        activeColor: MediaInk.onMedia,
                      ),
                    ),
                    SizedBox(height: context.rs(40)),
                    // Primary: sign in (brand). Secondary: browse as guest.
                    // On the dark stage an achromatic brand (Lexus black)
                    // would vanish: the button turns light, ink text.
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: BrandStates.legibleOnDark(scheme.primary)
                            ? scheme.primary
                            : MediaInk.onMedia,
                        foregroundColor: BrandStates.legibleOnDark(scheme.primary)
                            ? scheme.onPrimary
                            : MediaInk.stage,
                        minimumSize: const Size.fromHeight(52),
                        textStyle: TextStyle(
                          fontFamily: kAppFontFamily,
                          fontSize: context.rf(TypeScale.subtitle),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed: () => context.go(Routes.signIn),
                      child: Text(t.authSignIn),
                    ),
                    SizedBox(height: context.rs(8)),
                    TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        foregroundColor: MediaInk.onMedia,
                      ),
                      onPressed: () => context.read<AuthBloc>().add(
                        const AuthGuestRequested(),
                      ),
                      child: Text(
                        t.authBrowseAsGuest,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.bodyLarge),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    SizedBox(height: context.rs(8)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ).animate().fadeIn(duration: context.reduceMotion ? 0.ms : 300.ms),
    );
  }
}
