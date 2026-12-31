import 'package:equatable/equatable.dart';

/// «ملفات الاستخدام» (USAGE_SPEC §1): the eight usage profiles.
enum UsageProfileKey {
  heat,
  coast,
  hybrid,
  low,
  offroad,
  sport,
  tow,
  fleet;

  static UsageProfileKey? parse(String? s) {
    for (final k in values) {
      if (k.name == s) return k;
    }
    return null;
  }

  /// Automatic profiles are told in one line with «تغيير»; the others are
  /// only suggested and never activate without the customer's consent.
  bool get automatic =>
      this == heat || this == coast || this == hybrid || this == fleet;
}

/// Where an active profile comes from (transparency line).
enum UsageSource { auto, customer, technician, fleet }

final class ActiveUsageProfile extends Equatable {
  const ActiveUsageProfile({
    required this.key,
    this.source = UsageSource.auto,
    this.reason = '',
  });

  final UsageProfileKey key;
  final UsageSource source;

  /// Server text («تلقائي · لأن سيارتك مسجّلة في الخبر»).
  final String reason;

  @override
  List<Object?> get props => [key, source, reason];
}

final class TechnicianEvidence extends Equatable {
  const TechnicianEvidence({
    this.workOrder,
    this.note = '',
    this.photos = const [],
  });

  final String? workOrder;
  final String note;
  final List<String> photos;

  @override
  List<Object?> get props => [workOrder, note, photos];
}

final class SuggestedUsageProfile extends Equatable {
  const SuggestedUsageProfile({
    required this.key,
    this.reason = '',
    this.evidence,
    this.seasonId,
  });

  final UsageProfileKey key;
  final String reason;
  final TechnicianEvidence? evidence;
  final String? seasonId;

  @override
  List<Object?> get props => [key, reason, evidence, seasonId];
}

/// GET /cars/{id}/usage-profiles (USAGE_SPEC §2) — no endpoint yet.
final class UsageProfilesSnapshot extends Equatable {
  const UsageProfilesSnapshot({
    this.active = const [],
    this.suggested = const [],
    this.available = const [],
    this.scheduleBasis = '',
    this.autoNote = '',
  });

  final List<ActiveUsageProfile> active;
  final List<SuggestedUsageProfile> suggested;
  final List<UsageProfileKey> available;

  /// «حسب ملف: الساحل · الحرارة».
  final String scheduleBasis;

  /// The transparent automatic-activation line (server text), or empty.
  final String autoNote;

  bool isActive(UsageProfileKey k) => active.any((a) => a.key == k);

  UsageProfilesSnapshot toggled(UsageProfileKey k, {required bool on}) {
    final rest = [
      for (final a in active)
        if (a.key != k) a,
    ];
    return UsageProfilesSnapshot(
      active: on
          ? [...rest, ActiveUsageProfile(key: k, source: UsageSource.customer)]
          : rest,
      suggested: [
        for (final s in suggested)
          if (s.key != k || !on) s,
      ],
      available: available,
      scheduleBasis: scheduleBasis,
      autoNote: autoNote,
    );
  }

  @override
  List<Object?> get props => [
    active,
    suggested,
    available,
    scheduleBasis,
    autoNote,
  ];
}

/// One maintenance item the profile changes (values from the service
/// department's table; the app invents none).
final class ScheduleChange extends Equatable {
  const ScheduleChange({required this.item, this.standard, this.withProfile});

  final String item;
  final String? standard;
  final String? withProfile;

  @override
  List<Object?> get props => [item, standard, withProfile];
}

final class SeasonalCheck extends Equatable {
  const SeasonalCheck({
    required this.id,
    required this.name,
    this.window = '',
    this.items = '',
    this.price,
  });

  final String id;
  final String name;
  final String window;
  final String items;
  final double? price;

  @override
  List<Object?> get props => [id, name, window, items, price];
}

final class UsagePreview extends Equatable {
  const UsagePreview({
    this.scheduleChanges = const [],
    this.seasonalChecks = const [],
  });

  final List<ScheduleChange> scheduleChanges;
  final List<SeasonalCheck> seasonalChecks;

  @override
  List<Object?> get props => [scheduleChanges, seasonalChecks];
}

/// The season currently open for a profile (home card, notifications).
final class UsageSeason extends Equatable {
  const UsageSeason({
    required this.id,
    required this.profile,
    required this.name,
  });

  final String id;
  final UsageProfileKey profile;
  final String name;

  @override
  List<Object?> get props => [id, profile, name];
}

enum CertificateStatus { ok, watch }

final class CertificateResult extends Equatable {
  const CertificateResult({
    required this.item,
    this.status = CertificateStatus.ok,
    this.note = '',
  });

  final String item;
  final CertificateStatus status;
  final String note;

  @override
  List<Object?> get props => [item, status, note];
}

/// «جاهزة للموسم» certificate (shared as an image only, no public link).
final class SeasonCertificate extends Equatable {
  const SeasonCertificate({
    required this.profile,
    required this.seasonName,
    required this.checkName,
    required this.date,
    required this.branch,
    required this.carName,
    this.carImage,
    this.results = const [],
    this.photos = const [],
  });

  final UsageProfileKey profile;
  final String seasonName;
  final String checkName;
  final String date;
  final String branch;
  final String carName;
  final String? carImage;
  final List<CertificateResult> results;
  final List<String> photos;

  @override
  List<Object?> get props => [
    profile,
    seasonName,
    checkName,
    date,
    branch,
    carName,
    results,
  ];
}

/// GET /org/fleet/usage (USAGE_SPEC §2): one fleet profile, one combined
/// notification, groups by model.
final class FleetGroup extends Equatable {
  const FleetGroup({required this.model, this.count = 0, this.due = 0});

  final String model;
  final int count;
  final int due;

  @override
  List<Object?> get props => [model, count, due];
}

final class FleetUsage extends Equatable {
  const FleetUsage({
    this.approvedBy = '',
    this.groups = const [],
    this.pending = const [],
  });

  final String approvedBy;
  final List<FleetGroup> groups;

  /// Profiles proposed by a branch for some cars, awaiting the admin.
  final List<UsageProfileKey> pending;

  int get due => groups.fold(0, (a, g) => a + g.due);

  @override
  List<Object?> get props => [approvedBy, groups, pending];
}
