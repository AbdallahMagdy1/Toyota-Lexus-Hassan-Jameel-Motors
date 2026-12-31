import '../../../core/utils/media_url.dart' show absoluteMediaUrl;
import '../../home/domain/home_models.dart';

// The CDN helpers moved to core (every image path resolves relative URLs).
export '../../../core/utils/media_url.dart' show absoluteMediaUrl, kMediaCdn;

/// One set of REAL showroom photos of a stock car: the photos taken of one
/// chassis ([sn]) in one colour ([colorId]), in display order. A null [sn]
/// is the product's shared set (photos not tied to one chassis).
///
/// Source: `GET /api/app/online/car-images` (the website's
/// `api/online/car-images`, SP `dbo.Site_Page_siteFetchCarSNImages`):
/// `{ "<productId>": [ { "sn", "colorId", "images": [absolute URLs] } ] }`.
/// See docs/integration/online_car_images.md.
final class CarSnGroup {
  const CarSnGroup({this.sn, this.colorId, this.images = const []});

  final String? sn;
  final String? colorId;
  final List<String> images;

  factory CarSnGroup.fromJson(Map<String, dynamic> j) {
    final seen = <String>{};
    final images = <String>[];
    for (final u in (j['images'] as List?) ?? const []) {
      final url = absoluteMediaUrl(_text(u));
      if (url != null && seen.add(url)) images.add(url);
    }
    return CarSnGroup(
      sn: _text(j['sn']),
      colorId: _text(j['colorId']),
      images: images,
    );
  }
}

String? _text(Object? v) {
  final t = v?.toString().trim() ?? '';
  return t.isEmpty ? null : t;
}

/// The whole car-images feed. [available] is false when the backend has
/// no such endpoint yet (404) or the call failed: callers then fall back
/// to [stockRealPhotos]. The map is empty in that case, never an error.
final class CarImagesFeed {
  const CarImagesFeed(this.byProduct, {this.available = true});

  /// Endpoint missing / failed: empty, use the fallback.
  static const unavailable = CarImagesFeed({}, available: false);

  /// Product id (trimmed, lower case) → its photo sets.
  final Map<String, List<CarSnGroup>> byProduct;
  final bool available;

  /// Parses the `Dictionary<ProductID, List<CarSnGroupDto>>` body. Sets
  /// without a photo are dropped; product ids match trimmed and
  /// case-insensitively (ERP ids).
  factory CarImagesFeed.fromJson(Map<String, dynamic> j) => CarImagesFeed({
    for (final e in j.entries)
      if (e.key.trim().isNotEmpty && e.value is List)
        _key(e.key): [
          for (final g in (e.value as List).whereType<Map<String, dynamic>>())
            if (CarSnGroup.fromJson(g) case final s when s.images.isNotEmpty) s,
        ],
  });

  static String _key(String productId) => productId.trim().toLowerCase();

  /// Every photo set of [productId] (feed order).
  List<CarSnGroup> groupsOf(String? productId) {
    final k = _key(productId ?? '');
    return k.isEmpty ? const [] : byProduct[k] ?? const [];
  }

  /// The set for THIS car: the set whose sn is [sn], else the product's
  /// shared (null-sn) set. Without a known [sn], a product with a single
  /// set uses it. Otherwise (only other chassis' sets) none.
  CarSnGroup? groupFor(String? productId, String? sn) {
    final groups = groupsOf(productId);
    if (groups.isEmpty) return null;
    final want = (sn ?? '').trim().toLowerCase();
    if (want.isNotEmpty) {
      for (final g in groups) {
        if ((g.sn ?? '').toLowerCase() == want) return g;
      }
    }
    for (final g in groups) {
      if (g.sn == null) return g;
    }
    return want.isEmpty && groups.length == 1 ? groups.first : null;
  }

  /// Every set of [productId], this car's own ([groupFor]) first: the
  /// viewer's chassis / colour switcher.
  List<CarSnGroup> orderedFor(String? productId, String? sn) {
    final own = groupFor(productId, sn);
    return [
      ?own,
      for (final g in groupsOf(productId))
        if (!identical(g, own)) g,
    ];
  }
}

/// Fallback while the car-images endpoint is missing: real photos of one
/// stock car from the online detail row (`/api/app/online/vehicles/{slug}`
/// → [SliderVehicle.imageAr] / [SliderVehicle.imageEn], the row that
/// carries [SliderVehicle.sn]). A URL that is also a MODEL photo (the
/// store card photo, a colour photo, the model gallery) is not a real
/// photo of this car and is left out.
List<String> stockRealPhotos(
  SliderVehicle? detail, {
  Iterable<String?> modelPhotos = const [],
}) {
  if (detail == null) return const [];
  final model = {
    for (final u in modelPhotos)
      if (u != null && u.trim().isNotEmpty) u.trim(),
  };
  final seen = <String>{};
  return [
    for (final u in [detail.imageAr, detail.imageEn])
      if (u != null &&
          u.trim().isNotEmpty &&
          !model.contains(u.trim()) &&
          seen.add(u.trim()))
        u.trim(),
  ];
}

/// Session cache of each stock car's real-photo count (keyed by slug), so
/// the list card's «صور حقيقية · N» chip and the car page agree. The car
/// page records what it found; a card asks [resolve] once per slug.
abstract final class StockPhotoCounts {
  static final Map<String, int> _counts = {};
  static final Map<String, Future<int?>> _pending = {};

  /// The known count for [slug], or null when not resolved yet.
  static int? of(String? slug) =>
      slug == null || slug.isEmpty ? null : _counts[slug];

  /// Records the page's own count (it knows the chassis and every photo).
  static void record(String? slug, int count) {
    if (slug == null || slug.isEmpty) return;
    _counts[slug] = count;
  }

  /// The count for [slug], once per session. [carImages] is the session
  /// car-images feed (matched by [productId]); the stock [detail] is
  /// loaded only when a chassis set may apply (to read the car's sn), or
  /// for the fallback when the feed is unavailable ([cardImage], the
  /// card's model photo, is excluded there). A failed load is retried
  /// next time.
  static Future<int?> resolve(
    String? slug, {
    String? productId,
    Future<CarImagesFeed> Function()? carImages,
    required Future<SliderVehicle?> Function(String slug) detail,
    String? cardImage,
  }) {
    if (slug == null || slug.isEmpty) return Future.value();
    final known = _counts[slug];
    if (known != null) return Future.value(known);
    return _pending.putIfAbsent(slug, () async {
      try {
        final feed = carImages == null
            ? CarImagesFeed.unavailable
            : await carImages();
        if (feed.available) {
          final groups = feed.groupsOf(productId);
          final sn = groups.any((g) => g.sn != null)
              ? (await detail(slug))?.sn
              : null;
          final n = feed.groupFor(productId, sn)?.images.length ?? 0;
          return _counts.putIfAbsent(slug, () => n);
        }
        final d = await detail(slug);
        if (d == null) return null;
        final n = stockRealPhotos(d, modelPhotos: [cardImage]).length;
        return _counts.putIfAbsent(slug, () => n);
      } catch (_) {
        return null;
      } finally {
        _pending.remove(slug);
      }
    });
  }

  /// Tests.
  static void debugReset() {
    _counts.clear();
    _pending.clear();
  }
}
