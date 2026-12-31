import '../../../shared/widgets/availability_calendar.dart'
    show AvailabilityDay;

/// The car-delivery month map for the inline calendar (BuyDelivery board):
/// every day from [first] (the first bookable day) for [span] days is open
/// (type 1) except Fridays, the showrooms' «إجازة» day (type 0). Fridays of
/// [first]'s month that are already past are listed as holidays too, so the
/// whole Friday column reads grey like the board; other past days stay
/// unlisted (faded, not bookable). Carso gives slots per day only, so no
/// per-day slot counts are known here (hoursCount 0).
List<AvailabilityDay> deliveryCalendarDays(DateTime first, {int span = 90}) {
  final start = DateTime(first.year, first.month, first.day);
  bool friday(DateTime d) => d.weekday == DateTime.friday;
  return [
    for (var d = DateTime(start.year, start.month, 1);
        d.isBefore(start);
        d = DateTime(d.year, d.month, d.day + 1))
      if (friday(d)) AvailabilityDay(date: d, type: 0, hoursCount: 0),
    for (var i = 0; i <= span; i++)
      AvailabilityDay(
        date: DateTime(start.year, start.month, start.day + i),
        type: friday(DateTime(start.year, start.month, start.day + i)) ? 0 : 1,
        hoursCount: 0,
      ),
  ];
}
