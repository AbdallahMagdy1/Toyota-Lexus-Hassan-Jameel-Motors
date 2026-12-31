import '../../../core/constants/api_paths.dart';
import '../../../core/network/api_client.dart';
import '../../../core/brand/brand_scope.dart';
import '../domain/onboarding_slide.dart';

final class OnboardingRepository {
  OnboardingRepository(this._api);

  final ApiClient _api;

  /// Dashboard-managed slides for a brand + placement ('onboarding' slides
  /// or the pre-sign-in 'welcome' banner); falls back to the bundled set
  /// when the API is unreachable or returns nothing.
  Future<List<OnboardingSlide>> fetch(
    String brandKey, {
    String placement = 'onboarding',
  }) async {
    final fallback = switch (placement) {
      'welcome' => kWelcomeFallback,
      'auth' => kAuthFallback,
      // Background placements have no bundled fallback — an empty list means
      // "use the caller's own fallback chain", never the onboarding slides.
      // 'otp': the Otp board has no panel — only dashboard slides show.
      'car_bg' || 'garage_bg' || 'otp' => const <OnboardingSlide>[],
      _ => kDefaultSlides,
    };
    try {
      final res = await _api.get<List<dynamic>>(
        ApiPaths.onboarding,
        query: {'brand': brandKey, 'placement': placement},
      );
      final data = res.data;
      if (res.statusCode != 200 || data == null || data.isEmpty) {
        return fallback;
      }
      final slides = data
          .whereType<Map<String, dynamic>>()
          // Never show the other brand's slides (e.g. Toyota copy in the
          // Lexus app); brand-neutral rows (no brandKey) stay.
          .where((m) => slideRowFitsBrand(m, brandKey))
          .map(OnboardingSlide.fromJson)
          .toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      return slides.isEmpty ? fallback : slides;
    } catch (_) {
      return fallback;
    }
  }
}

/// Whether a dashboard row tagged [rowBrand] may show in the [brandKey]
/// app: untagged / shared rows always, a row naming a brand only in its own
/// brand. The tag is read leniently — 'LEXUS ', 'Lexus Motors', 'لكزس' or
/// the numeric brand id (1 Toyota, 2 Lexus) all count.
bool slideMatchesBrand(Object? rowBrand, String brandKey) {
  final tagged = _brandOfTag(rowBrand);
  return tagged == null || tagged == brandKey.toLowerCase();
}

String? _brandOfTag(Object? v) {
  if (v is num) return v == 1 ? 'toyota' : (v == 2 ? 'lexus' : null);
  final t = (v ?? '').toString().trim();
  if (t == '1') return 'toyota';
  if (t == '2') return 'lexus';
  return brandOfText(t);
}

/// A whole slide row: its brand tag first; an untagged row is still kept
/// out of the other brand's app when its text or media names that brand
/// (e.g. a Lexus sign-up video uploaded without a brand).
bool slideRowFitsBrand(Map<String, dynamic> m, String brandKey) {
  final want = brandKey.toLowerCase();
  final tagged = _brandOfTag(m['brandKey']) ?? _brandOfTag(m['brandId']) ??
      _brandOfTag(m['brand']);
  if (tagged != null) return tagged == want;
  final named = brandOfText([
    m['titleAr'], m['titleEn'], m['subtitleAr'], m['subtitleEn'],
    m['badgeAr'], m['badgeEn'], m['mediaUrl'], m['posterUrl'],
  ].whereType<String>().join(' '));
  return named == null || named == want;
}
