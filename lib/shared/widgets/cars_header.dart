import 'segment_style.dart';
import '../layout/text_lines.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/routes.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../layout/fold_layout.dart';
import '../layout/fold_posture.dart' show BookPanes;
import 'back_header.dart';
import '../../core/design/tokens.dart';

/// Mockup "Cars" header shared by the online store and the models list:
/// back chevron, big "Cars" title + count line, and the segment that flips
/// between "Buy online" and "All models" (each side is its own route).
final class CarsHeader extends StatelessWidget {
  const CarsHeader(
      {super.key,
      required this.online,
      this.subtitle,
      this.count,
      this.otherCount,
      this.showFavorites = true,
      this.largeSubtitle,
      this.showSegment = true});

  /// iPad (large header) only: a muted line under the title
  /// (iPad_StoreOnlineEmpty «اشترِ أونلاين · 12 سيارة»).
  final String? largeSubtitle;

  /// False drops the online | all-models segment (iPad_StoreOnlineEmpty).
  final bool showSegment;

  /// The favourites heart in the app bar (StoreOnline / StoreModels). The
  /// empty, error and loading boards leave that slot empty.
  final bool showFavorites;

  /// True on the online-store side.
  final bool online;

  /// Kept for call-site compatibility (the mockup no longer shows a
  /// subtitle under the title).
  final String? subtitle;

  /// Number of cars on the current side — shown in its segment as
  /// "label · n" (mockup) when known.
  final int? count;

  /// The other segment's count when the page knows it (StoreModels shows
  /// «اشترِ أونلاين · 12» beside «كل الموديلات · 34»).
  final int? otherCount;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;

    // iPad_StoreOnline / iPad_StoreOnlineEmpty (beside the sidebar): the
    // page title at the start in the large type, no favourites heart (the
    // list pane's cards carry it).
    final large = MediaQuery.sizeOf(context).width >= 1000 &&
        appLayoutOf(context).hasSideNav;
    // Board Duo_Half_Book_Store: the online store in a book pane is titled
    // «السيارات أونلاين» with its count — no back bar, no segment.
    if (online && BookPanes.inPane(context)) {
      return Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
            context.rs(16), context.rs(14), context.rs(16), context.rs(12)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                t.navOnlineCars,
                style: TextStyle(
                    fontSize: context.rf(TypeScale.display),
                    height: 1.25,
                    fontWeight: FontWeight.w800),
              ),
            ),
            if (count != null)
              Text(
                t.storeOnlineCount(count!),
                style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    color: scheme.onSurfaceVariant),
              ),
          ],
        ),
      );
    }
    // Mockup: centred "Cars" app bar (back + favourites), then the online |
    // all-models segment.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (large)
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
                context.rs(8), context.rs(18), context.rs(16), context.rs(4)),
            child: Row(children: [
              Padding(
                padding: const EdgeInsets.all(2),
                child: BackDisc(onTap: () => appBack(context)),
              ),
              SizedBox(width: context.rs(10)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        t.storeSvcCars,
                        maxLines: context.lines(1),
                        overflow: context.clip,
                        style: TextStyle(
                            fontSize: context.rf(TypeScale.display),
                            height: 1.2,
                            fontWeight: FontWeight.w800),
                      ),
                    ),
                    if ((largeSubtitle ?? '').isNotEmpty)
                      Text(
                        largeSubtitle!,
                        style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            color: scheme.onSurfaceVariant),
                      ),
                  ],
                ),
              ),
              // Favourites stay reachable beside the sidebar too (the
              // board drops the heart; this is the screen's only entry).
              if (showFavorites)
                IconButton(
                  tooltip: t.favTitle,
                  onPressed: () => context.push(Routes.favorites),
                  icon: const Icon(Icons.favorite_border_rounded),
                ),
            ]),
          )
        else
        BackHeader(
          title: t.storeSvcCars,
          trailing: !showFavorites ? null : IconButton(
            tooltip: t.favTitle,
            onPressed: () => context.push(Routes.favorites),
            icon: const Icon(Icons.favorite_border_rounded),
            style: IconButton.styleFrom(
                backgroundColor: scheme.surface,
                minimumSize: const Size(44, 44)),
          ),
        ),
        // iPad_StoreOnlineEmpty: the panes start ~20 pt under the title.
        if (!showSegment) SizedBox(height: context.rs(16)),
        if (showSegment)
        Padding(
          padding: EdgeInsets.fromLTRB(
              context.rs(16), context.rs(4), context.rs(16), context.rs(12)),
          // The shared segmented control (raised thumb + check + bold,
          // `selected`); stacks when a label would wrap in its half.
          // Boards StoreOnline / StoreModels: «أونلاين · 5» (the online
          // count on either page) and a bare «كل الموديلات».
          child: SegmentTrack(
            key: const ValueKey('cars-segment'),
            labels: [
              (online ? count : otherCount) != null
                  ? t.iaSegOnlineCount(online ? count! : otherCount!)
                  : t.iaSegOnline,
              t.modelsAll,
            ],
            selected: online ? 0 : 1,
            radius: Corners.pill,
            optionRadius: Corners.pill,
            fontSize: context.rf(TypeScale.small),
            hPadding: 8,
            onSelected: (i) => context.pushReplacement(
              i == 0 ? Routes.onlineStore : Routes.models,
            ),
          ),
        ),
      ],
    );
  }
}
