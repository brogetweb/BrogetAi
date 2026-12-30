import 'package:dio/dio.dart';

/// Where the interceptor reads and saves the agent's tokens. [AgentStore] implements it.
abstract interface class SessionTokens {
  String get accessToken;
  String get refreshToken;

  /// Called with the new pair after a successful refresh.
  void updateTokens({required String accessToken, required String refreshToken});

  /// Called when the server refuses the refresh token: the agent must sign in again.
  void sessionExpired();
}

const _retriedKey = 'auth_retried';

/// The access token lives 15 minutes. When a signed call gets 401, this swaps the refresh
/// token for a new pair once (`POST /auth/refresh`) and replays the call with the new token.
///
/// A 401 means the guard refused the call before any work ran, so replaying a POST is safe.
/// It is a [QueuedInterceptor]: five calls failing together cause one refresh, not five.
class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({required this.refreshDio, required this.tokens});

  /// A bare Dio (no interceptors) used only for the refresh call and the replay.
  final Dio refreshDio;
  final SessionTokens? Function() tokens;

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final req = err.requestOptions;
    final session = tokens();
    final signed = '${req.headers['Authorization'] ?? ''}'.startsWith('Bearer ');
    if (err.response?.statusCode != 401 || !signed || req.extra[_retriedKey] == true || req.path.startsWith('/auth/') || session == null) {
      return handler.next(err);
    }

    // Another call may already have refreshed while this one waited in the queue.
    final sent = '${req.headers['Authorization']}'.replaceFirst('Bearer ', '');
    if (session.accessToken.isEmpty || session.accessToken == sent) {
      final ok = await _refresh(session);
      if (!ok) return handler.next(err);
    }

    try {
      req.extra[_retriedKey] = true;
      req.headers['Authorization'] = 'Bearer ${session.accessToken}';
      handler.resolve(await refreshDio.fetch<dynamic>(req));
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  Future<bool> _refresh(SessionTokens session) async {
    final refresh = session.refreshToken;
    if (refresh.isEmpty) return false;
    try {
      final res = await refreshDio.post<Map<String, dynamic>>('/auth/refresh', data: {'refreshToken': refresh});
      final access = '${res.data?['accessToken'] ?? ''}';
      if (access.isEmpty) return false;
      session.updateTokens(accessToken: access, refreshToken: '${res.data?['refreshToken'] ?? refresh}');
      return true;
    } on DioException catch (e) {
      // Only a real "no" from the server ends the session. A network blip keeps it.
      final status = e.response?.statusCode ?? 0;
      if (status == 401 || status == 403) _expire(session);
      return false;
    }
  }

  void _expire(SessionTokens session) {
    try {
      session.sessionExpired();
    } catch (_) {}
  }
}
