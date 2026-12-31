import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../l10n/app_localizations.dart';
import '../../home/presentation/widgets/home_bits.dart' show softCardDecoration;
import '../../settings/bloc/theme_cubit.dart';
import '../../workshop/presentation/workshop_bits.dart' show brandInk;
import '../data/coupon_wallet_repository.dart';
import '../domain/wallet_coupon.dart';
import '../../../shared/widgets/copyable_value.dart';
import '../../../core/design/tokens.dart';
import '../../../shared/icons/hj_icons.dart';
import '../../../shared/remote/remote_slots.dart' show RemoteHomeSections;

/// The «اليوم» column's coupon row (boards iPad_Home, iPad_Portrait_Home,
/// iPad_Rail_Home): a tag glyph, «قسيمة نشطة», the coupon's title and
/// «OIL10 · تنتهي بعد 5 أيام», a chevron to «قسائمي». Uses the same
/// source as the wallet ([CouponWalletRepository.myCoupons]: the home
/// banners while FeatureFlags.couponWallet is off, so no new request);
/// the expiry shows only when the wallet row carries it. Nothing while the
/// user has no coupon to show.
final class DashActiveCouponCard extends StatefulWidget {
  const DashActiveCouponCard({super.key, this.repository});

  /// Test seam.
  final CouponWalletRepository? repository;

  @override
  State<DashActiveCouponCard> createState() => _DashActiveCouponCardState();
}

final class _DashActiveCouponCardState extends State<DashActiveCouponCard> {
  WalletCoupon? _coupon;
  int? _brand;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final brand = context.read<ThemeCubit>().state.brandKey == 'lexus' ? 2 : 1;
    if (brand != _brand) {
      _brand = brand;
      _load(brand);
    }
  }

  Future<void> _load(int brand) async {
    try {
      final repo = widget.repository ?? CouponWalletRepository(sl<ApiClient>());
      final now = DateTime.now();
      final list = await repo.myCoupons(brand: brand);
      final first = list.where((c) => c.renderableAt(now)).firstOrNull;
      if (mounted && brand == _brand) setState(() => _coupon = first);
    } catch (_) {
      // The card is a shortcut; a failed load just leaves it out.
      if (mounted && brand == _brand) setState(() => _coupon = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Remote `home.sections` (REMOTE_CONFIG_SPEC §3.5) may hide it.
    if (!RemoteHomeSections.visible('coupons')) return const SizedBox.shrink();
    final c = _coupon;
    if (c == null) return const SizedBox.shrink();
    return DashActiveCouponRow(
      coupon: c,
      now: DateTime.now(),
      onTap: () => context.push(Routes.coupons),
    );
  }
}

/// The row itself (data in, no loading): see [DashActiveCouponCard].
final class DashActiveCouponRow extends StatelessWidget {
  const DashActiveCouponRow({
    super.key,
    required this.coupon,
    required this.now,
    required this.onTap,
  });

  final WalletCoupon coupon;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final scheme = Theme.of(context).colorScheme;
    final title = coupon.title(lang).trim();
    final days = coupon.daysLeft(now);
    final caption = [
      (coupon.code ?? '').trim(),
      if (days != null && days >= 0) t.dashCouponEndsAfter(days),
    ].where((s) => s.isNotEmpty).join(' · ');
    return Semantics(
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          // Long-press copies the code (tap opens the coupon).
          onLongPress: (coupon.code ?? '').trim().isEmpty
              ? null
              : () => copyToClipboard(
                  context,
                  value: coupon.code!,
                  label: t.cpyCouponCode,
                ),
          child: Ink(
            decoration: softCardDecoration(context, radius: 22),
            padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 12, 14),
            child: Row(
              children: [
                HjGlyphIcon(
                  HjGlyph.offer,
                  size: 22,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.dashActiveCoupon,
                        // Board: the brand ink eyebrow (Toyota red, Lexus
                        // ink), like «بانتظار موافقتك».
                        style: TextStyle(
                          fontSize: TypeScale.small,
                          fontWeight: FontWeight.w700,
                          color: brandInk(context),
                        ),
                      ),
                      if (title.isNotEmpty)
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: TypeScale.bodyLarge,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      if (caption.isNotEmpty)
                        Text(
                          caption,
                          style: TextStyle(
                            fontSize: TypeScale.small,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Directionality.of(context) == TextDirection.rtl
                      ? Icons.chevron_left_rounded
                      : Icons.chevron_right_rounded,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
