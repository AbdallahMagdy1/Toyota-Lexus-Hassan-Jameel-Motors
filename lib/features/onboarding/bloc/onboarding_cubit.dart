import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/storage/local_store.dart';
import '../data/onboarding_repository.dart';
import '../domain/onboarding_slide.dart';

part 'onboarding_state.dart';

/// Owns the slides + the PageController so every widget stays stateless.
final class OnboardingCubit extends Cubit<OnboardingState> {
  OnboardingCubit(this._repo, this._store, {required String brandKey})
      : super(const OnboardingState(slides: kDefaultSlides)) {
    _load(brandKey);
  }

  final OnboardingRepository _repo;
  final LocalStore _store;
  final PageController pageController = PageController();

  Future<void> _load(String brandKey) async {
    final slides = await _repo.fetch(brandKey);
    if (!isClosed) emit(state.copyWith(slides: slides));
  }

  void onPageChanged(int index) => emit(state.copyWith(index: index));

  void next() {
    if (state.index >= state.slides.length - 1) return;
    pageController.nextPage(
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  /// Persist the "seen" flag (and which slide set was seen) so the router
  /// skips onboarding on later launches until the dashboard publishes a new
  /// set.
  Future<void> complete() async {
    await _store.setOnboardingSlidesSig(slidesSignature(state.slides));
    await _store.setOnboardingDone();
  }

  /// Identity of a slide set: ids + media, in order.
  static String slidesSignature(List<OnboardingSlide> slides) =>
      slides.map((s) => '${s.id}:${s.mediaUrl ?? ''}').join('|');

  /// Launch check (fire-and-forget): when the dashboard's slide set differs
  /// from the one the user saw, clear the "seen" flag so the NEXT cold
  /// launch shows onboarding again. Offline / fallback sets never reset it.
  static Future<void> checkForNewSlides(
    OnboardingRepository repo,
    LocalStore store, {
    required String brandKey,
  }) async {
    if (!store.onboardingDone) return;
    final slides = await repo.fetch(brandKey);
    if (identical(slides, kDefaultSlides)) return;
    final sig = slidesSignature(slides);
    if (sig.isEmpty) return;
    final seen = store.onboardingSlidesSig;
    // Seen before this check existed: adopt the current set as seen.
    if (seen == null) return store.setOnboardingSlidesSig(sig);
    if (sig != seen) await store.resetOnboardingDone();
  }

  @override
  Future<void> close() {
    pageController.dispose();
    return super.close();
  }
}
