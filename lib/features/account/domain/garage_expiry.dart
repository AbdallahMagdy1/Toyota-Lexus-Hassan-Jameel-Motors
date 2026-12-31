import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'account_models.dart';

/// Backlog #70 — a car's paperwork dates: Istimara (registration),
/// insurance and Fahas (MVPI periodic inspection).
///
/// The garage rows from the server carry none of these, so the person
/// enters them and they stay ON THIS PHONE ([GarageExpiryStore]); nothing
/// is sent. The app only reminds: it never decides what is due — a date
/// the person typed is the whole rule.
enum ExpiryKind { registration, insurance, inspection }

@immutable
final class GarageExpiry extends Equatable {
  const GarageExpiry({this.registration, this.insurance, this.inspection});

  final DateTime? registration;
  final DateTime? insurance;
  final DateTime? inspection;

  DateTime? of(ExpiryKind k) => switch (k) {
    ExpiryKind.registration => registration,
    ExpiryKind.insurance => insurance,
    ExpiryKind.inspection => inspection,
  };

  GarageExpiry withDate(ExpiryKind k, DateTime? d) => GarageExpiry(
    registration: k == ExpiryKind.registration ? d : registration,
    insurance: k == ExpiryKind.insurance ? d : insurance,
    inspection: k == ExpiryKind.inspection ? d : inspection,
  );

  bool get isEmpty =>
      registration == null && insurance == null && inspection == null;

  static DateTime? _d(Object? v) => v is String ? DateTime.tryParse(v) : null;

  factory GarageExpiry.fromJson(Map<String, dynamic> j) => GarageExpiry(
    registration: _d(j['registration']),
    insurance: _d(j['insurance']),
    inspection: _d(j['inspection']),
  );

  static String? _day(DateTime? d) => d == null
      ? null
      : '${d.year.toString().padLeft(4, '0')}-'
            '${d.month.toString().padLeft(2, '0')}-'
            '${d.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> toJson() => {
    if (registration != null) 'registration': _day(registration),
    if (insurance != null) 'insurance': _day(insurance),
    if (inspection != null) 'inspection': _day(inspection),
  };

  @override
  List<Object?> get props => [registration, insurance, inspection];
}

/// One reminder: [kind] of [car] ends on [date] ([daysLeft] from today,
/// negative once past).
@immutable
final class ExpiryReminder extends Equatable {
  const ExpiryReminder({
    required this.car,
    required this.kind,
    required this.date,
    required this.daysLeft,
  });

  final GarageCar car;
  final ExpiryKind kind;
  final DateTime date;
  final int daysLeft;

  bool get expired => daysLeft < 0;

  @override
  List<Object?> get props => [car, kind, date, daysLeft];
}

/// How many days before a date the reminder shows.
const int expiryLeadDays = 30;

/// How long after a date an expired reminder keeps showing.
const int expiryGraceDays = 30;

/// The stable local key of [car] (the server's guid, else the VIN).
String? garageCarKey(GarageCar car) {
  final g = car.guid?.trim();
  if (g != null && g.isNotEmpty) return g;
  final v = car.vin?.trim();
  return v == null || v.isEmpty ? null : v;
}

/// The reminders due on [now]: every set date within [leadDays] ahead or
/// up to [graceDays] past, soonest (most overdue) first.
List<ExpiryReminder> dueExpiryReminders(
  List<GarageCar> cars,
  Map<String, GarageExpiry> dates, {
  required DateTime now,
  int leadDays = expiryLeadDays,
  int graceDays = expiryGraceDays,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final out = <ExpiryReminder>[];
  for (final car in cars) {
    final key = garageCarKey(car);
    final e = key == null ? null : dates[key];
    if (e == null) continue;
    for (final kind in ExpiryKind.values) {
      final d = e.of(kind);
      if (d == null) continue;
      final day = DateTime(d.year, d.month, d.day);
      // Calendar days (UTC arithmetic: no DST hour drift).
      final left = DateTime.utc(
        day.year,
        day.month,
        day.day,
      ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
      if (left <= leadDays && left >= -graceDays) {
        out.add(
          ExpiryReminder(car: car, kind: kind, date: day, daysLeft: left),
        );
      }
    }
  }
  out.sort((a, b) => a.daysLeft.compareTo(b.daysLeft));
  return out;
}

/// The dates per car, per signed-in user, in SharedPreferences. [changes]
/// ticks on every save so a mounted reminder card refreshes.
final class GarageExpiryStore {
  GarageExpiryStore._();

  static final GarageExpiryStore instance = GarageExpiryStore._();

  /// Bumped on every write.
  final ValueNotifier<int> changes = ValueNotifier(0);

  static String _key(int userId) => 'garage_expiry_$userId';

  Future<Map<String, GarageExpiry>> load(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(userId));
    if (raw == null) return const {};
    try {
      final j = jsonDecode(raw);
      if (j is! Map<String, dynamic>) return const {};
      return {
        for (final e in j.entries)
          if (e.value is Map<String, dynamic>)
            e.key: GarageExpiry.fromJson(e.value as Map<String, dynamic>),
      };
    } on FormatException {
      return const {};
    }
  }

  Future<void> save(int userId, String carKey, GarageExpiry expiry) async {
    final prefs = await SharedPreferences.getInstance();
    final all = Map<String, GarageExpiry>.of(await load(userId));
    if (expiry.isEmpty) {
      all.remove(carKey);
    } else {
      all[carKey] = expiry;
    }
    await prefs.setString(
      _key(userId),
      jsonEncode({for (final e in all.entries) e.key: e.value.toJson()}),
    );
    changes.value++;
  }
}
