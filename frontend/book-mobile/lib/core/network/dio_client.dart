import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:broget_book/core/network/interceptors/auth_interceptor.dart';
import 'package:broget_book/core/network/interceptors/log_interceptor.dart';
import 'package:broget_book/core/network/interceptors/retry_interceptor.dart';

/// Live API. Override at build time with `--dart-define=BOOK_API_BASE=https://...`.
const _prodBookApiBase = 'https://65.2.205.197.sslip.io/api/v1';

String bookApiBase() {
  const fromEnv = String.fromEnvironment('BOOK_API_BASE');
  if (fromEnv.isNotEmpty) return fromEnv.replaceAll(RegExp(r'/$'), '');
  return _prodBookApiBase;
}

BaseOptions bookBaseOptions() => BaseOptions(
  baseUrl: bookApiBase(),
  connectTimeout: const Duration(seconds: 15),
  receiveTimeout: const Duration(seconds: 25),
  sendTimeout: const Duration(seconds: 20),
  contentType: Headers.jsonContentType,
  responseType: ResponseType.json,
  headers: const {'Accept': 'application/json'},
);

/// The app's one Dio: auth (with token refresh), retry for safe calls, and a debug-only log line.
/// Tests pass an [adapter] to answer requests without a network, and a short [retryDelay].
Dio buildBookDio({HttpClientAdapter? adapter, Duration retryDelay = const Duration(milliseconds: 700), bool log = kDebugMode}) {
  final dio = Dio(bookBaseOptions());
  final bare = Dio(bookBaseOptions());
  if (adapter != null) {
    dio.httpClientAdapter = adapter;
    bare.httpClientAdapter = adapter;
  }
  dio.interceptors.addAll([AuthInterceptor(refreshDio: bare), RetryInterceptor(dio: dio, baseDelay: retryDelay), if (log) BookLogInterceptor()]);
  return dio;
}
