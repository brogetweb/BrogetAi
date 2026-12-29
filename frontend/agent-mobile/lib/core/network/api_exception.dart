import 'package:dio/dio.dart';

/// What went wrong, so a screen can show an offline note, ask for a login or offer a retry.
enum ApiErrorKind { offline, timeout, unauthorized, server, badRequest, cancelled, unknown }

/// The only error the network layer throws. [message] is already safe to show to an agent:
/// it never holds a URL, a stack trace or a raw response body.
class ApiException implements Exception {
  ApiException(this.message, {this.kind = ApiErrorKind.unknown, this.statusCode});

  final String message;
  final ApiErrorKind kind;
  final int? statusCode;

  bool get isOffline => kind == ApiErrorKind.offline;
  bool get isUnauthorized => kind == ApiErrorKind.unauthorized;

  @override
  String toString() => message;

  /// Maps a Dio failure to one short sentence. [fallback] is used when the server sends no message.
  factory ApiException.fromDio(DioException e, {String fallback = 'Could not complete this request.'}) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return ApiException('This is taking longer than usual. Please try again.', kind: ApiErrorKind.timeout);
      case DioExceptionType.connectionError:
      case DioExceptionType.badCertificate:
        return ApiException('No internet connection. Check your network and try again.', kind: ApiErrorKind.offline);
      case DioExceptionType.cancel:
        return ApiException('Request cancelled.', kind: ApiErrorKind.cancelled);
      case DioExceptionType.badResponse:
        return ApiException.fromResponse(e.response?.statusCode ?? 0, e.response?.data, fallback: fallback);
      case DioExceptionType.unknown:
        if (e.error is ApiException) return e.error! as ApiException;
        final text = '${e.error ?? e.message ?? ''}';
        if (RegExp(
          r'SocketException|Failed host lookup|Network is unreachable|Connection (refused|reset|closed)|XMLHttpRequest',
          caseSensitive: false,
        ).hasMatch(text)) {
          return ApiException('No internet connection. Check your network and try again.', kind: ApiErrorKind.offline);
        }
        return ApiException(fallback);
    }
  }

  /// Reads the NestJS error body: `message` is a string or a list of validation messages.
  factory ApiException.fromResponse(int status, Object? data, {String fallback = 'Could not complete this request.'}) {
    final kind = switch (status) {
      401 || 403 => ApiErrorKind.unauthorized,
      >= 500 => ApiErrorKind.server,
      >= 400 => ApiErrorKind.badRequest,
      _ => ApiErrorKind.unknown,
    };
    final text = _serverMessage(data);
    if (text != null && !RegExp(r'https?://|Internal server error', caseSensitive: false).hasMatch(text)) {
      return ApiException(text, kind: kind, statusCode: status);
    }
    final message = switch (kind) {
      ApiErrorKind.unauthorized => 'Your session has ended. Please sign in again.',
      ApiErrorKind.server => 'The server is busy right now. Please try again in a minute.',
      _ => fallback,
    };
    return ApiException(message, kind: kind, statusCode: status);
  }

  static String? _serverMessage(Object? data) {
    if (data is! Map) return null;
    final message = data['message'];
    if (message is String && message.trim().isNotEmpty) return message.trim();
    if (message is List && message.isNotEmpty) return message.map((m) => '$m').join(' ');
    return null;
  }
}
