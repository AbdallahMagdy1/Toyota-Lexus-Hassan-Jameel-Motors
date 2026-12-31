import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/storage/local_store.dart';
import '../domain/parts_cart_models.dart';
import '../../../core/analytics/funnel_events.dart';

/// The dedicated spare-parts cart — separate from the vehicles cart, exactly
/// like the website's /parts/cart. Local storage is the source of truth; the
/// backend only sees the cart at checkout (Site_SpareParts_Payment).
final class PartsCartCubit extends Cubit<List<PartsCartItem>> {
  PartsCartCubit(this._store) : super(_read(_store));

  final LocalStore _store;

  static List<PartsCartItem> _read(LocalStore store) => store.partsCart
      .map((s) {
        try {
          return PartsCartItem.fromJson(jsonDecode(s) as Map<String, dynamic>);
        } catch (_) {
          return null;
        }
      })
      .whereType<PartsCartItem>()
      .toList();

  int get count => state.fold(0, (s, i) => s + i.qty);

  double get subtotal => state.fold(0, (s, i) => s + i.lineTotal);

  bool contains(String guid) => state.any((i) => i.guid == guid);

  /// Parts to fit at the next service visit (FeatureFlags.partInstallAddon)
  /// — the booking flow attaches these to the appointment.
  List<PartsCartItem> get pendingInstalls =>
      state.where((i) => i.installWithService).toList();

  void add(PartsCartItem item) {
    final existing = state.indexWhere((i) => i.guid == item.guid);
    final next = [...state];
    if (existing >= 0) {
      final was = next[existing];
      // The fresher stock figure (this add) caps the merged line.
      final merged = PartsCartItem.fromJson({
        ...was.toJson(),
        'stockQty': item.stockQty ?? was.stockQty,
        'leadDays': item.leadDays ?? was.leadDays,
      });
      next[existing] = merged.copyWith(
        qty: merged.clampQty(was.qty + item.qty),
        // Choosing fitting on a second add keeps it for the line.
        installWithService: was.installWithService || item.installWithService,
        installPrice: item.installPrice ?? was.installPrice,
      );
    } else {
      next.add(item.copyWith(qty: item.clampQty(item.qty)));
    }
    _emit(next);
    FunnelEvents.addToCart(
      partNo: item.productNo,
      price: item.price,
      qty: item.qty,
    );
  }

  /// Never below 1, never above the stock when the rest has no lead time
  /// (over-ordering failed at checkout or became a back-order surprise).
  void setQty(String guid, int qty) {
    if (qty < 1) return;
    _emit([
      for (final i in state)
        i.guid == guid ? i.copyWith(qty: i.clampQty(qty)) : i,
    ]);
  }

  void remove(String guid) =>
      _emit(state.where((i) => i.guid != guid).toList());

  void clear() => _emit(const []);

  void _emit(List<PartsCartItem> next) {
    _store.setPartsCart(next.map((i) => jsonEncode(i.toJson())).toList());
    emit(next);
  }
}
