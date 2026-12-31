import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/di/injector.dart';
import 'core/platform/home_surfaces.dart';
import 'core/telemetry/analytics_consent.dart';
import 'core/telemetry/crash_reporter.dart';
import 'core/telemetry/telemetry.dart';
import 'features/auth/bloc/auth_bloc.dart';
import 'features/notifications/notifications.dart';

/// ── THE APP'S BRAND ──
/// 'toyota' or 'lexus'. The whole app (theme colors, logos, catalog
/// filtering, offers, store…) is fixed to this brand — there is no in-app
/// brand switching. Each store build uses its own entry point:
///   Toyota: flutter build ipa --flavor toyota -t lib/main_toyota.dart
///   Lexus:  flutter build ipa --flavor lexus  -t lib/main_lexus.dart
/// Running plain `flutter run` (this file) defaults to Toyota.
///
/// The two flags are independent: -t picks the brand *here* (theme, logos,
/// catalog), --flavor picks the native identity (bundle id, app name, icon,
/// launch screen). Nothing checks that they agree — mismatch them and the
/// build silently ships one brand's UI under the other brand's identity.
const String brandTheme =
    String.fromEnvironment('BRAND', defaultValue: 'toyota');

Future<void> main() => runBrandedApp(brandTheme);

/// Shared bootstrap used by every brand entry point.
Future<void> runBrandedApp(String brand) async {
  WidgetsFlutterBinding.ensureInitialized();
  // Crash handlers FIRST (FlutterError.onError + PlatformDispatcher
  // .onError → Crashlytics), before anything that can throw; errors raised
  // before Firebase is up are held and sent once it is (release only).
  CrashReporter.installHandlers();
  await setupInjector(brand: brand);
  // Remote config (seasonal theme, popups, feature switches, update
  // rules): the saved copy or the bundled defaults before the first frame;
  // the request itself runs after it (404 until deployed = defaults).
  await startRemoteConfig();
  // Launch count + first sign-in → the one-time analytics consent card;
  // sign-in / sign-out → the opaque crash user id.
  Telemetry.wire(sl<AuthBloc>(), sl<AnalyticsConsentCubit>());
  // Marketing events → the website's /api/track/collect (remote switch
  // `marketingTracking`, default OFF; consent still required).
  Telemetry.startMarketing(
    brand: brand,
    prefs: await SharedPreferences.getInstance(),
    auth: sl<AuthBloc>(),
    consent: sl<AnalyticsConsentCubit>(),
  );
  // Widgets / Live Activity channel — started before the first home sync
  // but not awaited, so it never delays the first frame. Platform-channel
  // calls are delivered in order, so the app-group id is set before any
  // later widget write reaches the platform side.
  unawaited(HomeSurfaces.init());
  // FCM — same Firebase project + Web_Users.Token cycle as the old app.
  // Never blocks startup; silently disabled on unsupported setups.
  PushService.init();
  // Crashlytics + Analytics (analytics collection stays off until the
  // user consents). Never blocks the first frame.
  unawaited(Telemetry.start(brand: brand, auth: sl<AuthBloc>()));
  runApp(const HjApp());
}
