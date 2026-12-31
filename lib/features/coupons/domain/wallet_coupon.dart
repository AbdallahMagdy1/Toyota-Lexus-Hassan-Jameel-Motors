import 'package:equatable/equatable.dart';

import '../../offers/domain/offer_time.dart'
    show parseRiyadhDate, riyadhDaysUntil;
import 'coupon_models.dart';

String? _s(dynamic v) => v?.toString();
int? _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v');
double? _d(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v');
/// Coupon dates are Saudi wall-clock (see [parseRiyadhDate]).
DateTime? _date(dynamic v) => parseRiyadhDate(v);

/// Where a coupon can be spent — drives the «استخدمها» destination.
enum CouponScope {
  parts,
  maintenance,
  protection,
  unknown;

  /// Wire code (CouponBanner.couponType): SP spare parts, MN maintenance,
  /// PR protection.
  static CouponScope fromType(String? type) => switch (type?.toUpperCase()) {
    'SP' => CouponScope.parts,
    'MN' => CouponScope.maintenance,
    'PR' => CouponScope.protection,
    _ => CouponScope.unknown,
  };
}

/// One coupon on the «قسائمي» screen (board Coupons): value, title, the
/// "expires · applies to" line, the code and a "use it" action.
///
/// Today it is built from the existing home-banner coupons
/// ([WalletCoupon.fromBanner], no expiry / minimum known). The planned
/// per-user wallet endpoint returns the full row ([WalletCoupon.fromJson]);
/// fields the backend does not send stay null and their UI is hidden.
final class WalletCoupon extends Equatable {
  const WalletCoupon({
    required this.couponId,
    this.code,
    this.couponType,
    this.discountType,
    this.discountValue,
    this.titleAr,
    this.titleEn,
    this.subtitleAr,
    this.subtitleEn,
    this.expiresAt,
    this.minOrder,
    this.vehicleAr,
    this.vehicleEn,
  });

  final int couponId;
  final String? code;
  final String? couponType; // SP | MN | PR
  final String? discountType; // P (percent) | AT | AP (amount)
  final double? discountValue;
  final String? titleAr;
  final String? titleEn;
  final String? subtitleAr;
  final String? subtitleEn;

  /// Wallet endpoint only (null from home banners → hidden).
  final DateTime? expiresAt;

  /// Wallet endpoint only: minimum order total in SAR (null → hidden).
  final double? minOrder;

  /// Short vehicle label ("كامري"), from the first supported vehicle.
  final String? vehicleAr;
  final String? vehicleEn;

  CouponScope get scope => CouponScope.fromType(couponType);

  bool get isPercent => (discountType ?? '').toUpperCase() == 'P';

  String title(String lang) =>
      (lang == 'ar' ? titleAr : titleEn) ?? titleEn ?? titleAr ?? '';
  String subtitle(String lang) =>
      (lang == 'ar' ? subtitleAr : subtitleEn) ??
      subtitleEn ??
      subtitleAr ??
      '';
  String vehicle(String lang) =>
      (lang == 'ar' ? vehicleAr : vehicleEn) ?? vehicleEn ?? vehicleAr ?? '';

  /// Whole days left until [expiresAt] (0 = today), or null when unknown.
  int? daysLeft(DateTime now) {
    final e = expiresAt;
    if (e == null) return null;
    final d = riyadhDaysUntil(e, now);
    return d < 0 ? -1 : d;
  }

  bool renderableAt(DateTime now) =>
      (code ?? '').isNotEmpty && (daysLeft(now) ?? 0) >= 0;

  factory WalletCoupon.fromBanner(CouponBanner b) {
    final v = b.vehicles.isEmpty ? null : b.vehicles.first;
    return WalletCoupon(
      couponId: b.couponId,
      code: b.code,
      couponType: b.couponType,
      discountType: b.discountType,
      discountValue: b.discountValue,
      titleAr: b.titleAr,
      titleEn: b.titleEn,
      subtitleAr: b.subtitleAr,
      subtitleEn: b.subtitleEn,
      vehicleAr: v?.groupAr,
      vehicleEn: v?.groupEn,
    );
  }

  /// Planned GET /api/app/coupons/wallet row (see integration note).
  factory WalletCoupon.fromJson(Map<String, dynamic> j) => WalletCoupon(
    couponId: _i(j['couponId']) ?? 0,
    code: _s(j['code']),
    couponType: _s(j['couponType']),
    discountType: _s(j['discountType']),
    discountValue: _d(j['discountValue']),
    titleAr: _s(j['titleAr']),
    titleEn: _s(j['titleEn']),
    subtitleAr: _s(j['subtitleAr']),
    subtitleEn: _s(j['subtitleEn']),
    expiresAt: _date(j['expiresAt']),
    minOrder: _d(j['minOrder']),
    vehicleAr: _s(j['vehicleAr']),
    vehicleEn: _s(j['vehicleEn']),
  );

  @override
  List<Object?> get props => [couponId, code];
}

/// Planned POST /api/app/coupons/redeem verdict: adds a typed code to the
/// user's wallet. [coupon] is the added row when [valid].
final class CouponRedeemResult extends Equatable {
  const CouponRedeemResult({this.valid = false, this.coupon, this.reason});

  static const CouponRedeemResult invalid = CouponRedeemResult();

  final bool valid;
  final WalletCoupon? coupon;

  /// not_found | expired | already_redeemed | not_eligible (display hint).
  final String? reason;

  factory CouponRedeemResult.fromJson(Map<String, dynamic> j) =>
      CouponRedeemResult(
        valid: j['valid'] == true,
        coupon: j['coupon'] is Map<String, dynamic>
            ? WalletCoupon.fromJson(j['coupon'] as Map<String, dynamic>)
            : null,
        reason: _s(j['reason']),
      );

  @override
  List<Object?> get props => [valid, coupon, reason];
}
