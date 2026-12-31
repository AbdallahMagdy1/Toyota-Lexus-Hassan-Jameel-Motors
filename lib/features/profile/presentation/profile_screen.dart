import '../../../core/theme/app_palette.dart';
import '../../../core/theme/theme_factory.dart' show brandInkOf;
import '../../../shared/layout/text_lines.dart';
import '../../settings/presentation/settings_screen.dart';
import 'dart:convert' show base64Encode;

import 'package:flutter/material.dart';
import '../../../shared/widgets/offline_state.dart' show OfflineStaleTop;
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/router/routes.dart';
import '../../../core/config/feature_switches.dart';
import '../../../core/di/injector.dart';
import '../../content/news_today.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/local_store.dart';
import '../../../core/utils/bidi.dart' show ltrRun, splitSaudiPhone;
import '../../../core/utils/phone_mask.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/layout/fold_layout.dart';
import '../../../shared/navigation/shell_nav.dart';
import '../../../shared/widgets/app_header.dart';
import '../../../shared/widgets/bolt_outline_icon.dart';
import '../../../shared/widgets/hj_car_icon.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../account/data/account_repository.dart';
import '../../home/presentation/widgets/home_bits.dart';
import '../../notifications/notifications.dart';
import '../../online_store/bloc/collections_cubits.dart' show FavoritesCubit;
import '../../coupons/data/coupon_wallet_repository.dart';
import '../../coupons/presentation/coupons_cubit.dart';
import '../../settings/bloc/theme_cubit.dart';
import '../../../core/theme/brand_states.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../bloc/profile_cubit.dart';
import '../data/profile_repository.dart';
import 'sheets/my_cars_sheet.dart';
import 'widgets/profile_bits.dart'
    show BoardSegmented, showBoardConfirm, showPhotoViewer;
import 'sheets/my_data_sheet.dart';
import 'sheets/notifications_sheet.dart';
import 'sheets/delete_account_sheet.dart';
import '../../complaints/complaint_submit_sheet.dart';
import '../../../shared/widgets/chat_bubble_icon.dart';
import '../../../core/design/tokens.dart';
import '../../../shared/icons/hj_icons.dart';
import '../../../shared/remote/pack_decor.dart';

/// PROFILE HUB — the website's /profile cycle rebuilt mobile-first:
/// hero card → quick-link grid (cars / orders / bookings / finance) →
/// account rows opening bottom-sheet editors (my data / contact /
/// password / notifications) → preferences → sign out → delete account.
final class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthBloc b) => b.state.user);
    final brandKey = context.select((ThemeCubit c) => c.state.brandKey);
    return MultiBlocProvider(
      key: ValueKey('profile-${user?.id}-$brandKey'),
      providers: [
        BlocProvider(
          create: (_) => ProfileCubit(
            ProfileRepository(sl<ApiClient>(), sl<LocalStore>()),
            sl<AuthBloc>(),
          )..load(),
        ),
        // «قسائمي» count — the same list the coupons screen shows.
        if (user != null)
          BlocProvider(
            create: (_) => CouponsCubit(
              CouponWalletRepository(sl<ApiClient>()),
              brand: brandKey == 'lexus' ? 2 : 1,
            )..load(),
          ),
      ],
      // iPad (mockup): the account list beside Settings as a detail pane.
      // Book posture (the shell's crease window): the phone account in the
      // start pane, Settings in the end pane, meeting at the crease.
      // r31 #29: offline → the strip on top (the account is not cached,
      // so it claims no «آخر تحديث» time).
      child: OfflineStaleTop(
        child: LayoutBuilder(
          builder: (context, box) => CreaseSplit.of(context)
              ? const _CreaseAccount()
              : box.maxWidth >= 680
              ? const _WideAccount()
              : const _ProfileView(),
        ),
      ),
    );
  }
}

/// Book posture: the account's two parts one each side of the crease —
/// the phone account (start pane) and Settings on a card (end pane), each
/// laid out as its own window ([PaneMediaQuery]).
final class _CreaseAccount extends StatelessWidget {
  const _CreaseAccount();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final half = box.maxWidth / 2;
        final pane = Size(half, MediaQuery.sizeOf(context).height);
        return FoldPanes(
          start: PaneMediaQuery(
            size: pane,
            removeEnd: true,
            child: const _ProfileView(),
          ),
          end: PaneMediaQuery(
            size: pane,
            removeStart: true,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: softCardDecoration(context, radius: 22),
                  child: const SettingsScreen(embedded: true),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Active coupons once loaded; null while loading, on error, or for guests.
int? _couponCount(BuildContext context) {
  try {
    final list = context.select((CouponsCubit c) => c.state.list);
    return list is CouponsLoaded ? list.coupons.length : null;
  } on ProviderNotFoundException {
    return null;
  }
}

final class _ProfileView extends StatelessWidget {
  const _ProfileView();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final authUser = context.select((AuthBloc b) => b.state.user);
    final cubit = context.watch<ProfileCubit>();
    final signedIn = authUser != null;

    // Mockup: rows grouped in one white card.
    Widget group(List<Widget> rows) => Container(
      clipBehavior: Clip.antiAlias,
      decoration: softCardDecoration(context, radius: 20),
      child: Column(
        children: [
          for (final (i, r) in rows.indexed) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: context.rs(16),
                endIndent: context.rs(16),
              ),
            r,
          ],
        ],
      ),
    );

    Widget row(
      IconData icon,
      String label,
      VoidCallback onTap, {
      String? sub,
      Widget? trailing,
    }) => InkWell(
      onTap: onTap,
      // Mockup `.li`: 52px min, 16px sides, 24px muted icon, 12px gap,
      // 15px regular label.
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: EdgeInsets.symmetric(
          horizontal: context.rs(16),
          vertical: context.rs(6),
        ),
        child: Row(
          children: [
            HjIcon(icon, size: 24, color: scheme.onSurfaceVariant),
            SizedBox(width: context.rs(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(fontSize: context.rf(TypeScale.bodyLarge), height: 1.65),
                  ),
                  if (sub != null)
                    Text(
                      sub,
                      maxLines: context.lines(1),
                      overflow: context.clip,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            trailing ??
                Icon(
                  Icons.chevron_right_rounded,
                  color: scheme.onSurfaceVariant,
                ),
          ],
        ),
      ),
    );

    final userId = authUser?.userId ?? 0;
    // Row-end counts (mockup): cars in the garage, unread notifications.
    final carCount = AccountRepository(
      sl<ApiClient>(),
    ).cachedHome(userId)?.garage.length;
    final unread = sl<NotificationsCubit>().state.$2;
    final favCount = context.select((FavoritesCubit c) => c.state.length);
    final couponCount = _couponCount(context);
    if (FeatureSwitches.accountNewsToday) {
      NewsToday.ensure(
        context.read<ThemeCubit>().state.brandKey == 'lexus' ? '2' : '1',
      );
    }
    Widget count(int? n) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if ((n ?? 0) > 0)
          Text(
            t.pfNewCount(n!),
            style: TextStyle(
              fontSize: context.rf(TypeScale.label),
              color: scheme.onSurfaceVariant,
            ),
          ),
        SizedBox(width: context.rs(6)),
        Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
      ],
    );

    // Mockup GuestAccount: welcome card with sign in / create account,
    // the guest-safe rows, and the language switch.
    if (!signedIn) {
      return const Column(
        children: [
          AppHeader(showMenu: false),
          Expanded(child: _GuestAccount()),
        ],
      );
    }

    return Column(
      children: [
        const AppHeader(showMenu: false),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              context.rs(16),
              context.rs(22),
              context.rs(16),
              context.rs(110),
            ),
            children: [
              // Beside the compact rail (Duo_Inner_Account) the logos bar
              // is gone: the page title leads instead.
              if (ShellNav.besideCompactNav(context))
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    4,
                    0,
                    4,
                    context.rs(16),
                  ),
                  // Duo_Inner_Account: a 52 pt title row.
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 52),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Semantics(
                        header: true,
                        child: Text(
                          t.pfTitle,
                          style: const TextStyle(
                            fontSize: TypeScale.hero,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              _HeaderCard(lang: lang, userId: userId)
                  .animate()
                  .fadeIn(duration: 260.ms)
                  .slideY(begin: 0.05, curve: Curves.easeOut),

              if (signedIn) ...[
                SizedBox(height: context.rs(10)),
                // Mockup Account: a 2×2 grid of the things the customer
                // owns. Counts show only when the data is known (coupons and
                // "new today" have no source yet, so no caption).
                // «جديد اليوم» from the news dates (FeatureFlags.
                // accountNewsToday; off → no caption, no request).
                ValueListenableBuilder<bool>(
                  valueListenable: NewsToday.has,
                  builder: (context, newsToday, _) => _TileGrid(
                    tiles: [
                      (
                        const Icon(Icons.garage_outlined),
                        t.pfMyCars,
                        carCount == null ? null : t.pfCarsCount(carCount),
                        () => showMyCarsSheet(context, userId: userId),
                      ),
                      (
                        Icons.star_border_rounded,
                        t.pfFavorites,
                        favCount > 0 ? t.pfFavCount(favCount) : null,
                        () => context.push(Routes.favorites),
                      ),
                      (
                        HjGlyph.offer,
                        t.pfCoupons,
                        (couponCount ?? 0) > 0
                            ? t.pfCouponsActive(couponCount!)
                            : null,
                        () => context.push(Routes.coupons),
                      ),
                      (
                        Icons.bolt_outlined,
                        t.newsTitle,
                        FeatureSwitches.accountNewsToday && newsToday
                            ? t.pfNewsToday
                            : null,
                        () => context.push(Routes.news),
                      ),
                    ],
                  ),
                ),
              ],

              SizedBox(height: context.rs(signedIn ? 16 : 10)),
              group([
                if (signedIn)
                  row(
                    Icons.notifications_none_rounded,
                    t.pfNotifications,
                    trailing: count(unread),
                    () => showProfileNotificationsSheet(context, cubit),
                  ),
                // «حجوزاتي»: offer + maintenance bookings and their status.
                if (signedIn)
                  row(
                    Icons.event_available_outlined,
                    t.bkMyBookings,
                    () => context.push(Routes.bookings),
                  ),
                row(
                  Icons.location_on_outlined,
                  t.pfBranchesContact,
                  () => context.push(Routes.contact),
                ),
                if (signedIn)
                  row(
                    HjIcons.chat,
                    t.pfComplaints,
                    () => showComplaintSubmitSheet(context),
                  ),
                row(
                  Icons.settings_outlined,
                  t.drawerSettings,
                  () => context.push(Routes.settings),
                ),
              ]),

              // Duo_Inner_Account (a phone page ≥ 520 wide beside the
              // rail): the notification toggles and «المظهر واللغة» in
              // place, before signing out.
              if (ShellNav.besideCompactNav(context) &&
                  MediaQuery.sizeOf(context).width >= 520) ...[
                SizedBox(height: context.rs(16)),
                const SettingsInlineGroups(),
              ],
              if (signedIn) ...[
                SizedBox(height: context.rs(10)),
                group([
                  row(
                    Icons.logout_rounded,
                    t.homeSignOut,
                    trailing: const SizedBox.shrink(),
                    () => confirmSignOut(context),
                  ),
                ]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/* ─────────────────────────── Header card ─────────────────────────── */

final class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.lang,
    required this.userId,
    this.flat = false,
  });

  final String lang;
  final int userId;

  /// Inside the iPad list card: no card of its own.
  final bool flat;

  /// Gallery → base64 (resized ≤720px, no data-url prefix) → the website's
  /// UpdateWeb_users(Logo) cycle.
  Future<void> _pickPhoto(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final cubit = context.read<ProfileCubit>();
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 720,
      maxHeight: 720,
      imageQuality: 82,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (bytes.lengthInBytes > 4 * 1024 * 1024) return;
    final ok = await cubit.changeImage(base64Encode(bytes));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        // Mockup AccPhotoUpdated: icon + bold line on the ink toast.
        SnackBar(
          content: Row(
            children: [
              Icon(
                // AccPhotoUpdated board: a plain check.
                ok ? Icons.check_rounded : Icons.error_outline,
                size: IconSizes.m,
                color: Theme.of(context).colorScheme.surface,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  ok ? t.pfPhotoUpdated : t.pfPhotoFailed,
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

  /// Full-screen photo viewer (tap anywhere / close to dismiss).
  void _viewPhoto(BuildContext context) {
    final avatar = context.read<ProfileCubit>().state.avatar;
    if (avatar == null) return;
    showPhotoViewer(context, MemoryImage(avatar), square: true);
  }

  /// Occasion pack: the account header backdrop (no pack: the card as is).
  @override
  Widget build(BuildContext context) => PackBackdrop(
    slot: 'accountHeader',
    radius: Corners.card,
    child: _buildCard(context),
  );

  Widget _buildCard(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final authUser = context.select((AuthBloc b) => b.state.user);
    final full = context.select((ProfileCubit c) => c.state.user);

    if (authUser == null) {
      // Guest hero — invite to sign in.
      return Container(
        padding: EdgeInsets.all(context.rs(18)),
        decoration: softCardDecoration(context, radius: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: context.rs(52),
                  height: context.rs(52),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: scheme.surfaceContainerHighest,
                  ),
                  child: Icon(
                    Icons.person_outline_rounded,
                    size: IconSizes.l,
                    color: scheme.primary,
                  ),
                ),
                SizedBox(width: context.rs(12)),
                Expanded(
                  child: Text(
                    t.pfGuest,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.title),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: context.rs(14)),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(
                  borderRadius: Corners.media,
                ),
              ),
              // Straight to the sign-in screen — the welcome route bounces
              // guest sessions back home via the router redirect.
              onPressed: () => context.go(Routes.signIn),
              child: Text(
                t.pfSignIn,
                style: TextStyle(
                  fontSize: context.rf(13.5),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final name = (full?.displayName(lang) ?? authUser.displayName(lang)).trim();
    final phone = full?.phone ?? authUser.phone ?? full?.email ?? '';
    final initial = name.isEmpty ? '؟' : name.characters.first.toUpperCase();
    final avatar = context.select((ProfileCubit c) => c.state.avatar);
    final avatarBusy = context.select((ProfileCubit c) => c.state.avatarBusy);
    final cubit = context.read<ProfileCubit>();

    // Mockup: one compact row — avatar (tap to change the photo), name,
    // masked phone, and the brand "Edit" link that opens بياناتي.
    // AccPhotoUpdated board: «+966 55 ••• 4567».
    final masked = phone.contains('@') || splitSaudiPhone(phone) == null
        ? (phone.length > 8
              ? '${phone.substring(0, phone.length - 7)} ••• ${phone.substring(phone.length - 4)}'
              : phone)
        : formatMaskedPhone(phone).replaceAll(RegExp('[\u2066\u2069]'), '');
    final stackHead = flat && context.largeText;
    // A button for assistive tech (it opens «بياناتي»); without this the
    // nested photo button left the card announced as a plain group.
    return Semantics(
      button: true,
      onTap: () => showMyDataSheet(context, cubit),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: Corners.card,
          excludeFromSemantics: true,
          onTap: () => showMyDataSheet(context, cubit),
          child: Container(
            padding: flat
                ? EdgeInsets.all(context.rs(8))
                : EdgeInsets.symmetric(
                    horizontal: context.rs(16),
                    vertical: context.rs(14),
                  ),
            decoration: flat ? null : softCardDecoration(context, radius: 20),
            // iPad account list at large text: the photo over the name, so
            // the name and the phone get the column's whole width.
            child: Flex(
              direction: stackHead ? Axis.vertical : Axis.horizontal,
              crossAxisAlignment: stackHead
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.center,
              children: [
                // Its own node: otherwise its tap merges into the card's and a
                // tap on the card opens the photo instead of «بياناتي».
                Semantics(
                  container: true,
                  button: true,
                  label: t.pfChangePhoto,
                  child: GestureDetector(
                    onTap: avatarBusy
                        ? null
                        : () => avatar == null
                              ? _pickPhoto(context)
                              : _viewPhoto(context),
                    onLongPress: avatarBusy ? null : () => _pickPhoto(context),
                    child: Container(
                      width: context.rs(52),
                      height: context.rs(52),
                      alignment: Alignment.center,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: scheme.surfaceContainerHighest,
                        image: avatar == null
                            ? null
                            : DecorationImage(
                                image: MemoryImage(avatar),
                                fit: BoxFit.cover,
                              ),
                      ),
                      child: avatarBusy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : avatar == null
                          ? Text(
                              initial,
                              style: TextStyle(
                                fontSize: context.rf(TypeScale.headline),
                                fontWeight: FontWeight.w700,
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
                SizedBox(width: context.rs(12), height: context.rs(8)),
                expandedUnless(
                  stackHead,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        // A long name wraps (narrow iPad / Duo list) rather
                        // than being cut off.
                        maxLines: context.lines(2),
                        overflow: context.clip,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.title),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text.rich(
                        TextSpan(
                          children: [
                            // One LTR-isolated, unbreakable run: «+966 55
                            // ••• 4567» never reverses or splits in RTL.
                            if (masked.isNotEmpty)
                              TextSpan(
                                text: ltrRun(masked.replaceAll(' ', '\u00A0')),
                              ),
                            // iPad list: phone only; red «تعديل» at the end.
                            if (!flat) ...[
                              if (masked.isNotEmpty)
                                const TextSpan(text: ' · '),
                              TextSpan(text: t.pfEditMyData),
                            ],
                          ],
                        ),
                        maxLines: context.lines(2),
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      // Large text: «تعديل» under the phone, so the name
                      // keeps the card's width.
                      if (flat && context.largeText)
                        Text(
                          t.pfEdit,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.body),
                            fontWeight: FontWeight.w700,
                            color: AppPalette.of(context).link,
                          ),
                        ),
                    ],
                  ),
                ),
                if (flat && context.largeText)
                  const SizedBox.shrink()
                else if (flat)
                  Text(
                    t.pfEdit,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.body),
                      fontWeight: FontWeight.w700,
                      color: AppPalette.of(context).link,
                    ),
                  )
                else
                  Icon(
                    Icons.chevron_right_rounded,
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

/// Mockup Account grid: two tiles a row — icon at the start, bold label,
/// an optional muted count line.
final class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.tiles});

  final List<(Object, String, String?, VoidCallback)> tiles;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Duo_Inner_Account (a phone page ≥ 520 wide beside the rail): the
    // four tiles in one row; phones keep the 2×2 grid.
    final perRow = MediaQuery.sizeOf(context).width >= 520 ? 4 : 2;
    final rows = <List<(Object, String, String?, VoidCallback)>>[];
    for (var i = 0; i < tiles.length; i += perRow) {
      rows.add(tiles.sublist(i, (i + perRow).clamp(0, tiles.length)));
    }
    Widget tile((Object, String, String?, VoidCallback) d) {
      final (icon, label, sub, onTap) = d;
      return Material(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            // Duo_Inner_Account: four in a row, 96 tall.
            constraints: BoxConstraints(
              minHeight: perRow == 4 ? 96 : context.rs(76),
            ),
            padding: EdgeInsets.all(context.rs(12)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Board: a stroked bolt (Material's bolt is filled).
                if (icon == Icons.bolt_outlined)
                  BoltOutlineIcon(size: 22, color: scheme.onSurfaceVariant)
                else
                  iconGlyph(icon, size: 22, color: scheme.onSurfaceVariant),
                SizedBox(height: context.rs(6)),
                Text(
                  label,
                  // The meta role (12), bold: one size fewer on the page.
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    height: 1.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                // Mockup: every tile keeps the caption line, so tiles stay
                // the board's height even when there is no data for it.
                SizedBox(height: context.rs(6)),
                Text(
                  sub ?? '',
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    height: 1.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        for (final (ri, r) in rows.indexed) ...[
          if (ri > 0) SizedBox(height: context.rs(8)),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < perRow; i++) ...[
                  if (i > 0) SizedBox(width: context.rs(8)),
                  Expanded(
                    child: i < r.length ? tile(r[i]) : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// iPad (mockup iPad_Account): page title, then the account list as a card
/// (profile row, the sections with their counts, «الإعدادات» selected, sign
/// out + delete at the foot) beside Settings in a second card.
final class _WideAccount extends StatelessWidget {
  const _WideAccount();

  /// Below this height the account card scrolls as one list.
  static const double _shortListHeight = 420;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final authUser = context.select((AuthBloc b) => b.state.user);
    final cubit = context.watch<ProfileCubit>();
    final signedIn = authUser != null;
    final userId = authUser?.userId ?? 0;
    final carCount = AccountRepository(
      sl<ApiClient>(),
    ).cachedHome(userId)?.garage.length;
    final couponCount = _couponCount(context);

    Widget row(
      Object icon,
      String label,
      VoidCallback onTap, {
      String? end,
      bool selected = false,
      Color? color,
    }) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 1),
        // Board iPad_Account: the open section as the rail's active pill
        // (tint plus, for an ink brand, its 1.5 pt edge).
        child: Material(
          color: selected ? scheme.surfaceContainerHighest : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: Corners.media,
            side: selected
                ? (BrandStates.activeEdge(scheme.primary) ?? BorderSide.none)
                : BorderSide.none,
          ),
          child: InkWell(
            borderRadius: Corners.media,
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  iconGlyph(icon, size: 22, color: color ?? scheme.onSurface),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: TypeScale.bodyLarge,
                        fontWeight: FontWeight.w500,
                        color: color ?? scheme.onSurface,
                      ),
                    ),
                  ),
                  if (end != null)
                    Text(
                      end,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    List<Widget> rows() => [
      if (signedIn) ...[
        row(
          const Icon(Icons.garage_outlined),
          t.pfMyCars,
          end: (carCount ?? 0) > 0 ? '$carCount' : null,
          () => showMyCarsSheet(context, userId: userId),
        ),
        row(
          Icons.star_border_rounded,
          t.pfFavorites,
          () => context.push(Routes.favorites),
        ),
        // Board iPad_Account: «قسائمي» here; notifications live in
        // the sidebar / header, not in this list.
        row(
          HjGlyph.offer,
          t.pfCoupons,
          end: (couponCount ?? 0) > 0 ? '$couponCount' : null,
          () => context.push(Routes.coupons),
        ),
        row(
          Icons.event_available_outlined,
          t.bkMyBookings,
          () => context.push(Routes.bookings),
        ),
        row(
          HjIcons.chat,
          t.cmpTitle,
          () => showComplaintSubmitSheet(context),
        ),
      ],
      row(
        Icons.location_on_outlined,
        t.pfBranchesContact,
        () => context.push(Routes.contact),
      ),
      row(
        Icons.settings_outlined,
        t.drawerSettings,
        selected: true,
        () {},
      ),
    ];

    List<Widget> footRows() => [
      if (signedIn) ...[
      Divider(
        height: 24,
        indent: 8,
        endIndent: 8,
        color: scheme.outlineVariant,
      ),
      row(
        Icons.logout_rounded,
        t.homeSignOut,
        () => confirmSignOut(context),
      ),
      row(
        Icons.delete_outline_rounded,
        t.pfDeleteAccount,
        // Mockup iPad_Account: the brand ink (Lexus: neutral ink); in dark
        // the readable brand ink (≥ 4.5:1).
        color: brandInkOf(scheme),
        () => showDeleteAccountSheet(context, cubit),
      ),
      ],
    ];

    // Tabletop (Duo_Half_Tabletop_*): the page gets only the lower half
    // (~166 pt for this card) — too short for the header, the rows AND the
    // pinned sign-out / delete rows — so the whole card scrolls as one list
    // there instead of overflowing.
    Widget listCard({required bool short}) => Container(
      decoration: softCardDecoration(context, radius: 22),
      padding: const EdgeInsets.all(12),
      child: short
          ? ListView(
              padding: EdgeInsets.zero,
              children: [
                _HeaderCard(lang: lang, userId: userId, flat: true),
                const SizedBox(height: 8),
                ...rows(),
                ...footRows(),
              ],
            )
          : Column(
              children: [
                _HeaderCard(lang: lang, userId: userId, flat: true),
                // iPad_Portrait_Account: the first row sits right under the
                // profile row.
                SizedBox(
                  height: appLayoutOf(context) == AppLayout.tabletPortrait
                      ? 0
                      : 8,
                ),
                Expanded(
                  child: ListView(padding: EdgeInsets.zero, children: rows()),
                ),
                ...footRows(),
              ],
            ),
    );

    final list = LayoutBuilder(
      builder: (context, box) =>
          // Large text: the header and the pinned rows outgrow the card,
          // so the whole card scrolls as one list (as on tabletop).
          listCard(
            short: box.maxHeight < _shortListHeight || context.largeText,
          ),
    );

    // iPad portrait / open fold (no sidebar): the app header on top, a
    // 300px list; landscape iPad: the sidebar carries the logos.
    return LayoutBuilder(
      builder: (context, box) {
        final portrait = box.maxWidth < 1000;
        // Duo_Land_Account (navigation in the side system column): the
        // title row (56, logos at its end) starts 20 from the top.
        final duoLand = ShellNav.kindOf(context) == ShellNavKind.column;
        final title = Semantics(
          header: true,
          child: Text(
            t.pfTitle,
            style: const TextStyle(
              fontSize: TypeScale.hero,
              fontWeight: FontWeight.w800,
            ),
          ),
        );
        return Column(
          children: [
            if (duoLand)
              SizedBox(height: MediaQuery.paddingOf(context).top)
            else if (portrait)
              const AppHeader(showMenu: false, flat: true, roundActions: true),
            Expanded(
              child: SafeArea(
                top: !portrait,
                child: Padding(
                  // iPad_Portrait_Account (side rail, no tab bar): the cards span
                  // x 24–698 and run down to 24 above the bottom (plus any bar
                  // clearance the shell adds to the bottom padding).
                  padding: duoLand
                      ? EdgeInsetsDirectional.fromSTEB(
                          8,
                          0,
                          20,
                          MediaQuery.paddingOf(context).bottom + 20,
                        )
                      : portrait
                      ? EdgeInsetsDirectional.fromSTEB(
                          22,
                          12,
                          24,
                          MediaQuery.paddingOf(context).bottom + 24,
                        )
                      : const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (duoLand)
                        Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            4, 0, 0, 16),
                          child: SizedBox(
                            height: 56,
                            child: Row(
                              children: [
                                title,
                                const Spacer(),
                                const DuoLogosRow(padding: EdgeInsets.zero),
                              ],
                            ),
                          ),
                        )
                      else
                      Padding(
                        // iPad_Portrait_Account: the cards start 26 under the title.
                        padding: EdgeInsetsDirectional.fromSTEB(
                          4,
                          8,
                          4,
                          portrait ? 28 : 16,
                        ),
                        child: title,
                      ),
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              width: duoLand ? 316 : (portrait ? 300 : 270),
                              child: list,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Container(
                                clipBehavior: Clip.antiAlias,
                                decoration: softCardDecoration(
                                  context,
                                  radius: 22,
                                ),
                                child: const SettingsScreen(embedded: true),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Mockup Set_SignOut: confirm before signing out of this phone.
Future<void> confirmSignOut(BuildContext context) async {
  final t = AppLocalizations.of(context);
  final auth = context.read<AuthBloc>();
  final ok = await showBoardConfirm(
    context,
    icon: Icons.logout_rounded,
    // Board Set_SignOut: the exit arrow points toward reading start.
    mirrorIconInRtl: true,
    title: t.stSignOutConfirm,
    body: t.stSignOutBody,
    cancel: t.pfCancel,
    confirm: t.homeSignOut,
  );
  if (ok) auth.add(const AuthSignOutRequested());
}

/// Mockup GuestAccount.
final class _GuestAccount extends StatelessWidget {
  const _GuestAccount();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = context.watch<LocaleCubit>().state.languageCode;

    Widget row(IconData icon, String label, VoidCallback onTap) => InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(
          children: [
            if (icon == Icons.bolt_outlined)
              BoltOutlineIcon(size: 24, color: scheme.onSurfaceVariant)
            else
              HjIcon(icon, size: 24, color: scheme.onSurfaceVariant),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: const TextStyle(fontSize: TypeScale.bodyLarge))),
            Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );

    final rows = [
      row(
        Icons.calendar_today_outlined,
        t.pfGuestBookService,
        () => context.push(Routes.maintenance),
      ),
      row(
        Icons.location_on_outlined,
        t.pfBranchesContact,
        () => context.push(Routes.contact),
      ),
      row(Icons.bolt_outlined, t.newsTitle, () => context.push(Routes.news)),
      row(
        Icons.settings_outlined,
        t.drawerSettings,
        () => context.push(Routes.settings),
      ),
    ];

    return ListView(
      padding: EdgeInsets.fromLTRB(
        context.rs(16),
        context.rs(22),
        context.rs(16),
        context.rs(110),
      ),
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
          decoration: softCardDecoration(context, radius: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t.pfGuestTitle,
                style: const TextStyle(
                  fontSize: TypeScale.display,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                t.pfGuestBody,
                style: TextStyle(
                  fontSize: TypeScale.bodyLarge,
                  height: 1.65,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  textStyle: const TextStyle(
                    fontFamily: kAppFontFamily,
                    fontSize: TypeScale.title,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                // Straight to sign-in — the welcome route bounces guest
                // sessions back home via the router redirect.
                onPressed: () => context.go(Routes.signIn),
                child: Text(t.pfSignIn),
              ),
              const SizedBox(height: 12),
              FilledButton(
                // Board `.btn-s`: white, outlined.
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  side: BorderSide(color: scheme.outline),
                  backgroundColor: scheme.surface,
                  foregroundColor: scheme.onSurface,
                  textStyle: const TextStyle(
                    fontFamily: kAppFontFamily,
                    fontSize: TypeScale.title,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: () => context.go(Routes.signUp),
                child: Text(t.loginPromptSignUp),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: softCardDecoration(context, radius: 20),
          child: Column(
            children: [
              for (final (i, r) in rows.indexed) ...[
                if (i > 0) const Divider(height: 0, thickness: 1, indent: 52),
                r,
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: softCardDecoration(context, radius: 20),
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 8, end: 12),
                child: Text(
                  t.stLanguage,
                  style: const TextStyle(
                    fontSize: TypeScale.bodyLarge,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Expanded(
                child: BoardSegmented<String>(
                  value: lang,
                  options: const [('ar', 'العربية'), ('en', 'English')],
                  onChanged: (l) => context.read<LocaleCubit>().set(l),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
