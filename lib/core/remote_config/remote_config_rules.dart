/// The fixed rules remote config is checked against
/// (docs/REMOTE_CONFIG_SPEC.md §4, §7, §13.3). Everything here is compiled
/// into the app: the server can only pick values inside these lists.
abstract final class RemoteConfigRules {
  /// The schema versions this build understands.
  static const supportedSchema = 1;

  /// A response bigger than this is ignored (the last good copy stays).
  static const maxBodyBytes = 256 * 1024;

  static const maxPopups = 20;
  static const maxThemes = 10;
  static const maxFaq = 30;
  static const maxFlags = 200;

  static const maxTitle = 80;
  static const maxBody = 400;
  static const maxLabel = 40;
  static const maxGreeting = 120;

  /// The pack name shown as an appearance option (§3.7.8).
  static const maxPackName = 24;
  static const maxNotice = 200;
  static const maxFaqQ = 160;
  static const maxFaqA = 1200;
  static const maxDeepLink = 200;
  static const maxQueryValue = 120;
  static const maxPerSessionCap = 3;
  static const maxFrequencyCap = 20;
  static const defaultEveryLaunchCap = 3;

  /// Hosts images, the badge and Lottie may come from.
  static const mediaHosts = {
    'imagesfiles.hassanjameelapp.com',
    'fluttermobile.hassanjameelapp.com',
  };

  /// Hosts legal links may open.
  static const webHosts = {
    'hassanjameel.com.sa',
    'www.hassanjameel.com.sa',
    'toyotahj.com',
    'www.toyotahj.com',
    'lexushj.com',
    'www.lexushj.com',
  };

  /// Hosts the update button may open.
  static const storeHosts = {'apps.apple.com', 'play.google.com'};

  /// In-app routes a popup / notice CTA may open (§13.3). Payment,
  /// checkout, OTP, sign-in and onboarding routes are never here.
  static const deepLinkRoutes = {
    '/home',
    '/store',
    '/online-store',
    '/models',
    '/offers',
    '/finance',
    '/parts',
    '/protection',
    '/maintenance',
    '/maintenance/packages',
    '/used-cars',
    '/contact',
    '/coupons',
    '/news',
    '/notifications',
    '/tracking',
    '/favorites',
    '/settings',
    '/profile',
    '/finance-requests',
  };

  /// Query keys a deep link may carry (the routes above read only these).
  static const deepLinkQueryKeys = {'slug', 'type', 'category', 'year', 'kind'};

  /// Screens a popup may appear on.
  static const popupScreens = {'home', 'store'};

  /// Home sections the panel may order / hide, in the app's default order.
  static const homeSections = [
    'quickActions',
    'garageExpiry',
    'coupons',
    'offers',
    'protection',
    'odometer',
    'serviceHistory',
    'carCard',
  ];

  /// The theme-pack colour roles (§3.3, §3.7) — anything else is ignored.
  /// The first four colour the Home greeting strip; the rest remap the
  /// app's semantic tokens (ColorScheme / tab bar / app bar / progress /
  /// badges / illustrations). Error, status and price colours are never
  /// roles: they keep their meaning in every pack.
  static const colorRoles = {
    'accent',
    'onAccent',
    'accentText',
    'accentSoft',
    'primary',
    'onPrimary',
    'secondary',
    'primarySoft',
    'background',
    'appBar',
    'tabBar',
    'progress',
    'badge',
    'onBadge',
    'illustration',
  };

  /// The named decor slots a pack may fill (image / pattern URLs, light and
  /// dark). Every slot falls back to today's look when absent or broken.
  static const decorSlots = {
    'appBar',
    'tabBar',
    'homeHero',
    'sectionOrnament',
    'cardCorner',
    'emptyState',
    'accountHeader',
    'stage',
  };

  /// The tabs a pack may give an image icon (the existing glyph is the
  /// fallback).
  static const tabIconKeys = {'home', 'store', 'cart', 'orders', 'account'};

  static final idPattern = RegExp(r'^[a-z0-9_-]{1,64}$');

  /// Riyadh is UTC+3 all year (no daylight saving).
  static const riyadhOffset = Duration(hours: 3);
}

/// A checked `https` URL on [hosts], or null.
String? allowedUrl(Object? raw, Set<String> hosts) {
  if (raw is! String) return null;
  final s = raw.trim();
  if (s.isEmpty || s.length > 500) return null;
  final u = Uri.tryParse(s);
  if (u == null ||
      u.scheme != 'https' ||
      u.userInfo.isNotEmpty ||
      u.hasPort ||
      !hosts.contains(u.host.toLowerCase())) {
    return null;
  }
  return u.toString();
}

/// A checked in-app route (path on the allow-list, allowed query keys only),
/// or null. Never a scheme, a host or a `..` segment.
String? allowedDeepLink(Object? raw) {
  if (raw is! String) return null;
  final s = raw.trim();
  if (s.isEmpty ||
      s.length > RemoteConfigRules.maxDeepLink ||
      !s.startsWith('/') ||
      s.startsWith('//') ||
      s.contains('..') ||
      s.contains('\\') ||
      s.contains('#')) {
    return null;
  }
  final u = Uri.tryParse(s);
  if (u == null || u.hasScheme || u.hasAuthority) return null;
  if (!RemoteConfigRules.deepLinkRoutes.contains(u.path)) return null;
  for (final e in u.queryParametersAll.entries) {
    if (!RemoteConfigRules.deepLinkQueryKeys.contains(e.key)) return null;
    if (e.value.length != 1) return null;
    if (e.value.single.length > RemoteConfigRules.maxQueryValue) return null;
  }
  return s;
}

/// `#RRGGBB` → opaque ARGB int, or null (alpha, names and `rgb()` rejected).
int? parseHexColor(Object? raw) {
  if (raw is! String) return null;
  final m = RegExp(r'^#([0-9a-fA-F]{6})$').firstMatch(raw.trim());
  if (m == null) return null;
  return 0xFF000000 | int.parse(m.group(1)!, radix: 16);
}

/// ISO 8601 → UTC instant. A value without an offset is Asia/Riyadh.
DateTime? parseRiyadhTime(Object? raw) {
  if (raw is! String) return null;
  final s = raw.trim();
  if (s.isEmpty) return null;
  final hasZone = RegExp(r'(Z|[+-]\d{2}:?\d{2})$').hasMatch(s);
  final d = DateTime.tryParse(hasZone ? s : '${s}Z');
  if (d == null) return null;
  return hasZone
      ? d.toUtc()
      : d.toUtc().subtract(RemoteConfigRules.riyadhOffset);
}

/// The Riyadh calendar day of [utc] as `yyyy-mm-dd` (frequency caps).
String riyadhDay(DateTime utc) {
  final r = utc.toUtc().add(RemoteConfigRules.riyadhOffset);
  String two(int v) => v.toString().padLeft(2, '0');
  return '${r.year}-${two(r.month)}-${two(r.day)}';
}

/// `major.minor.patch` compare, number by number; a missing or non-numeric
/// part counts as 0. Negative: a < b.
int compareVersions(String a, String b) {
  List<int> parts(String v) => v
      .trim()
      .split(RegExp(r'[.+-]'))
      .take(3)
      .map((p) => int.tryParse(p) ?? 0)
      .toList();
  final pa = parts(a), pb = parts(b);
  for (var i = 0; i < 3; i++) {
    final x = i < pa.length ? pa[i] : 0;
    final y = i < pb.length ? pb[i] : 0;
    if (x != y) return x.compareTo(y);
  }
  return 0;
}

/// A plausible version string (`7`, `7.1`, `7.1.0`), or null.
String? parseVersion(Object? raw) {
  if (raw is! String) return null;
  final s = raw.trim();
  return RegExp(r'^\d{1,4}(\.\d{1,4}){0,2}$').hasMatch(s) ? s : null;
}
