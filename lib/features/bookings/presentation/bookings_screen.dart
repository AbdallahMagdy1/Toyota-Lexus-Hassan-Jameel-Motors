import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/design/tokens.dart';
import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/load_failure.dart';
import '../../../core/utils/bidi.dart' show bidiJoin;
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/layout/text_lines.dart';
import '../../../shared/motion/steps_fill.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/back_header.dart';
import '../../../shared/widgets/segment_style.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../home/presentation/widgets/home_bits.dart'
    show softCardDecoration;
import '../../settings/bloc/locale_cubit.dart';
import '../bloc/bookings_cubit.dart';
import '../data/bookings_repository.dart';
import '../domain/booking.dart';
import 'booking_bits.dart';

/// «حجوزاتي»: the customer's offer and maintenance bookings with their
/// status (received, contacted, confirmed, visit done, missed, cancelled).
/// Tapping one opens its tracking ([Routes.booking]).
final class BookingsScreen extends StatelessWidget {
  const BookingsScreen({super.key, this.initialKind, this.repository});

  /// `?kind=offer|maint`: opens on that filter.
  final String? initialKind;

  /// Tests inject a fake; the app builds the real one.
  final BookingsRepository? repository;

  @override
  Widget build(BuildContext context) {
    final user = sl<AuthBloc>().state.user;
    return BlocProvider(
      create: (_) => BookingsCubit(
        repository ?? BookingsRepository(sl<ApiClient>()),
        userId: user?.userId,
        custId: user?.custId,
      ),
      child: _View(initialKind: initialKind),
    );
  }
}

final class _View extends StatefulWidget {
  const _View({this.initialKind});

  final String? initialKind;

  @override
  State<_View> createState() => _ViewState();
}

final class _ViewState extends State<_View> {
  /// 0 all, 1 offers, 2 maintenance.
  late int _filter = switch ((widget.initialKind ?? '').toLowerCase()) {
    'offer' || 'offers' => 1,
    'maint' || 'maintenance' => 2,
    _ => 0,
  };

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final state = context.watch<BookingsCubit>().state;
    final cubit = context.read<BookingsCubit>();
    final lang = context.watch<LocaleCubit>().state.languageCode;

    final Widget body = switch (state) {
      BookingsLoading() => SkeletonList(
        itemCount: 4,
        itemHeight: context.rs(110),
      ),
      BookingsError(:final kind) => ListView(
        padding: EdgeInsets.fromLTRB(
          context.rs(16),
          context.rs(48),
          context.rs(16),
          context.rs(110),
        ),
        children: [
          AppErrorState(
            key: const ValueKey('bookings-error'),
            title: t.stateErrorTitle,
            message: t.stateErrorBody,
            retryLabel: kind == LoadFailureKind.notFound ? null : t.stateRetry,
            onRetry: kind == LoadFailureKind.notFound ? null : cubit.load,
            compact: true,
          ),
        ],
      ),
      BookingsLoaded(:final items) => _list(context, t, lang, cubit, items),
    };

    return Column(
      children: [
        SafeArea(bottom: false, child: BackHeader(title: t.bkMyBookings)),
        Expanded(child: body),
      ],
    );
  }

  Widget _list(
    BuildContext context,
    AppLocalizations t,
    String lang,
    BookingsCubit cubit,
    List<Booking> items,
  ) {
    final offers = items.where((b) => b.isOffer).length;
    final maint = items.length - offers;
    // The filter only shows when both kinds are there.
    final showChips = offers > 0 && maint > 0;
    final shown = [
      for (final b in items)
        if (!showChips ||
            _filter == 0 ||
            (_filter == 1 && b.isOffer) ||
            (_filter == 2 && !b.isOffer))
          b,
    ];
    return RefreshIndicator(
      onRefresh: cubit.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          context.rs(16),
          context.rs(6),
          context.rs(16),
          context.rs(110),
        ),
        children: [
          if (items.isEmpty)
            AppEmptyState(
              key: const ValueKey('bookings-empty'),
              icon: Icons.event_note_outlined,
              title: t.bkEmptyTitle,
              message: t.bkEmptyBody,
              actionLabel: t.bkBrowseOffers,
              onAction: () => context.push(Routes.offers),
              compact: true,
            )
          else ...[
            if (showChips)
              Padding(
                padding: EdgeInsets.only(bottom: context.rs(Space.m)),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final (k, label) in [
                        (0, t.bkFilterAll),
                        (1, t.bkFilterOffers),
                        (2, t.bkFilterMaint),
                      ])
                        Padding(
                          padding: EdgeInsetsDirectional.only(
                            end: context.rs(8),
                          ),
                          child: SegmentOption(
                            label: label,
                            selected: _filter == k,
                            onTrack: false,
                            radius: Corners.pill,
                            hPadding: 14,
                            onTap: () => setState(() => _filter = k),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            for (final b in shown)
              Padding(
                key: ValueKey('booking-${b.guid}'),
                padding: EdgeInsets.only(bottom: context.rs(Space.m)),
                child: BookingCard(booking: b, lang: lang),
              ),
          ],
        ],
      ),
    );
  }
}

/// One booking in «حجوزاتي»: title and status, kind and number, the
/// appointment and branch, and the rail's progress while it is active.
final class BookingCard extends StatelessWidget {
  const BookingCard({super.key, required this.booking, required this.lang});

  final Booking booking;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final b = booking;
    final slot = bookingSlotText(b, lang);
    final branch = b.branch(lang);
    final step = b.status.railIndex;
    final muted = TextStyle(
      fontSize: context.rf(TypeScale.small),
      color: scheme.onSurfaceVariant,
    );
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: Corners.card,
        onTap: b.guid.isEmpty ? null : () => context.push(Routes.booking(b.guid)),
        child: Ink(
          padding: EdgeInsets.all(context.rs(Space.l)),
          decoration: softCardDecoration(context, radius: Radii.card),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.only(top: context.rs(2)),
                    child: Icon(
                      b.isOffer
                          ? Icons.local_offer_outlined
                          : Icons.build_outlined,
                      size: IconSizes.m,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  SizedBox(width: context.rs(Space.s)),
                  Expanded(
                    child: Text(
                      b.title(lang) ??
                          (b.isOffer ? t.bkKindOffer : t.bkKindMaint),
                      maxLines: context.lines(2),
                      overflow: context.clip,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.bodyLarge),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  SizedBox(width: context.rs(Space.s)),
                  BookingStatusBadge(booking: b, lang: lang),
                ],
              ),
              SizedBox(height: context.rs(6)),
              Text(
                bidiJoin([
                  b.isOffer ? t.bkKindOffer : t.bkKindMaint,
                  if ((b.refNo ?? '').isNotEmpty) t.bkRef(b.refNo!),
                ]),
                style: muted,
              ),
              if (slot != null || branch != null) ...[
                SizedBox(height: context.rs(4)),
                Text(
                  bidiJoin([?slot, ?branch]),
                  maxLines: context.lines(2),
                  overflow: context.clip,
                  style: muted,
                ),
              ],
              if (step >= 0) ...[
                SizedBox(height: context.rs(10)),
                StepsFill(
                  count: BookingStatus.rail.length,
                  filled: step + 1,
                  gap: context.rs(4),
                  trackColor: scheme.outlineVariant,
                  // Done steps in ink, the current one in the brand colour
                  // (the finance tracker's look).
                  colorOf: (i) => i < step || b.status == BookingStatus.attended
                      ? scheme.onSurface
                      : scheme.primary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
