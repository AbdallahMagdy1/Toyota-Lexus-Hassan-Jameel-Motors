import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';

/// Home-delivery quote for a parts order (mockup PartsCheckout «توصيل
/// للمنزل»). The endpoint is planned, not live: the screen only calls it
/// when `FeatureFlags.partsHomeDelivery` is on. Contract in
/// docs/integration/service_success_and_parts_delivery.md.
final class PartsDeliveryQuote {
  const PartsDeliveryQuote({
    required this.available,
    this.fee,
    this.etaDaysMin,
    this.etaDaysMax,
    this.messageAr,
    this.messageEn,
  });

  final bool available;

  /// Delivery fee in SAR, VAT included.
  final double? fee;
  final int? etaDaysMin;
  final int? etaDaysMax;
  final String? messageAr;
  final String? messageEn;

  String message(String lang) =>
      (lang == 'ar' ? messageAr : messageEn) ?? messageEn ?? messageAr ?? '';

  factory PartsDeliveryQuote.fromJson(Map<String, dynamic> j) {
    double? d(Object? v) => v is num ? v.toDouble() : double.tryParse('$v');
    int? i(Object? v) => v is num ? v.toInt() : int.tryParse('$v');
    String? s(Object? v) => v == null || '$v'.isEmpty ? null : '$v';
    return PartsDeliveryQuote(
      available: j['available'] == true,
      fee: j['fee'] == null ? null : d(j['fee']),
      etaDaysMin: j['etaDaysMin'] == null ? null : i(j['etaDaysMin']),
      etaDaysMax: j['etaDaysMax'] == null ? null : i(j['etaDaysMax']),
      messageAr: s(j['messageAr']),
      messageEn: s(j['messageEn']),
    );
  }
}

final class PartsDeliveryRepository {
  PartsDeliveryRepository(this._api);

  final ApiClient _api;

  /// POST /api/app/parts/delivery-quote — fee and ETA for an address.
  /// Null when the request fails (the delivery option then stays off).
  Future<PartsDeliveryQuote?> quote({
    required int userId,
    required String city,
    required String address,
    required List<Map<String, Object?>> products,
  }) async {
    try {
      final res = await _api.post<Map<String, dynamic>>(
        '/api/app/parts/delivery-quote',
        body: {
          'userId': userId,
          'city': city,
          'address': address,
          'products': products,
        },
      );
      return res.data == null ? null : PartsDeliveryQuote.fromJson(res.data!);
    } on DioException {
      return null;
    }
  }
}
