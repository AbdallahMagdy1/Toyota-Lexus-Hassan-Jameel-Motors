# Toyota & Lexus — Hassan Jameel Motors

Hassan Jameel Motors official mobile app — a Flutter app for **Toyota** and **Lexus** in Saudi Arabia. One codebase, two branded store apps: vehicle catalog, online store, special offers, finance requests, spare parts, maintenance booking & service tracking, with Arabic/English support.

| | Toyota | Lexus |
|---|---|---|
| App name | Toyota HJ | Lexus HJ |
| Flavor | `toyota` | `lexus` |
| Entry point | `lib/main_toyota.dart` | `lib/main_lexus.dart` |
| iOS bundle ID | `com.hassanjameel.toyotamotors` | `com.hassanjameel.lexus` |
| Android app ID | `com.hassanjameel.toyotamotors` | `com.hassanjameel.lexus` |
| Icon config | `flutter_launcher_icons-toyota.yaml` | `flutter_launcher_icons-lexus.yaml` |
| Brand color | `#EB0A1E` | `#111212` |

Both stores use one identity per brand: the Android app ID matches the iOS
bundle ID. Note this is a new package — the previously published Play listing
was `com.hassanjameel.app`, and a package name cannot be renamed in place, so
Toyota ships as a new listing.

## Setup (after cloning)

```bash
flutter pub get
cd ios && pod install && cd ..   # macOS only
```

## Building

Each brand is a **build flavor**, so nothing has to be switched between builds
and both can be built side by side (and in CI):

```bash
flutter build ipa --flavor toyota -t lib/main_toyota.dart
flutter build ipa --flavor lexus  -t lib/main_lexus.dart

flutter build appbundle --flavor toyota -t lib/main_toyota.dart
flutter build appbundle --flavor lexus  -t lib/main_lexus.dart
```

`--flavor` is what selects the bundle ID, display name, icon and launch screen.
`-t` only chooses the Dart entry point — passing it alone builds that brand's
code under the *other* brand's identity, so always pass both.

To run on a device: `flutter run --flavor lexus -t lib/main_lexus.dart`.

### Regenerating brand assets

```bash
dart run tool/gen_icons.dart           # app icons, every flavor
dart run tool/gen_launch_images.dart   # iOS launch images, every flavor
```

**Never run `flutter_launcher_icons` directly.** Once a
`flutter_launcher_icons-<flavor>.yaml` exists it ignores `-f`, globs every
flavor config, and its loop leaks one flavor's settings into another — it has
already produced a Toyota IPA carrying the Lexus app icon, and swapped the two
brands' adaptive-icon backgrounds. `tool/gen_icons.dart` runs it once per
flavor with the other configs hidden, then verifies the result.

### How the flavors are wired

- **iOS** — Xcode configurations `Debug|Release|Profile-<flavor>` and a shared
  scheme per flavor. Each configuration sets `PRODUCT_BUNDLE_IDENTIFIER`,
  `APP_DISPLAY_NAME`, `ASSETCATALOG_COMPILER_APPICON_NAME` (`AppIcon-<flavor>`)
  and `LAUNCH_STORYBOARD_NAME` (`LaunchScreen-<flavor>`); `Info.plist` reads all
  four as build variables. Each configuration has its own
  `ios/Flutter/<Config>.xcconfig` so it picks up the matching CocoaPods xcconfig.
- **Android** — `productFlavors` on the `brand` dimension, each setting
  `applicationId` and an `app_name` string resource, with per-flavor icons under
  `android/app/src/<flavor>/res/`.
- The plain `Debug`/`Release`/`Profile` configurations still exist and default to
  Toyota, so a flavorless `flutter run` keeps working.

## Notes

- Plain `flutter run` uses `lib/main.dart`, which defaults to the Toyota brand (`--dart-define=BRAND=lexus` overrides it).
- **Firebase is not yet registered for both brands.** `android/app/google-services.json` registers `com.hassanjameel.app`, `.lexus` and `.toyota`, but **not** `com.hassanjameel.toyotamotors`, so `--flavor toyota` on Android fails the Google Services plugin with "No matching client found" until that package is added to the Firebase project and the file re-downloaded. On iOS the per-brand plists exist in `ios/firebase/`, but nothing selects one at build time — `ios/Runner/GoogleService-Info.plist` is currently the Toyota copy, so a Lexus build ships Toyota's Firebase config.
- The Android release keystore (`key.properties`, `*.jks`) is intentionally git-ignored — transfer it privately, never through the repo.
