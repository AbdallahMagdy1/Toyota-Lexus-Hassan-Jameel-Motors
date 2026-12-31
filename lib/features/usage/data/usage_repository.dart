import '../domain/usage_models.dart';

/// «ملفات الاستخدام» data (USAGE_SPEC §2). The server endpoints do not exist
/// yet: the app ships this interface only (no implementation, no API call).
/// The screens stay behind FeatureFlags.usageProfiles (off) and read the
/// repository from the injector only when one is registered (tests).
abstract interface class UsageProfilesRepository {
  /// Null = couldn't load (the error state; the schedule is unchanged).
  Future<UsageProfilesSnapshot?> load(String carId);

  /// PUT …/usage-profiles/{key} — false = nothing changed.
  Future<bool> setActive(String carId, UsageProfileKey key, {required bool on});

  /// POST …/dismiss — hidden until the next season.
  Future<void> dismiss(String carId, UsageProfileKey key, String? seasonId);

  Future<UsagePreview?> preview(String carId, UsageProfileKey key);

  /// The season currently open for this car (home card), or null.
  Future<UsageSeason?> currentSeason(String carId);

  Future<SeasonCertificate?> latestCertificate(String carId);

  /// Guests (USAGE_SPEC GuestSeason): the season's checks offered as
  /// normal services — no profile, no car. Empty = no card.
  Future<List<SeasonalCheck>> guestSeasonalChecks();

  /// «منشأة» accounts only.
  Future<FleetUsage?> fleetUsage();
}
