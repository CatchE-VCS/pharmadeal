import 'package:dio/dio.dart';

// coverage:ignore-file

/// Maps a [DioExceptionType] to a message that is safe to show an end user.
///
/// The `_` catch-all is deliberate: `dio` adds new enum members in minor
/// releases (`transformTimeout` arrived after this file was written and turned
/// the old exhaustive switch into a compile error), so an unhandled member
/// must degrade to a generic message rather than break the build.
String _userFacingMessage(DioException err) {
  switch (err.type) {
    case DioExceptionType.connectionTimeout:
      return 'Connection timed out';
    case DioExceptionType.sendTimeout:
      return 'Sending data timed out';
    case DioExceptionType.receiveTimeout:
      return 'Receiving data timed out';
    case DioExceptionType.badResponse:
      return 'Server error: status code ${err.response?.statusCode}';
    case DioExceptionType.cancel:
      return 'Request cancelled';
    case DioExceptionType.badCertificate:
      return 'Bad certificate';
    case DioExceptionType.connectionError:
      return 'No internet connection';
    case DioExceptionType.unknown:
      return 'Something went wrong';
    // ignore: unreachable_switch_case
    default:
      return 'Something went wrong';
  }
}

/// Error handler used by the dio interceptor to attach a human-readable
/// message to a failed request.
///
/// SECURITY / CORRECTNESS: this used to call `handler.resolve(Response(...))`
/// for *every* `DioExceptionType`, and to build those `Response`s without a
/// `statusCode`. Callers therefore saw a successful response for timeouts,
/// connection failures, 4xx/5xx responses, cancellations and — most
/// importantly — `badCertificate`. A rejected TLS certificate was reported to
/// the app as success, so re-enabling certificate validation would not have
/// surfaced a single failure.
///
/// Errors are now passed down the chain with `handler.next` so that failures
/// stay failures; only the message is normalised.
Future<void> defaultAPIErrorHandler(
  DioException err,
  ErrorInterceptorHandler handler,
  Dio dio,
) async {
  handler.next(err.copyWith(message: _userFacingMessage(err)));
}
