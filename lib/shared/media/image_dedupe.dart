import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../core/utils/media_url.dart';

export '../../core/utils/media_url.dart' show distinctMediaUrls, mediaIdentity;
import '../widgets/app_media.dart' show mediaProvider;

/// The 9×8 grayscale grid of an RGBA buffer [w]×[h] (box average per
/// cell), the input of [dHash]. Transparent pixels count as white.
List<double> grayGrid9x8(Uint8List rgba, int w, int h) {
  final out = List<double>.filled(72, 255);
  if (w <= 0 || h <= 0 || rgba.length < w * h * 4) return out;
  for (var gy = 0; gy < 8; gy++) {
    final y0 = gy * h ~/ 8;
    final y1 = ((gy + 1) * h ~/ 8).clamp(y0 + 1, h);
    for (var gx = 0; gx < 9; gx++) {
      final x0 = gx * w ~/ 9;
      final x1 = ((gx + 1) * w ~/ 9).clamp(x0 + 1, w);
      var sum = 0.0;
      var n = 0;
      for (var y = y0; y < y1; y++) {
        for (var x = x0; x < x1; x++) {
          final i = (y * w + x) * 4;
          final a = rgba[i + 3] / 255;
          final g = 0.299 * rgba[i] + 0.587 * rgba[i + 1] + 0.114 * rgba[i + 2];
          sum += g * a + 255 * (1 - a);
          n++;
        }
      }
      out[gy * 9 + gx] = n == 0 ? 255 : sum / n;
    }
  }
  return out;
}

/// The 64-bit difference hash of a 9×8 grid: bit set where a cell is
/// brighter than its right neighbour. The same picture at another size or
/// compression lands within a few bits.
int dHash(List<double> grid9x8) {
  var h = 0;
  for (var y = 0; y < 8; y++) {
    for (var x = 0; x < 8; x++) {
      h = (h << 1) | (grid9x8[y * 9 + x] > grid9x8[y * 9 + x + 1] ? 1 : 0);
    }
  }
  return h;
}

/// Bits that differ between two hashes.
int hammingDistance(int a, int b) {
  var v = a ^ b;
  var n = 0;
  while (v != 0) {
    v &= v - 1;
    n++;
  }
  return n;
}

/// Hashes at or under this distance are the same picture.
const int kNearDuplicateBits = 6;

/// [items] without a second one whose picture ([hashes], by index; null =
/// unknown, always kept) is within [kNearDuplicateBits] of a kept one.
List<T> dropNearDuplicates<T>(List<T> items, List<int?> hashes) {
  final kept = <int>[];
  final out = <T>[];
  for (var i = 0; i < items.length; i++) {
    final h = i < hashes.length ? hashes[i] : null;
    if (h != null &&
        kept.any((k) => hammingDistance(k, h) <= kNearDuplicateBits)) {
      continue;
    }
    if (h != null) kept.add(h);
    out.add(items[i]);
  }
  return out;
}

/// Picture hashes per media identity, decoded small through the app's
/// media path ([mediaProvider]: optimizer + memory/disk cache) — once per
/// URL per run. A failed or blank image hashes to null (never dropped).
abstract final class ImageHashCache {
  static final Map<String, Future<int?>> _cache = {};

  /// Tests: the hash for a URL without decoding.
  @visibleForTesting
  static Future<int?> Function(String url)? hasherOverride;

  @visibleForTesting
  static void clear() => _cache.clear();

  /// Off in the test host by default (no network decodes there); the
  /// content check then keeps every URL-distinct item at once.
  @visibleForTesting
  static bool enabled = true;

  static Future<int?> hashOf(String url) {
    final id = mediaIdentity(url);
    if (id.isEmpty) return Future.value();
    return _cache.putIfAbsent(id, () {
      final o = hasherOverride;
      final f = o != null ? o(url) : _decodeHash(url);
      return f.catchError((Object _) => null);
    });
  }

  static Future<int?> _decodeHash(String url) async {
    final provider = mediaProvider(url, decodePx: 64);
    if (provider == null) return null;
    final completer = Completer<ui.Image?>();
    final stream = provider.resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        if (!completer.isCompleted) completer.complete(info.image.clone());
        stream.removeListener(listener);
      },
      onError: (Object _, StackTrace? _) {
        if (!completer.isCompleted) completer.complete(null);
        stream.removeListener(listener);
      },
    );
    stream.addListener(listener);
    final image = await completer.future.timeout(
      const Duration(seconds: 12),
      onTimeout: () {
        stream.removeListener(listener);
        return null;
      },
    );
    if (image == null) return null;
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data == null) return null;
      return dHash(
        grayGrid9x8(data.buffer.asUint8List(), image.width, image.height),
      );
    } finally {
      image.dispose();
    }
  }
}

/// Builds [builder] with [items] whose pictures ([urlOf]) are distinct: by
/// URL at once ([mediaIdentity]), by content once the small decodes land
/// ([ImageHashCache], near-duplicates dropped). While hashes are pending
/// only the first item is shown, so two identical slides never flash.
final class DistinctMediaBuilder<T> extends StatefulWidget {
  const DistinctMediaBuilder({
    super.key,
    required this.items,
    required this.urlOf,
    required this.builder,
  });

  final List<T> items;
  final String? Function(T item) urlOf;
  final Widget Function(BuildContext context, List<T> items) builder;

  @override
  State<DistinctMediaBuilder<T>> createState() =>
      _DistinctMediaBuilderState<T>();
}

final class _DistinctMediaBuilderState<T>
    extends State<DistinctMediaBuilder<T>> {
  List<T>? _resolved;
  late List<T> _byUrl;
  int _run = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(DistinctMediaBuilder<T> old) {
    super.didUpdateWidget(old);
    if (!listEquals(old.items, widget.items)) _start();
  }

  void _start() {
    final run = ++_run;
    final seen = <String>{};
    _byUrl = [
      for (final it in widget.items)
        if (_keep(seen, mediaIdentity(widget.urlOf(it)))) it,
    ];
    _resolved = _byUrl.length < 2 || !ImageHashCache.enabled ? _byUrl : null;
    if (_resolved != null) return;
    final items = _byUrl;
    unawaited(
      Future.wait([
        for (final it in items)
          ImageHashCache.hashOf((widget.urlOf(it) ?? '').trim()),
      ]).then((hashes) {
        if (!mounted || run != _run) return;
        setState(() => _resolved = dropNearDuplicates(items, hashes));
      }),
    );
  }

  /// Items without a picture are always kept (never merged together).
  static bool _keep(Set<String> seen, String id) => id.isEmpty || seen.add(id);

  @override
  Widget build(BuildContext context) => widget.builder(
    context,
    _resolved ?? (_byUrl.isEmpty ? _byUrl : [_byUrl.first]),
  );
}
