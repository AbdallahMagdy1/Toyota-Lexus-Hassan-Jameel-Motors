/// The app's payment return URLs, in ONE place.
///
/// The payment SPs read the MyFatoorah invoice language from the two
/// characters after the host of the callback URL (e.g.
/// SendPayment_myfatoorah_JobCard). So every callback starts with the app's
/// language: `https://hjapp.payment/ar/jobcard`, `…/en/callback`. Without it
/// the SP read «jo», «ca», «pa» and the gateway refused the invoice.
///
/// The WebView intercepts a return by [matches], which accepts both
/// languages (the language may change while a gateway is open) and the
/// older unprefixed form.
final class PaymentCallbacks {
  const PaymentCallbacks._(this.lang);

  /// [lang] is the app's language code; anything but `en` is Arabic.
  factory PaymentCallbacks.of(String lang) =>
      PaymentCallbacks._(lang.toLowerCase() == 'en' ? 'en' : 'ar');

  static const host = 'https://hjapp.payment';
  static const languages = ['ar', 'en'];

  // Return paths.
  static const jobCardPath = 'jobcard';
  static const protectionPath = 'callback';
  static const partsPath = 'parts';
  static const depositPath = 'online';

  /// `ar` or `en`.
  final String lang;

  String _url(String path) => '$host/$lang/$path';

  /// Job-card payment (maintenance invoice).
  String get jobCard => _url(jobCardPath);

  /// Protection package payment.
  String get protection => _url(protectionPath);

  /// Parts order payment (`?paid=1` marks the gateway's success return).
  String parts({bool paid = false}) =>
      paid ? '${_url(partsPath)}?paid=1' : _url(partsPath);

  /// Car reservation deposit. No query of its own: the server appends
  /// `?OrderGUID=…`, and a second «?» used to lose it.
  String get deposit => _url(depositPath);

  /// Whether [url] is our return for [path], in either language (or the
  /// legacy unprefixed form).
  static bool matches(String url, String path) {
    bool at(String base) =>
        url == base ||
        url.startsWith('$base?') ||
        url.startsWith('$base/') ||
        url.startsWith('$base&');
    return at('$host/$path') || languages.any((l) => at('$host/$l/$path'));
  }

  /// Any return to the payment host.
  static bool isCallback(String url) => url.startsWith(host);

  /// The return URL's parameters, keys lowercased. Tolerant of the gateway
  /// or SP appending its own query with a second «?» (every «?» after the
  /// first is a separator) and of malformed escapes.
  static Map<String, String> params(String url) {
    final i = url.indexOf('?');
    if (i < 0) return const {};
    final out = <String, String>{};
    for (final part in url.substring(i + 1).replaceAll('?', '&').split('&')) {
      if (part.isEmpty) continue;
      final eq = part.indexOf('=');
      String decode(String s) {
        try {
          return Uri.decodeQueryComponent(s);
        } on FormatException {
          return s;
        } on ArgumentError {
          return s;
        }
      }

      final key = decode(eq < 0 ? part : part.substring(0, eq)).toLowerCase();
      final value = eq < 0 ? '' : decode(part.substring(eq + 1));
      if (value.isNotEmpty) out.putIfAbsent(key, () => value);
    }
    return out;
  }
}
