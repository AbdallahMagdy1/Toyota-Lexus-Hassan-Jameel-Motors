import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design/tokens.dart';
import '../../../core/telemetry/analytics_consent.dart';
import '../../../core/ui/prompt_gate.dart';
import '../../../core/utils/motion.dart' as m;
import '../../../l10n/app_localizations.dart';

/// Hosts the one-time analytics consent card over every route (installed
/// in the MaterialApp builder, under the app lock). The card appears after
/// the first successful sign-in or on the 3rd launch — whichever first —
/// and goes away for good once answered ([AnalyticsConsentState.showCard]).
final class AnalyticsConsentHost extends StatelessWidget {
  const AnalyticsConsentHost({
    super.key,
    required this.consent,
    required this.child,
  });

  final AnalyticsConsentCubit consent;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(child: child),
        BlocSelector<AnalyticsConsentCubit, AnalyticsConsentState, bool>(
          bloc: consent,
          selector: (s) => s.showCard,
          builder: (context, due) => ValueListenableBuilder<bool>(
            // One prompt at a time: hidden while the notifications primer
            // sheet is open (it sat over the sheet's «ليس الآن»).
            valueListenable: PromptGate.sheetOpen,
            builder: (context, sheetOpen, _) => _card(context, due && !sheetOpen),
          ),
        ),
      ],
    );
  }

  Widget _card(BuildContext context, bool show) => Align(
            alignment: Alignment.bottomCenter,
            child: AnimatedSwitcher(
              duration: context.motion(Motion.base),
              switchInCurve: Motion.standard,
              transitionBuilder: (child, a) => FadeTransition(
                opacity: a,
                child: SlideTransition(
                  position: Tween(
                    begin: const Offset(0, 0.2),
                    end: Offset.zero,
                  ).animate(a),
                  child: child,
                ),
              ),
              child: show
                  ? AnalyticsConsentCard(
                      key: const ValueKey('analytics-consent'),
                      onChoice: consent.choose,
                    )
                  : const SizedBox.shrink(),
            ),
          );
}

/// «ساعدنا نطوّر التطبيق» — anonymous usage data, opt-in (PDPL), with
/// «موافق» / «لا، شكرًا». Both answers close it for good; Settings ›
/// Privacy › «مشاركة بيانات الاستخدام» changes it later.
final class AnalyticsConsentCard extends StatelessWidget {
  const AnalyticsConsentCard({super.key, required this.onChoice});

  final ValueChanged<bool> onChoice;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final content = Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      t.consentTitle,
                      style: TextStyle(
                        fontSize: TypeScale.title,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.s),
                  Text(
                    t.consentBody,
                    style: TextStyle(
                      fontSize: TypeScale.body,
                      height: 1.45,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: Space.l),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: Space.s,
                    runSpacing: Space.s,
                    children: [
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(
                            TapTarget.min,
                            ControlHeights.buttonSmall,
                          ),
                        ),
                        onPressed: () => onChoice(false),
                        child: Text(t.consentDecline),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(
                            TapTarget.min * 2,
                            ControlHeights.buttonSmall,
                          ),
                        ),
                        onPressed: () => onChoice(true),
                        child: Text(t.consentAccept),
                      ),
                    ],
                  ),
                ],
              );
    // Phones: a panel flush with the bottom edge (top corners rounded), so
    // no strip of the page shows half under the card.
    if (MediaQuery.sizeOf(context).width < 600) {
      return Semantics(
        container: true,
        liveRegion: true,
        explicitChildNodes: true,
        child: Material(
          color: scheme.surfaceContainerHigh,
          elevation: 6,
          shadowColor: scheme.shadow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Corners.card.topLeft),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              Space.xl,
              Space.xl,
              Space.xl,
              Space.m + MediaQuery.paddingOf(context).bottom,
            ),
            child: content,
          ),
        ),
      );
    }
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.all(Space.page),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: ReadableWidth.column),
        child: Semantics(
          container: true,
          liveRegion: true,
          explicitChildNodes: true,
          child: Material(
            color: scheme.surfaceContainerHigh,
            elevation: 6,
            shadowColor: scheme.shadow,
            shape: const RoundedRectangleBorder(borderRadius: Corners.card),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.xl,
                Space.xl,
                Space.xl,
                Space.m,
              ),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}
