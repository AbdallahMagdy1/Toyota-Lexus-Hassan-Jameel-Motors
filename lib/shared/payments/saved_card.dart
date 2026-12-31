import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../core/config/feature_switches.dart';
import '../../core/di/injector.dart';
import '../../core/network/api_client.dart';
import '../../features/auth/bloc/auth_bloc.dart';
import '../../l10n/app_localizations.dart';

/// A card the customer saved with the payment gateway (board pay methods:
/// «محفوظة: مدى •••• 4821»). Only the brand and the last four digits ever
/// reach the app.
@immutable
final class SavedPayCard {
  const SavedPayCard({required this.brand, required this.last4});

  /// `mada` | `visa` | `master` | other (shown as sent).
  final String brand;
  final String last4;

  /// One row of `GET /api/app/payments/saved-cards`; null when unusable.
  static SavedPayCard? fromJson(Map<String, dynamic> j) {
    final last4 = '${j['last4'] ?? ''}'.trim();
    final brand = '${j['brand'] ?? ''}'.trim().toLowerCase();
    if (!RegExp(r'^\d{4}$').hasMatch(last4) || brand.isEmpty) return null;
    return SavedPayCard(brand: brand, last4: last4);
  }

  /// The default card of the list (else the first usable one).
  static SavedPayCard? pick(List<dynamic> rows) {
    final maps = rows.whereType<Map<String, dynamic>>().toList();
    final ordered = [
      ...maps.where((m) => m['isDefault'] == true),
      ...maps.where((m) => m['isDefault'] != true),
    ];
    for (final m in ordered) {
      final c = fromJson(m);
      if (c != null) return c;
    }
    return null;
  }

  /// «مدى» / «فيزا» / «ماستركارد».
  String brandName(AppLocalizations t) => switch (brand) {
    'mada' => t.pmBrandMada,
    'visa' => t.pmBrandVisa,
    'master' || 'mastercard' => t.pmBrandMaster,
    _ => brand,
  };

  @override
  bool operator ==(Object other) =>
      other is SavedPayCard && other.brand == brand && other.last4 == last4;

  @override
  int get hashCode => Object.hash(brand, last4);
}

/// The signed-in customer's saved card, loaded once per user while
/// [FeatureSwitches.savedPaymentCards] is on (no request otherwise).
/// Contract: docs/integration/saved_pay_card.md.
abstract final class SavedPayCards {
  static const path = '/api/app/payments/saved-cards';

  /// Null = none (or not loaded / flag off): the card row keeps its
  /// «مدى أو فيزا أو ماستركارد» caption.
  static final current = ValueNotifier<SavedPayCard?>(null);
  static int? _loadedFor;

  static Future<void> ensureLoaded(ApiClient api, int userId) async {
    if (!FeatureSwitches.savedPaymentCards || _loadedFor == userId) return;
    _loadedFor = userId;
    try {
      final res = await api.get<dynamic>(path);
      final d = res.data;
      current.value = res.statusCode == 200 && d is List
          ? SavedPayCard.pick(d)
          : null;
    } on DioException {
      current.value = null;
      _loadedFor = null;
    }
  }

  /// [ensureLoaded] for the signed-in user (guests: nothing).
  static void ensureLoadedForSession() {
    if (!FeatureSwitches.savedPaymentCards ||
        !sl.isRegistered<AuthBloc>() ||
        !sl.isRegistered<ApiClient>()) {
      return;
    }
    final user = sl<AuthBloc>().state.user;
    if (user == null) {
      // Called from build: never notify listeners synchronously.
      if (_loadedFor != null || current.value != null) {
        Future.microtask(clear);
      }
      return;
    }
    ensureLoaded(sl<ApiClient>(), user.userId).ignore();
  }

  /// Sign-out / user switch.
  static void clear() {
    _loadedFor = null;
    current.value = null;
  }
}
