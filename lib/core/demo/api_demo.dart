import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'demo_file_stub.dart' if (dart.library.io) 'demo_file_io.dart';

/// Web review build fed from a recording instead of the live API:
///   flutter build web --dart-define=DEMO_PLAYBACK=true
/// The recording is served next to the page as `demo/recording.json`.
/// Web review builds only: a phone release build never replays recorded
/// responses, even if built with the define by mistake.
const bool kDemoPlayback =
    bool.fromEnvironment('DEMO_PLAYBACK') && (kIsWeb || !kReleaseMode);

String _key(RequestOptions o) {
  final q = o.queryParameters.entries.toList()
    ..sort((a, b) => a.key.compareTo(b.key));
  final qs = q.map((e) => '${e.key}=${e.value}').join('&');
  return '${o.method.toUpperCase()} ${o.path}?$qs';
}

/// DEBUG ONLY: keeps the last response of every request so a design review
/// can replay real screens on other device sizes. Release builds never add
/// it (see injector), and the file stays in the simulator's temp folder.
final class ApiRecorder extends Interceptor {
  ApiRecorder(this._userOf);

  final Map<String, dynamic>? Function() _userOf;
  final Map<String, dynamic> _data = {};
  Timer? _flush;

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (kDebugMode && response.statusCode == 200 && response.data != null) {
      final o = response.requestOptions;
      _data[_key(o)] = response.data;
      // Path-only fallback (first seen wins) for requests whose query
      // differs on replay.
      _data.putIfAbsent('${o.method.toUpperCase()} ${o.path}', () => response.data);
      _flush?.cancel();
      _flush = Timer(const Duration(seconds: 2), () {
        try {
          writeRecording(jsonEncode({'__user': _userOf(), 'responses': _data}));
        } catch (_) {}
      });
    }
    handler.next(response);
  }
}

/// Replays a recording: every request resolves from it, unknown ones get
/// an empty 200 so screens show their empty states instead of hanging.
final class DemoPlayback extends Interceptor {
  DemoPlayback(this._responses);

  final Map<String, dynamic> _responses;

  static Future<Map<String, dynamic>?> load() async {
    try {
      final res = await Dio().get<String>('demo/recording.json');
      return jsonDecode(res.data ?? '{}') as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final exact = _responses[_key(options)];
    final loose = _responses['${options.method.toUpperCase()} ${options.path}'];
    handler.resolve(
      Response(
        requestOptions: options,
        statusCode: 200,
        data: exact ?? loose ?? <String, dynamic>{},
      ),
    );
  }
}
