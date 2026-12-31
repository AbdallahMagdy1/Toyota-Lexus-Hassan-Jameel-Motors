import '../../../../core/theme/app_palette.dart' show MediaInk;
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/app_states.dart';
import '../../../../core/design/tokens.dart';

/// State_Loading: the registered home's skeleton, shaped like the page it
/// replaces — the dark car stage (name, plate, car), the white sheet with
/// the live card, four quick actions, a section title and two offer cards.
final class HomeLoadingSkeleton extends StatelessWidget {
  const HomeLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final top = MediaQuery.paddingOf(context).top;
    final onDark = MediaInk.onMedia.withValues(alpha: 0.14);
    final offerWidth = math.min(MediaQuery.sizeOf(context).width * 0.74, 320.0);
    final offerHeight = (offerWidth - 32) * 9 / 16 + 62;
    Widget darkBox(double w, double h, double r) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: onDark,
        borderRadius: BorderRadius.circular(r),
      ),
    );
    Widget card({required double height, Widget? child}) => Container(
      height: height,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: Corners.card,
      ),
      child: child,
    );
    // An offer card: picture, title and a short line.
    const offer = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: SkeletonBox(radius: 14)),
        SizedBox(height: 12),
        SkeletonLine(widthFactor: 0.8, height: 10),
        SizedBox(height: 8),
        SkeletonLine(widthFactor: 0.5, height: 10),
      ],
    );
    return Semantics(
      label: t.homeLoading,
      liveRegion: true,
      child: ExcludeSemantics(
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Stack(
            children: [
              // The dark stage behind the top of the sheet.
              Container(
                height: top + 350,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [MediaInk.stage, MediaInk.panelHigh],
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    // Under the transparent header (board: 72 below
                    // the status bar).
                    padding: EdgeInsetsDirectional.fromSTEB(
                      20,
                      top + 72,
                      20,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        darkBox(150, 24, 8),
                        const SizedBox(height: 10),
                        darkBox(110, 10, 5),
                        const SizedBox(height: 28),
                        Center(child: darkBox(300, 150, 22)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    decoration: BoxDecoration(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(28),
                      ),
                    ),
                    child: Shimmer(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // State_Loading: the work-order card — live pill
                          // and order no., the car line, the stage title, the
                          // five-segment bar, then the ready time and link.
                          card(
                            height: 150,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    SkeletonBox(width: 70, height: 12, radius: 6),
                                    Spacer(),
                                    SkeletonBox(width: 90, height: 12, radius: 6),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                const SkeletonBox(width: 120, height: 10, radius: 5),
                                const SizedBox(height: 10),
                                const SkeletonBox(width: 190, height: 22, radius: 8),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    for (var i = 0; i < 5; i++) ...[
                                      if (i > 0) const SizedBox(width: 4),
                                      const Expanded(
                                        child: SkeletonBox(height: 6, radius: 3),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 14),
                                const Row(
                                  children: [
                                    SkeletonBox(width: 140, height: 12, radius: 6),
                                    Spacer(),
                                    SkeletonBox(width: 60, height: 12, radius: 6),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              for (var i = 0; i < 4; i++) ...[
                                if (i > 0) const SizedBox(width: 8),
                                Expanded(
                                  child: card(
                                    height: 84,
                                    child: const Column(
                                      children: [
                                        SkeletonBox(
                                          width: 26,
                                          height: 26,
                                          radius: 8,
                                        ),
                                        SizedBox(height: 12),
                                        SkeletonLine(
                                          widthFactor: 0.8,
                                          height: 10,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 16),
                          // «عروض لسيارتك» + «كل العروض», then the offer
                          // rail peeking past the edge.
                          const Row(
                            children: [
                              SkeletonBox(width: 106, height: 14, radius: 7),
                              Spacer(),
                              SkeletonBox(width: 70, height: 12, radius: 6),
                            ],
                          ),
                          const SizedBox(height: 18),
                          // The offer banner cards: ~3/4 of the phone, a
                          // 16:9 picture over two lines.
                          SizedBox(
                            height: offerHeight,
                            child: OverflowBox(
                              alignment: AlignmentDirectional.centerStart,
                              maxWidth: double.infinity,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: offerWidth,
                                    child: card(
                                      height: offerHeight,
                                      child: offer,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  SizedBox(
                                    width: offerWidth,
                                    child: card(
                                      height: offerHeight,
                                      child: offer,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
