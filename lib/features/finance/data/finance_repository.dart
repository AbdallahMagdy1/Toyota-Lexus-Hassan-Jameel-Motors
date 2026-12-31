import 'package:dio/dio.dart';

import '../../../core/constants/api_paths.dart';
import '../../../core/network/api_client.dart';
import '../domain/finance_models.dart';

/// Finance-page cycle — same endpoints/DTOs as the website's /finance page.
class FinanceRepository {
  FinanceRepository(this._api);

  final ApiClient _api;

  /// The banks (financeRate = each bank's BASE rate) with their running
  /// bank-offer car rows attached, so `bank.forCar(car)` gives the car's own
  /// rate everywhere a monthly is computed (mig 376/380, the website's rule).
  /// No offer rows (call failed / none running) → every car at base rate.
  Future<List<FinanceBank>> banks() async {
    try {
      final rulesF = offerRules(); // in parallel with the banks
      final res = await _api.get<List<dynamic>>(ApiPaths.financeBanks);
      final rules = await rulesF;
      return (res.data ?? [])
          .whereType<Map<String, dynamic>>()
          .map((j) => FinanceBank.fromJson(j).withOfferRules(rules))
          .toList();
    } on DioException {
      return const [];
    }
  }

  /// Running bank-offer car rows (all banks). Empty on any failure.
  Future<List<FinanceOfferRule>> offerRules() async {
    try {
      final res = await _api.get<List<dynamic>>(ApiPaths.financeOfferRates);
      return [
        for (final j in (res.data ?? []).whereType<Map<String, dynamic>>())
          ?FinanceOfferRule.fromJson(j),
      ];
    } on DioException {
      return const [];
    }
  }

  /// The agreed applicant types — G4 individuals / G3 companies — used
  /// whenever the API answers without custGroups so the "نوع مقدم الطلب"
  /// picker is never empty.
  static const List<FinanceCustGroup> kDefaultCustGroups = [
    FinanceCustGroup(
      id: 'G4',
      nameAr: 'فرد',
      nameEn: 'Individual',
      needIdentity: true,
    ),
    FinanceCustGroup(
      id: 'G3',
      nameAr: 'شركة / مؤسسة',
      nameEn: 'Company',
      needIdentity: false,
    ),
  ];

  static FinanceFilters _withCustGroupFallback(FinanceFilters f) =>
      f.custGroups.isNotEmpty
      ? f
      : FinanceFilters(groups: f.groups, custGroups: kDefaultCustGroups);

  Future<FinanceFilters> filters() async {
    try {
      final res = await _api.get<Map<String, dynamic>>(ApiPaths.financeFilters);
      return _withCustGroupFallback(
        res.data == null
            ? const FinanceFilters()
            : FinanceFilters.fromJson(res.data!),
      );
    } on DioException {
      return _withCustGroupFallback(const FinanceFilters());
    }
  }

  /// The bank-priced lineup — refetched whenever the financier changes,
  /// exactly like the website.
  Future<List<FinanceVehicle>> vehiclesByBank(String priceListTypeId) async {
    try {
      final res = await _api.get<List<dynamic>>(
        ApiPaths.financeVehicles,
        query: {'bank': priceListTypeId},
      );
      return (res.data ?? [])
          .whereType<Map<String, dynamic>>()
          .map(FinanceVehicle.fromJson)
          .toList();
    } on DioException {
      return const [];
    }
  }

  /// PLANNED endpoint (behind FeatureFlags.financeCallback, see
  /// docs/integration/finance.md): asks a finance advisor to call
  /// the customer back. Returns false on any failure.
  static const String callbackPath = '/api/app/finance/callback';

  Future<bool> requestCallback(FinanceCallbackRequest request) async {
    try {
      final res = await _api.post<Map<String, dynamic>>(
        callbackPath,
        body: request.toJson(),
      );
      final code = res.statusCode ?? 0;
      return code >= 200 && code < 300;
    } on DioException {
      return false;
    }
  }
}
