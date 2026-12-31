import 'protection_models.dart';

/// Body zones of the top-down car (same zones as the mockup's SVG).
enum CarZone {
  bumper,
  hood,
  mirrors,
  windshield,
  sideWindows,
  rearGlass,
  handles,
  sides,
  wheels,
  roof,
  trunk,
}

/// Glass zones (lit by tint lines).
const Set<CarZone> kGlassZones = {
  CarZone.windshield,
  CarZone.sideWindows,
  CarZone.rearGlass,
};

/// Paint zones (lit by a "full body" line).
const Set<CarZone> kBodyZones = {
  CarZone.bumper,
  CarZone.hood,
  CarZone.mirrors,
  CarZone.handles,
  CarZone.sides,
  CarZone.wheels,
  CarZone.roof,
  CarZone.trunk,
};

/// Normalises Arabic spelling variants so keyword matching is stable:
/// hamza forms → ا, ة → ه, ى → ي, tatweel/diacritics dropped, lower-case.
String normalizeArabic(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[ً-ْـ]'), '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي');

const _arabicDigits = '٠١٢٣٤٥٦٧٨٩';
String _westernDigits(String s) {
  final b = StringBuffer();
  for (final r in s.runes) {
    final c = String.fromCharCode(r);
    final i = _arabicDigits.indexOf(c);
    b.write(i >= 0 ? '$i' : c);
  }
  return b.toString();
}

/// Keyword → zones. Arabic keys are pre-normalised (see [normalizeArabic]).
const List<(List<String>, Set<CarZone>)> _rules = [
  // Glass / heat-insulating tint.
  (
    ['زجاج', 'تظليل', 'تضليل', 'عازل حراري', 'glass', 'tint', 'window'],
    kGlassZones,
  ),
  // Front end ("واجهة السيارة") → bumper + hood.
  (['واجهه', 'front of the car', 'front end'], {CarZone.bumper, CarZone.hood}),
  (['صدام', 'bumper'], {CarZone.bumper}),
  (['كبوت', 'hood', 'bonnet'], {CarZone.hood}),
  (['مرايا', 'مرايات', 'المرايه', 'mirror'], {CarZone.mirrors}),
  (['مقابض', 'مقبض', 'handle'], {CarZone.handles}),
  (['اكتاف', 'الكتف', 'رفرف', 'shoulder', 'fender'], {CarZone.sides}),
  (['جنوط', 'جنط', 'rim', 'wheel'], {CarZone.wheels}),
  (['سقف', 'roof'], {CarZone.roof}),
  (['شنطه', 'trunk', 'trunck', 'boot'], {CarZone.trunk}),
  // Full body.
  (
    [
      'الهيكل',
      'كامل الجسم',
      'كامله للجسم',
      'كامل اجزاء',
      'full body',
      'entire body',
      'whole body',
    ],
    {...kBodyZones, ...kGlassZones},
  ),
];

/// Zones a set of line texts mentions, by keyword. Pure: same input, same
/// output. "except the front" / "عدا الامامي" removes the windshield.
Set<CarZone> zonesFromLines(Iterable<String> lines) {
  final out = <CarZone>{};
  for (final raw in lines) {
    final line = normalizeArabic(raw);
    final lineZones = <CarZone>{};
    for (final (keys, zones) in _rules) {
      if (keys.any(line.contains)) lineZones.addAll(zones);
    }
    if (line.contains('عدا الامامي') ||
        line.contains('except the front') ||
        line.contains('except front')) {
      lineZones.remove(CarZone.windshield);
    }
    out.addAll(lineZones);
  }
  return out;
}

/// The "standard" lines of a package — its numbered sections and their
/// bullets, without the free-services / features blocks (those mention
/// "rims shine" etc. that is not protection coverage).
List<String> coverageLines(String description) {
  final text = description.replaceAll(r'\n', '\n');
  final cut = RegExp(
    r'(الخدمات المجاني|المميزات|free services|features)',
    caseSensitive: false,
  ).firstMatch(text);
  final main = cut == null ? text : text.substring(0, cut.start);
  return main
      .split(RegExp(r'[\r\n\t]+|\s-\s*|^-'))
      .map((l) => l.replaceAll(RegExp(r'^[\s\-\d>.]+'), '').trim())
      .where((l) => l.isNotEmpty)
      .toList();
}

/// Covered zones for a package, from its name + coverage lines (both
/// languages, so a package with only one language filled still maps).
Set<CarZone> zonesForPackage(ProtectionPackage p) => zonesFromLines([
  p.nameAr ?? '',
  p.nameEn ?? '',
  ...coverageLines(p.descriptionAr ?? ''),
  ...coverageLines(p.descriptionEn ?? ''),
]);

/// The explicit part count the text states ("وتشمل ٩ أجزاء", "including 6
/// parts"), or null.
int? statedPartCount(ProtectionPackage p) {
  final text = _westernDigits(
    '${p.descriptionAr ?? ''}\n${p.descriptionEn ?? ''}',
  );
  final m = RegExp(
    r'(\d{1,2})\s*(اجزاء|أجزاء|جزء|جزءا|جزءً|parts)',
  ).firstMatch(text);
  return m == null ? null : int.tryParse(m.group(1)!);
}

const _arWords = {
  'سنه': 1,
  'سنتين': 2,
  'سنتان': 2,
  'ثلاث': 3,
  'اربع': 4,
  'خمس': 5,
  'ست': 6,
  'سبع': 7,
  'ثمان': 8,
  'تسع': 9,
  'عشر': 10,
};

/// The longest warranty (in years) the package text states, or null when
/// the data does not mention one.
int? warrantyYears(ProtectionPackage p) {
  final years = <int>[];
  final en = _westernDigits(p.descriptionEn ?? '').toLowerCase();
  for (final m in RegExp(
    r'warranty[^.\n]*?(\d{1,2})\s*years?',
  ).allMatches(en)) {
    years.add(int.parse(m.group(1)!));
  }
  final ar = normalizeArabic(_westernDigits(p.descriptionAr ?? ''));
  for (final m in RegExp(
    r'ضمان[^.\n]*?(\d{1,2}|[ء-ي]+)\s*(سنوات|سنه|سنين|عام|اعوام)',
  ).allMatches(ar)) {
    final g = m.group(1)!;
    final n = int.tryParse(g) ?? _arWords[g];
    if (n != null) years.add(n);
  }
  for (final _ in RegExp(r'ضمان[^.\n]*?(سنتين|سنتان)').allMatches(ar)) {
    years.add(2);
  }
  if (years.isEmpty) return null;
  return years.reduce((a, b) => a > b ? a : b);
}

/// The displayed package price. It used to be rounded to whole riyals,
/// which let the shown price differ from the charged one (MoC: the price
/// shown is the price charged). Now the exact price, formatted by the one
/// shared rule (`formatPrice`: no decimals when whole, else two).
double? wholeRiyal(double? price) => price;

/// Whether [zones] covers the full body (every paint + glass zone).
bool isFullBody(Set<CarZone> zones) =>
    zones.containsAll(kBodyZones) && zones.containsAll(kGlassZones);
