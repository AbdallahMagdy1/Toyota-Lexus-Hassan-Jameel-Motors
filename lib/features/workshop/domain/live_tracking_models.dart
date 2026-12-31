/// Models for the dedicated live-tracking page (board Tracking).
///
/// The page runs on the existing work-order snapshot (`WorkOrder`, five ERP
/// stages). [LiveTrackingDetails] is the planned extra payload (per-stage
/// times, branch, ETA, service advisor) behind
/// `FeatureFlags.liveTrackingDetails` — contract in
/// docs/integration/workshop_tracking_and_packages.md.
library;

import 'package:equatable/equatable.dart';

String? _s(dynamic v) => v == null ? null : '$v';
int? _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v');
DateTime? _dt(dynamic v) => v == null ? null : DateTime.tryParse('$v');

String _pick(String lang, String? ar, String? en) =>
    (lang == 'ar' ? ar : en) ?? en ?? ar ?? '';

/// The service advisor on the job order.
final class ServiceAdvisor extends Equatable {
  const ServiceAdvisor({
    this.nameAr,
    this.nameEn,
    this.phone,
    this.whatsapp,
    this.replyMinutes,
  });

  factory ServiceAdvisor.fromJson(Map<String, dynamic> j) => ServiceAdvisor(
    nameAr: _s(j['nameAr']),
    nameEn: _s(j['nameEn']),
    phone: _s(j['phone']),
    whatsapp: _s(j['whatsapp']),
    replyMinutes: _i(j['replyMinutes']),
  );

  final String? nameAr;
  final String? nameEn;
  final String? phone;
  final String? whatsapp;

  /// Typical reply time («يرد عادة خلال 5 دقائق»); hidden when null.
  final int? replyMinutes;

  String name(String lang) => _pick(lang, nameAr, nameEn);

  @override
  List<Object?> get props => [nameAr, nameEn, phone, whatsapp, replyMinutes];
}

/// GET /api/app/account/work-orders/live?guid= (planned).
final class LiveTrackingDetails extends Equatable {
  const LiveTrackingDetails({
    this.branchAr,
    this.branchEn,
    this.etaAt,
    this.stageTimes = const [],
    this.lineCount,
    this.advisor,
  });

  factory LiveTrackingDetails.fromJson(Map<String, dynamic> j) {
    final st = j['stageTimes'];
    return LiveTrackingDetails(
      branchAr: _s(j['branchAr']),
      branchEn: _s(j['branchEn']),
      etaAt: _dt(j['etaAt']),
      // Five entries in ERP stage order (Open, InProcess, Under Test,
      // Ready to Release, SentForPayment); null = not reached yet.
      stageTimes: st is List ? [for (final v in st) _dt(v)] : const [],
      lineCount: _i(j['lineCount']),
      advisor: j['advisor'] is Map<String, dynamic>
          ? ServiceAdvisor.fromJson(j['advisor'] as Map<String, dynamic>)
          : null,
    );
  }

  final String? branchAr;
  final String? branchEn;

  /// Promised ready time.
  final DateTime? etaAt;
  final List<DateTime?> stageTimes;
  final int? lineCount;
  final ServiceAdvisor? advisor;

  String branch(String lang) => _pick(lang, branchAr, branchEn);

  DateTime? timeOf(int stage) =>
      stage >= 0 && stage < stageTimes.length ? stageTimes[stage] : null;

  @override
  List<Object?> get props => [
    branchAr,
    branchEn,
    etaAt,
    stageTimes,
    lineCount,
    advisor,
  ];
}
