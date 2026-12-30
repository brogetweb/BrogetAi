// Read-only smoke test against the live API. Skipped unless run with --dart-define=LIVE=true.
import 'package:broget_book/core/network/book_api.dart';
import 'package:flutter_test/flutter_test.dart';

const _live = bool.fromEnvironment('LIVE');

void main() {
  test('live: bus cities, available routes, guest flight search', skip: !_live, () async {
    final api = BookApi.instance;
    final cities = await api.getJson('/book/bus/cities', query: {'q': 'hyd'});
    final available = await api.getJson('/book/bus/available', timeout: const Duration(seconds: 60));
    final date = DateTime.now().add(const Duration(days: 20)).toIso8601String().substring(0, 10);
    final flights = await api.searchFlights(origin: 'DEL', destination: 'BOM', travelDateIso: date, guest: true);
    // ignore: avoid_print
    print('cities=${(cities['cities'] as List?)?.length} routes=${(available['routes'] as List?)?.length} flights=${(flights['flights'] as List?)?.length}');
    try {
      await api.getJson('/book/bus/orders', auth: true);
    } on BookApiException catch (e) {
      // ignore: avoid_print
      print('no-login orders -> ${e.kind.name}: ${e.message}');
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
}
