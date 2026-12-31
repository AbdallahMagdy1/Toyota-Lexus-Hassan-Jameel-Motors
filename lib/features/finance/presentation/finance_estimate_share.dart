import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/price_text.dart' show priceLabel;
import '../domain/finance_math.dart';

/// «شارك التقدير»: the calculator's estimate as plain text for the share
/// sheet (car buying is a family decision). Every figure comes from the
/// same [FinanceEstimate] the sheet shows, and the text always says it is
/// an estimate the bank confirms.
String financeEstimateShareText(
  AppLocalizations t, {
  required String carName,
  required double price,
  required String bankName,
  required FinanceEstimate est,
}) {
  final lines = <String>[
    if (carName.trim().isNotEmpty)
      price > 0 ? '$carName · ${priceLabel(price)}' : carName,
    '${t.fhCalcMonthly}: ${priceLabel(est.monthly)}',
    '${t.fhCalcDown}: ${priceLabel(est.firstPay)}',
    if (est.lastPay > 0) '${t.fhCalcLast}: ${priceLabel(est.lastPay)}',
    '${t.fhCalcPeriod}: ${est.period}',
    if (bankName.trim().isNotEmpty) '${t.fhCalcBank}: $bankName',
    t.fhCalcNote,
  ];
  return lines.join('\n');
}
