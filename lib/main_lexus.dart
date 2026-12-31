/// Lexus Hassan Jameel Motors — com.hassanjameel.lexus
///
/// Build:  flutter build ipa --flavor lexus -t lib/main_lexus.dart
/// Icons:  dart run tool/gen_icons.dart
///
/// The --flavor is what selects the bundle id, display name and icons; -t alone
/// only swaps the Dart entry point and would build under the other brand's id.
library;

import 'main.dart';

Future<void> main() => runBrandedApp('lexus');
