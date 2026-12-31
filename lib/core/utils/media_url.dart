import '../constants/api_paths.dart';

/// CDN image URLs coming from the ERP contain raw Arabic characters and
/// sometimes control characters (\r\n) in the file names. Browsers encode
/// these transparently (so the website works); Flutter's NetworkImage does
/// not — it either throws on parse or requests the raw bytes and 404s.
/// Normalize every media URL through here before handing it to Image.network.
String? cleanMediaUrl(String? url) {
  if (url == null) return null;
  // Strip control characters, normalize legacy backslashes, trim whitespace.
  var s = url
      .replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '')
      .replaceAll(r'\', '/')
      .trim();
  if (s.isEmpty) return null;
  // A path without a host («/Uploads/…», «assets/UrlImages/…», «//host/…»)
  // is a CDN file: every image goes to the network, and a bare path there
  // fails and leaves the slot blank (an Arabic row whose `imageAr` is
  // relative while `imageEn` is absolute lost its photo in Arabic only).
  s = absoluteMediaUrl(s) ?? s;
  final uri = Uri.tryParse(s);
  // Uri.toString() percent-encodes non-ASCII path characters (UTF-8), which
  // is exactly what the CDN expects.
  if (uri != null) return uri.toString();
  return Uri.encodeFull(s);
}

/// The ERP's media host (relative feed paths live here).
const String kMediaCdn = 'https://imagesfiles.hassanjameelapp.com';

/// [u] as an absolute URL: kept when it already has a scheme (http, https,
/// data, file, asset), else joined to [kMediaCdn] (leading slashes /
/// backslashes normalised; «//host/x» gets https).
String? absoluteMediaUrl(String? u) {
  final t = u?.trim() ?? '';
  if (t.isEmpty) return null;
  final p = t.replaceAll(r'\', '/');
  if (RegExp(r'^[A-Za-z][A-Za-z0-9+.-]*:').hasMatch(p)) return p;
  if (p.startsWith('//')) return 'https:$p';
  return '$kMediaCdn/${p.replaceFirst(RegExp(r'^/+'), '')}';
}

/// True when the URL points at a video file — hero Background uploads may be
/// image, GIF or video; videos render via SlideMedia instead of Image.network.
bool isVideoUrl(String? url) {
  final s = (url ?? '').toLowerCase();
  return RegExp(r'\.(mp4|webm|mov|m4v)($|\?)').hasMatch(s);
}

/// Route a CDN image through the backend's /api/app/img optimizer — the
/// mobile equivalent of the website's Next.js image pipeline. It fixes the
/// ERP's malformed PNG-as-webp files (Flutter's codec rejects them),
/// resizes multi-MB artwork server-side, and re-encodes clean lossy WebP.
/// Non-http URLs (assets, data) pass through untouched.
String? optimizedImageUrl(String? url, {int? width}) {
  final cleaned = cleanMediaUrl(url);
  if (cleaned == null) return null;
  if (!cleaned.startsWith('http://') && !cleaned.startsWith('https://')) {
    return cleaned;
  }
  // The optimizer hung or failed recently: load straight from the CDN.
  if (!MediaProxy.up) return cleaned;
  final b = mediaWidthBucket(width);
  final w = b == null ? '' : '&w=$b';
  return '${ApiPaths.baseUrl}/api/app/img?u=${Uri.encodeComponent(cleaned)}$w';
}

/// The optimizer's width buckets (ImageProxyController.Buckets — keep the two
/// lists equal). A requested width snaps UP to one of these, so the same
/// photo at 731, 780 or 840 px is ONE download and ONE disk-cache file
/// instead of three, and the server encodes it once.
const List<int> kMediaWidthBuckets = [96, 180, 360, 540, 720, 840, 1080, 1200, 1440, 1920];

/// [width] snapped up to a bucket (the largest caps it); null = no width.
int? mediaWidthBucket(int? width) {
  if (width == null || width <= 0) return null;
  for (final b in kMediaWidthBuckets) {
    if (width <= b) return b;
  }
  return kMediaWidthBuckets.last;
}

/// Health of the /api/app/img optimizer. When a proxied photo errors or
/// shows no frame within [timeout], the proxy is treated as down for
/// [cooldown] and every photo loads straight from the CDN (build 27: a
/// hanging optimizer left every car and offer photo blank).
abstract final class MediaProxy {
  // The fallback is the same small optimized file (memory-only), so it can
  // start early: a photo still blank after 5 s is re-fetched around the
  // disk-cache queue instead of waiting.
  static const timeout = Duration(seconds: 5);
  static const cooldown = Duration(minutes: 5);
  static DateTime? _downUntil;

  /// Tests and app resume may reset it.
  static void reset() => _downUntil = null;

  static bool get up {
    final d = _downUntil;
    return d == null || DateTime.now().isAfter(d);
  }

  static void markDown() => _downUntil = DateTime.now().add(cooldown);

  /// True for a URL that goes through the optimizer.
  static bool isProxied(String url) => url.contains('/api/app/img?u=');
}

/// The picture a media URL points at, for duplicate checks: the optimizer
/// form (`/api/app/img?u=…`) unwrapped to its source, the scheme and host
/// lower-cased, the query and fragment dropped, %-escapes decoded and a
/// trailing slash removed. Empty for a blank URL. Never used to load.
String mediaIdentity(String? url) {
  var s = (url ?? '').trim();
  if (s.isEmpty) return '';
  // The optimizer form: its `u` parameter is the real picture.
  for (var i = 0; i < 3; i++) {
    final uri = Uri.tryParse(s);
    final inner = uri == null || !uri.path.endsWith('/api/app/img')
        ? null
        : uri.queryParameters['u'];
    if (inner == null || inner.trim().isEmpty) break;
    s = inner.trim();
  }
  s = (cleanMediaUrl(s) ?? s).replaceAll(RegExp(r'[?#].*$'), '');
  final uri = Uri.tryParse(s);
  String path;
  String head;
  if (uri != null && uri.hasScheme && uri.host.isNotEmpty) {
    head =
        '${uri.scheme.toLowerCase()}://${uri.host.toLowerCase()}'
        '${uri.hasPort ? ':${uri.port}' : ''}';
    path = uri.path;
  } else {
    head = '';
    path = s;
  }
  try {
    path = Uri.decodeFull(path);
  } on ArgumentError {
    // A stray «%» that is not an escape stays as written.
  }
  path = path.replaceAll(RegExp(r'/+$'), '');
  return '$head$path';
}

/// [urls] without blanks and without a second URL for the same picture
/// ([mediaIdentity]); the first spelling of each is kept, in order.
List<String> distinctMediaUrls(Iterable<String?> urls) {
  final seen = <String>{};
  final out = <String>[];
  for (final u in urls) {
    final v = (u ?? '').trim();
    final id = mediaIdentity(v);
    if (id.isEmpty || !seen.add(id)) continue;
    out.add(v);
  }
  return out;
}
