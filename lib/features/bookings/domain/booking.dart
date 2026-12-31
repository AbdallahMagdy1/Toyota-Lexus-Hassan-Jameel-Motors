import 'package:equatable/equatable.dart';

/// Status of an offer / maintenance booking, as staff set it from the
/// dashboard (dashboard migration 1041, `Site_BookingTrack`).
enum BookingStatus {
  received('new'),
  contacted('contacted'),
  confirmed('confirmed'),
  attended('attended'),
  noShow('no_show'),
  cancelled('cancelled'),
  unknown('');

  const BookingStatus(this.code);

  /// The API's status code.
  final String code;

  /// [raw] read leniently («no-show», «Cancelled», «canceled»); anything
  /// else is [unknown].
  static BookingStatus parse(Object? raw) {
    final s = (raw?.toString() ?? '')
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[\s-]'), '_');
    if (s == 'noshow') return noShow;
    if (s == 'canceled') return cancelled;
    for (final v in values) {
      if (v != unknown && v.code == s) return v;
    }
    return unknown;
  }

  /// Steps of the active rail: received, contacted, confirmed, visit done.
  static const rail = [received, contacted, confirmed, attended];

  /// Position on [rail]; -1 for the end states and [unknown].
  int get railIndex => rail.indexOf(this);

  /// Missed or cancelled: shown in place of the rail's next step.
  bool get isEndState => this == noShow || this == cancelled;

  /// Nothing more will happen (visit done, missed or cancelled).
  bool get isClosed => isEndState || this == attended;
}

String? _str(Object? v) {
  final s = v?.toString().trim();
  return s == null || s.isEmpty || s == 'null' ? null : s;
}

DateTime? _date(Object? v) => v == null ? null : DateTime.tryParse('$v');

int? _int(Object? v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}');

/// One booking of the customer: a list row (`GET /api/app/bookings`) or the
/// header of one booking (`GET /api/app/bookings/{guid}`, which adds
/// [offerSlug], [rebookPath] and [phoneMasked]).
final class Booking extends Equatable {
  const Booking({
    required this.kind,
    required this.guid,
    this.refNo,
    this.brandId,
    this.titleAr,
    this.titleEn,
    this.offerId,
    this.offerSlug,
    this.slotDate,
    this.slotTime,
    this.branchAr,
    this.branchEn,
    this.model,
    this.createdAt,
    this.status = BookingStatus.unknown,
    this.statusAr,
    this.statusEn,
    this.statusAt,
    this.canCancel = false,
    this.rebookPath,
    this.phoneMasked,
  });

  /// offer | maint | guest.
  final String kind;
  final String guid;
  final String? refNo;

  /// 1 Toyota, 2 Lexus.
  final int? brandId;
  final String? titleAr;
  final String? titleEn;
  final int? offerId;
  final String? offerSlug;
  final DateTime? slotDate;

  /// «HH:mm» or null.
  final String? slotTime;
  final String? branchAr;
  final String? branchEn;
  final String? model;
  final DateTime? createdAt;
  final BookingStatus status;
  final String? statusAr;
  final String? statusEn;
  final DateTime? statusAt;
  final bool canCancel;

  /// The website path to book again: `/offers/<slug>`, `/offers` or
  /// «/maintenance».
  final String? rebookPath;
  final String? phoneMasked;

  bool get isOffer => kind == 'offer';

  String? title(String lang) =>
      (lang == 'ar' ? titleAr : titleEn) ?? titleAr ?? titleEn;

  String? branch(String lang) =>
      (lang == 'ar' ? branchAr : branchEn) ?? branchAr ?? branchEn;

  /// The API's own wording of [status] (null when it sent none).
  String? statusLabel(String lang) =>
      (lang == 'ar' ? statusAr : statusEn) ?? statusAr ?? statusEn;

  /// The offer to open for «احجز من جديد»: the detail's slug, else the
  /// slug inside [rebookPath] (`/offers/<slug>`).
  String? get rebookOfferSlug {
    if (offerSlug != null) return offerSlug;
    final p = rebookPath ?? '';
    const head = '/offers/';
    if (!p.startsWith(head)) return null;
    final raw = p.substring(head.length);
    try {
      return _str(Uri.decodeComponent(raw));
    } on ArgumentError {
      return _str(raw);
    }
  }

  factory Booking.fromJson(Map<String, dynamic> j) => Booking(
    kind: (_str(j['kind']) ?? '').toLowerCase(),
    guid: (_str(j['bookingGuid']) ?? '').toLowerCase(),
    refNo: _str(j['refNo']),
    brandId: _int(j['brandId']),
    titleAr: _str(j['titleAr']),
    titleEn: _str(j['titleEn']),
    offerId: _int(j['offerId']),
    offerSlug: _str(j['offerSlug']),
    slotDate: _date(j['slotDate']),
    slotTime: _str(j['slotTime']),
    branchAr: _str(j['branchAr']),
    branchEn: _str(j['branchEn']),
    model: _str(j['model']),
    createdAt: _date(j['createdAt']),
    status: BookingStatus.parse(j['status']),
    statusAr: _str(j['statusAr']),
    statusEn: _str(j['statusEn']),
    statusAt: _date(j['statusAt']),
    canCancel: j['canCancel'] == true,
    rebookPath: _str(j['rebookPath']),
    phoneMasked: _str(j['phoneMasked']),
  );

  @override
  List<Object?> get props => [guid, status, statusAt, canCancel, slotDate, slotTime];
}

/// One public history line: a status change, an SMS we sent, or a note.
final class BookingEvent extends Equatable {
  const BookingEvent({
    this.type,
    this.status = BookingStatus.unknown,
    this.statusAr,
    this.statusEn,
    this.note,
    this.createdAt,
  });

  /// status | sms | note.
  final String? type;
  final BookingStatus status;
  final String? statusAr;
  final String? statusEn;
  final String? note;
  final DateTime? createdAt;

  bool get isSms => type == 'sms';

  String? label(String lang) =>
      (lang == 'ar' ? statusAr : statusEn) ?? statusAr ?? statusEn;

  factory BookingEvent.fromJson(Map<String, dynamic> j) => BookingEvent(
    type: _str(j['eventType'])?.toLowerCase(),
    status: BookingStatus.parse(j['status']),
    statusAr: _str(j['statusAr']),
    statusEn: _str(j['statusEn']),
    note: _str(j['note']),
    createdAt: _date(j['createdAt']),
  );

  @override
  List<Object?> get props => [type, status, note, createdAt];
}

/// `GET /api/app/bookings/{guid}`: the booking and its public history
/// (oldest first; the first line is the «received» event).
final class BookingDetail extends Equatable {
  const BookingDetail({required this.booking, this.events = const []});

  final Booking booking;
  final List<BookingEvent> events;

  /// How far along the rail the booking got: its own step while active,
  /// else the furthest step its history reached before it was missed or
  /// cancelled (at least «received»).
  int get reachedStep {
    final own = booking.status.railIndex;
    if (own >= 0) return own;
    var best = 0;
    for (final e in events) {
      if (e.status.railIndex > best) best = e.status.railIndex;
    }
    return best;
  }

  factory BookingDetail.fromJson(Map<String, dynamic> j) => BookingDetail(
    booking: Booking.fromJson(j['booking'] as Map<String, dynamic>),
    events: ((j['events'] as List<dynamic>?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(BookingEvent.fromJson)
        .toList(),
  );

  @override
  List<Object?> get props => [booking, events];
}

/// `POST /api/app/bookings/{guid}/cancel`. [error] is the server's Arabic
/// reason when it refused, or null.
final class BookingCancelResult extends Equatable {
  const BookingCancelResult({required this.ok, this.error, this.status});

  final bool ok;
  final String? error;
  final BookingStatus? status;

  factory BookingCancelResult.fromJson(Map<String, dynamic> j) =>
      BookingCancelResult(
        ok: j['ok'] == true,
        error: _str(j['error']),
        status: j['status'] == null ? null : BookingStatus.parse(j['status']),
      );

  @override
  List<Object?> get props => [ok, error, status];
}
