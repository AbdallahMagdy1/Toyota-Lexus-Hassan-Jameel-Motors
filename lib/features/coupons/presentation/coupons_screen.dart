import '../../../core/theme/theme_factory.dart' show lineStrongOf;
import '../../../core/theme/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../protection/presentation/widgets/top_down_car.dart'
    show protBrandInk;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/config/feature_flags.dart';
import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/motion.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/back_header.dart';
import '../../home/presentation/widgets/home_bits.dart'
    show PriceText, RiyalText, formatPrice, riyalSpan;
import '../../settings/bloc/locale_cubit.dart';
import '../../settings/bloc/theme_cubit.dart';
import '../data/coupon_wallet_repository.dart';
import '../domain/wallet_coupon.dart';
import 'coupons_cubit.dart';
import '../../../shared/layout/fold_layout.dart' show wideLayoutAt;
import '../../../core/design/tokens.dart';
import '../../account/presentation/success_actions.dart' show addToCalendar;
import '../../notifications/local_reminders.dart';
import '../../../shared/icons/hj_icons.dart';
import '../../../core/theme/theme_pack.dart' show ThemePackDecor;
import '../../../shared/layout/text_lines.dart' show ButtonText, WordSafeText;

/// «قسائمي» (board Coupons / L_Coupons): the user's coupons — value,
/// title, "expires · applies to" line, code and «استخدمها» — plus the
/// enter-code field (behind [FeatureFlags.couponRedeem]).
final class CouponsScreen extends StatelessWidget {
  const CouponsScreen({
    super.key,
    this.repository,
    this.showRedeem = FeatureFlags.couponRedeem,
  });

  /// Injected in tests / previews; defaults to the live repository.
  final CouponWalletRepository? repository;

  /// Whether the enter-code field shows (flag; tests pass true).
  final bool showRedeem;

  @override
  Widget build(BuildContext context) {
    final brandKey = context.select((ThemeCubit c) => c.state.brandKey);
    final brand = brandKey == 'lexus' ? 2 : 1;
    return BlocProvider(
      key: ValueKey('coupons-$brandKey'),
      create: (_) => CouponsCubit(
        repository ?? CouponWalletRepository(sl<ApiClient>()),
        brand: brand,
      )..load(),
      child: CouponsView(showRedeem: showRedeem),
    );
  }
}

/// The screen body over a provided [CouponsCubit]. Phone: code field on
/// top, «قسائمك», the list (boards Coupons_*). ≥ 680 wide (fold / iPad):
/// the list on the start side and the code field in its own card on the
/// end side with a where-to-find hint (boards Fold_Coupons / iPad_Coupons).
final class CouponsView extends StatelessWidget {
  const CouponsView({super.key, required this.showRedeem});

  final bool showRedeem;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final list = context.select((CouponsCubit c) => c.state.list);
    final redeem = context.select((CouponsCubit c) => c.state.redeem);
    final lang = context.select((LocaleCubit c) => c.state.languageCode);
    final addedId = redeem is RedeemApplied ? redeem.couponId : null;

    List<Widget> listChildren({required bool withHeading}) => switch (list) {
      CouponsLoading() => [
        const Shimmer(
          child: Column(
            children: [
              SkeletonBox(height: 100, radius: 20),
              SizedBox(height: 12),
              SkeletonBox(height: 118, radius: 20),
            ],
          ),
        ),
      ],
      CouponsError() => [
        AppErrorState(
          compact: true,
          title: t.cpnsErrorTitle,
          retryLabel: t.cpnsRetry,
          onRetry: () => context.read<CouponsCubit>().load(),
        ),
      ],
      CouponsLoaded(:final coupons) when coupons.isEmpty => [
        CouponsEmpty(withRedeem: showRedeem),
      ],
      CouponsLoaded(:final coupons) => [
        if (withHeading)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(4, 8, 4, 14),
              child: _node(
                Text(
                  t.cpnsYours,
                  style: TextStyle(
                    fontSize: TypeScale.label,
                    height: 1.5,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        for (var i = 0; i < coupons.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          CouponCard(
            coupon: coupons[i],
            lang: lang,
            added: addedId != null && coupons[i].couponId == addedId,
          ),
        ],
      ],
    };

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, box) => wideLayoutAt(context, box.maxWidth)
                ? _WideHeader(
                    title: t.cpnsTitle,
                    count:
                        list is CouponsLoaded &&
                            MediaQuery.sizeOf(context).width >= 1000
                        ? list.coupons.length
                        : null,
                  )
                : BackHeader(title: t.cpnsTitle),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                final wide = wideLayoutAt(context, box.maxWidth);
                if (wide && showRedeem) {
                  final field = Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: Corners.card,
                    ),
                    padding: const EdgeInsets.all(18),
                    child: const CouponCodeField(withHint: true),
                  );
                  final bottom = MediaQuery.paddingOf(context).bottom + 24;
                  final list = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: listChildren(withHeading: false),
                  );
                  if (MediaQuery.sizeOf(context).width >= 1000) {
                    // Board iPad_Coupons: the main area runs 15 from the
                    // sidebar to 10 from the window edge here (board 16–898
                    // inside the shell's pane), 16 under the 56px header;
                    // columns 1fr | 360, 20 apart.
                    return RefreshIndicator(
                    onRefresh: context.read<CouponsCubit>().load,
                    child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsetsDirectional.fromSTEB(
                        15,
                        6,
                        10,
                        bottom,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: list),
                          const SizedBox(width: 20),
                          SizedBox(width: 360, child: field),
                        ],
                      ),
                    ),
                    );
                  }
                  // Board Fold_Coupons: two equal panes split at the hinge;
                  // the list pane padded 14 (start) / 12, the code pane
                  // 12 / 20 (end), 4 from the top.
                  return RefreshIndicator(
                    onRefresh: context.read<CouponsCubit>().load,
                    child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.only(top: 4, bottom: bottom),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsetsDirectional.fromSTEB(
                              14,
                              0,
                              12,
                              0,
                            ),
                            child: list,
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsetsDirectional.fromSTEB(
                              12,
                              0,
                              20,
                              0,
                            ),
                            child: field,
                          ),
                        ),
                      ],
                    ),
                  ),
                  );
                }
                return Align(
                  alignment: AlignmentDirectional.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: ReadableWidth.form),
                    child: RefreshIndicator(
                      onRefresh: context.read<CouponsCubit>().load,
                      child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      // Bottom: the shell's tab-bar clearance + home indicator.
                      padding: EdgeInsetsDirectional.fromSTEB(
                        16,
                        6,
                        16,
                        MediaQuery.paddingOf(context).bottom + 24,
                      ),
                      children: [
                        if (showRedeem) ...[
                          const CouponCodeField(),
                          const SizedBox(height: 12),
                        ],
                        ...listChildren(withHeading: showRedeem),
                      ],
                    ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Board Coupons_Empty: tag in a soft circle, title, body, «تصفّح العروض».
final class CouponsEmpty extends StatelessWidget {
  const CouponsEmpty({super.key, required this.withRedeem});

  final bool withRedeem;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(24, 60, 24, 0),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              shape: BoxShape.circle,
            ),
            child: HjGlyphIcon(
              HjGlyph.offer,
              size: 28,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          _node(
            Text(
              t.cpnsEmptyTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: TypeScale.title,
                height: 1.45,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 10),
          _node(
            Text(
              withRedeem ? t.cpnsEmptyBodyRedeem : t.cpnsEmptyBody,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: TypeScale.label,
                height: 1.7,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: 220,
            child: OutlinedButton(
              onPressed: () => context.go(Routes.offers),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(220, 52),
                backgroundColor: scheme.surface,
                foregroundColor: scheme.onSurface,
                side: BorderSide(color: scheme.outlineVariant),
                shape: RoundedRectangleBorder(
                  borderRadius: Corners.control,
                ),
              ),
              child: ButtonText(
                t.cpnsBrowseOffers,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: TypeScale.title,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One coupon row (board `coupon()`): value column | dashed divider |
/// title, line, code | «استخدمها».
final class CouponCard extends StatelessWidget {
  const CouponCard({
    super.key,
    required this.coupon,
    required this.lang,
    this.added = false,
  });

  final WalletCoupon coupon;
  final String lang;

  /// Just redeemed (board Coupons_Applied): brand ring + «أُضيفت الآن».
  final bool added;

  String? _route() => switch (coupon.scope) {
    CouponScope.parts => Routes.parts,
    CouponScope.maintenance => Routes.maintenance,
    CouponScope.protection => Routes.protection,
    CouponScope.unknown => null,
  };

  void _use(BuildContext context, String route) {
    final t = AppLocalizations.of(context);
    final code = coupon.code ?? '';
    final messenger = ScaffoldMessenger.maybeOf(context);
    Clipboard.setData(ClipboardData(text: code));
    HapticFeedback.selectionClick();
    context.go(route);
    messenger?.showSnackBar(SnackBar(content: Text(t.cpnsCopied(code))));
  }

  /// «ذكّرني»: a notification on this phone the day before the coupon's
  /// real expiry (LocalReminders, 10:00 Riyadh) — like the offer reminder.
  /// Notifications off → the calendar file, as before.
  Future<void> _remind(BuildContext context, DateTime at) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final box = context.findRenderObject();
    final origin = box is RenderBox && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    final name = coupon.title(lang).isEmpty
        ? (coupon.code ?? '')
        : coupon.title(lang);
    Future<void> calendar() async {
      final ok = await addToCalendar(
        title: t.cpnsReminderTitle(name),
        start: at,
        duration: const Duration(minutes: 30),
        details: (coupon.code ?? '').isEmpty ? null : coupon.code,
        origin: origin,
      );
      if (!ok) {
        messenger?.showSnackBar(SnackBar(content: Text(t.mbOpenFailed)));
      }
    }

    final r = await LocalReminders.schedule(
      key: 'coupon:${coupon.couponId}',
      at: at,
      title: t.cpnsReminderTitle(name),
      body: (coupon.code ?? '').isEmpty
          ? t.offersReminderBody
          : '${t.offersReminderBody} · ${coupon.code}',
      route: Routes.coupons,
    );
    switch (r) {
      case ReminderResult.scheduled:
        messenger?.showSnackBar(SnackBar(content: Text(t.rmdSet)));
      case ReminderResult.permissionDenied:
        messenger?.showSnackBar(
          SnackBar(
            content: Text(t.rmdDenied),
            action: SnackBarAction(label: t.mbAddToCalendar, onPressed: calendar),
          ),
        );
      case ReminderResult.unavailable:
        await calendar();
      case ReminderResult.tooLate:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink2 = scheme.onSurfaceVariant;
    final cap = TextStyle(fontSize: TypeScale.small, height: 1.5, color: ink2);
    final route = _route();

    // "expires in N days · for Camry" / "orders over ⃀600 · subtitle".
    final parts = <InlineSpan>[];
    void sep() {
      if (parts.isNotEmpty) parts.add(const TextSpan(text: ' · '));
    }

    final min = coupon.minOrder;
    if (min != null && min > 0) {
      parts
        ..add(TextSpan(text: '${t.cpnsMinOrder} '))
        ..add(
          TextSpan(
            children: [
              riyalSpan(fontSize: TypeScale.small, color: ink2),
              TextSpan(text: formatPrice(min)),
            ],
          ),
        );
    }
    final days = coupon.daysLeft(DateTime.now());
    if (days != null) {
      sep();
      parts.add(TextSpan(text: t.cpnsExpiresIn(days)));
    }
    final sub = coupon.subtitle(lang);
    final vehicle = coupon.vehicle(lang);
    if (sub.isNotEmpty) {
      sep();
      parts.add(TextSpan(text: sub));
    } else if (vehicle.isNotEmpty) {
      sep();
      parts.add(TextSpan(text: t.cpnsForVehicle(vehicle)));
    }

    final value = coupon.discountValue ?? 0;
    final Widget valueText = coupon.isPercent
        // «20%» is one word: it never splits (scales within the floor).
        ? WordSafeText(
            '${formatPrice(value)}%',
            maxLines: 1,
            textDirection: TextDirection.ltr,
            style: const TextStyle(fontSize: TypeScale.headline, fontWeight: FontWeight.w700),
          )
        : PriceText(
            price: value,
            currency: 'SAR',
            contactForPrice: '',
            fontSize: TypeScale.headline,
          );

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: Corners.card,
        border: isDark ? Border.all(color: scheme.outlineVariant) : null,
      ),
      // Board `.card.sel`: an inset 2px brand ring that doesn't move layout.
      foregroundDecoration: added
          ? BoxDecoration(
              borderRadius: Corners.card,
              border: Border.all(color: scheme.primary, width: 2),
            )
          : null,
      padding: const EdgeInsets.all(16),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              // The stub grows with the text (up to 112) so the value
              // keeps the user's size.
              width: MediaQuery.textScalerOf(context).scale(68).clamp(
                68,
                (MediaQuery.sizeOf(context).width * 0.24).clamp(68.0, 112.0),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Board: the value <b> keeps the body line-height (1.65).
                  _node(
                    DefaultTextStyle.merge(
                      style: const TextStyle(height: 1.65),
                      child: valueText,
                    ),
                  ),
                  _node(Text(t.cpnsOff, style: cap)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 11, end: 12),
              child: CustomPaint(
                size: const Size(1, double.infinity),
                painter: _DashPainter(
                  lineStrongOf(Theme.of(context).colorScheme),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (added)
                    // Board `.pill.ok` (final hj.css override): plain 13px
                    // bold text in the brand ink, no capsule.
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: _node(
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            t.cpnsAddedNow,
                            style: TextStyle(
                              fontSize: TypeScale.label,
                              height: 1.5,
                              fontWeight: FontWeight.w700,
                              color: protBrandInk(context),
                            ),
                          ),
                        ),
                      ),
                    ),
                  _node(
                    RiyalText(
                      coupon.title(lang).isEmpty
                          ? (coupon.code ?? '')
                          : coupon.title(lang),
                      style: const TextStyle(
                        fontSize: TypeScale.bodyLarge,
                        height: 1.65,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (parts.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    _node(Text.rich(TextSpan(children: parts), style: cap)),
                  ],
                  const SizedBox(height: 4),
                  _node(
                    Text(
                      coupon.code ?? '',
                      textDirection: TextDirection.ltr,
                      style: cap.copyWith(color: scheme.onSurface),
                    ),
                  ),
                  if (couponReminderAt(coupon.expiresAt, DateTime.now())
                      case final at?)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(TapTarget.min, TapTarget.min),
                          padding: EdgeInsets.zero,
                          foregroundColor: AppPalette.of(context).link,
                        ),
                        onPressed: () => _remind(context, at),
                        icon: const Icon(
                          Icons.notifications_active_outlined,
                          size: IconSizes.s,
                        ),
                        label: Text(
                          t.cpnsRemindMe,
                          style: const TextStyle(
                            fontSize: TypeScale.small,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (route != null)
              Center(
                child: Semantics(
                  hint: t.cpnsUseLabel(coupon.code ?? ''),
                  child: TextButton(
                    onPressed: () => _use(context, route),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(44, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      // Board `.link`: brand ink.
                      foregroundColor: AppPalette.of(context).link,
                    ),
                    // Style on the Text (not ButtonStyle.textStyle) so the
                    // app font family is inherited.
                    child: Text(
                      t.cpnsUse,
                      style: const TextStyle(
                        fontSize: TypeScale.label,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Own semantics node per line, so a screen reader steps through value,
/// title, conditions and code separately.
Widget _node(Widget child) => Semantics(container: true, child: child);

final class _DashPainter extends CustomPainter {
  const _DashPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (double y = 0; y < size.height; y += 6) {
      canvas.drawLine(
        Offset(.5, y),
        Offset(.5, (y + 3).clamp(0, size.height)),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

/// «رمز القسيمة» field + «تطبيق» (boards Coupons_Enter / _Applied /
/// _Invalid): the button is disabled while empty, filled once a code is
/// typed; invalid → 2px error border plus an icon + message (never color
/// alone); applied → field cleared and an «أُضيفت القسيمة …» snackbar.
final class CouponCodeField extends StatefulWidget {
  const CouponCodeField({super.key, this.withHint = false});

  /// Wide layouts: the where-to-find hint under the field.
  final bool withHint;

  @override
  State<CouponCodeField> createState() => _CouponCodeFieldState();
}

final class _CouponCodeFieldState extends State<CouponCodeField> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (_ctrl.text.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    context.read<CouponsCubit>().redeem(_ctrl.text);
  }

  void _onRedeem(BuildContext context, CouponsState state) {
    final r = state.redeem;
    if (r is! RedeemApplied) return;
    _ctrl.clear();
    setState(() {});
    HapticFeedback.lightImpact();
    final scheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        // Board: floats 108 above the bottom — above the tab bar, whose
        // clearance the shell adds to this page's bottom padding.
        margin: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          MediaQuery.paddingOf(context).bottom + 32,
        ),
        content: Row(
          children: [
            Icon(Icons.check_rounded, size: IconSizes.m, color: scheme.surface),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                AppLocalizations.of(context).cpnsApplied(r.code),
                style: const TextStyle(
                  fontSize: TypeScale.bodyLarge,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final redeem = context.select((CouponsCubit c) => c.state.redeem);
    final checking = redeem is RedeemChecking;
    final invalid = redeem is RedeemInvalid;
    final hasText = _ctrl.text.trim().isNotEmpty;
    final filled = hasText && !invalid;
    final lineStrong = lineStrongOf(scheme);
    // Board --brand-ink red: darker than scheme.error so the 13px message
    // keeps ≥4.5:1 on the page background.
    // Lexus (L_Coupons_Invalid): the shared `--err` red (#D7263D /
    // #FF6B78) with a 1px ring, as on its other error states.
    final toyota = isRedBrand(scheme);
    // Under an occasion pack the brand red keeps meaning "expired".
    final errorInk = toyota
        ? brandAccentInk(ThemePackDecor.of(context)?.brandScheme ?? scheme)
        : scheme.error;
    final double errorWidth = toyota ? 2 : 1;
    final radius = Corners.control;

    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: c, width: w),
    );

    const label = TextStyle(fontSize: TypeScale.title, fontWeight: FontWeight.w700);
    final Widget buttonChild = checking
        ? Semantics(
            label: t.cpnsApply,
            child: SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: filled ? scheme.onPrimary : null,
              ),
            ),
          )
        : Text(t.cpnsApply, style: label);
    final onApply = checking || !hasText ? null : _submit;

    return BlocListener<CouponsCubit, CouponsState>(
      listenWhen: (a, b) => a.redeem != b.redeem,
      listener: _onRedeem,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _node(
            Text(
              t.cpnsCodeLabel,
              style: const TextStyle(
                fontSize: TypeScale.label,
                height: 1.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  enabled: !checking,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.done,
                  autocorrect: false,
                  onChanged: (_) {
                    setState(() {});
                    context.read<CouponsCubit>().editing();
                  },
                  onSubmitted: (_) => _submit(),
                  style: const TextStyle(
                    fontSize: TypeScale.title,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .5,
                  ),
                  decoration: InputDecoration(
                    hintText: t.cpnsCodeHint,
                    hintStyle: TextStyle(
                      fontSize: TypeScale.bodyLarge,
                      fontWeight: FontWeight.w400,
                      color: scheme.onSurfaceVariant,
                    ),
                    constraints: const BoxConstraints(minHeight: 52),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    enabledBorder: invalid
                        ? border(errorInk, errorWidth)
                        : border(lineStrong),
                    disabledBorder: border(lineStrong),
                    // Owner decision: a focused field is never red unless
                    // the code is actually invalid.
                    focusedBorder: border(
                      invalid ? errorInk : scheme.onSurface,
                      2,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              filled
                  ? FilledButton(
                      onPressed: onApply,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(88, 52),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        backgroundColor: scheme.primary,
                        foregroundColor: scheme.onPrimary,
                        shape: RoundedRectangleBorder(borderRadius: radius),
                      ),
                      child: buttonChild,
                    )
                  : OutlinedButton(
                      onPressed: onApply,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(88, 52),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        backgroundColor: scheme.surface,
                        foregroundColor: scheme.onSurface,
                        disabledForegroundColor: scheme.onSurface.withValues(
                          alpha: .38,
                        ),
                        side: BorderSide(color: scheme.outlineVariant),
                        shape: RoundedRectangleBorder(borderRadius: radius),
                      ),
                      child: buttonChild,
                    ),
            ],
          ),
          AnimatedSize(
            duration: context.reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 200),
            alignment: AlignmentDirectional.topStart,
            child: invalid
                ? Semantics(
                    liveRegion: true,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(top: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Icon(
                              Icons.error_outline_rounded,
                              size: IconSizes.s,
                              color: errorInk,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              t.cpnsInvalid,
                              // 12px keeps the board's one-line message on
                              // a 390pt phone (13px wraps in the app font).
                              style: TextStyle(
                                fontSize: TypeScale.small,
                                height: 1.5,
                                fontWeight: FontWeight.w700,
                                color: errorInk,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
          if (widget.withHint) ...[
            const SizedBox(height: 12),
            _node(
              Text(
                t.cpnsWhereToFind,
                style: TextStyle(
                  fontSize: TypeScale.small,
                  height: 1.6,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Wide header (boards iPad_Coupons / Fold_Coupons): round back button,
/// then a start-aligned 24px title with the active-coupon count under it.
final class _WideHeader extends StatelessWidget {
  const _WideHeader({required this.title, this.count});

  final String title;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    // Board iPad: the header row starts 16 down; fold 6.
    final top = MediaQuery.sizeOf(context).width >= 1000 ? 16.0 : 6.0;
    return Padding(
      // Fold: the header sits 10 nearer the rail (board Fold_Coupons).
      padding: EdgeInsetsDirectional.fromSTEB(top > 6 ? 18 : 8, top, 16, 10),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Row(
          children: [
            Tooltip(
              message: MaterialLocalizations.of(context).backButtonTooltip,
              child: Material(
                color: scheme.surface,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => appBack(context),
                  child: const SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    header: true,
                    container: true,
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 24,
                        height: 1.15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (count != null && count! > 0)
                    _node(
                      Text(
                        t.cpnsActiveCount(count!),
                        style: TextStyle(
                          fontSize: TypeScale.small,
                          height: 1.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// When «ذكّرني» rings: 10:00 the day before [expiresAt] — only for a real
/// expiry at least that far ahead (null otherwise: no button).
@visibleForTesting
DateTime? couponReminderAt(DateTime? expiresAt, DateTime now) {
  if (expiresAt == null) return null;
  final day = DateTime(expiresAt.year, expiresAt.month, expiresAt.day - 1, 10);
  return day.isAfter(now) ? day : null;
}
