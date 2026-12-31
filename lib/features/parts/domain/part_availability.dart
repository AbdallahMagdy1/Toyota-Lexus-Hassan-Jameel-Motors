import 'package:equatable/equatable.dart';

import '../../../core/utils/arabic_search.dart';

String? _s(Object? v) {
  final x = v?.toString().trim();
  return x == null || x.isEmpty || x == 'null' ? null : x;
}

double? _d(Object? v) => v is num ? v.toDouble() : double.tryParse('$v');
int? _i(Object? v) => v is num ? v.toInt() : int.tryParse('$v');

String _pick(String lang, String? ar, String? en) =>
    ((lang == 'ar' ? ar : en) ?? en ?? ar ?? '').trim();

/// Stock of a part at one branch (EpartLocationDto, Site_Eparts_GetPartDetail
/// result set 2). The count is only used to derive a status — it is never
/// shown as a number above [PartBranchStock.fewMax].
final class PartBranchStock extends Equatable {
  const PartBranchStock({this.siteId, this.nameAr, this.nameEn, this.qty});

  /// «باقي N فقط» is shown for 1…[fewMax]; above it only «متوفر».
  static const fewMax = 3;

  final String? siteId;
  final String? nameAr;
  final String? nameEn;
  final double? qty;

  String name(String lang) => _pick(lang, nameAr, nameEn);

  int get units => (qty ?? 0).floor();
  bool get available => units > 0;

  /// 1…3 left: the exact few; null otherwise.
  int? get fewLeft => units >= 1 && units <= fewMax ? units : null;

  factory PartBranchStock.fromJson(Map<String, dynamic> j) => PartBranchStock(
    siteId: _s(j['siteId']),
    nameAr: _s(j['nameAr']),
    nameEn: _s(j['nameEn']),
    qty: _d(j['totalQty']),
  );

  @override
  List<Object?> get props => [siteId, qty];
}

/// One delivery-time option (EpartDeliveryDto, Web_DeliveryTime): from a
/// branch to a city in [days] days and/or [hours] hours.
final class PartDeliveryOption extends Equatable {
  const PartDeliveryOption({this.cityAr, this.cityEn, this.days, this.hours});

  final String? cityAr;
  final String? cityEn;
  final int? days;
  final int? hours;

  String city(String lang) => _pick(lang, cityAr, cityEn);

  bool matches(String city) {
    final c = normalizeForSearch(city);
    if (c.isEmpty) return false;
    return [cityAr, cityEn].any((x) => x != null && normalizeForSearch(x) == c);
  }

  bool get usable => (days ?? 0) > 0 || (hours ?? 0) > 0;

  factory PartDeliveryOption.fromJson(Map<String, dynamic> j) =>
      PartDeliveryOption(
        cityAr: _s(j['cityAr']),
        cityEn: _s(j['cityEn']),
        days: _i(j['numberDays']),
        hours: _i(j['numberHours']),
      );

  @override
  List<Object?> get props => [cityAr, cityEn, days, hours];
}

/// The delivery estimate to one city: a day range («2–3 أيام») or, for a
/// same-day option, hours.
final class PartDeliveryEstimate extends Equatable {
  const PartDeliveryEstimate({
    required this.city,
    this.minDays,
    this.maxDays,
    this.hours,
  });

  final String city;
  final int? minDays;
  final int? maxDays;

  /// Set only when no option takes a day or more.
  final int? hours;

  @override
  List<Object?> get props => [city, minDays, maxDays, hours];
}

/// What GET /api/app/parts/{guid} adds to a part the search already gave
/// us: stock per branch and the delivery times per city. Only those two
/// sets are read; the detail block, ratings and images are not.
final class PartAvailability extends Equatable {
  const PartAvailability({this.branches = const [], this.delivery = const []});

  final List<PartBranchStock> branches;
  final List<PartDeliveryOption> delivery;

  static PartAvailability? fromJson(Object? j) {
    if (j is! Map<String, dynamic>) return null;
    List<T> parse<T>(Object? node, T Function(Map<String, dynamic>) f) =>
        (node is List ? node : const [])
            .whereType<Map<String, dynamic>>()
            .map(f)
            .toList();
    return PartAvailability(
      branches: parse(
        j['locations'],
        PartBranchStock.fromJson,
      ).where((b) => b.name('ar').isNotEmpty).toList(),
      delivery: parse(
        j['delivery'],
        PartDeliveryOption.fromJson,
      ).where((d) => d.usable && d.city('ar').isNotEmpty).toList(),
    );
  }

  bool get isEmpty => branches.isEmpty && delivery.isEmpty;

  bool get availableAnywhere => branches.any((b) => b.available);

  /// Branches in display order: [preferredSiteId] first when set, then the
  /// ones that have it, then the rest (stable within each group).
  List<PartBranchStock> ordered({String? preferredSiteId}) {
    int rank(PartBranchStock b) =>
        b.siteId != null && b.siteId == preferredSiteId
        ? 0
        : b.available
        ? 1
        : 2;
    final list = [...branches.indexed]
      ..sort((a, b) {
        final r = rank(a.$2).compareTo(rank(b.$2));
        return r != 0 ? r : a.$1.compareTo(b.$1);
      });
    return [for (final e in list) e.$2];
  }

  /// Cities the delivery table covers, in [lang], de-duplicated.
  List<String> cities(String lang) {
    final seen = <String>{};
    final out = <String>[];
    for (final d in delivery) {
      final c = d.city(lang);
      if (seen.add(normalizeForSearch(c))) out.add(c);
    }
    return out;
  }

  /// The estimate to [city] across every option serving it; null when the
  /// city is blank or not in the table.
  PartDeliveryEstimate? deliveryTo(String? city, String lang) {
    final c = (city ?? '').trim();
    if (c.isEmpty) return null;
    final rows = delivery.where((d) => d.matches(c)).toList();
    if (rows.isEmpty) return null;
    final name = rows.first.city(lang);
    final days = [
      for (final r in rows)
        if ((r.days ?? 0) > 0) r.days!,
    ];
    if (days.isNotEmpty) {
      days.sort();
      return PartDeliveryEstimate(
        city: name,
        minDays: days.first,
        maxDays: days.last,
      );
    }
    final hours = [
      for (final r in rows)
        if ((r.hours ?? 0) > 0) r.hours!,
    ]..sort();
    return PartDeliveryEstimate(city: name, hours: hours.last);
  }

  @override
  List<Object?> get props => [branches, delivery];
}
