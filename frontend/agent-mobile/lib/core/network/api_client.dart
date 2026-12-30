import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:beroget_agent/core/network/api_base_io.dart' if (dart.library.html) 'package:beroget_agent/core/network/api_base_web.dart';
import 'package:beroget_agent/core/network/api_exception.dart';
import 'package:beroget_agent/core/network/interceptors/auth_interceptor.dart';
import 'package:beroget_agent/core/network/interceptors/log_interceptor.dart';
import 'package:beroget_agent/core/network/interceptors/retry_interceptor.dart';

export 'package:beroget_agent/core/network/api_exception.dart';
export 'package:beroget_agent/core/network/interceptors/auth_interceptor.dart' show SessionTokens;

const _definedBase = String.fromEnvironment('API_BASE');

/// Live API on the phone, localhost on web. Override with `--dart-define=API_BASE=https://...`.
String apiBase() {
  if (_definedBase.isNotEmpty) return _definedBase.replaceAll(RegExp(r'/$'), '');
  return defaultApiBase();
}

BaseOptions agentBaseOptions() => BaseOptions(
  baseUrl: apiBase(),
  connectTimeout: const Duration(seconds: 12),
  receiveTimeout: const Duration(seconds: 15),
  contentType: Headers.jsonContentType,
  responseType: ResponseType.json,
  headers: const {'Accept': 'application/json'},
);

/// The app's one HTTP client: Dio with token refresh, retry for GET calls and a debug log line.
///
/// Feature APIs (`features/*/data/*_api.dart`) call the small helpers below, so every call
/// gets the same timeouts and the same [ApiException] messages.
class AgentApi {
  AgentApi._(this.dio);

  /// Builds a client. Tests pass an [adapter] to answer calls without a network.
  factory AgentApi.build({HttpClientAdapter? adapter, Duration retryDelay = const Duration(milliseconds: 700), bool log = kDebugMode}) {
    final dio = Dio(agentBaseOptions());
    final bare = Dio(agentBaseOptions());
    if (adapter != null) {
      dio.httpClientAdapter = adapter;
      bare.httpClientAdapter = adapter;
    }
    final api = AgentApi._(dio);
    dio.interceptors.addAll([
      AuthInterceptor(refreshDio: bare, tokens: () => api.session),
      RetryInterceptor(dio: dio, baseDelay: retryDelay),
      if (log) AgentLogInterceptor(),
    ]);
    return api;
  }

  /// Shared client used by the feature APIs. Tests may replace it.
  static AgentApi instance = AgentApi.build();

  final Dio dio;

  /// Set by [AgentStore] after sign in, so a 401 can refresh the token.
  SessionTokens? session;

  Options _opts(String? token, Duration? timeout, {ResponseType? type, bool hasBody = false}) => Options(
    headers: {if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token'},
    receiveTimeout: timeout,
    // A send timeout only makes sense when there is a body (Dio warns about it on web otherwise).
    sendTimeout: hasBody ? (timeout ?? const Duration(seconds: 30)) : null,
    responseType: type,
  );

  Future<T> _run<T>(Future<T> Function() call, String fallback) async {
    try {
      return await call();
    } on DioException catch (e) {
      throw ApiException.fromDio(e, fallback: fallback);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(fallback);
    }
  }

  static Map<String, dynamic> _map(Object? data) => data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};

  Future<Map<String, dynamic>> getMap(String path, {String? token, String fallback = 'Could not load this.', Duration? timeout}) {
    return _run(() async => _map((await dio.get<Object?>(path, options: _opts(token, timeout))).data), fallback);
  }

  Future<List<Map<String, dynamic>>> getList(String path, {String? token, String fallback = 'Could not load this list.', Duration? timeout}) {
    return _run(() async {
      final data = (await dio.get<Object?>(path, options: _opts(token, timeout))).data;
      if (data is! List) return <Map<String, dynamic>>[];
      return data.whereType<Map>().map((row) => Map<String, dynamic>.from(row)).toList();
    }, fallback);
  }

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body, {String? token, String fallback = 'Could not save this.', Duration? timeout}) {
    return _run(() async => _map((await dio.post<Object?>(path, data: body, options: _opts(token, timeout, hasBody: true))).data), fallback);
  }

  Future<Map<String, dynamic>> patch(String path, Map<String, dynamic> body, {String? token, String fallback = 'Could not update.', Duration? timeout}) {
    return _run(() async => _map((await dio.patch<Object?>(path, data: body, options: _opts(token, timeout, hasBody: true))).data), fallback);
  }

  Future<void> delete(String path, {String? token, String fallback = 'Could not delete this.', Duration? timeout}) {
    return _run(() async {
      await dio.delete<Object?>(path, options: _opts(token, timeout));
    }, fallback);
  }

  /// Downloads a file. Returns the bytes and the name from `Content-Disposition`.
  Future<({Uint8List bytes, String filename})> getBytes(
    String path, {
    String? token,
    required String defaultName,
    String fallback = 'Could not download the file.',
    Duration? timeout,
  }) {
    return _run(() async {
      final Response<List<int>> res;
      try {
        res = await dio.get<List<int>>(path, options: _opts(token, timeout, type: ResponseType.bytes));
      } on DioException catch (e) {
        // Error bodies arrive as bytes here; decode them so the server's message still shows.
        final raw = e.response?.data;
        if (e.type == DioExceptionType.badResponse && raw is List<int>) {
          Object? body;
          try {
            body = jsonDecode(utf8.decode(raw));
          } catch (_) {}
          throw ApiException.fromResponse(e.response?.statusCode ?? 0, body, fallback: fallback);
        }
        rethrow;
      }
      final bytes = Uint8List.fromList(res.data ?? const []);
      if (bytes.isEmpty) throw ApiException(fallback);
      final named = RegExp(r'filename="([^"]+)"').firstMatch(res.headers.value('content-disposition') ?? '');
      return (bytes: bytes, filename: named?.group(1) ?? defaultName);
    }, fallback);
  }
}
