import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Safety recall / service campaign on one garage car
/// (FeatureFlags.recalls, docs/integration/vehicle_recalls.md).
///
/// Comes from the server only — `GET /api/app/garage/recalls?vin=…` or a
/// `recalls` array on the garage row. The app never decides that a car is
/// affected; an absent list means "none known".
enum RecallSeverity {
  /// A safety recall: red tag, home banner, push that cannot be muted.
  safety,

  /// A service campaign (quality / software update): the tag only.
  service,
}

enum RecallStatus {
  /// Announced for this VIN, not booked yet.
  open,

  /// An appointment exists for the remedy («مجدول · 12 نوفمبر»).
  scheduled,

  /// Remedy done (the server marks it; hidden everywhere).
  done,
}

@immutable
final class VehicleRecall extends Equatable {
  const VehicleRecall({
    required this.id,
    this.campaignCode,
    this.titleAr,
    this.titleEn,
    this.descriptionAr,
    this.descriptionEn,
    this.severity = RecallSeverity.service,
    this.status = RecallStatus.open,
    this.freeRepair = false,
    this.announcedAt,
    this.remedyAvailable = false,
    this.scheduledAt,
  });

  final String id;
  final String? campaignCode;
  final String? titleAr;
  final String? titleEn;
  final String? descriptionAr;
  final String? descriptionEn;
  final RecallSeverity severity;
  final RecallStatus status;
  final bool freeRepair;
  final DateTime? announcedAt;

  /// The parts / fix are available at the branches (booking makes sense).
  final bool remedyAvailable;

  /// Optional: the booked visit when [status] is scheduled (server), or
  /// the date booked from this phone ([withLocalBooking]).
  final DateTime? scheduledAt;

  bool get isSafety => severity == RecallSeverity.safety;
  bool get isOpen => status == RecallStatus.open;
  bool get isScheduled => status == RecallStatus.scheduled;

  String title(String lang) =>
      ((lang == 'ar' ? titleAr : titleEn) ?? titleEn ?? titleAr ?? '').trim();

  String description(String lang) =>
      ((lang == 'ar' ? descriptionAr : descriptionEn) ??
              descriptionEn ??
              descriptionAr ??
              '')
          .trim();

  /// Booked from this phone on [date]: shown «مجدول» until the server
  /// reports its own status. A server status other than open wins.
  VehicleRecall withLocalBooking(DateTime? date) =>
      date == null || status != RecallStatus.open
      ? this
      : VehicleRecall(
          id: id,
          campaignCode: campaignCode,
          titleAr: titleAr,
          titleEn: titleEn,
          descriptionAr: descriptionAr,
          descriptionEn: descriptionEn,
          severity: severity,
          status: RecallStatus.scheduled,
          freeRepair: freeRepair,
          announcedAt: announcedAt,
          remedyAvailable: remedyAvailable,
          scheduledAt: date,
        );

  static String? _s(Object? v) {
    final s = v?.toString().trim();
    return s == null || s.isEmpty ? null : s;
  }

  static DateTime? _d(Object? v) =>
      v == null ? null : DateTime.tryParse(v.toString());

  static bool _b(Object? v) =>
      v == true || v == 1 || '$v'.toLowerCase() == 'true';

  static RecallSeverity severityOf(Object? v) =>
      switch ('${v ?? ''}'.toLowerCase().trim()) {
        'safety' || 'safety_recall' || 'recall' => RecallSeverity.safety,
        _ => RecallSeverity.service,
      };

  static RecallStatus statusOf(Object? v) =>
      switch ('${v ?? ''}'.toLowerCase().trim()) {
        'scheduled' || 'booked' => RecallStatus.scheduled,
        'done' || 'completed' || 'closed' || 'remedied' => RecallStatus.done,
        _ => RecallStatus.open,
      };

  /// Null when the row has no id (nothing to key it by).
  static VehicleRecall? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final j = raw.cast<String, dynamic>();
    final id = _s(j['id'] ?? j['recallId']);
    if (id == null) return null;
    return VehicleRecall(
      id: id,
      campaignCode: _s(j['campaignCode']),
      titleAr: _s(j['titleAr']),
      titleEn: _s(j['titleEn']),
      descriptionAr: _s(j['descriptionAr']),
      descriptionEn: _s(j['descriptionEn']),
      severity: severityOf(j['severity']),
      status: statusOf(j['status']),
      freeRepair: _b(j['freeRepair']),
      announcedAt: _d(j['announcedAt']),
      remedyAvailable: _b(j['remedyAvailable']),
      scheduledAt: _d(j['scheduledAt']),
    );
  }

  @override
  List<Object?> get props => [id, status, scheduledAt, severity];
}

/// The recalls in a response body: a bare array, or `{recalls: [...]}`.
/// Rows without an id are dropped; anything else is "none".
List<VehicleRecall> parseRecalls(Object? body) {
  final list = body is List
      ? body
      : body is Map
      ? body['recalls']
      : null;
  if (list is! List) return const [];
  return [for (final r in list) ?VehicleRecall.tryParse(r)];
}

/// `recalls` on a garage row: null when the row does not carry the field
/// (the app then asks the per-VIN endpoint), else the parsed list.
List<VehicleRecall>? recallsOnGarageRow(Map<String, dynamic> j) =>
    j.containsKey('recalls') ? parseRecalls(j['recalls']) : null;

/// What the car card shows.
enum RecallTagKind { open, scheduled }

/// The tag for a car's recalls: «استدعاء» when any is open, else
/// «مجدول» when one is scheduled, else none.
RecallTagKind? recallTagOf(Iterable<VehicleRecall> recalls) {
  if (recalls.any((r) => r.isOpen)) return RecallTagKind.open;
  if (recalls.any((r) => r.isScheduled)) return RecallTagKind.scheduled;
  return null;
}

/// The recall a tap on the tag opens: the first open safety one, else any
/// open, else the scheduled one.
VehicleRecall? leadRecall(Iterable<VehicleRecall> recalls) =>
    recalls.where((r) => r.isOpen && r.isSafety).firstOrNull ??
    recalls.where((r) => r.isOpen).firstOrNull ??
    recalls.where((r) => r.isScheduled).firstOrNull;

/// The booking note line for [r] («حملة استدعاء: 24TA07») — the booking
/// request already carries a free-text `note`; nothing else changes.
String recallBookingNote(VehicleRecall r, String lang) {
  final code = r.campaignCode ?? r.id;
  return lang == 'ar' ? 'حملة استدعاء: $code' : 'Recall campaign: $code';
}

/// Per user, on this phone: the recall ids already surfaced (so a new one
/// raises the in-app banner exactly once), and the ones booked here with
/// the visit date (shown «مجدول» until the server marks them).
final class RecallStore {
  RecallStore._();

  static final RecallStore instance = RecallStore._();

  static String _seenKey(int u) => 'recalls_seen_$u';
  static String _bookedKey(int u) => 'recalls_booked_$u';

  Future<Set<String>> seen(int userId) async {
    try {
      final p = await SharedPreferences.getInstance();
      return {...?p.getStringList(_seenKey(userId))};
    } catch (_) {
      return const {};
    }
  }

  Future<void> markSeen(int userId, Iterable<String> ids) async {
    try {
      final p = await SharedPreferences.getInstance();
      final all = {...?p.getStringList(_seenKey(userId)), ...ids};
      await p.setStringList(_seenKey(userId), all.toList());
    } catch (_) {}
  }

  Future<Map<String, DateTime>> booked(int userId) async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_bookedKey(userId));
      if (raw == null) return const {};
      final j = jsonDecode(raw);
      if (j is! Map) return const {};
      return {
        for (final e in j.entries)
          '${e.key}': ?DateTime.tryParse('${e.value}'),
      };
    } catch (_) {
      return const {};
    }
  }

  Future<void> markBooked(int userId, String recallId, DateTime date) async {
    try {
      final p = await SharedPreferences.getInstance();
      final all = Map<String, DateTime>.of(await booked(userId))
        ..[recallId] = date;
      await p.setString(
        _bookedKey(userId),
        jsonEncode({
          for (final e in all.entries) e.key: e.value.toIso8601String(),
        }),
      );
    } catch (_) {}
  }

  /// The server finished these: the local booking note is no longer needed.
  Future<void> forgetBooked(int userId, Iterable<String> ids) async {
    final drop = ids.toSet();
    if (drop.isEmpty) return;
    try {
      final p = await SharedPreferences.getInstance();
      final all = Map<String, DateTime>.of(await booked(userId));
      final before = all.length;
      all.removeWhere((k, _) => drop.contains(k));
      if (all.length == before) return;
      await p.setString(
        _bookedKey(userId),
        jsonEncode({
          for (final e in all.entries) e.key: e.value.toIso8601String(),
        }),
      );
    } catch (_) {}
  }
}
