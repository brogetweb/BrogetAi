import 'dart:convert';
import 'dart:typed_data';

import 'package:beroget_agent/core/network/api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers requests from a handler instead of the network and records every call.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handler);

  final ResponseBody Function(RequestOptions o) handler;
  final calls = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    calls.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody json(int status, Object body) =>
    ResponseBody.fromString(jsonEncode(body), status, headers: {Headers.contentTypeHeader: [Headers.jsonContentType]});

class FakeSession implements SessionTokens {
  @override
  String accessToken = 'old';
  @override
  String refreshToken = 'r1';
  var expired = false;

  @override
  void updateTokens({required String accessToken, required String refreshToken}) {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
  }

  @override
  void sessionExpired() => expired = true;
}

void main() {
  test('expired access token is refreshed once and the call is replayed', () async {
    final adapter = FakeAdapter((o) {
      if (o.path == '/auth/refresh') return json(200, {'accessToken': 'new', 'refreshToken': 'r2'});
      final auth = o.headers['Authorization'];
      return auth == 'Bearer new' ? json(200, [{'id': 'c1', 'name': 'Rohit'}]) : json(401, {'message': 'Unauthorized'});
    });
    final api = AgentApi.build(adapter: adapter, log: false);
    final session = FakeSession();
    api.session = session;
    AgentApi.instance = api;

    final rows = await listMyCustomers('old');
    expect(rows.single.name, 'Rohit');
    expect(session.accessToken, 'new');
    expect(session.refreshToken, 'r2');
    expect(adapter.calls.where((c) => c.path == '/auth/refresh'), hasLength(1));
  });

  test('a refused refresh ends the session and shows a sign-in message', () async {
    final adapter = FakeAdapter((o) => o.path == '/auth/refresh' ? json(401, {'message': 'Sign in again.'}) : json(401, {}));
    final api = AgentApi.build(adapter: adapter, log: false);
    final session = FakeSession();
    api.session = session;
    AgentApi.instance = api;

    await expectLater(fetchWallet('old'), throwsA(isA<ApiException>().having((e) => e.isUnauthorized, 'unauthorized', true)));
    expect(session.expired, isTrue);
  });

  test('a CIBIL request is never retried after a dropped connection', () async {
    final adapter = FakeAdapter((o) => throw DioException.connectionError(requestOptions: o, reason: 'reset'));
    AgentApi.instance = AgentApi.build(adapter: adapter, retryDelay: Duration.zero, log: false);

    await expectLater(
      requestCreditReport(accessToken: 't', firstName: 'A', lastName: 'B', mobile: '9822012345', dateOfBirth: '1990-01-01', email: 'a@b.c', pan: 'ABCPS1234K', gender: 'male'),
      throwsA(isA<ApiException>().having((e) => e.isOffline, 'offline', true)),
    );
    expect(adapter.calls, hasLength(1));
  });

  test('GET calls retry after a gateway error', () async {
    var n = 0;
    final adapter = FakeAdapter((o) => ++n < 3 ? json(503, {}) : json(200, [{'id': 'r1', 'name': 'Priya', 'status': 'ready'}]));
    AgentApi.instance = AgentApi.build(adapter: adapter, retryDelay: Duration.zero, log: false);

    final rows = await listMyCreditReports('t');
    expect(rows.single.name, 'Priya');
    expect(adapter.calls, hasLength(3));
  });

  test('server validation messages reach the agent, URLs never do', () async {
    final adapter = FakeAdapter((o) => o.path == '/customers'
        ? json(400, {'message': ['PAN must be valid', 'Mobile must be 10 digits']})
        : json(500, {'message': 'connect ECONNREFUSED https://internal.example'}));
    AgentApi.instance = AgentApi.build(adapter: adapter, log: false);

    await expectLater(
      createCustomer(accessToken: 't', firstName: 'A', lastName: 'B', mobile: '1', dateOfBirth: '1990-01-01', email: 'a@b.c', pan: 'x'),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', 'PAN must be valid Mobile must be 10 digits')),
    );
    await expectLater(
      createWalletTopup(accessToken: 't', amount: 100, mobile: '9822012345'),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', isNot(contains('http')))),
    );
  });

  test('report download reads the file name and the server error text', () async {
    final adapter = FakeAdapter((o) => o.path.endsWith('/r1/download')
        ? ResponseBody.fromBytes([37, 80, 68, 70], 200, headers: {'content-disposition': ['attachment; filename="rohit.pdf"']})
        : ResponseBody.fromString(jsonEncode({'message': 'Report not found.'}), 404, headers: {Headers.contentTypeHeader: [Headers.jsonContentType]}));
    AgentApi.instance = AgentApi.build(adapter: adapter, log: false);

    final file = await downloadCreditReportPdf(accessToken: 't', id: 'r1');
    expect(file.filename, 'rohit.pdf');
    expect(file.bytes, hasLength(4));
    await expectLater(downloadCreditReportPdf(accessToken: 't', id: 'zz'), throwsA(isA<ApiException>().having((e) => e.message, 'm', 'Report not found.')));
  });
}
