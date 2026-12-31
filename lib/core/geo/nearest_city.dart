import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:geolocator/geolocator.dart';

import '../constants/api_paths.dart';

/// Default a form's city from where the customer is — the app port of the
/// website's `src/lib/geo/nearestCity.ts` (same table, same rule).
///
/// The position is the website's permission-free one: `/api/v/geo` on the
/// brand's site looks the caller's IP up in the server's local DB-IP
/// database (Saudi addresses only; the country-level placeholder comes back
/// empty). The phone calls it directly, so the IP is the phone's own. No
/// location permission, no prompt, nothing sent to a third party. City
/// level only: the result is a default the customer can change, and a city
/// they already picked is never overwritten (the caller's job).

/// ERP city id → [lat, lng] (GeoNames points, as on the website).
const Map<String, (double, double)> kCityCoords = {
  // Riyadh region
  'Riyadh-SAU': (24.68773, 46.72185), 'DAH-SAU': (24.75187, 46.53874),
  'Kharj-SAU': (24.15541, 47.33457), 'Muza-SAU': (24.46946, 46.281),
  'Dawa-SAU': (24.5077, 44.3924), 'Afeef-SAU': (23.9065, 42.9172),
  'Quai-SAU': (24.06506, 45.28438), 'Majm-SAU': (25.91097, 45.35665),
  'Zulf-SAU': (26.29945, 44.81542), 'Shaq-SAU': (25.24019, 45.25104),
  'Kat-SAU': (26.02893, 44.94685), 'Tamim-SAU': (23.4833, 46.75),
  'Aflaj-SAU': (22.2921, 46.7238), 'Dwas-SAU': (20.4923, 44.749),
  'Sula-SAU': (20.4607, 45.5779), 'RAM-SAU': (25.56395, 47.16408),
  // Eastern Province
  'Dammam-SAU': (26.43442, 50.10326), 'Khubar-SAU': (26.27944, 50.20833),
  'Dhahran-SAU': (26.28864, 50.11396), 'Qatif-SAU': (26.56542, 50.0089),
  'Saih-SAU': (26.48345, 50.04849), 'Safw-SAU': (26.6497, 49.95522),
  'Ras Tanura-SAU': (26.70742, 50.06735), 'Jubail-SAU': (27.0174, 49.62251),
  'Abqa-SAU': (25.93402, 49.6688), 'Hufuf-SAU': (25.36467, 49.58764),
  'al-Mubarraz-SAU': (25.40768, 49.59028), 'Khaf-SAU': (28.4391, 48.4913),
  'Naree-SAU': (27.4732, 48.4748), 'Alsf-SAU': (27.9708, 48.73),
  'Hadri-SAU': (27.33333, 48.96667), 'Baten-SAU': (28.4328, 45.9708),
  'Kays-SAU': (28.31117, 46.12729),
  // Qassim / Hail
  'Burayda-SAU': (26.32599, 43.97497), 'Unayza-SAU': (26.08793, 43.96368),
  'Rass-SAU': (25.86944, 43.4973), 'Buka-SAU': (26.13915, 43.65782),
  'Hael-SAU': (27.52188, 41.69073),
  // Makkah region
  'Jeddah-SAU': (21.49012, 39.18624), 'Makkah-SAU': (21.42664, 39.82563),
  'Taif-SAU': (21.27028, 40.41583), 'Rabi-SAU': (22.79856, 39.03493),
  'Qunf-SAU': (19.12639, 41.07889), 'Turo-SAU': (21.2141, 41.6331),
  'Rani-SAU': (21.2504, 42.8475),
  // Madinah / Tabuk / north
  'Madinah-SAU': (24.46861, 39.61417), 'Yanbu-SAU': (24.08954, 38.0618),
  'Ola-SAU': (26.60853, 37.92316), 'Khyb-SAU': (25.71344, 39.28031),
  'Amloj-SAU': (25.02126, 37.2685), 'Wajh-SAU': (26.23094, 36.46492),
  'Dhbh-SAU': (27.35134, 35.69014), 'Taim-SAU': (27.62233, 38.53882),
  'Tabouk-SAU': (28.3998, 36.57151), 'Skaka-SAU': (29.96974, 40.20641),
  'Domt-SAU': (29.81477, 39.85717), 'Al-Qurayyat-SAU': (31.33176, 37.34282),
  'Araar-SAU': (30.97531, 41.03808), 'Tura-SAU': (31.672, 38.663),
  'Rafh-SAU': (29.63425, 43.51941),
  // South
  'Abha-SAU': (18.21639, 42.50528), 'Khamis Mushayt-SAU': (18.3, 42.73333),
  'Ahbd-SAU': (18.2099, 42.8436), 'Beesha-SAU': (20.00054, 42.6052),
  'Nama-SAU': (19.14547, 42.12009), 'Muha-SAU': (18.54639, 42.04889),
  'Abid-SAU': (18.089, 43.132), 'DahJ-SAU': (17.6723, 43.5236),
  'Bark-SAU': (18.9297, 41.9295), 'Sabt-SAU': (19.5773, 41.96357),
  'Maja-SAU': (19.132, 41.924), 'Tano-SAU': (18.9535, 42.1703),
  'Al-Baaha-SAU': (20.01288, 41.46767), 'Bulj-SAU': (19.85944, 41.55722),
  'Mokh-SAU': (19.7794, 41.4356), 'Jazan-SAU': (16.88917, 42.55111),
  'Suby-SAU': (17.1495, 42.62537), 'Samt-SAU': (16.596, 42.9444),
  'Ahad-SAU': (16.70985, 42.955), 'Najran-SAU': (17.49326, 44.12766),
  'Shar-SAU': (17.49083, 47.11262),
};

/// Farther than this from every listed city = keep the form's default.
const double kMaxCityKm = 150;

double _km(double aLat, double aLng, double bLat, double bLng) {
  double r(double d) => d * math.pi / 180;
  final h = math.pow(math.sin(r(bLat - aLat) / 2), 2) +
      math.cos(r(aLat)) *
          math.cos(r(bLat)) *
          math.pow(math.sin(r(bLng - aLng) / 2), 2);
  return 2 * 6371 * math.asin(math.sqrt(h));
}

/// The closest OFFERED city id to a position, or null when none is within
/// [kMaxCityKm] (or none of the offered ids is in the table).
String? nearestCityId(double lat, double lng, Iterable<String> offeredIds) {
  String? best;
  var bestKm = kMaxCityKm;
  for (final id in offeredIds) {
    final c = kCityCoords[id];
    if (c == null) continue;
    final d = _km(lat, lng, c.$1, c.$2);
    if (d < bestKm) {
      best = id;
      bestKm = d;
    }
  }
  return best;
}

/// One lookup per app session: the answer is the same for every form.
Future<(double, double)?>? _position;

/// The phone's approximate position from the website's `/api/v/geo`
/// (null when unknown, outside KSA, offline or slow). Never throws.
Future<(double, double)?> approximatePosition(String brand) =>
    _position ??= _fetchPosition(brand).then((p) {
      if (p == null) _position = null; // a later form may try again
      return p;
    });

Future<(double, double)?> _fetchPosition(String brand) async {
  try {
    final dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 4),
      receiveTimeout: const Duration(seconds: 4),
    ));
    final res = await dio.get<Map<String, dynamic>>(
        '${ApiPaths.trackOrigin(brand)}/api/v/geo');
    final lat = res.data?['lat'], lng = res.data?['lng'];
    if (lat is num && lng is num) return (lat.toDouble(), lng.toDouble());
  } catch (_) {
    // Offline / blocked / slow: no default from the location.
  }
  return null;
}

/// Step 1 (instant, no prompt): the offered city nearest the phone's IP
/// position, or null. Mobile data often has no city-level IP position
/// (2026-11-14: the carrier IP answered `null`), hence [detectCityIdByDevice].
Future<String?> detectCityId(String brand, Iterable<String> offeredIds) async {
  final p = await approximatePosition(brand);
  return p == null ? null : nearestCityId(p.$1, p.$2, offeredIds);
}

/// Step 2 (the website's GPS step): the device's own position, city-level
/// accuracy. Asks the one-time location permission when not decided yet;
/// silent once allowed; null when refused, off, unsupported or slow. The
/// position never leaves the phone — only the nearest city id is used.
Future<String?> detectCityIdByDevice(Iterable<String> offeredIds) async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever ||
        perm == LocationPermission.unableToDetermine) {
      return null;
    }
    final p = await Geolocator.getLastKnownPosition() ??
        await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
            timeLimit: Duration(seconds: 10),
          ),
        );
    return nearestCityId(p.latitude, p.longitude, offeredIds);
  } catch (_) {
    return null;
  }
}

/// The form's default city when the location is unknown — the website's
/// (Dammam), else the first offered one.
String? defaultCityId(Iterable<String?> offeredIds) {
  final ids = offeredIds.whereType<String>().toList();
  if (ids.isEmpty) return null;
  return ids.contains('Dammam-SAU') ? 'Dammam-SAU' : ids.first;
}
