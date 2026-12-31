/// The photo for [lang] from a localized pair, locale-independent in what
/// it can find: a blank value («» or spaces — the ERP sends empty strings,
/// not nulls) counts as missing, so an Arabic row with an empty `imageAr`
/// shows the English photo instead of the missing-photo placeholder.
String? pickLocalizedMedia(String? ar, String? en, String lang) {
  String? v(String? s) {
    final t = (s ?? '').trim();
    return t.isEmpty ? null : t;
  }
  return lang == 'ar' ? (v(ar) ?? v(en)) : (v(en) ?? v(ar));
}

/// The other language's photo of the pair (trimmed, non-blank, different
/// from [pickLocalizedMedia]'s choice) — the load-error fallback.
String? otherLocalizedMedia(String? ar, String? en, String lang) {
  final main = pickLocalizedMedia(ar, en, lang);
  final other = pickLocalizedMedia(ar, en, lang == 'ar' ? 'en' : 'ar');
  return other == null || other == main ? null : other;
}
