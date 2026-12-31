/// Client-side brand scoping for every backend list (models, offers, news,
/// used cars, parts, notifications, ...). The backend is asked for the app
/// brand where the endpoint supports it; this is the defensive pass for
/// payloads that still mix Toyota and Lexus rows.
///
/// Resolution order per row: explicit brand text field → numeric brandId
/// (1 Toyota, 2 Lexus) → name heuristic over title/name fields. A row whose
/// brand can't be told is treated as shared and kept in both apps, unless
/// [keepUnknown] is false.
library;

const _brandTextKeys = [
  'brandEn', 'brandAr', 'brand', 'brandName', 'brandNameEn', 'brandNameAr',
  'make', 'makeEn', 'makeAr',
];
const _nameKeys = [
  'titleEn', 'titleAr', 'title', 'nameEn', 'nameAr', 'name', 'carName',
  'modelName', 'modelEn', 'modelAr', 'groupEn', 'groupAr', 'descriptionEn',
  'descriptionAr', 'slug', 'slugEn',
];

/// 'lexus' / 'toyota' if [text] names a brand, else null.
String? brandOfText(String? text) {
  final t = (text ?? '').toLowerCase();
  if (t.isEmpty) return null;
  final lexus = t.contains('lexus') || t.contains('لكزس');
  final toyota = t.contains('toyota') || t.contains('تويوتا');
  if (lexus == toyota) return null; // none, or both (shared)
  return lexus ? 'lexus' : 'toyota';
}

/// Detected brand of a raw JSON row, or null when it can't be told.
String? brandOfJson(Map<dynamic, dynamic> m) {
  for (final k in _brandTextKeys) {
    final v = m[k];
    if (v is num) {
      if (v == 1) return 'toyota';
      if (v == 2) return 'lexus';
      continue;
    }
    final b = brandOfText(v?.toString());
    if (b != null) return b;
  }
  final id = m['brandId']?.toString().trim();
  if (id == '1') return 'toyota';
  if (id == '2') return 'lexus';
  for (final k in _nameKeys) {
    final b = brandOfText(m[k]?.toString());
    if (b != null) return b;
  }
  return null;
}

/// Whether a row of brand [rowBrand] (null = unknown) belongs in [appBrand].
bool fitsBrand(String? rowBrand, String appBrand, {bool keepUnknown = true}) =>
    rowBrand == null ? keepUnknown : rowBrand == appBrand;

/// Brand-scopes a raw JSON list (non-map entries are dropped).
List<Map<String, dynamic>> scopeJsonList(dynamic list, String appBrand,
        {bool keepUnknown = true}) =>
    (list is List ? list : const [])
        .whereType<Map<String, dynamic>>()
        .where((m) =>
            fitsBrand(brandOfJson(m), appBrand, keepUnknown: keepUnknown))
        .toList();
