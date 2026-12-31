import 'package:dio/dio.dart';

/// Why a read could not produce data. Screens switch on this instead of
/// reading an empty list as "nothing exists" (a weak 4G drop used to show
/// «لا توجد سيارات» / «لا توجد أوقات» with no way to retry).
enum LoadFailureKind {
  /// No connection, timeout, reset — retrying may help.
  network,

  /// The server answered 5xx or with a body we can't read — retry may help.
  server,

  /// The server answered and the thing does not exist (404, empty body for
  /// a detail). Retrying won't help; say so.
  notFound,
}

/// Typed failure thrown by repositories whose callers need to tell
/// "couldn't load" apart from "loaded, and it's empty".
final class LoadFailure implements Exception {
  const LoadFailure(this.kind);

  /// Maps a Dio error: a 404 response is [LoadFailureKind.notFound], any
  /// other response is [LoadFailureKind.server], no response is
  /// [LoadFailureKind.network].
  factory LoadFailure.fromDio(DioException e) {
    final code = e.response?.statusCode;
    if (code == 404) return const LoadFailure(LoadFailureKind.notFound);
    if (code != null) return const LoadFailure(LoadFailureKind.server);
    return switch (e.type) {
      DioExceptionType.badResponse || DioExceptionType.badCertificate =>
        const LoadFailure(LoadFailureKind.server),
      _ => const LoadFailure(LoadFailureKind.network),
    };
  }

  /// Maps a non-throwing response status (ApiClient only throws on 5xx).
  static LoadFailure? fromStatus(int? code) {
    // 304 Not Modified is a successful conditional GET (remote config's
    // If-None-Match), not a failure.
    if (code == null || (code >= 200 && code < 300) || code == 304) return null;
    if (code == 404) return const LoadFailure(LoadFailureKind.notFound);
    return const LoadFailure(LoadFailureKind.server);
  }

  final LoadFailureKind kind;

  /// True when a retry button makes sense.
  bool get retryable => kind != LoadFailureKind.notFound;

  @override
  String toString() => 'LoadFailure(${kind.name})';
}

/// Throws the [LoadFailure] for a non-2xx [statusCode] (ApiClient only
/// throws on 5xx; a 4xx comes back as a response).
void throwIfFailed(int? statusCode) {
  final f = LoadFailure.fromStatus(statusCode);
  if (f != null) throw f;
}

/// One read with the repositories' two modes (backlog r31 #28):
/// - [strict]: a dropped connection / 5xx / unreadable answer throws
///   [LoadFailure], so the screen shows error + retry instead of «nothing
///   here»; a 404 is [fallback] when [notFoundIsEmpty] (a list that does
///   not exist yet is empty), else it throws too;
/// - lenient (default): any failure is [fallback] — only for background
///   enrichment, where a missing extra must never block the screen.
Future<T> guardRead<T>(
  Future<T> Function() body, {
  required T fallback,
  bool strict = false,
  bool notFoundIsEmpty = true,
}) async {
  LoadFailure failure;
  try {
    return await body();
  } on LoadFailure catch (f) {
    failure = f;
  } on DioException catch (e) {
    failure = LoadFailure.fromDio(e);
  } on TypeError {
    // The body was not the shape the screen reads.
    failure = const LoadFailure(LoadFailureKind.server);
  }
  if (!strict) return fallback;
  if (failure.kind == LoadFailureKind.notFound && notFoundIsEmpty) {
    return fallback;
  }
  throw failure;
}
