import 'package:dio/dio.dart';

/// What went wrong, so screens can pick an offline picture, a login prompt or a retry.
enum ApiErrorKind { offline, timeout, unauthorized, server, badRequest, cancelled, unknown }

/// The only error type the network layer throws. [message] is already safe to show to a traveller.
class BookApiException implements Exception {
  BookApiException(this.message, {this.kind = ApiErrorKind.unknown, this.statusCode});

  final String message;
  final ApiErrorKind kind;
  final int? statusCode;

  bool get isOffline => kind == ApiErrorKind.offline;
  bool get isCancelled => kind == ApiErrorKind.cancelled;

  @override
  String toString() => message;

  /// Maps a Dio failure to a short sentence. Never includes URLs, stack traces or raw bodies.
  factory BookApiException.fromDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return BookApiException('This is taking longer than usual. Please try again.', kind: ApiErrorKind.timeout);
      case DioExceptionType.connectionError:
        return BookApiException('No internet connection. Check your network and try again.', kind: ApiErrorKind.offline);
      case DioExceptionType.badCertificate:
        return BookApiException('Secure connection failed. Please try again on another network.', kind: ApiErrorKind.offline);
      case DioExceptionType.cancel:
        return BookApiException('Request cancelled.', kind: ApiErrorKind.cancelled);
      case DioExceptionType.badResponse:
        return BookApiException.fromResponse(e.response?.statusCode ?? 0, e.response?.data);
      case DioExceptionType.unknown:
        if (e.error is BookApiException) return e.error! as BookApiException;
        final text = '${e.error ?? e.message ?? ''}';
        if (RegExp(r'SocketException|Failed host lookup|Network is unreachable|Connection (refused|reset|closed)', caseSensitive: false).hasMatch(text)) {
          return BookApiException('No internet connection. Check your network and try again.', kind: ApiErrorKind.offline);
        }
        return BookApiException('Something went wrong. Please try again.');
    }
  }

  /// Reads the NestJS error body (`message` as a string or a validation list).
  factory BookApiException.fromResponse(int status, Object? data) {
    final kind = switch (status) {
      401 || 403 => ApiErrorKind.unauthorized,
      >= 500 => ApiErrorKind.server,
      >= 400 => ApiErrorKind.badRequest,
      _ => ApiErrorKind.unknown,
    };
    final text = _serverMessage(data);
    if (text != null && !RegExp(r'https?://|Internal server error', caseSensitive: false).hasMatch(text)) {
      return BookApiException(text, kind: kind, statusCode: status);
    }
    final fallback = switch (kind) {
      ApiErrorKind.unauthorized => 'Your session has ended. Please sign in again.',
      ApiErrorKind.server => 'Our server is busy right now. Please try again in a minute.',
      _ => 'We could not complete this request. Please try again.',
    };
    return BookApiException(fallback, kind: kind, statusCode: status);
  }

  static String? _serverMessage(Object? data) {
    if (data is! Map) return null;
    final message = data['message'];
    if (message is String && message.trim().isNotEmpty) return message.trim();
    if (message is List && message.isNotEmpty) {
      final first = message.first;
      if (first is Map && first['constraints'] is Map) return (first['constraints'] as Map).values.first.toString();
      return first.toString();
    }
    return null;
  }
}
