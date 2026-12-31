import 'package:equatable/equatable.dart';

import 'order_status.dart';

/// One finance request + its tracker (website Site_FinanceRequests_ForCustomer).
final class FinanceRequest extends Equatable {
  const FinanceRequest({
    this.guid,
    this.orderId,
    this.createdDate,
    this.vehicleNameAr,
    this.vehicleNameEn,
    this.modelYear,
    this.bankNameAr,
    this.bankNameEn,
    this.bankLogo,
    this.monthlyAmount,
    this.firstPayment,
    this.period,
    this.status,
    this.rejectReason,
    this.approveNote,
    this.events = const [],
    this.requestedDocType,
    this.requestedDocAr,
    this.requestedDocEn,
  });

  final String? guid;
  final int? orderId;
  final DateTime? createdDate;
  final String? vehicleNameAr;
  final String? vehicleNameEn;
  final String? modelYear;
  final String? bankNameAr;
  final String? bankNameEn;
  final String? bankLogo;
  final double? monthlyAmount;
  final double? firstPayment;
  final int? period;
  final String? status; // Received|Contacting|SentToBank|Approved|Rejected
  final String? rejectReason;
  final String? approveNote;
  final List<({String? status, String? note, DateTime? createdAt})> events;

  /// PLANNED field (FeatureFlags.financeDocRequest): the document the bank
  /// asked for — `requestedDocument: {type, labelAr, labelEn}`. Null today.
  final String? requestedDocType;
  final String? requestedDocAr;
  final String? requestedDocEn;

  String? requestedDoc(String lang) => requestedDocType == null
      ? null
      : (lang == 'ar' ? requestedDocAr : requestedDocEn) ??
            requestedDocEn ??
            requestedDocAr;

  /// The website's fixed track: Received → Contacting → SentToBank →
  /// Approved (Rejected = terminal off-ramp at the last node).
  static const stages = ['Received', 'Contacting', 'SentToBank', 'Approved'];

  /// [s] as one of [stages] / 'Rejected' when it is one, compared case-,
  /// space-, '_' and '-'-insensitively («sent to bank», «APPROVED»); any
  /// other value is kept as sent (then [statusKnown] is false).
  static String? canonicalStatus(Object? s) {
    final raw = s?.toString().trim() ?? '';
    if (raw.isEmpty || raw == 'null') return null;
    final k = orderStatusKey(raw);
    for (final c in const [...stages, 'Rejected']) {
      if (orderStatusKey(c) == k) return c;
    }
    return raw;
  }

  /// [status] in the shared vocabulary (kFinanceStatuses).
  OrderPhase get phase => parseOrderStatus(kFinanceStatuses, status);

  /// Whether [status] is a stage the app knows; an unknown one reads
  /// «قيد المعالجة», never «تم استلام طلبك».
  bool get statusKnown => phase is! OrderUnknown;

  int get stageIndex => trackIndexOf(kFinanceTrack, phase);

  bool get rejected => phase is OrderCancelled;

  bool get approved => phase is OrderReady;

  String vehicleName(String lang) =>
      (lang == 'ar' ? vehicleNameAr : vehicleNameEn) ??
      vehicleNameEn ??
      vehicleNameAr ??
      '';
  String bankName(String lang) =>
      (lang == 'ar' ? bankNameAr : bankNameEn) ??
      bankNameEn ??
      bankNameAr ??
      '';

  factory FinanceRequest.fromJson(Map<String, dynamic> j) => FinanceRequest(
    guid: j['guid']?.toString(),
    orderId: (j['orderId'] as num?)?.toInt(),
    createdDate: DateTime.tryParse('${j['createdDate']}'),
    vehicleNameAr: j['vehicleNameAr']?.toString(),
    vehicleNameEn: j['vehicleNameEn']?.toString(),
    modelYear: j['modelYear']?.toString(),
    bankNameAr: j['bankNameAr']?.toString(),
    bankNameEn: j['bankNameEn']?.toString(),
    bankLogo: j['bankLogo']?.toString(),
    monthlyAmount: (j['monthlyAmount'] as num?)?.toDouble(),
    firstPayment: (j['firstPayment'] as num?)?.toDouble(),
    period: (j['period'] as num?)?.toInt(),
    status: canonicalStatus(j['status']),
    rejectReason: j['rejectReason']?.toString(),
    approveNote: j['approveNote']?.toString(),
    events: ((j['events'] as List<dynamic>?) ?? [])
        .whereType<Map<String, dynamic>>()
        .map(
          (e) => (
            status: canonicalStatus(e['status']),
            note: e['note']?.toString(),
            createdAt: DateTime.tryParse('${e['createdAt']}'),
          ),
        )
        .toList(),
    requestedDocType: (j['requestedDocument'] as Map?)?['type']?.toString(),
    requestedDocAr: (j['requestedDocument'] as Map?)?['labelAr']?.toString(),
    requestedDocEn: (j['requestedDocument'] as Map?)?['labelEn']?.toString(),
  );

  @override
  List<Object?> get props => [guid, status, requestedDocType];
}
