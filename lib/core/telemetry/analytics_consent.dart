import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../analytics/analytics.dart';

/// The user's answer to «ساعدنا نطوّر التطبيق» (Saudi PDPL: no usage
/// analytics until the user agrees).
enum ConsentChoice { unknown, granted, declined }

final class AnalyticsConsentState extends Equatable {
  const AnalyticsConsentState({
    this.choice = ConsentChoice.unknown,
    this.cardShown = false,
    this.launches = 0,
    this.signedInOnce = false,
  });

  final ConsentChoice choice;

  /// The one-time card was answered (or dismissed) — never shown again.
  final bool cardShown;

  /// Cold launches counted so far (this one included).
  final int launches;

  /// A sign-in has succeeded on this install.
  final bool signedInOnce;

  bool get granted => choice == ConsentChoice.granted;

  /// The card appears after the first successful sign-in or on the 3rd
  /// launch, whichever comes first — once, and only while unanswered.
  bool get showCard =>
      choice == ConsentChoice.unknown &&
      !cardShown &&
      (signedInOnce || launches >= AnalyticsConsentCubit.cardLaunch);

  AnalyticsConsentState copyWith({
    ConsentChoice? choice,
    bool? cardShown,
    int? launches,
    bool? signedInOnce,
  }) => AnalyticsConsentState(
    choice: choice ?? this.choice,
    cardShown: cardShown ?? this.cardShown,
    launches: launches ?? this.launches,
    signedInOnce: signedInOnce ?? this.signedInOnce,
  );

  @override
  List<Object?> get props => [choice, cardShown, launches, signedInOnce];
}

/// Consent for usage analytics: the one-time card, the Settings switch
/// «مشاركة بيانات الاستخدام», and [Analytics.setConsent] (which turns the
/// SDK's collection on / off) all go through here.
final class AnalyticsConsentCubit extends Cubit<AnalyticsConsentState> {
  AnalyticsConsentCubit(this._prefs) : super(_read(_prefs)) {
    Analytics.setConsent(state.granted);
  }

  final SharedPreferences _prefs;

  /// The launch on which the card shows if no sign-in came first.
  static const int cardLaunch = 3;

  static const _kChoice = 'hj_analytics_consent';
  static const _kCard = 'hj_analytics_card_shown';
  static const _kLaunches = 'hj_launch_count';
  static const _kSignedIn = 'hj_signed_in_once';

  static AnalyticsConsentState _read(SharedPreferences p) =>
      AnalyticsConsentState(
        choice: switch (p.getString(_kChoice)) {
          'granted' => ConsentChoice.granted,
          'declined' => ConsentChoice.declined,
          _ => ConsentChoice.unknown,
        },
        cardShown: p.getBool(_kCard) ?? false,
        launches: p.getInt(_kLaunches) ?? 0,
        signedInOnce: p.getBool(_kSignedIn) ?? false,
      );

  /// Counts this cold launch (bootstrap calls it once per process).
  void recordLaunch() {
    final n = state.launches + 1;
    _prefs.setInt(_kLaunches, n);
    emit(state.copyWith(launches: n));
  }

  /// A sign-in just succeeded.
  void noteSignedIn() {
    if (state.signedInOnce) return;
    _prefs.setBool(_kSignedIn, true);
    emit(state.copyWith(signedInOnce: true));
  }

  /// The card's «موافق» / «لا، شكرًا», or the Settings switch.
  void choose(bool granted) {
    _prefs
      ..setString(_kChoice, granted ? 'granted' : 'declined')
      ..setBool(_kCard, true);
    emit(
      state.copyWith(
        choice: granted ? ConsentChoice.granted : ConsentChoice.declined,
        cardShown: true,
      ),
    );
    Analytics.setConsent(granted);
  }
}
