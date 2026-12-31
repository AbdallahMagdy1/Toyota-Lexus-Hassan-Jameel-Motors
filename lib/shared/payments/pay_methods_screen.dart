import 'package:flutter/material.dart';
import '../layout/wide_split.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/routes.dart';
import '../../core/utils/responsive.dart';
import '../../features/home/presentation/widgets/home_bits.dart'
    show softCardDecoration;
import '../../l10n/app_localizations.dart';
import '../widgets/back_header.dart';
import 'pay_models.dart';
import 'pay_widgets.dart';
import '../../core/design/tokens.dart';

/// «طرق الدفع» — "how can I pay, and for what?" (mockup PayMethods). Opened
/// from every accepted-methods strip; shows each method and where it works
/// (parts / services / car deposit / car balance), plus a finance CTA.
final class PayMethodsScreen extends StatelessWidget {
  const PayMethodsScreen({super.key, this.ios, this.modal = false});

  /// Route path (registered in app_router).
  static const path = '/pay-methods';

  final bool? ios;

  /// Opened over a modal sheet (root navigator): a close button instead of
  /// the shell's back history.
  final bool modal;

  static void open(BuildContext context) => context.push(path);

  /// From inside a modal sheet (car sheet, job card): the shell route would
  /// open BEHIND the sheet, so push over it on the root navigator.
  static Future<void> openOverSheet(BuildContext context) =>
      Navigator.of(context, rootNavigator: true).push<void>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (c) => Material(
            color: Theme.of(c).scaffoldBackgroundColor,
            child: const PayMethodsScreen(modal: true),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final apple = ios ?? payIsApple;
    final rows = payRowsFor(ios: apple);
    final muted = scheme.onSurfaceVariant;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final cap = TextStyle(
      fontSize: context.rf(12.5),
      color: muted,
      height: 1.5,
    );

    String how(PayMethod m) => switch (m) {
      PayMethod.applePay => t.pmHowApplePay,
      PayMethod.card => t.pmHowCard,
      PayMethod.stcPay => t.pmStcPaySub,
      PayMethod.bnpl => t.pmHowBnpl,
      PayMethod.sadad => t.pmSadadSub,
    };

    Widget cell(bool ok) => Semantics(
      label: ok ? t.pmAvailable : t.pmNotAvailable,
      excludeSemantics: true,
      child: Center(
        child: ok
            ? Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  // Dark mode (design review #4): the brand tint on a dark
                  // card fell under 3:1 — a solid ink disc with a cut-out
                  // check reads at well over 3:1 against the card.
                  color: dark
                      ? scheme.onSurface
                      : scheme.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_rounded,
                  size: 15,
                  color: dark ? scheme.surface : scheme.primary,
                ),
              )
            : Text(
                '—',
                style: TextStyle(
                  color: muted,
                  fontWeight: FontWeight.w700,
                  fontSize: context.rf(TypeScale.body),
                ),
              ),
      ),
    );

    const ctxs = PayContext.values;
    final heads = [t.pmColParts, t.pmColService, t.pmColDeposit, t.pmColCar];

    return Column(
      children: [
        SafeArea(
          bottom: false,
          child: modal
              ? BackHeader(
                  title: t.pmScreenTitle,
                  showBack: false,
                  trailing: IconButton(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                )
              : BackHeader(title: t.pmScreenTitle),
        ),
        Expanded(
          // Wide windows: the methods at the start, where each one applies
          // beside them (two panes); narrower, one readable column.
          child: WideSplit(
                padding: EdgeInsets.fromLTRB(
                  context.rs(16),
                  context.rs(8),
                  context.rs(16),
                  context.rs(140),
                ),
                start: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      t.pmScreenIntro,
                      style: TextStyle(
                        fontSize: context.rf(14.5),
                        color: muted,
                        height: 1.6,
                      ),
                    ),
                  ),
                  SizedBox(height: context.rs(14)),
                  Container(
                    decoration: softCardDecoration(context, radius: 20),
                    child: Column(
                      children: [
                        for (var i = 0; i < rows.length; i++) ...[
                          if (i > 0)
                            Divider(
                              height: 1,
                              indent: 16,
                              endIndent: 16,
                              color: scheme.outline,
                            ),
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 64),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          payMethodName(t, rows[i]),
                                          // Board PayMethods: 13pt bold.
                                          style: TextStyle(
                                            fontSize: context.rf(TypeScale.label),
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(how(rows[i]), style: cap),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  PayLogos(payBrandsOf(rows[i])),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                end: [
                  // Under the methods card in the single column.
                  SizedBox(height: context.rs(18)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Semantics(
                      container: true,
                      header: true,
                      child: Text(
                        t.pmWhereTitle,
                        style: TextStyle(
                          fontSize: context.rf(18),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: context.rs(10)),
                  Container(
                    padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
                    decoration: softCardDecoration(context, radius: 20),
                    child: Table(
                      columnWidths: const {0: FlexColumnWidth(1.6)},
                      defaultColumnWidth: const FlexColumnWidth(),
                      defaultVerticalAlignment:
                          TableCellVerticalAlignment.middle,
                      children: [
                        TableRow(
                          children: [
                            const SizedBox.shrink(),
                            for (final h in heads)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                  vertical: 6,
                                ),
                                child: Text(
                                  h,
                                  textAlign: TextAlign.center,
                                  style: cap.copyWith(height: 1.3),
                                ),
                              ),
                          ],
                        ),
                        for (final m in rows)
                          TableRow(
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                child: Text(
                                  payMethodName(t, m),
                                  // PayMethods board: 13pt regular labels.
                                  style: TextStyle(
                                    fontSize: context.rf(TypeScale.label),
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ),
                              for (final c in ctxs)
                                cell(payMethodAllowed(c, m)),
                            ],
                          ),
                      ],
                    ),
                  ),
                  SizedBox(height: context.rs(12)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(t.pmScreenNote, style: cap),
                  ),
                  SizedBox(height: context.rs(14)),
                  // Over a sheet the car page carries its own finance CTA.
                  if (!modal)
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                      ),
                      onPressed: () => context.push(Routes.finance),
                      child: Text(
                        t.pmFinanceCta,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.bodyLarge),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
          ),
        ),
      ],
    );
  }
}
