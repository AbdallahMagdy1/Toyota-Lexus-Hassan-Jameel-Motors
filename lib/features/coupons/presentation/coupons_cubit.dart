import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/coupon_wallet_repository.dart';
import '../domain/wallet_coupon.dart';

/// List part of the «قسائمي» screen.
sealed class CouponsListState extends Equatable {
  const CouponsListState();
  @override
  List<Object?> get props => const [];
}

final class CouponsLoading extends CouponsListState {
  const CouponsLoading();
}

final class CouponsError extends CouponsListState {
  const CouponsError();
}

/// Loaded; [coupons] may be empty (→ empty state).
final class CouponsLoaded extends CouponsListState {
  const CouponsLoaded(this.coupons);
  final List<WalletCoupon> coupons;
  @override
  List<Object?> get props => [coupons];
}

/// The enter-code field's state.
sealed class RedeemState extends Equatable {
  const RedeemState();
  @override
  List<Object?> get props => const [];
}

final class RedeemIdle extends RedeemState {
  const RedeemIdle();
}

final class RedeemChecking extends RedeemState {
  const RedeemChecking();
}

final class RedeemApplied extends RedeemState {
  const RedeemApplied(this.code, {this.couponId});
  final String code;

  /// The added coupon (highlighted «أُضيفت الآن» in the list).
  final int? couponId;
  @override
  List<Object?> get props => [code, couponId];
}

final class RedeemInvalid extends RedeemState {
  const RedeemInvalid(this.reason);
  final String? reason;
  @override
  List<Object?> get props => [reason];
}

final class CouponsState extends Equatable {
  const CouponsState({
    this.list = const CouponsLoading(),
    this.redeem = const RedeemIdle(),
  });

  final CouponsListState list;
  final RedeemState redeem;

  CouponsState copyWith({CouponsListState? list, RedeemState? redeem}) =>
      CouponsState(list: list ?? this.list, redeem: redeem ?? this.redeem);

  @override
  List<Object?> get props => [list, redeem];
}

final class CouponsCubit extends Cubit<CouponsState> {
  CouponsCubit(this._repo, {required this.brand, DateTime Function()? now})
    : _now = now ?? DateTime.now,
      super(const CouponsState());

  final CouponWalletRepository _repo;

  /// 1 = Toyota, 2 = Lexus.
  final int brand;
  final DateTime Function() _now;

  Future<void> load() async {
    emit(state.copyWith(list: const CouponsLoading()));
    try {
      final all = await _repo.myCoupons(brand: brand);
      if (isClosed) return;
      final now = _now();
      emit(
        state.copyWith(
          list: CouponsLoaded(
            all.where((c) => c.renderableAt(now)).toList(growable: false),
          ),
        ),
      );
    } catch (_) {
      if (isClosed) return;
      emit(state.copyWith(list: const CouponsError()));
    }
  }

  Future<void> redeem(String raw) async {
    final code = raw.trim().toUpperCase();
    if (code.isEmpty || state.redeem is RedeemChecking) return;
    emit(state.copyWith(redeem: const RedeemChecking()));
    final res = await _repo.redeem(code: code, brand: brand);
    if (isClosed) return;
    if (!res.valid) {
      emit(state.copyWith(redeem: RedeemInvalid(res.reason)));
      return;
    }
    final added = res.coupon;
    final list = state.list;
    final next = added != null && list is CouponsLoaded
        ? CouponsLoaded([
            added,
            ...list.coupons.where((c) => c.couponId != added.couponId),
          ])
        : list;
    emit(
      CouponsState(
        list: next,
        redeem: RedeemApplied(code, couponId: added?.couponId),
      ),
    );
  }

  /// Typing again clears an invalid verdict (an applied coupon stays
  /// highlighted in the list).
  void editing() {
    if (state.redeem is RedeemInvalid) {
      emit(state.copyWith(redeem: const RedeemIdle()));
    }
  }
}
