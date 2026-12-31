import 'dart:math' as math;
import '../../../../core/theme/app_palette.dart' show MediaInk;
import 'package:flutter/material.dart';
import 'package:hj_mobile/shared/layout/text_lines.dart' show TextLines, WordSafeText;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/bloc/auth_bloc.dart';
import '../../../../shared/widgets/hj_car_icon.dart';
import '../../../../shared/widgets/sedan_illustration.dart';
import '../../../../core/design/tokens.dart';
import '../../../../shared/icons/hj_icons.dart';

/// State_NoCar: the dark stage without a car — «أهلًا {name}», «لم تُضف
/// سيارة بعد» and the brand's car as a shadow — under the transparent header;
/// its bottom edge is the rounded top of the page sheet.
final class NoCarHero extends StatelessWidget {
  const NoCarHero({super.key, required this.lang});

  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final user = context.select((AuthBloc b) => b.state.user);
    final first = (user?.displayName(lang) ?? '').split(' ').first;
    final top = MediaQuery.paddingOf(context).top;
    final bg = Theme.of(context).scaffoldBackgroundColor;
    // Board: the sheet's rounded top starts 242 below the status bar and
    // the add-car card 16 under it — the stage paints past this box's end
    // (behind the sheet corners) so the card can follow at its spot.
    // Large text: the greeting lines grow; the car, the sheet and the box
    // move down by that growth so the badge never covers «لم تُضف سيارة».
    final sc = MediaQuery.textScalerOf(context);
    final grow = math.max(
      0.0,
      (sc.scale(24) - 24) * 1.35 + (sc.scale(TypeScale.label) - TypeScale.label) * 1.5,
    );
    return SizedBox(
      height: top + 246 + grow,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: top + 270 + grow,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [MediaInk.stage, MediaInk.panelHigh],
                ),
              ),
            ),
          ),
          PositionedDirectional(
            top: top + 128 + grow,
            start: 0,
            end: 0,
            // Capped so a wide window's car (or brand badge) never grows up
            // into the greeting lines.
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: const FractionallySizedBox(
                  widthFactor: 0.8,
                  // The brand's car (its real model photo), never the toy
                  // sedan.
                  child: SedanIllustration(tone: MediaInk.scrim),
                ),
              ),
            ),
          ),
          PositionedDirectional(
            top: top + 68,
            start: 20,
            end: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    first.isEmpty ? t.homeHello : t.homeHelloName(first),
                    style: const TextStyle(
                      color: MediaInk.onMedia,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  t.homeNoCarYet,
                  style: TextStyle(
                    color: MediaInk.onMedia.withValues(alpha: 0.75),
                    fontSize: TypeScale.label,
                  ),
                ),
              ],
            ),
          ),
          // The page sheet's rounded top over the stage.
          Positioned(
            left: 0,
            right: 0,
            top: top + 242 + grow,
            height: 28,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: bg,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// State_NoCar: four quick actions under the add-car card — cars, offers,
/// parts, book a service.
final class NoCarQuickActions extends StatelessWidget {
  const NoCarQuickActions({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    Widget tile(Object icon, String label, VoidCallback onTap) => Expanded(
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: scheme.surface,
          borderRadius: Corners.media,
          child: InkWell(
            borderRadius: Corners.media,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 84),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 12,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    iconGlyph(icon, size: 24, color: scheme.primary),
                    const SizedBox(height: 10),
                    // Wraps at spaces only («احجز صيان/ة» at 2× on 320).
                    WordSafeText(
                      label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: TypeScale.label,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final tiles = [
      tile(
        HjGlyph.store,
        t.homeNoCarCars,
        () => context.push(Routes.onlineStore),
      ),
      tile(HjGlyph.offer, t.offersTitle, () => context.push(Routes.offers)),
      tile(HjGlyph.tool, t.homeNoCarParts, () => context.push(Routes.parts)),
      tile(
        HjGlyph.calendar,
        t.wdBookService,
        () => context.push(Routes.maintenance),
      ),
    ];
    Widget row(List<Widget> items) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, w) in items.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          w,
        ],
      ],
    );
    // Large text: two rows of two, so each label has room at its size
    // (four in a row shrank «السيارات» to 57%).
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: context.largeText
          ? Column(
              children: [
                row(tiles.sublist(0, 2)),
                const SizedBox(height: 8),
                row(tiles.sublist(2)),
              ],
            )
          : row(tiles),
    );
  }
}
