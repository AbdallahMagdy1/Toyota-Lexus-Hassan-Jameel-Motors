import 'package:flutter/material.dart';

import '../../../core/config/feature_switches.dart';
import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../data/parts_repository.dart';
import '../domain/parts_cart_models.dart';
import '../domain/parts_pickup.dart';
import '../../../core/design/tokens.dart';
import '../../../shared/icons/hj_icons.dart';

/// Loads the pickup estimate (FeatureFlags.partsPickupEstimate); never
/// requests while the flag is off.
abstract final class PickupEstimates {
  /// Test seam.
  @visibleForTesting
  static Future<PartsPickupEstimate?> Function(
    String? branchId,
    List<PartsCartItem> items,
  )? loaderOverride;

  static Future<PartsPickupEstimate?> load(
    String? branchId,
    List<PartsCartItem> items,
  ) {
    if (!FeatureSwitches.partsPickupEstimate || items.isEmpty) {
      return Future.value();
    }
    final o = loaderOverride;
    if (o != null) return o(branchId, items);
    return PartsRepository(sl<ApiClient>()).pickupEstimate(
      branchId: branchId,
      products: [
        for (final i in items)
          {'id': i.productId ?? i.guid, 'quantity': i.qty},
      ],
    );
  }
}

/// Board Checkout: under the order lines, «الاستلام من فرع الخبر · جاهز
/// الأربعاء 21 أكتوبر». Nothing (and no request) while the flag is off.
final class CartPickupLine extends StatefulWidget {
  const CartPickupLine({super.key, required this.items, this.now});

  final List<PartsCartItem> items;
  final DateTime? now;

  @override
  State<CartPickupLine> createState() => _CartPickupLineState();
}

final class _CartPickupLineState extends State<CartPickupLine> {
  PartsPickupEstimate? _e;
  String _key = '';

  String get _itemsKey =>
      [for (final i in widget.items) '${i.productId ?? i.guid}x${i.qty}'].join(',');

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void didUpdateWidget(CartPickupLine old) {
    super.didUpdateWidget(old);
    if (_itemsKey != _key) _fetch();
  }

  void _fetch() {
    if (!FeatureSwitches.partsPickupEstimate) return;
    final key = _itemsKey;
    _key = key;
    PickupEstimates.load(null, widget.items).then((e) {
      if (mounted && key == _key) setState(() => _e = e);
    });
  }

  @override
  Widget build(BuildContext context) {
    final e = _e;
    if (!FeatureSwitches.partsPickupEstimate || e == null) {
      return const SizedBox.shrink();
    }
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final branch = e.branch(lang);
    final when = pickupWhen(t, e.readyAt, lang, now: widget.now);
    return Padding(
      padding: EdgeInsets.only(bottom: context.rs(14)),
      child: Row(
        children: [
          HjGlyphIcon(HjGlyph.store, size: IconSizes.m, color: scheme.onSurfaceVariant),
          SizedBox(width: context.rs(8)),
          Expanded(
            child: Text(
              branch.isEmpty
                  ? '${t.pcBranchPickupLine} · $when'
                  : t.pcPickupFromReady(branch, when),
              style: TextStyle(
                fontSize: context.rf(TypeScale.small),
                height: 1.5,
                color: scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
