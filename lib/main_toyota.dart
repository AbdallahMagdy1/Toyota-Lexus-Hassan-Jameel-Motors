/// Toyota Hassan Jameel Motors — com.hassanjameel.toyotamotors
///
/// Build:  flutter build ipa --flavor toyota -t lib/main_toyota.dart
/// Icons:  dart run tool/gen_icons.dart
///
/// The --flavor is what selects the bundle id, display name and icons; -t alone
/// only swaps the Dart entry point and would build under the other brand's id.
library;

import 'main.dart';

Future<void> main() => runBrandedApp('toyota');
