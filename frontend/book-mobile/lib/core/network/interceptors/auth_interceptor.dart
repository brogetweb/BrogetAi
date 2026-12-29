import 'package:dio/dio.dart';

import 'package:broget_book/features/profile/data/profile_store.dart';

/// Marks a request as needing the traveller's token: `Options(extra: {authKey: true})`.
const authKey = 'auth';
const _retriedKey = 'auth_retried';

/// Adds `Authorization: Bearer <token>` and, when the 15 minute access token has run out (401),
/// swaps the refresh token for a new pair once and replays the request.
///
/// It is a [QueuedInterceptor], so ten calls failing together cause one refresh, not ten.
class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({required this.refreshDio, ProfileStore? store}) : store = store ?? ProfileStore.instance;

  /// A bare Dio (no interceptors) used only for the refresh call and the replay.
  final Dio refreshDio;
  final ProfileStore store;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = store.accessToken;
    if (options.extra[authKey] == true && token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final req = err.requestOptions;
    final isAuthCall = req.extra[authKey] == true;
    if (err.response?.statusCode != 401 || !isAuthCall || req.extra[_retriedKey] == true) {
      return handler.next(err);
    }

    // Not signed in at all: nothing to refresh, let the screen ask for a login.
    if ((store.refreshToken ?? '').isEmpty && (store.accessToken ?? '').isEmpty) return handler.next(err);

    // Another request may already have refreshed while this one waited in the queue.
    final sent = '${req.headers['Authorization'] ?? ''}'.replaceFirst('Bearer ', '');
    final current = store.accessToken ?? '';
    if (current.isEmpty || current == sent) {
      final ok = await _refresh();
      if (!ok) return handler.next(err);
    }

    try {
      req.extra[_retriedKey] = true;
      req.headers['Authorization'] = 'Bearer ${store.accessToken}';
      final response = await refreshDio.fetch<dynamic>(req);
      handler.resolve(response);
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  Future<bool> _refresh() async {
    final refresh = store.refreshToken ?? '';
    if (refresh.isEmpty) {
      await _signOut();
      return false;
    }
    try {
      final res = await refreshDio.post<Map<String, dynamic>>('/book/auth/refresh', data: {'refreshToken': refresh});
      final access = '${res.data?['accessToken'] ?? ''}';
      if (access.isEmpty) throw StateError('no token');
      await store.updateTokens(accessToken: access, refreshToken: '${res.data?['refreshToken'] ?? ''}');
      return true;
    } on DioException catch (e) {
      // Only a real "no" from the server signs the traveller out. A network blip keeps the session.
      final status = e.response?.statusCode ?? 0;
      if (status == 401 || status == 403) await _signOut();
      return false;
    } catch (_) {
      await _signOut();
      return false;
    }
  }

  /// Clearing the session must never turn the original 401 into a different error.
  Future<void> _signOut() async {
    try {
      await store.endSession();
    } catch (_) {}
  }
}
