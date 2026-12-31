import 'package:dio/dio.dart';

import '../constants/api_paths.dart';

/// Thin Dio wrapper — one client for the whole app, injected via get_it.
final class ApiClient {
  ApiClient([Dio? dio])
      : dio = dio ??
            Dio(BaseOptions(
              baseUrl: ApiPaths.baseUrl,
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 20),
              headers: {'Content-Type': 'application/json'},
              // The API answers 401 for bad credentials — treat it as data,
              // not an exception, so blocs can map it to a friendly message.
              validateStatus: (s) => s != null && s < 500,
            ));

  final Dio dio;

  Future<Response<T>> get<T>(String path,
          {Map<String, dynamic>? query, Options? options}) =>
      dio.get<T>(path, queryParameters: query, options: options);

  /// [onSendProgress] / [cancelToken]: an upload's overall progress and
  /// its cancel (backlog #69); the request itself is unchanged.
  /// [options]: per-request overrides, e.g. a longer receive timeout for a
  /// payment confirmation (the status SP takes ~16 s in production).
  Future<Response<T>> post<T>(
    String path, {
    Object? body,
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
    Options? options,
  }) => dio.post<T>(
    path,
    data: body,
    onSendProgress: onSendProgress,
    cancelToken: cancelToken,
    options: options,
  );

  Future<Response<T>> put<T>(String path, {Object? body}) =>
      dio.put<T>(path, data: body);
}
