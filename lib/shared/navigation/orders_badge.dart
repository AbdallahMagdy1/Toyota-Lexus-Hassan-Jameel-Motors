import 'package:flutter/widgets.dart';

import '../../app/router/routes.dart';
import '../../core/config/feature_switches.dart';
import '../../features/account/domain/account_models.dart';

/// The «طلباتي» tab badge (boards Main, iPad_*, Duo_*: «طلباتي 1»): the
/// signed-in customer's active orders, from the planned
/// `activeOrdersCount` on home-state. Always 0 while
/// FeatureFlags.ordersBadge is off. Contract:
/// docs/integration/orders_badge.md.
abstract final class OrdersBadge {
  static final count = ValueNotifier<int>(0);

  /// Called by the registered home after every load.
  static void syncFrom(HomeState home) {
    count.value = FeatureSwitches.ordersBadge
        ? (home.activeOrdersCount ?? 0).clamp(0, 99)
        : 0;
  }

  static void clear() => count.value = 0;
}

/// Builds one nav tab with its badge count. Only the orders tab of a
/// signed-in customer listens (flag on); every other tab — and every tab
/// while the flag is off — is built once with 0, exactly as before.
final class OrdersBadgeBuilder extends StatelessWidget {
  const OrdersBadgeBuilder({
    super.key,
    required this.route,
    required this.registered,
    required this.builder,
  });

  final String route;
  final bool registered;
  final Widget Function(int badge) builder;

  @override
  Widget build(BuildContext context) {
    if (!FeatureSwitches.ordersBadge ||
        !registered ||
        route != Routes.tracking) {
      return builder(0);
    }
    return ValueListenableBuilder<int>(
      valueListenable: OrdersBadge.count,
      builder: (context, n, _) => builder(n),
    );
  }
}
