import '../utils/digits.dart' show latinDigits;

/// One event as the website's first-party endpoint names it (GA4 / CAPI
/// standard names, MARKETING_TRACKING.md §2).
typedef MarketingEvent = ({String name, Map<String, Object> params});

/// The app's own event names → the website's event names. An allow-list:
/// only names the website endpoint accepts (site_be `TrackEventNames`) are
/// produced, so nothing is silently dropped by the server; anything not
/// named here (screen views, themes, popups, shares …) never reaches it.
abstract final class MarketingEvents {
  /// Every name [map] can produce — the subset of the website's
  /// `TrackEventNames` allow-list the app has events for.
  static const siteNames = {
    'view_item',
    'begin_checkout',
    'purchase',
    'generate_lead',
    'view_promotion',
    'add_to_cart',
    'search',
    'form_start',
  };

  /// The currency every app price is in.
  static const currency = 'SAR';

  /// [event] with its (already scrubbed) [props] in the endpoint's terms,
  /// or null when it is not a marketing event (or not a completed one: a
  /// failed lead / booking / payment is never reported as a conversion).
  /// Leads carry `lead_type` (quote / finance / service / offer), the
  /// website's `leadType`.
  static MarketingEvent? map(String event, Map<String, Object> props) {
    final p = Map<String, Object>.of(props);
    // The screen a funnel step started from travels as `screen`.
    final screen = p.remove('source');
    if (screen != null) p['screen'] = screen;
    final ok = p['result'] == null || p['result'] == 'ok';

    MarketingEvent named(String name, [Map<String, Object> extra = const {}]) =>
        (name: name, params: {...p, ...extra});

    switch (event) {
      case 'car_view':
        return named('view_item', {'currency': currency});
      case 'reserve_start':
        return named('begin_checkout', {'currency': currency});
      case 'reserve_submit':
        // Only the paid deposit is a purchase; opening the payment page
        // (kind deposit / request) is not money moving yet.
        if (p['kind'] != 'deposit_paid' || !ok) return null;
        return named('purchase', {'currency': currency});
      case 'parts_purchase':
        if (!ok) return null;
        return named('purchase', {'currency': currency, 'category': 'parts'});
      case 'quote_request':
        if (!ok) return null;
        return named('generate_lead', {'lead_type': 'quote'});
      case 'finance_apply_submit':
        if (!ok) return null;
        return named('generate_lead', {'lead_type': 'finance'});
      case 'booking_submit':
        if (!ok) return null;
        return named('generate_lead', {'lead_type': 'service'});
      case 'offer_request':
        if (!ok) return null;
        return named('generate_lead', {'lead_type': 'offer'});
      case 'offer_view':
        return named('view_promotion', {'category': 'offer'});
      case 'add_to_cart':
        return named('add_to_cart', {'currency': currency});
      case 'search':
        return named('search');
      case 'booking_start':
        return named('form_start', {'form': 'service_booking'});
      case 'finance_apply_open':
        return named('form_start', {'form': 'finance'});
      case 'finance_calc_open':
        return named('form_start', {'form': 'finance_calculator'});
    }
    return null;
  }

  /// The longest search term sent.
  static const searchTermMax = 40;

  static final _longDigitRun = RegExp(r'\d{6,}');
  static final _spaces = RegExp(r'\s+');
  static final _separatedNumber = RegExp(r'\+?\d[\d \-]{6,}\d');

  /// A typed search as it may leave the device: trimmed, whitespace
  /// collapsed, every run of 6+ digits removed (a phone, ID or VIN-like
  /// number never leaks; part numbers shorter than that stay), capped at
  /// [searchTermMax] characters. Arabic-Indic digits count as digits.
  static String sanitizeSearchTerm(String raw) {
    var s = latinDigits(raw);
    // A phone typed with separators («055 123 4567», «+966-55-…»): 9+
    // digits joined by spaces / dashes go too (years like «2024 2025»
    // stay).
    s = s.replaceAllMapped(_separatedNumber, (m) {
      final digits = m[0]!.replaceAll(RegExp(r'\D'), '');
      return digits.length >= 9 ? ' ' : m[0]!;
    });
    s = s.replaceAll(_longDigitRun, ' ');
    s = s.replaceAll(_spaces, ' ').trim();
    if (s.length > searchTermMax) s = s.substring(0, searchTermMax).trim();
    return s;
  }
}
