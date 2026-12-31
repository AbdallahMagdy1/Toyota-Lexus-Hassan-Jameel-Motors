import 'package:equatable/equatable.dart';

import '../../home/domain/home_models.dart';
import 'cart_item.dart';

/// What a fresh look at the live online list says about one cart line.
enum CartLineStatus { unchanged, priceChanged, unavailable }

final class CartLineCheck extends Equatable {
  const CartLineCheck(this.status, {this.oldPrice, this.newPrice});

  final CartLineStatus status;

  /// The price the car was added at (shown as «كان …» when it changed).
  final double? oldPrice;

  /// Today's price from the live list.
  final double? newPrice;

  @override
  List<Object?> get props => [status, oldPrice, newPrice];
}

/// The cart stores each car's price at the moment it was added. When the
/// cart opens, the lines are compared with the live online list:
///  * a car that is no longer listed → [CartLineStatus.unavailable];
///  * a listed car whose price moved by at least one riyal →
///    [CartLineStatus.priceChanged] (old and new price);
///  * everything else → unchanged.
///
/// An empty [live] list means "could not load" (the repository returns an
/// empty list on any failure), never "everything sold out": no verdicts
/// are given then, so a network drop never marks the whole cart gone.
Map<String, CartLineCheck> recheckCart(
  List<CartItem> items,
  List<OnlineVehicle> live,
) {
  if (live.isEmpty) return const {};
  final bySlug = {
    for (final v in live)
      if ((v.slug ?? '').isNotEmpty) v.slug!: v,
  };
  final out = <String, CartLineCheck>{};
  for (final item in items) {
    final v = bySlug[item.slug];
    if (v == null) {
      out[item.slug] = const CartLineCheck(CartLineStatus.unavailable);
      continue;
    }
    final now = v.minPrice;
    final was = item.price;
    final moved =
        now != null &&
        now > 0 &&
        was != null &&
        was > 0 &&
        (now - was).abs() >= 1;
    out[item.slug] = moved
        ? CartLineCheck(
            CartLineStatus.priceChanged,
            oldPrice: was,
            newPrice: now,
          )
        : const CartLineCheck(CartLineStatus.unchanged);
  }
  return out;
}
