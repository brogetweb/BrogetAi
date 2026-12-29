import 'dart:convert';
import 'dart:typed_data';

import 'package:broget_book/core/network/book_api.dart';
import 'package:broget_book/core/network/dio_client.dart';
import 'package:broget_book/core/utils/errors.dart';
import 'package:broget_book/features/profile/data/profile_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Answers requests from a script instead of the network and records what was sent.
class _Adapter implements HttpClientAdapter {
  _Adapter(this.reply);

  final Future<ResponseBody> Function(RequestOptions o, int call) reply;
  final calls = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    calls.add(options);
    return reply(options, calls.length);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Object body) =>
    ResponseBody.fromString(jsonEncode(body), status, headers: {Headers.contentTypeHeader: [Headers.jsonContentType]});

BookApi _api(_Adapter a) => BookApi(buildBookDio(adapter: a, retryDelay: Duration.zero, log: false));

const _profile = BookProfile(fullName: 'Test User', email: 't@example.com', phone: '9876543210');

Future<void> _signIn({String access = 'old-access', String refresh = 'refresh-token-0123456789'}) async {
  await ProfileStore.instance.saveSession(profile: _profile, accessToken: access, refreshToken: refresh);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ProfileStore.instance.clear();
  });

  test('sends the bearer token only on auth calls', () async {
    await _signIn();
    final a = _Adapter((o, _) async => _json(200, {'ok': true}));
    final api = _api(a);
    await api.getJson('/book/bus/orders', auth: true);
    await api.getJson('/book/bus/cities');
    expect(a.calls[0].headers['Authorization'], 'Bearer old-access');
    expect(a.calls[1].headers.containsKey('Authorization'), isFalse);
  });

  test('expired token: refreshes once, saves the new pair and replays the call', () async {
    await _signIn();
    final a = _Adapter((o, _) async {
      if (o.path == '/book/auth/refresh') return _json(200, {'accessToken': 'new-access', 'refreshToken': 'refresh-token-new-0123456789'});
      return o.headers['Authorization'] == 'Bearer new-access' ? _json(200, {'orders': []}) : _json(401, {'message': 'Unauthorized'});
    });
    final r = await _api(a).getJson('/book/bus/orders', auth: true);
    expect(r['orders'], isEmpty);
    expect(a.calls.where((c) => c.path == '/book/auth/refresh'), hasLength(1));
    expect(ProfileStore.instance.accessToken, 'new-access');
    expect(ProfileStore.instance.refreshToken, 'refresh-token-new-0123456789');
  });

  test('many calls failing together share one refresh', () async {
    await _signIn();
    final a = _Adapter((o, _) async {
      if (o.path == '/book/auth/refresh') {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return _json(200, {'accessToken': 'new-access', 'refreshToken': 'refresh-token-new-0123456789'});
      }
      return o.headers['Authorization'] == 'Bearer new-access' ? _json(200, {'ok': true}) : _json(401, {});
    });
    final api = _api(a);
    await Future.wait([for (var i = 0; i < 4; i++) api.getJson('/book/bus/orders/$i', auth: true)]);
    expect(a.calls.where((c) => c.path == '/book/auth/refresh'), hasLength(1));
  });

  test('refresh refused: signs out but keeps the saved profile', () async {
    await _signIn();
    final a = _Adapter((o, _) async => _json(401, {'message': 'Your session has ended. Please log in again.'}));
    await expectLater(
      _api(a).getJson('/book/bus/orders', auth: true),
      throwsA(isA<BookApiException>().having((e) => e.kind, 'kind', ApiErrorKind.unauthorized)),
    );
    expect(ProfileStore.instance.hasToken, isFalse);
    expect(ProfileStore.instance.profile?.fullName, 'Test User');
  });

  test('GET is retried after a dropped connection, POST is never repeated', () async {
    final a = _Adapter((o, call) async {
      if (call == 1) throw DioException.connectionError(requestOptions: o, reason: 'drop');
      return _json(200, {'cities': []});
    });
    final api = _api(a);
    await api.getJson('/book/bus/cities');
    expect(a.calls, hasLength(2));

    final b = _Adapter((o, _) async => throw DioException.connectionError(requestOptions: o, reason: 'drop'));
    await expectLater(
      _api(b).postJson('/book/bus/checkout', {'x': 1}),
      throwsA(isA<BookApiException>().having((e) => e.isOffline, 'offline', isTrue)),
    );
    expect(b.calls, hasLength(1));
  });

  test('server messages become readable errors, URLs and 500s never leak', () async {
    final a = _Adapter((o, _) async {
      return switch (o.path) {
        '/v' => _json(400, {
          'message': [
            {
              'constraints': {'isEmail': 'Enter a valid email'},
            },
          ],
        }),
        '/s' => _json(400, {'message': 'Seat 12 is no longer available'}),
        _ => _json(500, {'message': 'Internal server error'}),
      };
    });
    final api = _api(a);
    Future<String> msg(String p) async {
      try {
        await api.postJson(p, {});
        return '';
      } catch (e) {
        return friendlyError(e);
      }
    }

    expect(await msg('/v'), 'Enter a valid email');
    expect(await msg('/s'), 'Seat 12 is no longer available');
    expect(await msg('/x'), 'Our server is busy right now. Please try again in a minute.');
  });

  test('a cancelled search reports as cancelled', () async {
    final a = _Adapter((o, _) async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      return _json(200, {});
    });
    final token = CancelToken();
    final call = _api(a).postJson('/book/bus/search', {}, cancel: token);
    token.cancel();
    await expectLater(call, throwsA(isA<BookApiException>().having((e) => e.isCancelled, 'cancelled', isTrue)));
  });
}
