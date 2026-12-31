/// The cars list order (SortSheet board) — shared by «أونلاين» and «كل
/// الموديلات», so both lists sort the same way.
enum CarSort {
  /// The catalogue order the API sends («الأنسب»).
  best,

  /// Cash price, lowest first.
  priceAsc,

  /// Cash price, highest first.
  priceDesc,

  /// LowestMonthly, lowest first («الأقل قسطًا»).
  monthlyAsc,

  /// Model year, newest first.
  newest,
}

/// Monthly budget caps of the «ميزانيتك الشهرية» chips (SAR / month).
const List<double> kCarBudgetCaps = [1500, 2000, 3000];

/// [cars] in [sort] order. Stable: equal keys keep the incoming order, and
/// a car without the key (no price, no monthly, no year) goes last.
List<T> sortCars<T>(
  List<T> cars,
  CarSort sort, {
  required double? Function(T) price,
  required double? Function(T) monthly,
  required String? Function(T) year,
}) {
  if (sort == CarSort.best) return List.of(cars);
  double? key(T c) => switch (sort) {
    CarSort.best => null,
    CarSort.priceAsc || CarSort.priceDesc => _positive(price(c)),
    CarSort.monthlyAsc => _positive(monthly(c)),
    CarSort.newest => double.tryParse((year(c) ?? '').trim()),
  };
  final desc = sort == CarSort.priceDesc || sort == CarSort.newest;
  final rows = [for (final (i, c) in cars.indexed) (i, c, key(c))];
  rows.sort((a, b) {
    final ka = a.$3, kb = b.$3;
    if (ka == null || kb == null) {
      if (ka == null && kb == null) return a.$1.compareTo(b.$1);
      return ka == null ? 1 : -1;
    }
    final c = desc ? kb.compareTo(ka) : ka.compareTo(kb);
    return c != 0 ? c : a.$1.compareTo(b.$1);
  });
  return [for (final r in rows) r.$2];
}

double? _positive(double? v) => v == null || v <= 0 ? null : v;

/// Whether a car with [monthly] fits under the budget [cap] (no cap → yes;
/// no monthly figure → never under a cap).
bool fitsBudget(double? monthly, double? cap) =>
    cap == null || (monthly != null && monthly < cap);
