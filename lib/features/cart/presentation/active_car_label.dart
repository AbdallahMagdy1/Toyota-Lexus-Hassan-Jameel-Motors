import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../account/bloc/active_car_cubit.dart';
import '../../account/data/account_repository.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../settings/bloc/theme_cubit.dart';

/// «{model} {year}» of the signed-in user's active car for this brand —
/// the same source as the store's personalised parts title (cached home +
/// ActiveCarCubit, no request). Null for guests or an empty garage.
String? activeCarLabel(BuildContext context) {
  // Outside the app shell (tests, previews) the blocs may be absent:
  // the generic «لسيارتك» copy is the right fallback, never a crash.
  try {
    return _activeCarLabel(context);
  } on ProviderNotFoundException {
    return null;
  }
}

String? _activeCarLabel(BuildContext context) {
  final user = context.select((AuthBloc b) => b.state.user);
  if (user == null) return null;
  final home = AccountRepository(sl<ApiClient>()).cachedHome(user.userId);
  if (home == null) return null;
  final car = resolveActiveCar(
    home.garage,
    context.watch<ThemeCubit>().state.brandKey,
    context.watch<ActiveCarCubit>().state,
  );
  if (car == null) return null;
  final lang = Localizations.localeOf(context).languageCode;
  final label = car.carLine(lang);
  return label.isEmpty ? null : label;
}
