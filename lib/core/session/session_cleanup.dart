import 'package:shared_preferences/shared_preferences.dart';

import '../../features/account/bloc/active_car_cubit.dart';
import '../../features/account/data/account_repository.dart';
import '../../features/cart/bloc/cart_cubit.dart';
import '../../features/notifications/local_reminders.dart';
import '../../features/notifications/notifications.dart';
import '../../features/online_store/bloc/collections_cubits.dart';
import '../../features/parts/bloc/parts_cart_cubit.dart';
import '../../features/settings/data/app_preferences.dart';
import '../di/injector.dart';
import '../network/swr_cache.dart';
import '../platform/home_surfaces.dart';
import '../storage/local_store.dart';

/// Runs after every sign-out (AuthBloc.onSignedOut): wipes what belonged to
/// the account from disk, memory, the home-screen widgets and any running
/// Live Activity, so the next person using this phone sees none of it.
/// Server-side copies (the account cart, favourites) are untouched.
Future<void> wipeSessionData() async {
  await sl<LocalStore>().clearPersonalData();
  try {
    await SwrCacheInterceptor.clear(await SharedPreferences.getInstance());
  } catch (_) {}
  AccountRepository.clearMemory();

  sl<CartCubit>().resetLocal();
  sl<FavoritesCubit>().resetLocal();
  sl<PartsCartCubit>().clear();
  sl<ActiveCarCubit>().reset();
  await sl<NotificationsCubit>().clear();
  sl<AppPreferences>().resetForSignOut();

  // The account's car-paperwork reminders must not fire for the next
  // person on this phone, nor the account's wallet-coupon expiry reminders.
  // Offer reminders are not personal and stay.
  await LocalReminders.cancelWhere(
    (k) => k.startsWith('car:') || k.startsWith('coupon:'),
  );

  await HomeSurfaces.clear();
}
