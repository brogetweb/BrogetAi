import 'package:dio/dio.dart';
import 'package:broget_book/features/bus/data/models/bus_models.dart';
import 'package:broget_book/features/bus/data/repositories/bus_repository.dart';
import 'package:broget_book/features/bus/domain/bus_rules.dart';
import 'package:broget_book/features/bus/presentation/viewmodels/bus_results_view_model.dart';
import 'package:broget_book/features/bus/presentation/viewmodels/bus_search_view_model.dart';
import 'package:broget_book/features/flights/data/models/flight_offer.dart';
import 'package:broget_book/features/flights/data/repositories/flight_repository.dart';
import 'package:broget_book/features/flights/presentation/viewmodels/flight_results_view_model.dart';
import 'package:broget_book/features/hotels/data/models/hotel_models.dart';
import 'package:broget_book/features/hotels/presentation/viewmodels/hotel_results_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

BusTrip _bus(String id, {bool ac = false, bool sleeper = false, String depart = '08:00', int minutes = 300, int seats = 10, double price = 500}) =>
    BusTrip.fromJson({
      'id': id,
      'operator': 'Op $id',
      'type': 'Bus',
      'ac': ac,
      'sleeper': sleeper,
      'seater': !sleeper,
      'depart': depart,
      'arrive': '13:00',
      'durationMinutes': minutes,
      'seatsLeft': seats,
      'fromPrice': price,
    });

final _buses = [
  _bus('a', ac: true, price: 900, depart: '21:00', minutes: 400, seats: 3),
  _bus('b', price: 400, depart: '06:00', minutes: 500, seats: 20),
  _bus('c', ac: true, sleeper: true, price: 700, depart: '19:30', minutes: 300, seats: 8),
];

/// Fake repositories: count calls so tests can prove cached data is not fetched again.
class _FakeBusRepository implements BusRepository {
  var searches = 0;

  @override
  Future<BusSearchResult> search({required String fromId, required String toId, required String date, CancelToken? cancel}) async {
    searches++;
    return BusSearchResult(searchId: 's$searches', environment: 'uat', buses: _buses);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeFlightRepository implements FlightRepository {
  var searches = 0;

  @override
  Future<List<FlightOffer>> search({
    required String origin,
    required String destination,
    required String travelDateIso,
    required int adults,
    required String cabin,
    CancelToken? cancel,
  }) async {
    searches++;
    return [
      FlightOffer(
        id: '1',
        airline: 'IndiGo',
        code: '6E 1',
        fromCode: origin,
        toCode: destination,
        depart: '06:00',
        arrive: '08:00',
        duration: '2h',
        stops: 0,
        price: 4000,
      ),
      FlightOffer(
        id: '2',
        airline: 'Akasa',
        code: 'QP 2',
        fromCode: origin,
        toCode: destination,
        depart: '09:00',
        arrive: '13:00',
        duration: '4h',
        stops: 1,
        price: 3000,
      ),
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const mumbai = BusCity('4', 'Mumbai');
  const pune = BusCity('51', 'Pune');
  final BusQuery query = (from: mumbai, to: pune, date: '2027-01-02');

  group('BusFilters', () {
    test('cheapest first by default', () {
      expect(const BusFilters().apply(_buses).map((b) => b.id), ['b', 'c', 'a']);
    });

    test('AC and Non AC are exclusive, evening + fastest + sleeper combine, clear keeps sort', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final key = busRouteKey(query);
      final n = container.read(busFiltersProvider(key).notifier);
      final sub = container.listen(busFiltersProvider(key), (_, _) {});
      addTearDown(sub.close);

      n.toggleAc();
      n.toggleNonAc();
      expect(container.read(busFiltersProvider(key)).ac, isFalse);
      expect(container.read(busFiltersProvider(key)).apply(_buses).map((b) => b.id), ['b']);

      n
        ..toggleNonAc()
        ..toggleEvening()
        ..setSort(BusSort.fastest);
      expect(container.read(busFiltersProvider(key)).apply(_buses).map((b) => b.id), ['c', 'a']);
      n.toggleSleeper();
      expect(container.read(busFiltersProvider(key)).apply(_buses).map((b) => b.id), ['c']);
      n.clear();
      final f = container.read(busFiltersProvider(key));
      expect(f.any, isFalse);
      expect(f.sort, BusSort.fastest);
    });
  });

  group('busResultsProvider', () {
    test('a known result is shown with no network call', () async {
      final repo = _FakeBusRepository();
      final container = ProviderContainer(overrides: [busRepositoryProvider.overrideWithValue(repo)]);
      addTearDown(container.dispose);
      container.read(busSearchCacheProvider)[query] = BusSearchResult(searchId: 'seed', environment: 'uat', buses: _buses);
      final r = await container.read(busResultsProvider(query).future);
      expect(r.searchId, 'seed');
      expect(repo.searches, 0);
    });

    test('the same search is cached, not loaded again', () async {
      final repo = _FakeBusRepository();
      final container = ProviderContainer(overrides: [busRepositoryProvider.overrideWithValue(repo)]);
      addTearDown(container.dispose);
      await container.read(busResultsProvider(query).future);
      await container.read(busResultsProvider(query).future);
      expect(repo.searches, 1);
      final visible = container.read(visibleBusesProvider(query));
      expect(visible.value?.length, 3);
    });
  });

  group('busSearchFormProvider', () {
    test('swap and picking the same city', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final n = container.read(busSearchFormProvider.notifier);
      n.swap();
      expect(container.read(busSearchFormProvider).from?.name, 'Pune');
      n.setFrom(mumbai);
      expect(container.read(busSearchFormProvider).to, isNull);
      expect(container.read(busSearchFormProvider).canSearch, isFalse);
    });
  });

  group('flights', () {
    test('non-stop filter and cache', () async {
      final repo = _FakeFlightRepository();
      final container = ProviderContainer(overrides: [flightRepositoryProvider.overrideWithValue(repo)]);
      addTearDown(container.dispose);
      final FlightQuery q = (from: 'New Delhi (DEL)', to: 'Mumbai (BOM)', date: '02 Jan 2027', travellers: 1, cabin: 'Economy');
      final sub = container.listen(visibleFlightsProvider(q), (_, _) {});
      addTearDown(sub.close);
      await container.read(flightResultsProvider(q).future);
      expect(container.read(visibleFlightsProvider(q)).value?.length, 2);
      container.read(flightNonStopProvider(q).notifier).toggle();
      expect(container.read(visibleFlightsProvider(q)).value?.map((f) => f.id), ['1']);
      await container.read(flightResultsProvider(q).future);
      expect(repo.searches, 1);
    });
  });

  group('hotels', () {
    test('loads samples, filters, sorts, and hearts are shared', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final search = StaySearch(city: 'Goa', checkIn: DateTime(2027, 1, 10), checkOut: DateTime(2027, 1, 12), rooms: 1, adults: 2);
      final sub = container.listen(visibleHotelsProvider(search), (_, _) {});
      addTearDown(sub.close);
      await container.read(hotelResultsProvider(search).future);
      final filters = container.read(hotelFiltersProvider(search).notifier);
      filters.setSort(HotelSort.low);
      final prices = container.read(visibleHotelsProvider(search)).value!.map((h) => h.price).toList();
      expect(prices, isNotEmpty);
      expect(prices, [...prices]..sort());
      filters.toggleFiveStar();
      expect(container.read(visibleHotelsProvider(search)).value!.every((h) => h.stars == 5), isTrue);

      final id = container.read(visibleHotelsProvider(search)).value!.first.id;
      container.read(likedHotelsProvider.notifier).toggle(id);
      expect(container.read(likedHotelsProvider), {id});
      container.read(likedHotelsProvider.notifier).toggle(id);
      expect(container.read(likedHotelsProvider), isEmpty);
    });
  });

  test('bus price rules: 4% fee plus 18% GST on the fee', () {
    final p = priceBusSeats([500, 500]);
    expect(p.fare, 1000);
    expect(p.fee, closeTo(47.2, 0.01));
    expect(p.total, closeTo(1047.2, 0.01));
  });
}
