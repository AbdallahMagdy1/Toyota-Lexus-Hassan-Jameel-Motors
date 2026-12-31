import 'vehicle_models.dart';

/// Short grade names for a model's trims: the ERP's full name
/// («Toyota RAIZE 1.0 TURBO SUV PETROL AUTOMATIC 4X2 LIMITED») becomes the
/// grade alone («Limited»). Dropped: the brand, the words every trim of the
/// model shares (its line name), and engine / body / fuel / gearbox / drive
/// descriptors. Trims that would end up with the same grade get back the
/// dropped words that tell them apart («Limited 4X4»). Keyed by trim slug.
Map<String, String> shortTrimNames(List<VehicleTrim> trims, String lang) {
  final full = {
    for (final t in trims)
      if ((t.slug ?? '').isNotEmpty) t.slug!: t.name(lang),
  };
  final tokens = {
    for (final e in full.entries) e.key: _tokens(e.value),
  };

  // Words every trim's name starts with = the model line («RAIZE»).
  final shared = <String>{};
  if (tokens.length > 1) {
    final lists = tokens.values.toList();
    for (var i = 0; i < lists.first.length; i++) {
      final w = lists.first[i].toUpperCase();
      if (lists.every((l) => l.length > i && l[i].toUpperCase() == w)) {
        shared.add(w);
      } else {
        break;
      }
    }
  }

  final kept = <String, List<String>>{};
  final dropped = <String, List<String>>{};
  for (final e in tokens.entries) {
    final k = <String>[], d = <String>[];
    for (final w in e.value) {
      final u = w.toUpperCase();
      (shared.contains(u) || _isDescriptor(u) ? d : k).add(w);
    }
    kept[e.key] = k;
    dropped[e.key] = d;
  }

  final out = <String, String>{
    for (final e in kept.entries)
      e.key: e.value.isEmpty ? full[e.key]!.trim() : _grade(e.value),
  };

  // The same grade on several trims: add the descriptors that differ.
  final byName = <String, List<String>>{};
  out.forEach((slug, n) => byName.putIfAbsent(n.toUpperCase(), () => []).add(slug));
  for (final slugs in byName.values.where((s) => s.length > 1)) {
    final common = dropped[slugs.first]!
        .map((w) => w.toUpperCase())
        .where((w) => slugs.every(
              (s) => dropped[s]!.any((x) => x.toUpperCase() == w),
            ))
        .toSet();
    for (final s in slugs) {
      final extra = dropped[s]!
          .where((w) => !common.contains(w.toUpperCase()) &&
              !shared.contains(w.toUpperCase()))
          .toList();
      if (extra.isNotEmpty) out[s] = '${out[s]} ${extra.join(' ')}';
    }
  }
  return out;
}

List<String> _tokens(String s) => s
    .split(RegExp(r'\s+'))
    .map((w) => w.trim())
    .where((w) => w.isNotEmpty && !RegExp(r'^[-–—/|,.]+$').hasMatch(w))
    .toList();

const _descriptors = {
  // brands
  'TOYOTA', 'LEXUS', 'تويوتا', 'لكزس',
  // body
  'SUV', 'SEDAN', 'HATCHBACK', 'HB', 'COUPE', 'CONVERTIBLE', 'VAN', 'BUS',
  'PICKUP', 'PICK-UP', 'CAB', 'CABIN', 'DOUBLE', 'SINGLE', 'CREW', 'WAGON',
  'MPV', 'DOOR', 'DOORS', 'SEATER', 'SEATS', 'CROSSOVER',
  // engine / fuel
  'TURBO', 'TWIN', 'PETROL', 'GASOLINE', 'GAS', 'DIESEL', 'ENGINE',
  // gearbox
  'AUTOMATIC', 'AUTO', 'MANUAL', 'AT', 'MT', 'CVT', 'A/T', 'M/T', 'E-CVT',
  'TRANSMISSION',
  // drive
  '4X2', '4X4', '2WD', '4WD', 'AWD', 'FWD', 'RWD',
};

bool _isDescriptor(String upper) =>
    _descriptors.contains(upper) ||
    // 1.0 / 2.5L / 3.5T / V6 / 6AT / 8-SPEED / 7-SEATER
    RegExp(r'^\d+(\.\d+)?[LT]?$').hasMatch(upper) ||
    RegExp(r'^V\d{1,2}$').hasMatch(upper) ||
    RegExp(r'^\d{1,2}-?(A/?T|M/?T|SPEED|SP|SEATER|DR|DOORS?)$').hasMatch(upper);

/// «LIMITED» → «Limited»; codes stay as they are («XLE», «GR», «300h»).
String _grade(List<String> words) => words.map((w) {
  final letters = RegExp(r'^[A-Z]+$').hasMatch(w);
  return letters && w.length >= 4
      ? '${w[0]}${w.substring(1).toLowerCase()}'
      : w;
}).join(' ');
