import 'dart:async';
import 'dart:convert' show utf8;
import 'dart:io';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart' show md5;
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// The app's photo provider: memory (Flutter's ImageCache) + a plain file
/// cache on the phone, with NO database and NO download queue in between.
///
/// Why not cached_network_image's store (flutter_cache_manager): measured on
/// a phone 2026-11-14 16:48 — the optimizer sent every offer photo in 0.45 s,
/// yet none appeared until the 5 s watchdog fetched it again around that
/// store (16:48:58, same 7 photos, same sizes). The store received the bytes
/// and then stalled before handing them to the screen, on every photo — the
/// app-wide "photos load late" (build 27 already noted a "stuck disk-cache
/// queue").
///
/// Here a photo is decoded the moment its bytes arrive; the file is written
/// in the background afterwards. A cached photo is read straight from its
/// file. The folder lives in the OS temp/cache dir (iOS tmp, Android cache):
/// no plugin, and the OS may reclaim it under storage pressure, which is
/// fine for a cache. Capped at [MediaDiskCache.maxFiles].
@immutable
final class HjNetworkImage extends ImageProvider<HjNetworkImage> {
  const HjNetworkImage(this.url);

  final String url;

  @override
  Future<HjNetworkImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<HjNetworkImage>(this);

  @override
  ImageStreamCompleter loadImage(HjNetworkImage key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(
        codec: _load(decode),
        scale: 1.0,
        debugLabel: url,
        informationCollector: () => <DiagnosticsNode>[
          DiagnosticsProperty<String>('URL', url),
        ],
      );

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    final file = await MediaDiskCache.fileFor(url);
    if (file != null) {
      try {
        if (await file.exists()) {
          final bytes = await file.readAsBytes();
          if (bytes.isNotEmpty) {
            return await decode(await ui.ImmutableBuffer.fromUint8List(bytes));
          }
        }
      } catch (_) {
        // Unreadable / undecodable cache file: drop it and download again.
        unawaited(MediaDiskCache.delete(file));
      }
    }
    final bytes = await MediaDiskCache.download(url);
    final codec = await decode(await ui.ImmutableBuffer.fromUint8List(bytes));
    // Only a photo that decoded is kept.
    if (file != null) unawaited(MediaDiskCache.store(file, bytes));
    return codec;
  }

  @override
  bool operator ==(Object other) =>
      other is HjNetworkImage && other.url == url;

  @override
  int get hashCode => url.hashCode;

  @override
  String toString() => 'HjNetworkImage("$url")';
}

/// The file side of [HjNetworkImage].
abstract final class MediaDiskCache {
  /// Above this many files the oldest are removed (checked once a session).
  static const int maxFiles = 2500;
  static const int _trimTo = 2000;

  static final HttpClient _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 10)
    ..idleTimeout = const Duration(seconds: 30)
    ..maxConnectionsPerHost = 8;

  static Future<Directory?>? _dir;

  static Future<Directory?> _directory() => _dir ??= () async {
        try {
          final d = Directory('${Directory.systemTemp.path}/hj_media');
          await d.create(recursive: true);
          unawaited(_trim(d));
          // The store of build 8.0.0 (flutter_cache_manager «hjMedia»): unused now.
          unawaited(() async {
            try {
              final old = Directory('${Directory.systemTemp.path}/hjMedia');
              if (await old.exists()) await old.delete(recursive: true);
            } catch (_) {}
          }());
          return d;
        } catch (_) {
          return null; // no disk cache: memory + network only
        }
      }();

  /// The cache file for [url] (null when the folder is unavailable).
  static Future<File?> fileFor(String url) async {
    final d = await _directory();
    if (d == null) return null;
    return File('${d.path}/${md5.convert(utf8.encode(url))}');
  }

  static Future<Uint8List> download(String url) async {
    final uri = Uri.parse(url);
    final req = await _client.getUrl(uri);
    final res = await req.close().timeout(const Duration(seconds: 25));
    if (res.statusCode != HttpStatus.ok) {
      await res.drain<void>();
      throw NetworkImageLoadException(statusCode: res.statusCode, uri: uri);
    }
    final bytes = await consolidateHttpClientResponseBytes(res);
    if (bytes.isEmpty) throw StateError('empty image: $url');
    return bytes;
  }

  /// Writes atomically (temp file + rename), never throws.
  static Future<void> store(File file, Uint8List bytes) async {
    try {
      final tmp = File('${file.path}.${DateTime.now().microsecondsSinceEpoch}.tmp');
      await tmp.writeAsBytes(bytes, flush: false);
      await tmp.rename(file.path);
    } catch (_) {
      // Best effort: the photo is already on screen.
    }
  }

  static Future<void> delete(File file) async {
    try {
      await file.delete();
    } catch (_) {}
  }

  /// Removes every cached photo file (Settings «مسح البيانات المؤقتة»).
  static Future<void> clear() async {
    try {
      final d = await _directory();
      if (d != null && await d.exists()) await d.delete(recursive: true);
    } catch (_) {
      // ignore
    } finally {
      _dir = null;
    }
  }

  static Future<void> _trim(Directory d) async {
    try {
      final files = <File>[];
      await for (final e in d.list(followLinks: false)) {
        if (e is File) files.add(e);
      }
      if (files.length <= maxFiles) return;
      final stamped = <(File, DateTime)>[];
      for (final f in files) {
        try {
          stamped.add((f, await f.lastModified()));
        } catch (_) {}
      }
      stamped.sort((a, b) => a.$2.compareTo(b.$2)); // oldest first
      for (final s in stamped.take(stamped.length - _trimTo)) {
        await delete(s.$1);
      }
    } catch (_) {
      // Housekeeping only.
    }
  }
}
