import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;

import '../../../core/config/feature_flags.dart';

/// Settings «أرسل ملاحظاتك»: opens the mail composer to the feedback inbox
/// with the app version, platform and brand already filled in, so a report
/// can be matched to a build without asking the customer.
///
/// The inbox is the owner's to choose (docs/OWNER_TODO.md, section H):
/// while [FeatureFlags.appFeedback] is off or [AppFeedback.email] is empty
/// the row is hidden.
abstract final class AppFeedback {
  /// The feedback inbox (e.g. an apps@ address). Empty = not decided yet.
  static const String email = '';

  static bool get enabled => FeatureFlags.appFeedback && email.isNotEmpty;

  /// `mailto:` with a subject and a prefilled footer the customer writes
  /// above. Pure (no platform calls) so it is testable.
  static Uri mailUri({
    required String to,
    required String subject,
    required String intro,
    required String version,
    required String platform,
    required String brand,
    required String lang,
  }) {
    final body = [
      intro,
      '',
      '',
      '———',
      'App: $brand $version',
      'Platform: $platform',
      'Language: $lang',
    ].join('\n');
    // Uri(queryParameters:) encodes spaces as «+», which mail apps show
    // literally; build the query with %20 instead.
    String enc(String s) => Uri.encodeComponent(s);
    return Uri.parse('mailto:$to?subject=${enc(subject)}&body=${enc(body)}');
  }

  /// «iOS 18.1» / «Android …» — no device identifiers.
  static String platformLabel() {
    if (kIsWeb) return 'web';
    return '${Platform.operatingSystem} ${Platform.operatingSystemVersion}';
  }
}
