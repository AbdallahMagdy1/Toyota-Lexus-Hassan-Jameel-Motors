import 'package:flutter/foundation.dart';

/// One first-run prompt on screen at a time.
///
/// The notifications primer (a bottom sheet after sign-in) and the analytics
/// consent card (an overlay above every route) used to appear together: the
/// card sat over the sheet's buttons, so «ليس الآن» could not be reached
/// (owner 2026-11-23). The primer waits for the card to be answered, and the
/// card stays hidden while a prompt sheet is open ([sheetOpen]).
abstract final class PromptGate {
  /// True while a first-run prompt sheet (the notifications primer) is open.
  static final ValueNotifier<bool> sheetOpen = ValueNotifier<bool>(false);
}
