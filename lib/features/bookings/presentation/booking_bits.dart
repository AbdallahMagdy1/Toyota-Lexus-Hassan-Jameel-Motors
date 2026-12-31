import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/design/tokens.dart';
import '../../../core/di/injector.dart';
import '../../../core/format/app_dates.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/bidi.dart' show bidiJoin;
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/layout/text_lines.dart';
import '../../../shared/widgets/time_pills.dart' show twelveHour;
import '../../account/presentation/maintenance_booking_sheet.dart'
    show showMaintenanceBookingSheet;
import '../../auth/bloc/auth_bloc.dart';
import '../../home/presentation/widgets/home_bits.dart'
    show softCardDecoration;
import '../bloc/bookings_cubit.dart' show bookingsChanged;
import '../data/bookings_repository.dart';
import '../domain/booking.dart';

/// The app's own word for a rail step / end state.
String bookingStageLabel(AppLocalizations t, BookingStatus s) => switch (s) {
  BookingStatus.received || BookingStatus.unknown => t.bkStageReceived,
  BookingStatus.contacted => t.bkStageContacted,
  BookingStatus.confirmed => t.bkStageConfirmed,
  BookingStatus.attended => t.bkStageVisited,
  BookingStatus.noShow => t.bkStageMissed,
  BookingStatus.cancelled => t.bkStageCancelled,
};

/// One colour per status: neutral when received, info when we called,
/// success when confirmed, ink when the visit is done, warning when
/// missed, danger when cancelled.
Color bookingStatusColor(BuildContext context, BookingStatus s) {
  final scheme = Theme.of(context).colorScheme;
  final palette = AppPalette.of(context);
  return switch (s) {
    BookingStatus.received || BookingStatus.unknown => scheme.onSurfaceVariant,
    BookingStatus.contacted => palette.info,
    BookingStatus.confirmed => palette.success,
    BookingStatus.attended => scheme.onSurface,
    BookingStatus.noShow => palette.warning,
    BookingStatus.cancelled => palette.danger,
  };
}

/// «الثلاثاء 22 ديسمبر · 10:30 ص»: the appointment, or null when the
/// booking has no day.
String? bookingSlotText(Booking b, String lang) {
  final d = b.slotDate;
  if (d == null) return null;
  final now = DateTime.now();
  final day = formatDate(
    d,
    d.year == now.year ? DatePatterns.weekdayDayMonth : DatePatterns.dayMonthYear,
    lang,
  );
  final time = (b.slotTime ?? '').isEmpty ? '' : twelveHour(b.slotTime!, lang);
  return bidiJoin([day, time]);
}

/// «22 ديسمبر 2026، 10:30 ص» for a history line / request time.
String bookingStampText(DateTime d, String lang) => bidiJoin([
  formatDate(d, DatePatterns.dayMonthYear, lang),
  formatClock(d, lang),
], separator: lang == 'ar' ? '، ' : ', ');

/// The status pill: the API's own wording (StatusAr / StatusEn), else the
/// app's word for the code.
final class BookingStatusBadge extends StatelessWidget {
  const BookingStatusBadge({super.key, required this.booking, required this.lang});

  final Booking booking;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final color = bookingStatusColor(context, booking.status);
    final label =
        booking.statusLabel(lang) ?? bookingStageLabel(t, booking.status);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.rs(10),
        vertical: context.rs(4),
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: Corners.pill,
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: context.rf(TypeScale.small),
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

/// «احجز من جديد»: an offer opens that offer (else the offers list); a
/// maintenance booking opens the maintenance booking flow.
void rebookBooking(BuildContext context, Booking b) {
  if (b.isOffer) {
    final slug = b.rebookOfferSlug;
    context.push(
      slug == null
          ? Routes.offers
          : Uri(path: Routes.offers, queryParameters: {'slug': slug}).toString(),
    );
    return;
  }
  showMaintenanceBookingSheet(context);
}

/// «طلباتي» entry to «حجوزاتي»: shown only once the customer has a booking
/// (a quiet background read; nothing shows while the API is not live).
final class BookingsEntryCard extends StatefulWidget {
  const BookingsEntryCard({super.key, this.repository});

  /// Tests inject a fake; the app builds the real one.
  final BookingsRepository? repository;

  @override
  State<BookingsEntryCard> createState() => _BookingsEntryCardState();
}

final class _BookingsEntryCardState extends State<BookingsEntryCard> {
  List<Booking>? _items;

  @override
  void initState() {
    super.initState();
    _load();
    bookingsChanged.addListener(_load);
  }

  @override
  void dispose() {
    bookingsChanged.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final user = sl<AuthBloc>().state.user;
    if (user == null) return;
    final repo = widget.repository ?? BookingsRepository(sl<ApiClient>());
    final items = await repo.mine(userId: user.userId, custId: user.custId);
    if (mounted) setState(() => _items = items);
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    if (items == null || items.isEmpty) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final active = items.where((b) => !b.status.isClosed).length;
    return Padding(
      padding: EdgeInsets.only(bottom: context.rs(Space.m)),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const ValueKey('bookings-entry'),
          borderRadius: Corners.card,
          onTap: () => context.push(Routes.bookings),
          child: Ink(
            padding: EdgeInsets.all(context.rs(Space.l)),
            decoration: softCardDecoration(context, radius: Radii.card),
            child: Row(
              children: [
                Icon(
                  Icons.event_available_outlined,
                  size: IconSizes.l,
                  color: scheme.onSurfaceVariant,
                ),
                SizedBox(width: context.rs(Space.m)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.bkEntryTitle,
                        maxLines: context.lines(2),
                        overflow: context.clip,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.bodyLarge),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: context.rs(2)),
                      Text(
                        active > 0 ? t.bkEntryActive(active) : t.bkEntrySub,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                // Mirrors itself in Arabic (matchTextDirection).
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
