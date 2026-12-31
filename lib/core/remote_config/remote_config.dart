import 'dart:convert';

import 'package:equatable/equatable.dart';

import 'remote_config_rules.dart';

/// Remote configuration (docs/REMOTE_CONFIG_SPEC.md §3): data only. Every
/// field has a default that changes nothing, so [RemoteConfig.empty] is
/// exactly today's app.

/// A bilingual text: both languages are required.
final class LocalText extends Equatable {
  const LocalText(this.ar, this.en);

  final String ar;
  final String en;

  String of(String lang) => lang == 'ar' ? ar : en;

  /// Both `ar` and `en`, trimmed and at most [max] chars; null otherwise.
  /// [cut]: a longer text is cut at [max] instead of being dropped.
  static LocalText? parse(Object? raw, int max, {bool cut = false}) {
    if (raw is! Map) return null;
    String? one(Object? v) {
      if (v is! String) return null;
      final s = v.replaceAll(RegExp(r'[\x00-\x08\x0B-\x1F\x7F]'), '').trim();
      if (s.isEmpty) return null;
      if (s.length > max) return cut ? s.substring(0, max).trimRight() : null;
      return s;
    }

    final ar = one(raw['ar']), en = one(raw['en']);
    return ar == null || en == null ? null : LocalText(ar, en);
  }

  @override
  List<Object?> get props => [ar, en];
}

/// A start / end window, end exclusive.
final class Schedule extends Equatable {
  const Schedule(this.start, this.end);

  final DateTime start;
  final DateTime end;

  bool activeAt(DateTime now) => !now.isBefore(start) && now.isBefore(end);

  static Schedule? parse(Map raw) {
    final s = parseRiyadhTime(raw['startsAt']);
    final e = parseRiyadhTime(raw['endsAt']);
    if (s == null || e == null || !e.isAfter(s)) return null;
    return Schedule(s, e);
  }

  @override
  List<Object?> get props => [start, end];
}

/// One colour set (light or dark) — ARGB ints keyed by role.
typedef SeasonalColors = Map<String, int>;

final class ThemeArtwork extends Equatable {
  const ThemeArtwork({
    this.brand,
    required this.lang,
    required this.mode,
    required this.url,
  });

  final String? brand;
  final String lang;

  /// 'light' | 'dark'.
  final String mode;
  final String url;

  @override
  List<Object?> get props => [brand, lang, mode, url];
}

/// One decor image in its light and dark variant (either may be missing;
/// the other mode is never borrowed — a light pattern on a dark bar reads
/// wrong).
final class DecorImage extends Equatable {
  const DecorImage({this.light, this.dark});

  final String? light;
  final String? dark;

  String? forMode({required bool dark}) => dark ? this.dark : light;

  static DecorImage? parse(Object? raw) {
    if (raw is String) {
      final u = allowedUrl(raw, RemoteConfigRules.mediaHosts);
      return u == null ? null : DecorImage(light: u, dark: u);
    }
    if (raw is! Map) return null;
    final l = allowedUrl(raw['light'], RemoteConfigRules.mediaHosts);
    final d = allowedUrl(raw['dark'], RemoteConfigRules.mediaHosts);
    return l == null && d == null ? null : DecorImage(light: l, dark: d);
  }

  @override
  List<Object?> get props => [light, dark];
}

/// The once-per-day splash and the once-per-occasion greeting sheet.
final class OccasionMoment extends Equatable {
  const OccasionMoment({this.image, this.title, this.body});

  final DecorImage? image;
  final LocalText? title;
  final LocalText? body;

  static OccasionMoment? parse(Object? raw) {
    if (raw is! Map) return null;
    final m = OccasionMoment(
      image: DecorImage.parse(raw['image']),
      title: LocalText.parse(raw['title'], RemoteConfigRules.maxTitle),
      body: LocalText.parse(raw['body'], RemoteConfigRules.maxBody, cut: true),
    );
    return m.image == null && m.title == null ? null : m;
  }

  @override
  List<Object?> get props => [image, title, body];
}

/// A seasonal theme pack (§3.3, §3.7): colour roles remapped over the
/// design tokens for light and dark, decor slots, the greeting strip /
/// badge, the occasion splash and greeting sheet.
final class SeasonalTheme extends Equatable {
  const SeasonalTheme({
    required this.id,
    required this.schedule,
    this.name,
    this.priority = 0,
    this.light = const {},
    this.dark = const {},
    this.artwork = const [],
    this.lottieUrl,
    this.greeting,
    this.badgeUrl,
    this.badgeAlt,
    this.decor = const {},
    this.tabIcons = const {},
    this.splash,
    this.greetingSheet,
    this.confetti = false,
    this.brands = const [],
    this.platforms = const [],
  });

  final String id;
  final Schedule schedule;

  /// The occasion's name, the label of its option in Settings › المظهر
  /// (e.g. «اليوم الوطني»); the app falls back to a generic label.
  final LocalText? name;
  final int priority;
  final SeasonalColors light;
  final SeasonalColors dark;
  final List<ThemeArtwork> artwork;

  /// Read and validated; this build shows static artwork only.
  final String? lottieUrl;
  final LocalText? greeting;
  final String? badgeUrl;
  final LocalText? badgeAlt;

  /// Named decor slots (RemoteConfigRules.decorSlots).
  final Map<String, DecorImage> decor;

  /// Image icons for the tab bar (RemoteConfigRules.tabIconKeys).
  final Map<String, DecorImage> tabIcons;
  final OccasionMoment? splash;
  final OccasionMoment? greetingSheet;

  /// Celebratory confetti with the greeting sheet (bounded, once).
  final bool confetti;

  /// Empty = every brand / platform.
  final List<String> brands;
  final List<String> platforms;

  bool targets({required String brand, required String platform}) =>
      (brands.isEmpty || brands.contains(brand)) &&
      (platforms.isEmpty || platforms.contains(platform));

  /// Whether this theme restyles the whole app (any token role beyond the
  /// greeting strip's four, or any decor slot).
  bool get isPack =>
      decor.isNotEmpty ||
      tabIcons.isNotEmpty ||
      [...light.keys, ...dark.keys].any((k) => !_stripRoles.contains(k));

  static const _stripRoles = {'accent', 'onAccent', 'accentText', 'accentSoft'};

  /// The header artwork for [brand] / [lang] / [mode] (§3.3): same brand
  /// (or none) + lang + mode, else the same mode in the other language.
  String? artworkFor({
    required String brand,
    required String lang,
    required bool dark,
  }) {
    final mode = dark ? 'dark' : 'light';
    final mine = artwork
        .where((a) => a.brand == null || a.brand == brand)
        .where((a) => a.mode == mode);
    for (final a in mine) {
      if (a.lang == lang) return a.url;
    }
    return mine.isEmpty ? null : mine.first.url;
  }

  @override
  List<Object?> get props => [
    id,
    schedule,
    name,
    priority,
    light,
    dark,
    artwork,
    lottieUrl,
    greeting,
    badgeUrl,
    badgeAlt,
    decor,
    tabIcons,
    splash,
    greetingSheet,
    confetti,
    brands,
    platforms,
  ];
}

enum PopupType { modal, bottomSheet, banner }

enum PopupFrequency { once, oncePerDay, everyLaunch }

enum AudienceSegment { any, guest, registered }

final class PopupAudience extends Equatable {
  const PopupAudience({
    this.segment = AudienceSegment.any,
    this.carModels = const [],
    this.cities = const [],
    this.brands = const [],
    this.platforms = const [],
    this.minAppVersion,
  });

  final AudienceSegment segment;
  final List<String> carModels;
  final List<String> cities;
  final List<String> brands;
  final List<String> platforms;
  final String? minAppVersion;

  @override
  List<Object?> get props => [
    segment,
    carModels,
    cities,
    brands,
    platforms,
    minAppVersion,
  ];
}

final class RemotePopup extends Equatable {
  const RemotePopup({
    required this.id,
    required this.type,
    required this.title,
    this.body,
    this.imageUrl,
    this.ctaLabel,
    this.ctaLink,
    this.dismissLabel,
    required this.schedule,
    this.audience = const PopupAudience(),
    this.frequency = PopupFrequency.once,
    this.cap = 1,
    this.priority = 0,
    this.screens = const ['home'],
  });

  final String id;
  final PopupType type;
  final LocalText title;
  final LocalText? body;
  final String? imageUrl;
  final LocalText? ctaLabel;
  final String? ctaLink;
  final LocalText? dismissLabel;
  final Schedule schedule;
  final PopupAudience audience;
  final PopupFrequency frequency;

  /// Total shows allowed on this device.
  final int cap;
  final int priority;
  final List<String> screens;

  @override
  List<Object?> get props => [
    id,
    type,
    title,
    body,
    imageUrl,
    ctaLabel,
    ctaLink,
    dismissLabel,
    schedule,
    audience,
    frequency,
    cap,
    priority,
    screens,
  ];
}

final class HomeSectionRule extends Equatable {
  const HomeSectionRule(this.id, this.visible);

  final String id;
  final bool visible;

  @override
  List<Object?> get props => [id, visible];
}

final class RemoteNotice extends Equatable {
  const RemoteNotice({
    required this.id,
    required this.warning,
    required this.text,
    required this.schedule,
    this.dismissible = true,
    this.deepLink,
  });

  final String id;
  final bool warning;
  final LocalText text;
  final Schedule schedule;
  final bool dismissible;
  final String? deepLink;

  @override
  List<Object?> get props => [
    id,
    warning,
    text,
    schedule,
    dismissible,
    deepLink,
  ];
}

final class FaqEntry extends Equatable {
  const FaqEntry(this.id, this.q, this.a);

  final String id;
  final LocalText q;
  final LocalText a;

  @override
  List<Object?> get props => [id, q, a];
}

final class RemoteContent extends Equatable {
  const RemoteContent({
    this.hotline,
    this.whatsapp,
    this.termsUrl,
    this.privacyUrl,
    this.partsReturnUrl,
    this.faq = const [],
    this.notice,
  });

  final String? hotline;
  final String? whatsapp;
  final LocalText? termsUrl;
  final LocalText? privacyUrl;
  final LocalText? partsReturnUrl;
  final List<FaqEntry> faq;
  final RemoteNotice? notice;

  @override
  List<Object?> get props => [
    hotline,
    whatsapp,
    termsUrl,
    privacyUrl,
    partsReturnUrl,
    faq,
    notice,
  ];
}

/// The effective remote configuration.
final class RemoteConfig extends Equatable {
  const RemoteConfig({
    this.configVersion,
    this.preview = false,
    this.previewNow,
    this.flags = const {},
    this.minVersion,
    this.recommendedVersion,
    this.storeUrl,
    this.updateMessage,
    this.themes = const [],
    this.maxPopupsPerSession = 1,
    this.popups = const [],
    this.homeSections = const [],
    this.content = const RemoteContent(),
  });

  /// No overrides at all: today's app.
  static const empty = RemoteConfig();

  final String? configVersion;
  final bool preview;

  /// Preview only: the simulated "now" for schedules.
  final DateTime? previewNow;
  final Map<String, bool> flags;
  final String? minVersion;
  final String? recommendedVersion;
  final String? storeUrl;
  final LocalText? updateMessage;
  final List<SeasonalTheme> themes;
  final int maxPopupsPerSession;
  final List<RemotePopup> popups;
  final List<HomeSectionRule> homeSections;
  final RemoteContent content;

  /// The clock schedules are checked against (preview may simulate one).
  DateTime clock(DateTime deviceNow) => previewNow ?? deviceNow.toUtc();

  /// The active theme with the highest priority at [now], or null.
  SeasonalTheme? activeTheme(DateTime now, {String? brand, String? platform}) {
    SeasonalTheme? best;
    for (final t in themes) {
      if (!t.schedule.activeAt(now)) continue;
      if (brand != null && t.brands.isNotEmpty && !t.brands.contains(brand)) {
        continue;
      }
      if (platform != null &&
          t.platforms.isNotEmpty &&
          !t.platforms.contains(platform)) {
        continue;
      }
      if (best == null || t.priority > best.priority) best = t;
    }
    return best;
  }

  /// The notice when it is inside its window at [now].
  RemoteNotice? activeNotice(DateTime now) {
    final n = content.notice;
    return n != null && n.schedule.activeAt(now) ? n : null;
  }

  /// Home section ids in display order with their visibility (§3.5): the
  /// listed ids first, then the unlisted known ids in the default order.
  List<HomeSectionRule> get orderedHomeSections {
    final listed = homeSections.map((r) => r.id).toSet();
    return [
      ...homeSections,
      for (final id in RemoteConfigRules.homeSections)
        if (!listed.contains(id)) HomeSectionRule(id, true),
    ];
  }

  bool homeSectionVisible(String id) =>
      homeSections.where((r) => r.id == id).firstOrNull?.visible ?? true;

  @override
  List<Object?> get props => [
    configVersion,
    preview,
    previewNow,
    flags,
    minVersion,
    recommendedVersion,
    storeUrl,
    updateMessage,
    themes,
    maxPopupsPerSession,
    popups,
    homeSections,
    content,
  ];
}

/// The parser's result: the config, or null when the whole payload is
/// unusable, plus what it dropped (for tests and debug logs; never shown).
final class ParseResult {
  const ParseResult(this.config, this.dropped);

  final RemoteConfig? config;
  final List<String> dropped;
}

/// Parses and validates a config payload (§4.1). Each section is checked on
/// its own: a bad section falls back to its default, the rest is kept.
abstract final class RemoteConfigParser {
  static ParseResult parseBody(String body, {String platform = 'android'}) {
    if (utf8.encode(body).length > RemoteConfigRules.maxBodyBytes) {
      return const ParseResult(null, ['body: too large']);
    }
    try {
      return parse(jsonDecode(body), platform: platform);
    } catch (_) {
      return const ParseResult(null, ['body: not JSON']);
    }
  }

  static ParseResult parse(Object? json, {String platform = 'android'}) {
    _platform = platform;
    final dropped = <String>[];
    if (json is! Map) return const ParseResult(null, ['body: not an object']);
    final schema = json['schemaVersion'];
    if (schema is! int ||
        schema < 1 ||
        schema > RemoteConfigRules.supportedSchema) {
      return ParseResult(null, ['schemaVersion: $schema']);
    }

    T? section<T>(String name, T? Function(Object raw) read) {
      final raw = json[name];
      if (raw == null) return null;
      try {
        final v = read(raw);
        if (v == null) dropped.add('$name: invalid');
        return v;
      } catch (_) {
        dropped.add('$name: invalid');
        return null;
      }
    }

    final preview = json['preview'] == true;
    final themesRaw =
        json['themes'] ?? (json['theme'] == null ? null : [json['theme']]);
    final themes = themesRaw == null
        ? const <SeasonalTheme>[]
        : _list(
            themesRaw,
            RemoteConfigRules.maxThemes,
            (m) => _theme(m),
            'themes',
            dropped,
          );
    final popups = section(
      'popups',
      (r) => _list(
        r,
        RemoteConfigRules.maxPopups,
        (m) => _popup(m, dropped),
        'popups',
        dropped,
      ),
    );
    final settings = section('popupSettings', (r) => r is Map ? r : null);
    final perSession = settings?['maxPerSession'];

    return ParseResult(
      RemoteConfig(
        configVersion: json['configVersion'] is String
            ? (json['configVersion'] as String).substring(
                0,
                (json['configVersion'] as String).length.clamp(0, 40),
              )
            : null,
        preview: preview,
        previewNow: preview ? parseRiyadhTime(json['previewNow']) : null,
        flags: section('flags', _flags) ?? const {},
        minVersion: section('minVersion', _platformVersion),
        recommendedVersion: section('recommendedVersion', _platformVersion),
        storeUrl: section(
          'storeUrl',
          (r) => allowedUrl(_forPlatform(r), RemoteConfigRules.storeHosts),
        ),
        updateMessage: section(
          'updateMessage',
          (r) => LocalText.parse(r, RemoteConfigRules.maxBody),
        ),
        themes: themes,
        maxPopupsPerSession: perSession is int
            ? perSession.clamp(1, RemoteConfigRules.maxPerSessionCap)
            : 1,
        popups: popups ?? const [],
        homeSections: section('home', _home) ?? const [],
        content:
            section('content', (r) => _content(r, dropped)) ??
            const RemoteContent(),
      ),
      dropped,
    );
  }

  /// The platform `{ios, android}` objects resolve for (set per parse).
  static String _platform = 'android';

  static Object? _forPlatform(Object? raw) => raw is Map ? raw[_platform] : raw;

  static String? _platformVersion(Object raw) =>
      parseVersion(_forPlatform(raw));

  static List<T> _list<T>(
    Object raw,
    int max,
    T? Function(Map m) one,
    String name,
    List<String> dropped,
  ) {
    if (raw is! List) throw const FormatException();
    final out = <T>[];
    final ids = <String>{};
    for (final item in raw) {
      if (out.length >= max) {
        dropped.add('$name: over $max');
        break;
      }
      final v = item is Map ? one(item) : null;
      if (v == null) {
        dropped.add('$name: item');
        continue;
      }
      final id = switch (v) {
        SeasonalTheme t => t.id,
        RemotePopup p => p.id,
        FaqEntry f => f.id,
        _ => null,
      };
      if (id != null && !ids.add(id)) {
        dropped.add('$name: duplicate $id');
        continue;
      }
      out.add(v);
    }
    return out;
  }

  static Map<String, bool>? _flags(Object raw) {
    if (raw is! Map) return null;
    final out = <String, bool>{};
    for (final e in raw.entries) {
      if (out.length >= RemoteConfigRules.maxFlags) break;
      if (e.key is String && e.value is bool) {
        out[e.key as String] = e.value as bool;
      }
    }
    return out;
  }

  static String? _id(Object? raw) =>
      raw is String && RemoteConfigRules.idPattern.hasMatch(raw) ? raw : null;

  static int _priority(Object? raw) => raw is int ? raw.clamp(0, 1000) : 0;

  static SeasonalColors _colors(Object? raw) {
    if (raw is! Map) return const {};
    final out = <String, int>{};
    for (final e in raw.entries) {
      if (!RemoteConfigRules.colorRoles.contains(e.key)) continue;
      final c = parseHexColor(e.value);
      if (c != null) out[e.key as String] = c;
    }
    return out;
  }

  static SeasonalTheme? _theme(Map m) {
    final id = _id(m['id']);
    final schedule = Schedule.parse(m);
    if (id == null || schedule == null) return null;
    final colors = m['colors'];
    final art = <ThemeArtwork>[];
    if (m['artwork'] is List) {
      for (final a in m['artwork'] as List) {
        if (a is! Map) continue;
        final url = allowedUrl(a['url'], RemoteConfigRules.mediaHosts);
        final lang = a['lang'], mode = a['mode'];
        final brand = a['brand'];
        if (url == null ||
            (lang != 'ar' && lang != 'en') ||
            (mode != 'light' && mode != 'dark')) {
          continue;
        }
        if (brand != null && brand != 'toyota' && brand != 'lexus') continue;
        art.add(
          ThemeArtwork(
            brand: brand as String?,
            lang: lang as String,
            mode: mode as String,
            url: url,
          ),
        );
      }
    }
    final badge = m['badge'];
    return SeasonalTheme(
      id: id,
      schedule: schedule,
      priority: _priority(m['priority']),
      light: colors is Map ? _colors(colors['light']) : const {},
      dark: colors is Map ? _colors(colors['dark']) : const {},
      artwork: art,
      lottieUrl: allowedUrl(m['lottieUrl'], RemoteConfigRules.mediaHosts),
      name: LocalText.parse(
        m['name'],
        RemoteConfigRules.maxPackName,
        cut: true,
      ),
      greeting: LocalText.parse(m['greeting'], RemoteConfigRules.maxGreeting),
      badgeUrl: badge is Map
          ? allowedUrl(badge['url'], RemoteConfigRules.mediaHosts)
          : null,
      badgeAlt: badge is Map
          ? LocalText.parse(badge['alt'], RemoteConfigRules.maxGreeting)
          : null,
      decor: _decor(m['decor'], RemoteConfigRules.decorSlots),
      tabIcons: _decor(m['tabIcons'], RemoteConfigRules.tabIconKeys),
      splash: OccasionMoment.parse(m['splash']),
      greetingSheet: OccasionMoment.parse(m['greetingSheet']),
      confetti: m['confetti'] == true,
      brands: [
        for (final b in _strings(m['brands']))
          if (b == 'toyota' || b == 'lexus') b,
      ],
      platforms: [
        for (final p in _strings(m['platforms']))
          if (p == 'ios' || p == 'android') p,
      ],
    );
  }

  static Map<String, DecorImage> _decor(Object? raw, Set<String> keys) {
    if (raw is! Map) return const {};
    return {
      for (final e in raw.entries)
        if (e.key is String && keys.contains(e.key))
          e.key as String: ?DecorImage.parse(e.value),
    };
  }

  static List<String> _strings(Object? raw, {int max = 50}) => raw is List
      ? [
          for (final v in raw.take(max))
            if (v is String && v.trim().isNotEmpty) v.trim().toLowerCase(),
        ]
      : const [];

  static PopupAudience _audience(Object? raw) {
    if (raw is! Map) return const PopupAudience();
    return PopupAudience(
      segment: switch (raw['segment']) {
        'guest' => AudienceSegment.guest,
        'registered' => AudienceSegment.registered,
        _ => AudienceSegment.any,
      },
      carModels: _strings(raw['carModels']),
      cities: _strings(raw['cities']),
      brands: _strings(raw['brands']),
      platforms: _strings(raw['platforms']),
      minAppVersion: parseVersion(raw['minAppVersion']),
    );
  }

  static RemotePopup? _popup(Map m, List<String> dropped) {
    final id = _id(m['id']);
    final type = switch (m['type']) {
      'modal' => PopupType.modal,
      'bottom_sheet' => PopupType.bottomSheet,
      'banner' => PopupType.banner,
      _ => null,
    };
    final title = LocalText.parse(m['title'], RemoteConfigRules.maxTitle);
    final schedule = Schedule.parse(m);
    if (id == null || type == null || title == null || schedule == null) {
      return null;
    }

    // A CTA must be complete and on the route allow-list; a popup whose
    // button is not allowed is dropped, never shown without it.
    LocalText? ctaLabel;
    String? ctaLink;
    final cta = m['cta'];
    if (cta != null) {
      if (cta is! Map) return null;
      ctaLabel = LocalText.parse(cta['label'], RemoteConfigRules.maxLabel);
      ctaLink = allowedDeepLink(cta['deepLink']);
      if (ctaLabel == null || ctaLink == null) {
        dropped.add('popups: $id cta');
        return null;
      }
    }
    final f = m['frequency'];
    final mode = switch (f is Map ? f['mode'] : null) {
      'once_per_day' => PopupFrequency.oncePerDay,
      'every_launch' => PopupFrequency.everyLaunch,
      _ => PopupFrequency.once,
    };
    final rawCap = f is Map ? f['cap'] : null;
    final cap = mode == PopupFrequency.once
        ? 1
        : rawCap is int
        ? rawCap.clamp(1, RemoteConfigRules.maxFrequencyCap)
        : mode == PopupFrequency.everyLaunch
        ? RemoteConfigRules.defaultEveryLaunchCap
        : RemoteConfigRules.maxFrequencyCap;
    final screens = [
      for (final s in _strings(m['screens']))
        if (RemoteConfigRules.popupScreens.contains(s)) s,
    ];
    return RemotePopup(
      id: id,
      type: type,
      title: title,
      body: LocalText.parse(m['body'], RemoteConfigRules.maxBody, cut: true),
      imageUrl: allowedUrl(m['imageUrl'], RemoteConfigRules.mediaHosts),
      ctaLabel: ctaLabel,
      ctaLink: ctaLink,
      dismissLabel: LocalText.parse(
        m['dismissLabel'],
        RemoteConfigRules.maxLabel,
      ),
      schedule: schedule,
      audience: _audience(m['audience']),
      frequency: mode,
      cap: cap,
      priority: _priority(m['priority']),
      screens: screens.isEmpty ? const ['home'] : screens,
    );
  }

  static List<HomeSectionRule>? _home(Object raw) {
    if (raw is! Map) return null;
    final list = raw['sections'];
    if (list is! List) return null;
    final seen = <String>{};
    return [
      for (final s in list)
        if (s is Map &&
            s['id'] is String &&
            RemoteConfigRules.homeSections.contains(s['id']) &&
            seen.add(s['id'] as String))
          HomeSectionRule(s['id'] as String, s['visible'] != false),
    ];
  }

  static String? _digits(Object? raw) {
    if (raw is! String) return null;
    final s = raw.trim();
    return RegExp(r'^\d{6,15}$').hasMatch(s) ? s : null;
  }

  static LocalText? _webUrls(Object? raw) {
    if (raw is! Map) return null;
    final ar = allowedUrl(raw['ar'], RemoteConfigRules.webHosts);
    final en = allowedUrl(raw['en'], RemoteConfigRules.webHosts);
    return ar == null || en == null ? null : LocalText(ar, en);
  }

  static RemoteContent? _content(Object raw, List<String> dropped) {
    if (raw is! Map) return null;
    final contact = raw['contact'];
    final legal = raw['legal'];
    final faq = raw['faq'] == null
        ? const <FaqEntry>[]
        : _list(
            raw['faq'] as Object,
            RemoteConfigRules.maxFaq,
            (m) {
              final id = _id(m['id']);
              final q = LocalText.parse(m['q'], RemoteConfigRules.maxFaqQ);
              final a = LocalText.parse(m['a'], RemoteConfigRules.maxFaqA);
              return id == null || q == null || a == null
                  ? null
                  : FaqEntry(id, q, a);
            },
            'faq',
            dropped,
          );
    RemoteNotice? notice;
    final n = raw['notice'];
    if (n is Map) {
      final id = _id(n['id']);
      final text = LocalText.parse(n['text'], RemoteConfigRules.maxNotice);
      final schedule = Schedule.parse(n);
      final link = n['deepLink'] == null
          ? null
          : allowedDeepLink(n['deepLink']);
      final linkOk = n['deepLink'] == null || link != null;
      if (id != null && text != null && schedule != null && linkOk) {
        notice = RemoteNotice(
          id: id,
          warning: n['level'] == 'warning',
          text: text,
          schedule: schedule,
          dismissible: n['dismissible'] != false,
          deepLink: link,
        );
      } else {
        dropped.add('content.notice');
      }
    }
    return RemoteContent(
      hotline: contact is Map ? _digits(contact['hotline']) : null,
      whatsapp: contact is Map ? _digits(contact['whatsapp']) : null,
      termsUrl: legal is Map ? _webUrls(legal['termsUrl']) : null,
      privacyUrl: legal is Map ? _webUrls(legal['privacyUrl']) : null,
      partsReturnUrl: legal is Map ? _webUrls(legal['partsReturnUrl']) : null,
      faq: faq,
      notice: notice,
    );
  }
}
