import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../network/api_client.dart';
import 'default_config.dart';
import 'remote_config.dart';

/// The saved copy of the last good config (and its ETag).
final class CachedRemoteConfig {
  const CachedRemoteConfig(this.config, this.etag, this.savedAt);

  final RemoteConfig config;
  final String? etag;
  final DateTime savedAt;
}

enum RemoteFetchStatus {
  /// 200 with a valid body: [RemoteFetchResult.config] is the new config.
  updated,

  /// 304: the saved copy is current.
  notModified,

  /// 404 (not deployed yet), 5xx, 503 (switched off), offline, timeout or
  /// an unusable body: keep what is shown, silently.
  unavailable,
}

final class RemoteFetchResult {
  const RemoteFetchResult(this.status, [this.config]);

  final RemoteFetchStatus status;
  final RemoteConfig? config;
}

/// `GET /api/app/config` (docs/REMOTE_CONFIG_SPEC.md §2) through the app's
/// one Dio client, with an ETag and a saved copy in SharedPreferences.
final class RemoteConfigRepository {
  RemoteConfigRepository(
    this._api,
    this._prefs, {
    required this.brand,
    required this.platform,
  });

  static const path = '/api/app/config';

  final ApiClient _api;
  final SharedPreferences _prefs;
  final String brand;

  /// 'ios' | 'android'.
  final String platform;

  String get _key => 'hj_rc:$brand';

  /// The bundled defaults for this brand (never null).
  RemoteConfig bundled() =>
      RemoteConfigParser.parse(
        kDefaultRemoteConfig[brand] ?? kDefaultRemoteConfig['toyota'],
        platform: platform,
      ).config ??
      RemoteConfig.empty;

  /// The last good copy, synchronously (safe before the first frame).
  CachedRemoteConfig? cached() {
    final raw = _prefs.getString(_key);
    if (raw == null) return null;
    try {
      final env = jsonDecode(raw) as Map<String, dynamic>;
      final cfg = RemoteConfigParser.parseBody(
        env['body'] as String,
        platform: platform,
      ).config;
      if (cfg == null) return null;
      return CachedRemoteConfig(
        cfg,
        env['etag'] as String?,
        DateTime.tryParse('${env['at']}') ?? DateTime(2000),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> clearCache() => _prefs.remove(_key);

  /// One request. [previewToken]: a staff device (no ETag, never saved over
  /// the normal copy).
  Future<RemoteFetchResult> fetch({
    required String appVersion,
    required String lang,
    String? previewToken,
  }) async {
    final preview = previewToken != null && previewToken.isNotEmpty;
    final etag = preview ? null : cached()?.etag;
    try {
      final res = await _api.get<String>(
        path,
        query: {
          'brand': brand,
          'platform': platform,
          'appVersion': appVersion,
          'lang': lang,
          if (preview) 'preview': previewToken,
        },
        options: Options(
          responseType: ResponseType.plain,
          headers: {'If-None-Match': ?etag},
          extra: const {'fresh': true, 'swr-bypass': true},
        ),
      );
      final code = res.statusCode ?? 0;
      if (code == 304 && etag != null) {
        return const RemoteFetchResult(RemoteFetchStatus.notModified);
      }
      final body = res.data;
      if (code != 200 || body == null) {
        return const RemoteFetchResult(RemoteFetchStatus.unavailable);
      }
      final cfg = RemoteConfigParser.parseBody(body, platform: platform).config;
      if (cfg == null) {
        return const RemoteFetchResult(RemoteFetchStatus.unavailable);
      }
      if (!preview && !cfg.preview) {
        await _prefs.setString(
          _key,
          jsonEncode({
            'etag': res.headers.value('etag'),
            'at': DateTime.now().toIso8601String(),
            'body': body,
          }),
        );
      }
      return RemoteFetchResult(RemoteFetchStatus.updated, cfg);
    } catch (_) {
      return const RemoteFetchResult(RemoteFetchStatus.unavailable);
    }
  }
}
