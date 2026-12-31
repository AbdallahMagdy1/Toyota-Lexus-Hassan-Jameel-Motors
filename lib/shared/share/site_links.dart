/// Public website links for sharing — the same addresses the website
/// itself uses (HJ Next Front End, src/lib/vehicleUrl.ts), on the brand's
/// own site.
String siteOrigin(String brandKey) =>
    brandKey == 'lexus' ? 'https://lexushj.com' : 'https://toyotahj.com';

/// URL-safe piece of a path: «RAV 4» → «rav-4» (website vehicleSlugPart).
String siteSlugPart(String? s) => (s ?? '')
    .trim()
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
    .replaceAll(RegExp(r'^-+|-+$'), '');

/// A model's page: /vehicles/{category}/{model}/{year} («/vehicles/sedan/
/// yaris/2026»); a row missing one of them gets the GUID address, which
/// the website redirects to the same page.
String modelPageUrl(
  String brandKey, {
  String? slug,
  String? category,
  String? groupEn,
  String? year,
}) {
  final cat = siteSlugPart(category);
  final model = siteSlugPart(groupEn);
  final y = siteSlugPart(year);
  final path = cat.isNotEmpty && model.isNotEmpty && y.isNotEmpty
      ? '/vehicles/$cat/$model/$y'
      : (slug ?? '').isNotEmpty
          ? '/vehicles/$slug'
          : '/vehicles';
  return '${siteOrigin(brandKey)}$path';
}

/// An online-store car's page: /online/{slug}.
String onlineCarUrl(String brandKey, String? slug) =>
    '${siteOrigin(brandKey)}/online/${slug ?? ''}';

/// A news article's page: /news/{slug} (website /news/[slug]).
String newsArticleUrl(String brandKey, String? slug) =>
    (slug ?? '').trim().isEmpty
        ? '${siteOrigin(brandKey)}/news'
        : '${siteOrigin(brandKey)}/news/${Uri.encodeComponent(slug!.trim())}';

/// An offer's page: /offers/{slug} (website /offers/{slug}).
String offerPageUrl(String brandKey, String? slug) =>
    (slug ?? '').trim().isEmpty
        ? '${siteOrigin(brandKey)}/offers'
        : '${siteOrigin(brandKey)}/offers/${Uri.encodeComponent(slug!.trim())}';

/// The group's privacy policy (the same page Settings and the buy flow
/// open).
const String kPrivacyPolicyUrl = 'https://hassanjameel.com.sa/privacy';
