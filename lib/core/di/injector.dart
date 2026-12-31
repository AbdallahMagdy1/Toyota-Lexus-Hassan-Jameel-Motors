import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../demo/api_demo.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/router/app_router.dart';
import '../../features/account/bloc/active_car_cubit.dart';
import '../../features/auth/bloc/auth_bloc.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/cart/bloc/cart_cubit.dart';
import '../../features/parts/bloc/parts_cart_cubit.dart';
import '../../features/home/data/home_repository.dart';
import '../../features/onboarding/data/onboarding_repository.dart';
import '../../features/online_store/bloc/collections_cubits.dart';
import '../../features/online_store/data/online_store_repository.dart';
import '../../features/notifications/notifications.dart';
import '../../features/profile/bloc/avatar_cubit.dart';
import '../../features/settings/bloc/locale_cubit.dart';
import '../../features/vehicles/data/vehicles_repository.dart';
import '../../shared/navigation/side_menu.dart';
import '../../features/settings/bloc/theme_cubit.dart';
import '../../features/settings/bloc/store_links_cubit.dart';
import '../../features/settings/data/branding_repository.dart';
import '../../features/settings/data/store_links_repository.dart';
import '../../features/settings/data/app_preferences.dart';
import '../network/api_client.dart';
import '../remote_config/popup_rules.dart';
import '../remote_config/remote_config_cubit.dart';
import '../remote_config/remote_config_repository.dart';
import '../../shared/remote/remote_popups.dart' show PopupPresenter;
import '../../shared/remote/remote_update.dart'
    show AppVersionInfo, SoftUpdateLine;
import '../network/connectivity_status.dart';
import '../security/app_lock.dart';
import '../security/biometric_sign_in.dart';
import '../session/session_cleanup.dart';
import '../session/session_expiry.dart';
import '../network/swr_cache.dart';
import '../network/retry_interceptor.dart';
import '../constants/api_paths.dart';
import '../storage/local_store.dart';
import '../telemetry/analytics_consent.dart';
import '../telemetry/screen_views.dart';
import '../telemetry/telemetry.dart';

final sl = GetIt.instance;

/// The running store app's brand ('toyota' | 'lexus'), set once at bootstrap.
/// The ERP's SMS gateway keys sender names off this: 1 = Toyota, 2 = Lexus.
String appBrand = 'toyota';
int get appBrandId => appBrand == 'lexus' ? 2 : 1;

Future<void> setupInjector({String brand = 'toyota'}) async {
  appBrand = brand;
  final prefs = await SharedPreferences.getInstance();

  // The signed-in user is read from the Keychain / Keystore before the
  // first frame (and migrated from the old plaintext copy).
  final store = await LocalStore.create(prefs);

  // Design-review web build: replay a recorded session (see api_demo.dart).
  Map<String, dynamic>? demo;
  if (kDemoPlayback) {
    demo = await DemoPlayback.load();
    final u = demo?['__user'];
    if (u is Map<String, dynamic>) await store.setUser(u);
  }

  sl
    ..registerSingleton<LocalStore>(store)
    ..registerSingleton<AppPreferences>(AppPreferences(prefs))
    // Usage-analytics consent (PDPL): read before the first frame so
    // collection is off from the start unless the user agreed.
    ..registerSingleton<AnalyticsConsentCubit>(AnalyticsConsentCubit(prefs))
    ..registerLazySingleton<ApiClient>(() {
      final client = ApiClient();
      // Every request identifies its store app — the backend brand-scopes
      // person-level data (garage, notifications, …) off this header.
      client.dio.options.headers['X-Brand'] = brand;
      // Signed per-user token (issued at sign-in) on every request, so the
      // backend can refuse reads of another user's data. Absent for guests
      // and for sessions from before the backend started issuing tokens.
      client.dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (o, h) {
            final token = store.user?['token'];
            if (token is String && token.isNotEmpty) {
              o.headers['Authorization'] = 'Bearer $token';
            }
            h.next(o);
          },
        ),
      );
      // A 401 on a call that carried the token: the session expired —
      // sign out once and reopen sign-in (SessionExpiry).
      client.dio.interceptors.add(SessionExpiryInterceptor());
      // Stale-while-revalidate: catalog GETs paint instantly from disk and
      // refresh silently in the background (see SwrCacheInterceptor).
      client.dio.interceptors.add(SwrCacheInterceptor(client.dio, prefs));
      // Offline signal (State_Error): first in line so it sees every
      // connection failure, including SWR background refreshes.
      client.dio.interceptors.insert(0, ConnectivityStatus.instance);
      // One quiet retry for a GET whose connection dropped (never a write).
      client.dio.interceptors.insert(1, RetryGetInterceptor(client.dio));
      // Non-fatal crash report for a GET that still failed after the
      // retry (endpoint path only, once per session per endpoint).
      client.dio.interceptors.add(LoadFailureTelemetry());
      // Offline: re-probe every 15 s and on resume; the banner clears and
      // screens reload by themselves once the API answers. Uncached (SWR
      // would answer from disk) and the smallest existing GET.
      ConnectivityStatus.instance.startAutoProbe(
        () => client.dio.get<dynamic>(
          ApiPaths.storeLinks,
          options: Options(extra: const {'fresh': true}),
        ),
      );
      if (kDemoPlayback && demo != null) {
        final r = demo['responses'];
        client.dio.interceptors.insert(
          0,
          DemoPlayback(r is Map<String, dynamic> ? r : {}),
        );
      } else if (kDebugMode) {
        client.dio.interceptors.add(ApiRecorder(() => store.user));
      }
      return client;
    })
    ..registerLazySingleton<BrandingRepository>(
      () => BrandingRepository(sl(), sl()),
    )
    ..registerLazySingleton<StoreLinksRepository>(
      () => StoreLinksRepository(sl()),
    )
    ..registerLazySingleton<OnboardingRepository>(
      () => OnboardingRepository(sl()),
    )
    ..registerLazySingleton<AuthRepository>(() => AuthRepository(sl(), sl()))
    ..registerLazySingleton<HomeRepository>(() => HomeRepository(sl()))
    ..registerLazySingleton<OnlineStoreRepository>(
      () => OnlineStoreRepository(sl()),
    )
    ..registerLazySingleton<VehiclesRepository>(() => VehiclesRepository(sl()))
    // App-lifetime blocs + THE router, created exactly once. Keeping them in
    // DI (not in a widget's build) means a locale/theme/brand change rebuilds
    // the UI in place — navigation stack and screen state survive, like the
    // website's instant language toggle.
    ..registerLazySingleton<ThemeCubit>(
      () => ThemeCubit(sl(), sl(), fixedBrand: brand),
    )
    ..registerLazySingleton<StoreLinksCubit>(() => StoreLinksCubit(sl()))
    ..registerLazySingleton<LocaleCubit>(
      () => LocaleCubit(sl(), system: LocaleCubit.deviceLocale),
    )
    ..registerLazySingleton<AuthBloc>(() {
      SessionExpiry.onExpired = () =>
          sl<AuthBloc>().add(const AuthSignOutRequested());
      return AuthBloc(sl(), sl(), onSignedOut: wipeSessionData);
    })
    ..registerLazySingleton<AppLockCubit>(() => AppLockCubit(sl(), sl()))
    ..registerLazySingleton<BiometricSignIn>(
      () => BiometricSignIn(sl(), sl()),
    )
    ..registerLazySingleton<ActiveCarCubit>(() => ActiveCarCubit(prefs))
    ..registerLazySingleton<FavoritesCubit>(() => FavoritesCubit(sl()))
    ..registerLazySingleton<CartCubit>(() => CartCubit(sl(), sl(), sl()))
    ..registerLazySingleton<PartsCartCubit>(() => PartsCartCubit(sl()))
    ..registerLazySingleton<MenuCubit>(MenuCubit.new)
    ..registerLazySingleton<NotificationsCubit>(() => NotificationsCubit(prefs))
    // App-wide profile photo: the side menu and the home app bar render long
    // before the profile screen exists, so the blob is fetched once here.
    ..registerLazySingleton<AvatarCubit>(() => AvatarCubit(sl()))
    ..registerLazySingleton<GoRouter>(() {
      final router = buildRouter(authBloc: sl(), store: sl());
      // Screen views: route names / patterns only (consent-gated).
      ScreenViews.attach(router);
      return router;
    });
}


/// The platform the config is asked for ('ios' | 'android').
String get remoteConfigPlatform =>
    defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';

/// Remote config (docs/REMOTE_CONFIG_SPEC.md), started by the app's
/// bootstrap only (tests that call [setupInjector] get none, so every
/// remote slot draws nothing there). The saved copy / bundled defaults are
/// applied at once; the first request runs after the first frame.
Future<void> startRemoteConfig() async {
  final prefs = await SharedPreferences.getInstance();
  try {
    AppVersionInfo.version = (await PackageInfo.fromPlatform()).version;
  } catch (_) {
    AppVersionInfo.version = '';
  }
  await SoftUpdateLine.load();
  final platform = remoteConfigPlatform;
  AppVersionInfo.fallbackStoreUrl = () => sl
      .get<StoreLinksCubit>()
      .state
      ?.urlFor(appBrand, isIos: platform == 'ios');
  PopupPresenter.audience = () {
    final auth = sl<AuthBloc>().state;
    return PopupAudienceContext(
      signedIn: auth.status == AuthStatus.authenticated,
      cityId: auth.user?.cityId,
      brand: appBrand,
      platform: platform,
      appVersion: AppVersionInfo.version,
    );
  };
  final cubit = RemoteConfigCubit(
    RemoteConfigRepository(
      sl<ApiClient>(),
      prefs,
      brand: appBrand,
      platform: platform,
    ),
    StaffPreviewStore(prefs),
    appVersion: () async => AppVersionInfo.version,
    lang: () => sl<LocaleCubit>().state.languageCode,
  );
  if (sl.isRegistered<RemoteConfigCubit>()) {
    sl.unregister<RemoteConfigCubit>();
  }
  sl.registerSingleton<RemoteConfigCubit>(cubit);
  RemoteConfigCubit.instance = cubit;
  cubit.start();
}
