import 'package:dio/dio.dart';

import '../../../core/constants/api_paths.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/load_failure.dart';
import '../domain/offer_models.dart';

/// Offers cycle — same endpoints/DTOs as the website's /offers page.
final class OffersRepository {
  OffersRepository(this._api);

  final ApiClient _api;

  /// GET /api/app/offers → { offers[], types[] } (the whole page in one call,
  /// grouped client-side by typeId exactly like the website).
  /// A failed load throws [LoadFailure] (the screen's error + retry); an
  /// answer with no offers is an empty page, not an error (r31 #28).
  Future<(List<SiteOffer>, List<OfferType>)> all() async {
    try {
      final res = await _api.get<Map<String, dynamic>>(ApiPaths.offers);
      final failure = LoadFailure.fromStatus(res.statusCode);
      if (failure != null) throw failure;
      final j = res.data ?? const {};
      List<T> parse<T>(dynamic node, T Function(Map<String, dynamic>) f) =>
          (node as List<dynamic>? ?? [])
              .whereType<Map<String, dynamic>>()
              .map(f)
              .toList();
      return (
        parse(j['offers'], SiteOffer.fromJson),
        parse(j['types'], OfferType.fromJson),
      );
    } on DioException catch (e) {
      throw LoadFailure.fromDio(e);
    }
  }

  Future<OfferDetail?> detail(String slug) async {
    try {
      final res = await _api
          .get<Map<String, dynamic>>('${ApiPaths.offers}/${Uri.encodeComponent(slug)}');
      return res.statusCode == 200 && res.data != null
          ? OfferDetail.fromJson(res.data!)
          : null;
    } on DioException {
      return null;
    }
  }

  /// (offerId → brand/group/type) pairs — badge offers matching my car.
  Future<List<Map<String, dynamic>>> supportedMap() async {
    try {
      final res =
          await _api.get<List<dynamic>>('${ApiPaths.offers}/supported-map');
      return (res.data ?? []).whereType<Map<String, dynamic>>().toList();
    } on DioException {
      return const [];
    }
  }

  /// POST /api/app/offers/reserve — website payload + preferred slot +
  /// my-vehicle line (App_Offers_Reserve sends the full staff email).
  /// [id] is the reservation GUID (its «حجوزاتي» tracking key); null when
  /// the server answered before the booking was saved (`pending`) or sent
  /// no GUID.
  Future<({bool ok, String? id})> reserve(Map<String, dynamic> body) async {
    try {
      final res =
          await _api.post<Map<String, dynamic>>(ApiPaths.offersReserve, body: body);
      final ok = res.data?['ok'] == true;
      final id = '${res.data?['id'] ?? ''}'.trim().toLowerCase();
      return (
        ok: ok,
        id: ok && _guid.hasMatch(id) && id != _emptyGuid ? id : null,
      );
    } on DioException {
      return (ok: false, id: null);
    }
  }

  static final _guid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  );
  static const _emptyGuid = '00000000-0000-0000-0000-000000000000';
}
