import 'package:flutter/widgets.dart';

import '../widgets/app_media.dart' show mediaDecodePx, mediaProvider;

/// MOTION_V49 #10 — the shared-element car open (the Store signature).
///
/// A car card's image and the car sheet's stage image share one [Hero] tag.
/// Tags are scoped per screen (`car-store-…`, `car-online-…`) so the same
/// car on Home, Store and the online grid — all alive at once in the tab
/// shell — never collides, and a car listed twice on one screen gets an
/// occurrence suffix ([carHeroTags]).
String carHeroTag(String scope, String? id, [int occurrence = 0]) {
  final base = 'car-$scope-${id ?? ''}';
  return occurrence == 0 ? base : '$base#$occurrence';
}

/// One unique tag per entry of [ids], in order; repeats get `#1`, `#2`, …
List<String> carHeroTags(String scope, Iterable<String?> ids) {
  final seen = <String?, int>{};
  return [
    for (final id in ids)
      carHeroTag(scope, id, seen.update(id, (n) => n + 1, ifAbsent: () => 0)),
  ];
}

/// A [Hero] for a car image, or the bare [child] when [tag] is null (the
/// embedded iPad detail pane has nothing to fly from).
///
/// The flight shows the card's image both ways: it is already decoded, so
/// the car never blinks while the sheet's larger image loads.
final class CarHero extends StatelessWidget {
  const CarHero({super.key, required this.tag, required this.child});

  final String? tag;
  final Widget child;

  static Widget _shuttle(
    BuildContext flightContext,
    Animation<double> animation,
    HeroFlightDirection direction,
    BuildContext fromHeroContext,
    BuildContext toHeroContext,
  ) {
    final card = direction == HeroFlightDirection.push
        ? fromHeroContext
        : toHeroContext;
    return (card.widget as Hero).child;
  }

  @override
  Widget build(BuildContext context) {
    final t = tag;
    if (t == null) return child;
    return Hero(tag: t, flightShuttleBuilder: _shuttle, child: child);
  }
}

/// Warms the image cache for [url] at the decode width `HomeImage` would
/// pick for [logicalWidth], so a crossfade or a landing hero shows the
/// photo at once instead of fading it in from nothing.
void precacheCarImage(BuildContext context, String? url, double logicalWidth) {
  // The exact provider (and cache key) AppMedia's Image.network uses.
  final provider = mediaProvider(
    url,
    decodePx: mediaDecodePx(context, logicalWidth),
  );
  if (provider == null) return;
  precacheImage(provider, context, onError: (_, _) {});
}
