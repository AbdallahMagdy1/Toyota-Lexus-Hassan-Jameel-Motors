import '../../core/utils/bidi.dart' show groupThousands;
import '../../features/offers/domain/offer_models.dart';
import '../../l10n/app_localizations.dart';
import 'car_signals.dart';

/// What the live offers covering a car give its buyer — derived from the
/// offers themselves (their fields first, then title / excerpt / type name
/// in both languages). Nothing is invented: a duration, rate or percent is
/// shown only when the offer states it, «مجانية» only when the offer says
/// free (or its offer price is 0); an offer with no stated benefit shows
/// its own title.
enum CarBenefitKind { finance, maintenance, warranty, protection, gift, other }

/// The label's shape (see [CarBenefit.label]).
enum CarBenefitForm {
  financeRate,
  noDownPayment,
  freeMaintenance,
  maintenanceDiscount,
  warranty,
  freeProtection,
  freeTint,
  protectionDiscount,

  /// The offer's own title (a gift, a plain car offer, or a kind whose
  /// detail the offer does not state).
  title,
}

enum CarBenefitUnit { years, months, km, visits }

typedef CarBenefitSpan = ({int value, CarBenefitUnit unit});

final class CarBenefit {
  const CarBenefit({
    required this.kind,
    required this.form,
    required this.offer,
    this.rate,
    this.percent,
    this.span,
    this.extended = false,
  });

  final CarBenefitKind kind;
  final CarBenefitForm form;

  /// The offer this benefit comes from (→ its detail sheet).
  final SiteOffer offer;

  /// Finance rate in percent (0 = «تمويل 0%»).
  final double? rate;

  /// Discount percent (maintenance / protection).
  final double? percent;

  /// Duration / distance / visits stated by the offer.
  final CarBenefitSpan? span;

  /// Warranty stated as extended / additional.
  final bool extended;

  /// The offer's end (null = open-ended); live checks use offer_time.
  DateTime? get validUntil => offer.endDate;

  /// SAR value only when the offer sends both prices (offerSaving).
  double? get value => offerSaving(offer);

  /// Ordering: finance 0% > free maintenance > warranty > protection > other.
  int get strength => switch (form) {
    CarBenefitForm.financeRate => (rate ?? 1) == 0 ? 100 : 72,
    CarBenefitForm.freeMaintenance => 90,
    CarBenefitForm.warranty => 80,
    CarBenefitForm.noDownPayment => 76,
    CarBenefitForm.maintenanceDiscount => 60,
    CarBenefitForm.freeProtection || CarBenefitForm.freeTint => 50,
    CarBenefitForm.protectionDiscount => 45,
    CarBenefitForm.title => switch (kind) {
      CarBenefitKind.other => 10,
      CarBenefitKind.gift => 25,
      _ => 20,
    },
  };

  String label(AppLocalizations t, String lang) {
    final s = span == null ? null : _spanText(t, span!);
    return switch (form) {
      CarBenefitForm.financeRate => t.carBenefitFinanceRate(_num(rate ?? 0)),
      CarBenefitForm.noDownPayment => t.carBenefitNoDownPayment,
      CarBenefitForm.freeMaintenance =>
        s == null
            ? t.carBenefitFreeMaintenance
            : t.carBenefitFreeMaintenanceFor(s),
      CarBenefitForm.maintenanceDiscount => t.carBenefitMaintenanceDiscount(
        _num(percent ?? 0),
      ),
      CarBenefitForm.warranty =>
        extended
            ? (s == null ? t.carBenefitWarranty : t.carBenefitWarrantyFor(s))
            : t.carBenefitWarrantyPlainFor(s ?? ''),
      CarBenefitForm.freeProtection => t.carBenefitFreeProtection,
      CarBenefitForm.freeTint => t.carBenefitFreeTint,
      CarBenefitForm.protectionDiscount => t.carBenefitProtectionDiscount(
        _num(percent ?? 0),
      ),
      CarBenefitForm.title => _titleOf(offer, lang),
    };
  }

  /// A service benefit (maintenance, protection, tint) only ever reaches
  /// a car as part of a purchase offer: say so, so it never reads as a
  /// separate service promo — «صيانة مجانية ضمن عرض «…»».
  bool get isServiceInSale =>
      form != CarBenefitForm.title &&
      (kind == CarBenefitKind.maintenance ||
          kind == CarBenefitKind.protection);

  /// The label a car being sold shows ([label], tied to its sales offer
  /// when [isServiceInSale]).
  String saleLabel(AppLocalizations t, String lang) {
    final l = label(t, lang);
    if (!isServiceInSale) return l;
    final title = _titleOf(offer, lang);
    // An offer titled by the benefit itself: «… مع شراء السيارة».
    if (title.isEmpty || _norm(title) == _norm(l)) {
      return t.carBenefitWithPurchase(l);
    }
    return t.carBenefitInSalesOffer(l, title);
  }

  String get _key => form == CarBenefitForm.title
      ? 'title|${offer.id}'
      : '$form|$rate|$percent|${span?.value}|${span?.unit}|$extended';
}

/// Benefits of the [offers] live at [now], strongest first (ties: the
/// longer span, then the later end). The same benefit from two offers is
/// listed once.
List<CarBenefit> carBenefitsOf(Iterable<SiteOffer> offers, DateTime now) {
  final all = [
    for (final o in offers)
      if (o.isLiveAt(now)) ...benefitsOfOffer(o),
  ];
  int spanSize(CarBenefit b) => switch (b.span) {
    null => 0,
    (value: final v, unit: CarBenefitUnit.years) => v * 12,
    (value: final v, unit: CarBenefitUnit.km) => v ~/ 1000,
    (value: final v, unit: _) => v,
  };
  all.sort((a, b) {
    final s = b.strength.compareTo(a.strength);
    if (s != 0) return s;
    final z = spanSize(b).compareTo(spanSize(a));
    if (z != 0) return z;
    final ea = a.validUntil, eb = b.validUntil;
    if (ea == eb) return 0;
    if (ea == null) return -1;
    if (eb == null) return 1;
    return eb.compareTo(ea);
  });
  final seen = <String>{};
  return [
    for (final b in all)
      if (seen.add(b._key)) b,
  ];
}

/// Benefits of covering offers for one car (offersForCar rule + live check).
List<CarBenefit> carBenefitsFor({
  required List<Map<String, dynamic>> rows,
  required List<SiteOffer> offers,
  required String brandDbId,
  required DateTime now,
  String? type,
  String? groupId,
  String? carBrandId,
  String? year,
}) => carBenefitsOf(
  offersForCar(
    rows: rows,
    offers: offers,
    brandDbId: brandDbId,
    now: now,
    type: type,
    groupId: groupId,
    carBrandId: carBrandId,
    year: year,
  ),
  now,
);

/// Session-cached load for a car (same GETs as /offers). A car known only
/// by slug (cart rows) takes its model keys from the cached home feed.
Future<List<CarBenefit>> loadCarBenefits({
  required String brandKey,
  String? type,
  String? groupId,
  String? brandId,
  String? slug,
  String? year,
}) async {
  var t = type, g = groupId, b = brandId;
  if ((g ?? '').trim().isEmpty && (slug ?? '').isNotEmpty) {
    try {
      final feed = await carFeed(brandKey);
      final v = feed?.onlineVehicles.where((v) => v.slug == slug).firstOrNull;
      if (v != null) {
        if ((t ?? '').trim().isEmpty) t = v.type;
        g = v.carGroupId;
        b ??= v.brandId;
      }
    } catch (_) {
      // No feed: match by model year (type) only.
    }
  }
  final (rows, offers) = await carOffersData();
  return carBenefitsFor(
    rows: rows,
    offers: offers,
    brandDbId: brandDbIdOf(brandKey),
    now: DateTime.now(),
    type: t,
    groupId: g,
    carBrandId: b,
    year: year,
  );
}

/// Whether [o] shows as a benefit row on the car pages (a stated benefit or
/// an offer typed as maintenance / finance / warranty / protection / gift);
/// plain car offers stay in the «العروض» list.
bool offerIsCarBenefit(SiteOffer o) =>
    benefitsOfOffer(o).any((b) => b.kind != CarBenefitKind.other);

/* ───────────────────────────── classifier ───────────────────────────── */

/// Every benefit one offer states; an offer that states none yields one
/// [CarBenefitForm.title] benefit (kind from its type / fields / title).
List<CarBenefit> benefitsOfOffer(SiteOffer o) {
  final facts = <CarBenefitKind, _Facts>{};
  _Facts f(CarBenefitKind k) => facts[k] ??= _Facts();
  final segments = [
    o.titleAr,
    o.excerptAr,
    o.titleEn,
    o.excerptEn,
    o.typeNameAr,
    o.typeNameEn,
  ].map((s) => _norm(s ?? '')).where((s) => s.isNotEmpty).toList();
  for (final s in segments) {
    _scan(s, f);
  }

  // Fields win over text.
  final fin = facts[CarBenefitKind.finance];
  final financeFields =
      o.financeRate != null ||
      o.bankName('en').isNotEmpty ||
      o.minDownPaymentPct != null ||
      o.monthlyFrom != null;
  if (o.financeRate != null && o.financeRate! >= 0 && o.financeRate! <= 30) {
    f(CarBenefitKind.finance).rate = o.financeRate;
  }
  if (o.minDownPaymentPct == 0) f(CarBenefitKind.finance).noDown = true;
  if (fin != null && fin.zero) fin.rate ??= 0;

  // Maintenance-typed offers (website type 3) are maintenance even without
  // the word; a stated 0 offer price is «free» when one kind is in play.
  if (o.typeId == 3) f(CarBenefitKind.maintenance);
  final service = [
    CarBenefitKind.maintenance,
    CarBenefitKind.protection,
  ].where(facts.containsKey).toList();
  if (service.length == 1) {
    final x = facts[service.first]!;
    if (o.priceAfter == 0 && (o.priceBefore ?? 0) > 0) {
      x.free = true;
      x.freeNonTint = true;
    }
    final p = o.discountPercent;
    if (x.percent == null && p != null && p > 0 && p <= 100) x.percent = p;
  }

  final out = <CarBenefit>[];
  void add(
    CarBenefitKind k,
    CarBenefitForm form, {
    double? rate,
    double? percent,
    CarBenefitSpan? span,
    bool extended = false,
  }) => out.add(
    CarBenefit(
      kind: k,
      form: form,
      offer: o,
      rate: rate,
      percent: percent,
      span: span,
      extended: extended,
    ),
  );

  final fx = facts[CarBenefitKind.finance];
  if (fx != null) {
    if (fx.rate != null) {
      add(CarBenefitKind.finance, CarBenefitForm.financeRate, rate: fx.rate);
    }
    if (fx.noDown) add(CarBenefitKind.finance, CarBenefitForm.noDownPayment);
  }
  final mx = facts[CarBenefitKind.maintenance];
  if (mx != null) {
    if (mx.free) {
      add(
        CarBenefitKind.maintenance,
        CarBenefitForm.freeMaintenance,
        span: mx.span,
      );
    } else if (mx.percent != null) {
      add(
        CarBenefitKind.maintenance,
        CarBenefitForm.maintenanceDiscount,
        percent: mx.percent,
      );
    }
  }
  final wx = facts[CarBenefitKind.warranty];
  if (wx != null && (wx.extended || wx.span != null)) {
    add(
      CarBenefitKind.warranty,
      CarBenefitForm.warranty,
      span: wx.span,
      extended: wx.extended,
    );
  }
  final px = facts[CarBenefitKind.protection];
  if (px != null) {
    if (px.free) {
      add(
        CarBenefitKind.protection,
        px.freeNonTint
            ? CarBenefitForm.freeProtection
            : CarBenefitForm.freeTint,
      );
    } else if (px.percent != null) {
      add(
        CarBenefitKind.protection,
        CarBenefitForm.protectionDiscount,
        percent: px.percent,
      );
    }
  }
  if (out.isNotEmpty) return out;

  // Nothing stated: the offer's own title, kind by its type / fields /
  // the first kind its title names.
  if (_titleOf(o, 'ar').isEmpty && _titleOf(o, 'en').isEmpty) return out;
  CarBenefitKind kind = CarBenefitKind.other;
  if (o.typeId == 3) {
    kind = CarBenefitKind.maintenance;
  } else if (financeFields) {
    kind = CarBenefitKind.finance;
  } else {
    for (final title in [o.typeNameAr, o.typeNameEn, o.titleAr, o.titleEn]) {
      final k = _firstKind(_norm(title ?? ''));
      if (k != null) {
        kind = k;
        break;
      }
    }
  }
  add(kind, CarBenefitForm.title);
  return out;
}

String _titleOf(SiteOffer o, String lang) {
  final t = o.title(lang);
  return t.isNotEmpty ? t : o.typeName(lang).trim();
}

String _num(double v) {
  if (v == v.roundToDouble()) return v.toInt().toString();
  return v
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}

String _spanText(AppLocalizations t, CarBenefitSpan s) => switch (s.unit) {
  CarBenefitUnit.years => t.carBenefitYears(s.value),
  CarBenefitUnit.months => t.carBenefitMonths(s.value),
  CarBenefitUnit.visits => t.carBenefitVisits(s.value),
  CarBenefitUnit.km => t.carBenefitKm(groupThousands('${s.value}')),
};

final class _Facts {
  bool free = false;
  bool freeNonTint = false;
  bool extended = false;
  bool zero = false;
  bool noDown = false;
  CarBenefitSpan? span;
  double? percent;
  double? rate;
}

/// Lower-case, Western digits, unified alef / yaa / taa marbuta, no
/// tashkeel or tatweel, no markup.
String _norm(String s) {
  final b = StringBuffer();
  for (final r in s.toLowerCase().runes) {
    if (r >= 0x0660 && r <= 0x0669) {
      b.write(r - 0x0660);
    } else if (r >= 0x06F0 && r <= 0x06F9) {
      b.write(r - 0x06F0);
    } else {
      b.writeCharCode(r);
    }
  }
  return b
      .toString()
      .replaceAll(RegExp(r'<[^>]*>'), ' ')
      .replaceAll('٪', '%')
      .replaceAll('٫', '.')
      .replaceAll('٬', ',')
      .replaceAll(RegExp('[أإآٱ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .replaceAll(RegExp('[ـً-ْ]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

// Keywords (normalized text).
final Map<CarBenefitKind, RegExp> _kw = {
  CarBenefitKind.finance: RegExp(
    r'تمويل|مرابحه|نسبه (?:ال)?ربح|ارباح|فوائد|فوايد|فائده|دفعه (?:ال)?(?:اولي|مقدمه)|financ|interest[- ]free|interest rate|zero interest|no interest|(?<![a-z])apr(?![a-z])|down ?payment|profit rate',
  ),
  CarBenefitKind.maintenance: RegExp(
    r'(?:\d+\s*)?صيانات|صيانه|(?:تبديل|تغيير) (?:ال)?زيت|maintenance|servic|oil change',
  ),
  CarBenefitKind.warranty: RegExp(r'ضمان|warrant'),
  CarBenefitKind.protection: RegExp(
    r'حمايه|نانو|سيراميك|تظليل|عازل|(?<![a-z])ppf(?![a-z])|ceramic|tint|nano|protection|coating',
  ),
  CarBenefitKind.gift: RegExp(r'هديه|هدايا|gift|voucher|قسيمه'),
};

final RegExp _latin = RegExp('[a-z]');
final RegExp _tint = RegExp(r'تظليل|عازل|tint');
final RegExp _cut = RegExp(r'\+|،|;|, | - | – | مع | with | and | & | plus ');
final RegExp _free = RegExp(
  r'مجان|بلا مقابل|بدون مقابل|بدون تكلفه|(?<!interest[- ])(?<!tax[- ])(?<!toll[- ])(?<![a-z])free(?![a-z])|complimentary|no cost|no charge',
);
final RegExp _freeTail = RegExp(
  r'(?:free|complimentary|مجانيه|مجاني|مجانا)\s*(?:\d+[\s-]*(?:years?|months?|visits?)\s*)?$',
);
final RegExp _ext = RegExp(r'ممتد|اضافي|extended|extension|additional|extra');
final RegExp _extTail = RegExp(r'(?:extended|additional|extra)\s*$');
final RegExp _pct = RegExp(r'(\d+(?:\.\d+)?)\s*%|%\s*(\d+(?:\.\d+)?)');
final RegExp _pctTail = RegExp(
  r'(\d+(?:\.\d+)?)\s*%\s*(?:off\s+|on\s+|علي\s+(?:ال)?|بال|apr\s+)?$',
);
final RegExp _notRate = RegExp(r'^\s*(?:down|دفعه|مقدم|off|discount|خصم|cash)');
final RegExp _discountBefore = RegExp(
  r'خصم|discount|cashback|استرداد|دفعه|مقدم|down',
);
final RegExp _downKw = RegExp(r'دفعه|down');
final RegExp _zero = RegExp(
  r'(?:بدون|بلا|من غير|دون)\s+(?:فوائد|فوايد|فائده|ارباح|ربح)|interest[- ]free|zero[- ](?:interest|profit|percent|apr)|no interest|(?<!\d)0 interest|(?:ارباح|فوائد|ربح)\s+صفر|نسبه\s+(?:ال)?(?:ربح\s+)?صفر',
);
final RegExp _noDown = RegExp(
  r'(?:بدون|بلا|من غير|دون)\s+(?:ال)?دفعه\s+(?:ال)?(?:اولي|مقدمه)|(?:ال)?دفعه\s+(?:ال)?(?:اولي|مقدمه)\s+(?:0|صفر)(?!\d)|no down ?payment|zero down|(?<![\d.])0%? down',
);

// Parses a grouped amount in offer text (not formatting).
const String _n = r'(\d{1,3}(?:[,.]\d{3,3})+|\d+(?:\.\d+)?)';
final List<(RegExp, CarBenefitUnit)> _spanRes = [
  (
    RegExp(
      '$_n'
      r'\s*-?\s*(?:سنوات|سنين|سنه|اعوام|عام|years?|yrs?)(?![a-z])',
    ),
    CarBenefitUnit.years,
  ),
  (
    RegExp(
      '$_n'
      r'\s*-?\s*(?:اشهر|شهور|شهرا|شهر|months?)(?![a-z])',
    ),
    CarBenefitUnit.months,
  ),
  (
    RegExp(
      '$_n'
      r'\s*(الف|k)?\s*(?:كم|كيلو|km|kilomet)',
    ),
    CarBenefitUnit.km,
  ),
  (
    RegExp(
      '$_n'
      r'\s*(?:زيارات|زياره|صيانات|visits?|services)(?![a-z])',
    ),
    CarBenefitUnit.visits,
  ),
];
const Map<String, int> _words = {
  'واحد': 1,
  'واحده': 1,
  'ثلاث': 3,
  'ثلاثه': 3,
  'اربع': 4,
  'اربعه': 4,
  'خمس': 5,
  'خمسه': 5,
  'ست': 6,
  'سته': 6,
  'سبع': 7,
  'سبعه': 7,
  'ثمان': 8,
  'ثماني': 8,
  'ثمانيه': 8,
  'عشر': 10,
  'عشره': 10,
  'one': 1,
  'two': 2,
  'three': 3,
  'four': 4,
  'five': 5,
  'six': 6,
  'seven': 7,
  'eight': 8,
  'ten': 10,
};
final RegExp _wordSpan = RegExp(
  r'(?<![ء-يa-z])(واحده?|ثلاثه?|اربعه?|خمسه?|سته?|سبعه?|ثماني?ه?|عشره?|one|two|three|four|five|six|seven|eight|ten)[\s-]+(سنوات|اعوام|زيارات|اشهر|years?|visits?|months?)(?![a-z])',
);
final RegExp _dualSpan = RegExp(
  r'(سنتين|سنتان|عامين|عامان)|(شهرين|شهران)|(زيارتين|زيارتان)',
);
final RegExp _oneYear = RegExp(r'(?:لمده|مده)\s+(?:سنه|عام)(?!\s*\d)');

typedef _SpanHit = (int start, int end, CarBenefitSpan span);

List<_SpanHit> _spans(String s) {
  final out = <_SpanHit>[];
  for (final (re, unit) in _spanRes) {
    for (final m in re.allMatches(s)) {
      var raw = m.group(1)!;
      if (unit == CarBenefitUnit.km) {
        raw = raw.replaceAllMapped(RegExp(r'[,.](?=\d{3}(?!\d))'), (_) => '');
      } else {
        raw = raw.replaceAll(',', '');
      }
      final d = double.tryParse(raw);
      if (d == null || d != d.roundToDouble()) continue;
      var v = d.toInt();
      if (unit == CarBenefitUnit.km && m.group(2) != null) v *= 1000;
      final ok = switch (unit) {
        CarBenefitUnit.years => v >= 1 && v <= 15,
        CarBenefitUnit.months => v >= 1 && v <= 120,
        CarBenefitUnit.km => v >= 1000 && v <= 1000000,
        CarBenefitUnit.visits => v >= 1 && v <= 20,
      };
      if (ok) out.add((m.start, m.end, (value: v, unit: unit)));
    }
  }
  for (final m in _wordSpan.allMatches(s)) {
    final v = _words[m.group(1)!];
    final u = m.group(2)!;
    if (v == null) continue;
    final unit =
        u.startsWith('سن') || u.startsWith('اع') || u.startsWith('year')
        ? CarBenefitUnit.years
        : (u.startsWith('زي') || u.startsWith('visit'))
        ? CarBenefitUnit.visits
        : CarBenefitUnit.months;
    out.add((m.start, m.end, (value: v, unit: unit)));
  }
  for (final m in _dualSpan.allMatches(s)) {
    final unit = m.group(1) != null
        ? CarBenefitUnit.years
        : m.group(2) != null
        ? CarBenefitUnit.months
        : CarBenefitUnit.visits;
    out.add((m.start, m.end, (value: 2, unit: unit)));
  }
  for (final m in _oneYear.allMatches(s)) {
    out.add((m.start, m.end, (value: 1, unit: CarBenefitUnit.years)));
  }
  out.sort((a, b) => a.$1.compareTo(b.$1));
  return out;
}

/// The first span in [own] (the keyword's clause).
CarBenefitSpan? _spanIn(String own) {
  final s = _spans(own);
  return s.isEmpty ? null : s.first.$3;
}

/// A span right before the keyword («3-year free maintenance»).
CarBenefitSpan? _spanBefore(String pre) {
  final s = _spans(pre);
  if (s.isEmpty) return null;
  final last = s.last;
  final tail = pre.substring(last.$2);
  return RegExp(
        r'^[\s-]*(?:of\s+)?(?:free\s*|complimentary\s*|extended\s*|additional\s*|extra\s*|مجانيه\s*|ممتد\s*)?$',
      ).hasMatch(tail)
      ? last.$3
      : null;
}

double? _pctIn(String own, {bool rate = false}) {
  for (final m in _pct.allMatches(own)) {
    final v = double.tryParse(m.group(1) ?? m.group(2) ?? '');
    if (v == null || v < 0 || v > 100) continue;
    if (rate) {
      if (_notRate.hasMatch(own.substring(m.end))) continue;
      final before = own.substring(0, m.start);
      final from = before.length > 14 ? before.length - 14 : 0;
      if (_discountBefore.hasMatch(before.substring(from))) continue;
      if (v > 30) continue;
    } else if (v == 0) {
      continue;
    }
    return v;
  }
  return null;
}

double? _pctBefore(String pre) {
  final m = _pctTail.firstMatch(pre);
  return m == null ? null : double.tryParse(m.group(1)!);
}

CarBenefitKind? _firstKind(String s) {
  CarBenefitKind? best;
  var at = 1 << 30;
  for (final e in _kw.entries) {
    final m = e.value.firstMatch(s);
    if (m != null && m.start < at) {
      at = m.start;
      best = e.key;
    }
  }
  return best;
}

final class _Hit {
  _Hit(this.kind, this.start, this.end, this.text);
  final CarBenefitKind kind;
  final int start;
  final int end;
  final String text;
}

/// Reads one normalized segment: each keyword owns its clause (up to the
/// next keyword or connector, ≤ 60 chars); details come from that clause,
/// or from the free text right before it («3-year free maintenance»,
/// «خصم 20% على الصيانة») when no earlier keyword owns that text.
void _scan(String seg, _Facts Function(CarBenefitKind) f) {
  final hits = <_Hit>[];
  for (final e in _kw.entries) {
    for (final m in e.value.allMatches(seg)) {
      if (hits.any((h) => m.start < h.end && h.start < m.end)) continue;
      hits.add(_Hit(e.key, m.start, m.end, m.group(0)!));
    }
  }
  if (hits.isEmpty) return;
  hits.sort((a, b) => a.start.compareTo(b.start));
  final cuts = _cut.allMatches(seg).toList();
  for (var i = 0; i < hits.length; i++) {
    final h = hits[i];
    var end = i + 1 < hits.length ? hits[i + 1].start : seg.length;
    for (final c in cuts) {
      if (c.start >= h.end && c.start < end) {
        end = c.start;
        break;
      }
    }
    if (end - h.start > 60) end = h.start + 60;
    final own = seg.substring(h.start, end);
    var pStart = 0;
    for (final c in cuts) {
      if (c.end <= h.start) pStart = c.end;
    }
    final owned = i > 0 && hits[i - 1].start >= pStart;
    final pre = owned ? '' : seg.substring(pStart, h.start);
    final latin = _latin.hasMatch(h.text);
    final x = f(h.kind);
    switch (h.kind) {
      case CarBenefitKind.finance:
        // A down-payment keyword's percent is the down payment, not a rate.
        final r = _downKw.hasMatch(h.text)
            ? null
            : latin
            ? (_pctBefore(pre) ?? _pctIn(own, rate: true))
            : (_pctIn(own, rate: true) ?? _pctBefore(pre));
        if (r != null && r <= 30) x.rate ??= r;
        if (_zero.hasMatch(seg)) x.zero = true;
        if (_noDown.hasMatch(seg)) x.noDown = true;
      case CarBenefitKind.maintenance:
      case CarBenefitKind.protection:
      case CarBenefitKind.warranty:
        if (h.kind != CarBenefitKind.warranty) {
          final free = _free.hasMatch(own) || _freeTail.hasMatch(pre);
          if (free) {
            x.free = true;
            if (h.kind == CarBenefitKind.maintenance ||
                !_tint.hasMatch(h.text)) {
              x.freeNonTint = true;
            }
          }
          final p = _pctIn(own) ?? _pctBefore(pre);
          if (p != null && p > 0) x.percent ??= p;
        } else if (_ext.hasMatch(own) || _extTail.hasMatch(pre)) {
          x.extended = true;
        }
        if (h.kind != CarBenefitKind.protection) {
          x.span ??= latin
              ? (_spanBefore(pre) ?? _spanIn(own))
              : (_spanIn(own) ?? _spanBefore(pre));
        }
      case CarBenefitKind.gift:
      case CarBenefitKind.other:
        break;
    }
  }
}
