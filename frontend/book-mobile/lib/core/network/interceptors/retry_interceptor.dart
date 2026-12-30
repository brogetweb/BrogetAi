import 'dart:async';

import 'package:dio/dio.dart';

/// Opt out per request with `Options(extra: {noRetryKey: true})`.
const noRetryKey = 'no_retry';
const _attemptKey = 'retry_attempt';

/// Retries safe requests (GET) after a dropped connection or a timeout, with a short back-off.
/// POSTs are never repeated: a second checkout could hold seats or charge twice.
class RetryInterceptor extends Interceptor {
  RetryInterceptor({required this.dio, this.retries = 2, this.baseDelay = const Duration(milliseconds: 700)});

  final Dio dio;
  final int retries;
  final Duration baseDelay;

  bool _shouldRetry(DioException e) {
    final req = e.requestOptions;
    if (req.method.toUpperCase() != 'GET' || req.extra[noRetryKey] == true) return false;
    if (req.cancelToken?.isCancelled ?? false) return false;
    return switch (e.type) {
      DioExceptionType.connectionError || DioExceptionType.connectionTimeout || DioExceptionType.receiveTimeout => true,
      DioExceptionType.badResponse => const {502, 503, 504}.contains(e.response?.statusCode),
      _ => false,
    };
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final attempt = (err.requestOptions.extra[_attemptKey] as int?) ?? 0;
    if (attempt >= retries || !_shouldRetry(err)) return handler.next(err);

    await Future<void>.delayed(baseDelay * (attempt + 1));
    final req = err.requestOptions..extra[_attemptKey] = attempt + 1;
    try {
      handler.resolve(await dio.fetch<dynamic>(req));
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}
