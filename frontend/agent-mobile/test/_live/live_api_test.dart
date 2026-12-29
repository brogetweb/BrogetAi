// Read-only check against the live API. Run: flutter test test/_live --dart-define=LIVE=true
// Uses a made-up email (no real agent), never runs a CIBIL check, payment or any write.
import 'package:beroget_agent/core/network/api.dart';
import 'package:flutter_test/flutter_test.dart';

const _live = bool.fromEnvironment('LIVE');

void main() {
  test('wrong login gets the server message', () async {
    try {
      await loginAgent('no-such-agent@example.invalid', 'wrong-password-123');
      fail('login should not succeed');
    } on ApiException catch (e) {
      // ignore: avoid_print
      print('login -> ${e.kind.name} ${e.statusCode}: ${e.message}');
      expect(e.message, isNot(contains('http')));
      expect(e.kind, anyOf(ApiErrorKind.unauthorized, ApiErrorKind.badRequest));
    }
  }, skip: !_live);

  test('customer list without a token is refused cleanly', () async {
    try {
      await listMyCustomers('');
      fail('should be refused');
    } on ApiException catch (e) {
      // ignore: avoid_print
      print('customers -> ${e.kind.name} ${e.statusCode}: ${e.message}');
      expect(e.kind, ApiErrorKind.unauthorized);
    }
  }, skip: !_live);
}
