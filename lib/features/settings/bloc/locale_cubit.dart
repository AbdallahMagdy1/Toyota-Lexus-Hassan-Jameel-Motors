import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/storage/local_store.dart';
import '../../../shared/widgets/price_text.dart' show riyalSpeechLang;

/// App language: `ar` or `en`.
///
/// Owner rule: until the user explicitly picks a language, the app follows
/// the SYSTEM language (a device language starting with `en` → English,
/// anything else → Arabic) and keeps following it while the app runs. An
/// explicit pick (settings / onboarding / profile toggle) is stored in
/// `hj_lang` and wins from then on; [followSystem] returns to the system.
///
/// The state is always exactly `ar` or `en`: every `DateFormat(…, lang)` /
/// `NumberFormat(…, lang)` call site reads `state.languageCode`, and intl
/// throws for a locale it has no data for, so a stale or corrupt `hj_lang`
/// value must never reach them.
final class LocaleCubit extends Cubit<Locale> with WidgetsBindingObserver {
  /// [system] reads the device's preferred locale (the app passes
  /// [deviceLocale]); without it the system language counts as Arabic, the
  /// website's default, and no locale observer is registered.
  LocaleCubit(this._store, {Locale Function()? system})
    : _system = system,
      super(Locale(_initial(_store.lang, system))) {
    followsSystem.value = _isSystem(_store.lang);
    riyalSpeechLang = state.languageCode;
    if (_system != null) WidgetsBinding.instance.addObserver(this);
  }

  @override
  void onChange(Change<Locale> change) {
    super.onChange(change);
    // Screen readers say the riyal glyph in the app language.
    riyalSpeechLang = change.nextState.languageCode;
  }

  final LocalStore _store;
  final Locale Function()? _system;

  /// The device's first preferred locale.
  static Locale deviceLocale() =>
      WidgetsBinding.instance.platformDispatcher.locale;

  /// Stored `hj_lang` value meaning «حسب النظام» (no explicit choice).
  static const kSystem = 'system';

  /// true while the language follows the device (no explicit choice yet,
  /// or the user picked «حسب النظام»).
  final ValueNotifier<bool> followsSystem = ValueNotifier(true);

  /// Maps any stored/requested code (`''`, `ar_SA`, `en-US`, `AR`, junk) to
  /// one of the two supported languages, defaulting to Arabic.
  static String safeLang(String? code) {
    final c = (code ?? '').trim().toLowerCase();
    return c.startsWith('en') ? 'en' : 'ar';
  }

  static bool _isSystem(String? stored) {
    final c = (stored ?? '').trim().toLowerCase();
    return c.isEmpty || c == kSystem;
  }

  static String _initial(String? stored, Locale Function()? system) =>
      _isSystem(stored) ? _systemLang(system) : safeLang(stored);

  static String _systemLang(Locale Function()? system) =>
      safeLang(system?.call().languageCode);

  void toggle() => set(state.languageCode == 'ar' ? 'en' : 'ar');

  /// An explicit user choice: stored, and the system language stops
  /// applying until [followSystem].
  void set(String code) {
    final lang = safeLang(code);
    if (lang == state.languageCode && !followsSystem.value) return;
    _store.setLang(lang);
    followsSystem.value = false;
    if (lang != state.languageCode) emit(Locale(lang));
  }

  /// «حسب النظام»: drop the explicit choice and use the device language.
  void followSystem() {
    _store.setLang(kSystem);
    followsSystem.value = true;
    _applySystem();
  }

  void _applySystem() {
    if (isClosed || !followsSystem.value) return;
    final lang = _systemLang(_system);
    if (lang != state.languageCode) emit(Locale(lang));
  }

  /// The device language changed while the app runs.
  @override
  void didChangeLocales(List<Locale>? locales) => _applySystem();

  @override
  Future<void> close() {
    if (_system != null) WidgetsBinding.instance.removeObserver(this);
    followsSystem.dispose();
    return super.close();
  }
}
