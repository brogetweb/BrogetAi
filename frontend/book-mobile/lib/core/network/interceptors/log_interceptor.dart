import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

const _startKey = 'log_started';

/// Debug builds only: one line per call (method, path, status, time). Never prints headers,
/// bodies or tokens, so nothing private ends up in device logs.
class BookLogInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_startKey] = DateTime.now().millisecondsSinceEpoch;
    handler.next(options);
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    _line(response.requestOptions, '${response.statusCode}');
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _line(err.requestOptions, '${err.response?.statusCode ?? err.type.name}');
    handler.next(err);
  }

  void _line(RequestOptions o, String result) {
    if (!kDebugMode) return;
    final started = o.extra[_startKey] as int?;
    final ms = started == null ? '' : ' ${DateTime.now().millisecondsSinceEpoch - started}ms';
    debugPrint('[api] ${o.method} ${o.uri.path} -> $result$ms');
  }
}
