import 'dart:convert';
import 'dart:io';

import 'package:broget_book/features/bus/data/models/bus_models.dart';
import 'package:broget_book/features/bus/presentation/pages/bus_checkout_page.dart';
import 'package:broget_book/features/bus/presentation/pages/bus_results_page.dart';
import 'package:broget_book/features/bus/presentation/pages/bus_search_page.dart';
import 'package:broget_book/features/bus/presentation/pages/bus_seats_page.dart';
import 'package:broget_book/features/hotels/presentation/pages/hotel_search_page.dart';
import 'package:broget_book/app/shell/book_shell.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Renders the bus and hotel screens on a phone-sized surface. Any layout overflow fails the test.
Future<void> _phone(WidgetTester tester, Widget page, {Size size = const Size(390, 844)}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(theme: bookTheme(), home: page),
    ),
  );
}

Future<void> _settle(WidgetTester tester, [int ms = 1500]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

BusSeatMap _fixture() => BusSeatMap.fromJson(Map<String, dynamic>.from(jsonDecode(File('test/fixtures/seatmap.json').readAsStringSync()) as Map));

void main() {
  testWidgets('Hotels: search, results, detail and reserve sheet', (tester) async {
    await _phone(tester, const HotelSearchPage());
    await _settle(tester);
    expect(find.text('Search Hotels'), findsOneWidget);

    await tester.tap(find.text('Search Hotels'));
    await _settle(tester, 2000);
    expect(find.text('Hotels in Goa'), findsOneWidget);
    expect(find.text('View rooms'), findsWidgets);

    await tester.tap(find.text('View rooms').first);
    await _settle(tester, 1500);
    expect(find.text('Choose your room'), findsOneWidget);

    await tester.tap(find.text('Reserve'));
    await _settle(tester, 1000);
    expect(find.text('Got it'), findsOneWidget);
  });

  testWidgets('Buses: seat map from real data draws, seats can be picked', (tester) async {
    final map = _fixture();
    await _phone(
      tester,
      BusSeatsPage(
        searchId: 'x',
        bus: map.bus,
        from: const BusCity('5', 'Vijayawada'),
        to: const BusCity('3', 'Hyderabad'),
        date: DateTime(2026, 12, 26),
        preloaded: map,
      ),
    );
    await _settle(tester);
    expect(find.text('Lower deck'), findsOneWidget);
    final free = map.seats.firstWhere((s) => s.available && s.deck == 'lower' && !s.ladies);
    await tester.tap(find.text(free.number).first);
    await _settle(tester, 800);
    expect(find.text('Continue'), findsOneWidget);

    await tester.tap(find.text('Upper deck'));
    await _settle(tester, 800);
  });

  testWidgets('Buses: checkout page lays out with stops and passengers', (tester) async {
    final map = _fixture();
    final seats = map.seats.where((s) => s.available).take(2).toList();
    await _phone(
      tester,
      BusCheckoutPage(
        searchId: 'x',
        map: map,
        seats: seats,
        from: const BusCity('5', 'Vijayawada'),
        to: const BusCity('3', 'Hyderabad'),
        date: DateTime(2026, 12, 26),
      ),
      size: const Size(360, 740),
    );
    await _settle(tester);
    expect(find.text('Boarding point'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Passenger 2'), 300, scrollable: find.byType(Scrollable).first);
    await _settle(tester, 600);
    expect(find.text('Passenger 2'), findsOneWidget);
    await tester.tap(find.textContaining('Book'));
    await _settle(tester, 600);
  });

  testWidgets('Buses: results list with filters', (tester) async {
    final map = _fixture();
    final buses = [
      map.bus,
      BusTrip.fromJson({
        'id': '9',
        'operator': 'Night Rider Travels',
        'type': 'AC Sleeper (2+1)',
        'ac': true,
        'sleeper': true,
        'seater': false,
        'depart': '10:45 PM',
        'arrive': '06:10 AM',
        'durationMinutes': 445,
        'seatsLeft': 5,
        'fromPrice': 1299,
      }),
    ];
    await _phone(
      tester,
      BusResultsPage(
        from: const BusCity('5', 'Vijayawada'),
        to: const BusCity('3', 'Hyderabad'),
        date: DateTime.now().add(const Duration(days: 1)),
        preloaded: BusSearchResult(searchId: 'x', environment: 'uat', buses: buses),
      ),
    );
    await _settle(tester);
    expect(find.text('2 buses found'), findsOneWidget);
    await tester.tap(find.text('AC').first);
    await _settle(tester, 800);
    expect(find.text('1 bus found'), findsOneWidget);
  });

  testWidgets('Buses tab renders (offline shows a friendly state)', (tester) async {
    await _phone(tester, const BusSearchPage(), size: const Size(360, 740));
    await _settle(tester, 2000);
    expect(find.text('Search Buses'), findsOneWidget);
  });

  testWidgets('Home shows Flights, Buses, Hotels and tabs switch smoothly', (tester) async {
    await _phone(tester, const BookShell(), size: const Size(360, 740));
    await _settle(tester, 1500);
    expect(find.text('Flights'), findsWidgets);
    await tester.tap(find.text('Buses').first);
    await _settle(tester, 1200);
    expect(find.text('Search Buses'), findsOneWidget);
    await tester.tap(find.text('Hotels').last);
    await _settle(tester, 1200);
    expect(find.text('Search Hotels'), findsOneWidget);
  });
}
