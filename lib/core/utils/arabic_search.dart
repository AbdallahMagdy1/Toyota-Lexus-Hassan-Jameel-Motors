import 'digits.dart';

final RegExp _tashkeel = RegExp('[ؐ-ًؚ-ٰٟۖ-ۭـ]');
final RegExp _spaces = RegExp(r'\s+');

/// Folds text for client-side search matching, so what people type finds
/// what the catalogue spells:
/// - Arabic-Indic / Persian digits → Western (٢٠٢٥ → 2025);
/// - alef forms أ إ آ ٱ → ا, ى → ي, ة → ه, ؤ → و, ئ → ي;
/// - harakat and tatweel dropped; Latin lower-cased; spaces collapsed.
///
/// Apply it to BOTH the query and the searched text. Display text and
/// server queries keep the user's spelling.
String normalizeForSearch(String s) {
  final folded = latinDigits(s)
      .replaceAll(_tashkeel, '')
      .replaceAll(RegExp('[أإآٱ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي')
      .toLowerCase();
  return folded.replaceAll(_spaces, ' ').trim();
}

/// Whether [haystack] contains [query] after both are folded with
/// [normalizeForSearch]. An empty query matches everything.
bool searchMatches(String haystack, String query) {
  final q = normalizeForSearch(query);
  return q.isEmpty || normalizeForSearch(haystack).contains(q);
}
