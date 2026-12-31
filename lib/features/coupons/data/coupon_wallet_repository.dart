import 'package:dio/dio.dart';

import '../../../core/config/feature_flags.dart';
import '../../../core/network/api_client.dart';
import '../domain/wallet_coupon.dart';
import 'coupons_repository.dart';

/// The «قسائمي» data source. Existing calls (home banners) are reused
/// unchanged; the per-user wallet and code-redeem endpoints are planned and
/// only called when their [FeatureFlags] are on (integration note:
/// docs/integration/coupons.md).
class CouponWalletRepository {
  CouponWalletRepository(this._api) : _coupons = CouponsRepository(_api);

  final ApiClient _api;
  final CouponsRepository _coupons;

  /// Planned: GET — the signed-in user's coupons (with expiry / minimum).
  static const walletPath = '/api/app/coupons/wallet';

  /// Planned: POST {code, brand} — validate a typed code and add it.
  static const redeemPath = '/api/app/coupons/redeem';

  /// Coupons to list. Flag off → the brand's active home-banner coupons
  /// (existing endpoint, no expiry known). Throws on a wallet network error
  /// so the screen can offer retry.
  Future<List<WalletCoupon>> myCoupons({required int brand}) async {
    if (FeatureFlags.couponWallet) {
      final res = await _api.get<List<dynamic>>(
        walletPath,
        query: {'brand': brand},
      );
      return (res.data ?? [])
          .whereType<Map<String, dynamic>>()
          .map(WalletCoupon.fromJson)
          .toList();
    }
    final banners = await _coupons.homeBannersOrThrow(brand: brand);
    return banners.map(WalletCoupon.fromBanner).toList();
  }

  /// Redeem a typed code. Only reachable with [FeatureFlags.couponRedeem]
  /// on (the field is hidden otherwise). Network failures → invalid.
  Future<CouponRedeemResult> redeem({
    required String code,
    required int brand,
  }) async {
    if (!FeatureFlags.couponRedeem) return CouponRedeemResult.invalid;
    try {
      final res = await _api.post<Map<String, dynamic>>(
        redeemPath,
        body: {'code': code, 'brand': brand},
      );
      return res.data == null
          ? CouponRedeemResult.invalid
          : CouponRedeemResult.fromJson(res.data!);
    } on DioException {
      return CouponRedeemResult.invalid;
    }
  }
}
