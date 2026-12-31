import 'package:equatable/equatable.dart';

/// One row of GET /api/app/account/orders (Site_Page_Site_FeatchMyRequests,
/// the website's "My orders"). Car down-payment reservations live here too;
/// their detail is /api/app/online/reservations/by-guid with the same GUID.
final class UserOrderRow extends Equatable {
  const UserOrderRow({
    this.cartId,
    this.guid,
    this.descriptionAr,
    this.descriptionEn,
    this.statusAr,
    this.statusEn,
    this.total,
    this.createdAt,
    this.urlPayment,
    this.sadadNumber,
    this.salesInvoiceGuid,
  });

  final String? cartId;
  final String? guid;
  final String? descriptionAr;
  final String? descriptionEn;
  final String? statusAr;
  final String? statusEn;
  final double? total;
  final DateTime? createdAt;
  final String? urlPayment;
  final String? sadadNumber;
  final String? salesInvoiceGuid;

  factory UserOrderRow.fromJson(Map<String, dynamic> j) => UserOrderRow(
    cartId: _s(j['cartId']),
    guid: _s(j['guid']),
    descriptionAr: _s(j['descriptionAr']),
    descriptionEn: _s(j['descriptionEn']),
    statusAr: _s(j['statusAr']),
    statusEn: _s(j['statusEn']),
    total: j['total'] is num
        ? (j['total'] as num).toDouble()
        : double.tryParse('${j['total']}'),
    createdAt: DateTime.tryParse('${j['createdAt'] ?? ''}'),
    urlPayment: _s(j['urlPayment']),
    sadadNumber: _s(j['sadadNumber']),
    salesInvoiceGuid: _s(j['salesInvoiceGuid']),
  );

  /// Still waiting for the customer's payment: the server left a payment
  /// link or a Sadad bill on it, no invoice was issued, and its status is
  /// not a closed one. The closed-status words are the same ones the
  /// server's home-state journey ladder uses (UserHomeService), so the app
  /// and the home card agree on what "open" means.
  bool get awaitsPayment {
    if ((guid ?? '').isEmpty) return false;
    if ((salesInvoiceGuid ?? '').isNotEmpty) return false;
    final s = (statusEn ?? '').toLowerCase();
    const closed = [
      'close',
      'deliver',
      'cancel',
      'complet',
      'reject',
      'expire',
    ];
    if (closed.any(s.contains)) return false;
    return (urlPayment ?? '').isNotEmpty || (sadadNumber ?? '').isNotEmpty;
  }

  @override
  List<Object?> get props => [cartId, guid, statusEn, urlPayment, sadadNumber];
}

/// An earlier online-car order for the same stock car whose deposit was
/// never paid (gateway failed or was abandoned). Paying it again reuses the
/// same order — no second reservation is created.
final class PendingCarOrder extends Equatable {
  const PendingCarOrder({
    required this.guid,
    this.orderId,
    this.urlPayment,
    this.sadadNumber,
    this.total,
    this.createdAt,
  });

  final String guid;
  final String? orderId;
  final String? urlPayment;
  final String? sadadNumber;
  final double? total;
  final DateTime? createdAt;

  /// The display reference («SO-48213»), falling back to the cart id.
  String get reference => (orderId ?? '').isNotEmpty ? orderId! : guid;

  /// Same shape as the reservations/pay response, so the buy flow handles
  /// a resumed order exactly like a fresh one (gateway / Sadad / success).
  Map<String, dynamic> toPaymentResult() => {
    'status': 'success',
    'urlPayment': urlPayment,
    'sadadNumber': sadadNumber,
    'orderId': orderId,
    'orderGuid': guid,
    'resumed': true,
  };

  @override
  List<Object?> get props => [guid, orderId, urlPayment, sadadNumber];
}

/// The stock-car match: the reservation detail names the same SN (VIN).
/// Case and surrounding spaces are ignored; an empty SN never matches.
bool sameStockCar(String? a, String? b) {
  final x = (a ?? '').trim().toUpperCase();
  final y = (b ?? '').trim().toUpperCase();
  return x.isNotEmpty && x == y;
}

String? _s(dynamic v) {
  final s = v?.toString().trim();
  return s == null || s.isEmpty || s == 'null' ? null : s;
}
