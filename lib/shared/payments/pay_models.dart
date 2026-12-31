import 'package:flutter/foundation.dart';

/// The MyFatoorah payment methods, in the ONE order every surface shows them.
enum PayMethod { applePay, card, stcPay, bnpl, sadad }

/// What is being paid. Decides which methods apply (mockup `PAY_CTX`).
enum PayContext { parts, service, deposit, car }

/// Interest-free instalment providers behind the BNPL row.
enum BnplProvider { tabby, tamara }

/// Official badge assets (assets/payments/*.png, 38×24 with 2x/3x variants).
enum PayBrand {
  applePay('apple_pay'),
  mada('mada'),
  visa('visa'),
  master('master'),
  stcPay('stcpay'),
  tabby('tabby'),
  tamara('tamara'),
  sadad('sadad');

  const PayBrand(this.file);
  final String file;
  String get asset => 'assets/payments/$file.png';
}

/// Why a context rules a method out (null = it applies).
enum PayBlock { deposit, car }

/// Mockup `PAY_CTX`: parts/service take everything; the car deposit takes
/// no BNPL and no SADAD; the car remainder takes no BNPL.
PayBlock? payContextBlock(PayContext ctx, PayMethod m) {
  switch (ctx) {
    case PayContext.parts:
    case PayContext.service:
      return null;
    case PayContext.deposit:
      return m == PayMethod.bnpl || m == PayMethod.sadad
          ? PayBlock.deposit
          : null;
    case PayContext.car:
      return m == PayMethod.bnpl ? PayBlock.car : null;
  }
}

bool payMethodAllowed(PayContext ctx, PayMethod m) =>
    payContextBlock(ctx, m) == null;

/// Apple Pay exists only on Apple devices.
bool get payIsApple => defaultTargetPlatform == TargetPlatform.iOS;

/// The rows a surface shows (Apple Pay dropped off iOS). Unavailable rows
/// stay in the list: knowing a method exists is itself a feature.
List<PayMethod> payRowsFor({required bool ios}) => [
  for (final m in PayMethod.values)
    if (m != PayMethod.applePay || ios) m,
];

/// The user's choice: a method plus, for BNPL, the provider chip.
@immutable
final class PaySelection {
  const PaySelection(this.method, {this.provider = BnplProvider.tabby});

  final PayMethod method;
  final BnplProvider provider;

  PaySelection copyWith({PayMethod? method, BnplProvider? provider}) =>
      PaySelection(method ?? this.method, provider: provider ?? this.provider);

  /// First selectable row: Apple Pay on iOS, otherwise the card.
  static PaySelection initial(
    PayContext ctx, {
    required bool ios,
    Set<PayMethod> blocked = const {},
  }) {
    for (final m in payRowsFor(ios: ios)) {
      if (payMethodAllowed(ctx, m) && !blocked.contains(m)) {
        return PaySelection(m);
      }
    }
    return const PaySelection(PayMethod.card);
  }

  @override
  bool operator ==(Object other) =>
      other is PaySelection &&
      other.method == method &&
      other.provider == provider;

  @override
  int get hashCode => Object.hash(method, provider);
}

/// The brand badges a method row shows.
List<PayBrand> payBrandsOf(PayMethod m) => switch (m) {
  PayMethod.applePay => const [PayBrand.applePay],
  PayMethod.card => const [PayBrand.mada, PayBrand.visa, PayBrand.master],
  PayMethod.stcPay => const [PayBrand.stcPay],
  PayMethod.bnpl => const [PayBrand.tabby, PayBrand.tamara],
  PayMethod.sadad => const [PayBrand.sadad],
};

/// Mockup `pay_strip`: the badges accepted in a context, before checkout.
List<PayBrand> payStripBrands(PayContext ctx, {required bool ios}) => [
  if (ios) PayBrand.applePay,
  PayBrand.mada,
  PayBrand.visa,
  PayBrand.master,
  PayBrand.stcPay,
  if (payMethodAllowed(ctx, PayMethod.bnpl)) ...[
    PayBrand.tabby,
    PayBrand.tamara,
  ],
  if (payMethodAllowed(ctx, PayMethod.sadad)) PayBrand.sadad,
];
