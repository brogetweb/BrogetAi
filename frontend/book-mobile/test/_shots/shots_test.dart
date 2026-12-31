// Screenshot harness (not part of the normal suite). Run with:
//   flutter test test/_shots --dart-define=SHOTS=<out dir> --dart-define=FONTS=<dir with Poppins ttf>
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:broget_book/app/onboarding/onboarding_page.dart';
import 'package:broget_book/app/shell/book_shell.dart';
import 'package:broget_book/app/splash/splash_page.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/features/bus/presentation/pages/bus_trips_page.dart';
import 'package:broget_book/core/widgets/toast.dart';
import 'package:broget_book/features/auth/presentation/pages/login_page.dart';
import 'package:broget_book/features/bookings/data/booking_store.dart';
import 'package:broget_book/features/bookings/presentation/pages/bookings_page.dart';
import 'package:broget_book/features/bus/data/models/bus_models.dart';
import 'package:broget_book/features/bus/presentation/pages/bus_checkout_page.dart';
import 'package:broget_book/features/bus/presentation/pages/bus_seats_page.dart';
import 'package:broget_book/features/flights/data/models/flight_offer.dart';
import 'package:broget_book/features/flights/data/models/passenger.dart';
import 'package:broget_book/features/flights/presentation/pages/flight_detail_page.dart';
import 'package:broget_book/features/flights/presentation/pages/passenger_form_page.dart';
import 'package:broget_book/features/flights/presentation/pages/payment_page.dart';
import 'package:broget_book/features/flights/presentation/pages/review_page.dart';
import 'package:broget_book/features/profile/data/profile_store.dart';
import 'package:broget_book/features/profile/presentation/pages/profile_page.dart';
import 'package:flutter/material.dart';
import 'package:broget_book/features/auth/presentation/pages/change_password_page.dart';
import 'package:broget_book/features/notifications/presentation/pages/notifications_page.dart';
import 'package:broget_book/features/support/presentation/pages/support_page.dart';
import 'package:broget_book/features/bus/presentation/pages/bus_search_page.dart';
import 'package:broget_book/features/hotels/presentation/pages/hotel_search_page.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _out = String.fromEnvironment('SHOTS');
const _fonts = String.fromEnvironment('FONTS');
const _only = String.fromEnvironment('ONLY');

Future<void> _loadFonts() async {
  const weights = {'regular': 'Regular', '500': 'Medium', '600': 'SemiBold', '700': 'Bold', '800': 'ExtraBold'};
  for (final e in weights.entries) {
    final bytes = File('$_fonts/Poppins-${e.value}.ttf').readAsBytesSync();
    final loader = FontLoader('Poppins_${e.key}')..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
  const flutterRoot = 'D:/dev/flutter';
  final icons = File('$flutterRoot/bin/cache/artifacts/material_fonts/materialicons-regular.otf').readAsBytesSync();
  await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.view(icons.buffer)))).load();
}

final _key = GlobalKey();

Future<void> _shot(WidgetTester tester, String name, Widget page, {int settleMs = 1600, Future<void> Function()? act, double height = 844}) async {
  if (_only.isNotEmpty && !_only.split(',').contains(name)) return;
  tester.view.physicalSize = Size(390, height) * 2;
  tester.view.devicePixelRatio = 2;
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      child: RepaintBoundary(
        key: _key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: bookTheme(),
          builder: (context, child) => Stack(children: [child!, const BookToastLayer()]),
          home: page,
        ),
      ),
    ),
  );
  for (var i = 0; i < settleMs ~/ 100; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  if (act != null) {
    await act();
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
  // Let asset images finish decoding (real async work) before capture.
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.runAsync(() async {
    final boundary = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 5));
}

BusSeatMap _fixture() => BusSeatMap.fromJson(Map<String, dynamic>.from(jsonDecode(File('test/fixtures/seatmap.json').readAsStringSync()) as Map));

const _flight = FlightOffer(
  id: 'f1',
  airline: 'IndiGo',
  airlineCode: '6E',
  code: '6E 2134',
  fromCode: 'DEL',
  toCode: 'BOM',
  depart: '06:10',
  arrive: '08:25',
  duration: '2h 15m',
  stops: 0,
  price: 5420,
  baseFare: 4600,
  taxes: 820,
);

void main() {
  setUpAll(() async {
    if (_out.isEmpty) return;
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
    Directory(_out).createSync(recursive: true);
  });

  testWidgets('shots', skip: _out.isEmpty, (tester) async {
    final booking = BookBooking(
      id: 'r1',
      pnr: 'X7K2QP',
      airline: 'IndiGo',
      airlineCode: '6E',
      flightCode: '6E 2134',
      fromCode: 'DEL',
      toCode: 'BOM',
      date: '2027-01-12',
      depart: '06:10',
      arrive: '08:25',
      duration: '2h 15m',
      total: 5890,
      travellerName: 'Mr Rahul Sharma',
      createdAt: DateTime(2026, 12, 20),
    );
    SharedPreferences.setMockInitialValues({
      'book_access': 'tok',
      'book_profile': jsonEncode(const BookProfile(fullName: 'Rahul Sharma', email: 'rahul@example.com', phone: '9876543210').toJson()),
      'book_bookings': jsonEncode([booking.toJson()]),
    });
    await tester.runAsync(() async {
      await ProfileStore.instance.hydrate();
      await BookingStore.instance.hydrate();
    });

    final map = _fixture();
    const from = BusCity('5', 'Vijayawada');
    const to = BusCity('3', 'Hyderabad');
    final date = DateTime(2027, 1, 12);
    final free = map.seats.where((s) => s.available && s.deck == 'lower' && !s.ladies).take(2).toList();

    await _shot(
      tester,
      'bus_seats',
      BusSeatsPage(searchId: 'x', bus: map.bus, from: from, to: to, date: date, preloaded: map),
      act: () async {
        for (final s in free) {
          await tester.tap(find.text(s.number).first);
          await tester.pump(const Duration(milliseconds: 200));
        }
      },
    );
    await _shot(tester, 'bus_checkout', BusCheckoutPage(searchId: 'x', map: map, seats: free, from: from, to: to, date: date), height: 1900);
    await _shot(
      tester,
      'bus_stop_sheet',
      BusCheckoutPage(searchId: 'x', map: map, seats: free, from: from, to: to, date: date),
      act: () async {
        await tester.tap(find.text('Boarding point'));
      },
    );
    await _shot(
      tester,
      'bus_ticket',
      BusTicketPage(
        order: BusOrder(
          requestId: 'r',
          status: 'ticketed',
          testBooking: true,
          total: 1260,
          netFare: 1200,
          fee: 60,
          pnr: 'TS88123',
          fromCity: 'Vijayawada',
          toCity: 'Hyderabad',
          date: '2027-01-12',
          operatorName: map.bus.operatorName,
          type: map.bus.type,
          depart: '21:30',
          arrive: '05:10',
          boarding: 'Benz Circle',
          dropping: 'Ameerpet',
          seats: free.map((s) => s.number).toList(),
          travellerName: 'Rahul Sharma',
          hasRazorpay: false,
          holdUntil: null,
        ),
      ),
      height: 1000,
    );
    await _shot(tester, 'flight_detail', const FlightDetailPage(flight: _flight, date: '2027-01-12', cabin: 'Economy', travellers: 2), height: 1200);
    await _shot(
      tester,
      'passengers',
      const PassengerFormPage(flight: _flight, date: '2027-01-12', cabin: 'Economy', travellers: 2, base: 9200, taxes: 1640, total: 10840),
      height: 1700,
    );
    await _shot(
      tester,
      'review',
      ReviewPage(
        flight: _flight,
        date: '2027-01-12',
        cabin: 'Economy',
        travellers: 2,
        base: 9200,
        taxes: 1640,
        total: 10840,
        passengers: [
          Passenger(firstName: 'Rahul', lastName: 'Sharma', email: 'rahul@example.com', phone: '9876543210'),
          Passenger(title: 'Ms', firstName: 'Priya', lastName: 'Sharma', gender: 'Female'),
        ],
      ),
      height: 1100,
    );
    await _shot(
      tester,
      'payment',
      const FlightPaymentPage(
        amount: 11320,
        quote: {'netFare': 10840, 'markup': 434, 'gst': 78, 'markupPercent': 4, 'total': 11320},
        demo: false,
        paymentUrl: '',
        checkoutUrl: '',
        requestId: 'r',
        routeLabel: 'DEL to BOM',
        airline: 'IndiGo',
      ),
      height: 1000,
    );
    await _shot(tester, 'bookings', const BookingsPage(), height: 900);
    await _shot(tester, 'profile', const ProfilePage(), height: 1300);
    await _shot(tester, 'support', const SupportPage(), height: 1500);
    await _shot(tester, 'change_password', const ChangePasswordPage(), height: 900);
    await _shot(tester, 'notifications', const NotificationsPage(), height: 900);
    await tester.runAsync(() async {
      await ProfileStore.instance.clear();
      SharedPreferences.setMockInitialValues({});
      await BookingStore.instance.hydrate();
    });
    await _shot(tester, 'bookings_empty', const BookingsPage(), height: 800);
    await _shot(tester, 'login', const LoginPage(), height: 900);
    await _shot(tester, 'create_profile', const CreateProfilePage(), height: 1200);
    await _shot(tester, 'splash', const SplashPage(), settleMs: 1200);
    await _shot(tester, 'onboarding', const OnboardingPage(), height: 844);
    await _shot(tester, 'home', const BookShell(), settleMs: 2500, height: 1500);
    await _shot(tester, 'bus_trips', const BusTripsPage(), height: 844);
    await _shot(tester, 'bus_search', const Scaffold(body: BusSearchPage()), settleMs: 2000, height: 1400);
    await _shot(tester, 'hotel_search', const Scaffold(body: HotelSearchPage()), settleMs: 2000, height: 1400);
    await _shot(tester, 'notifications_out', const NotificationsPage(), height: 844);
    await _shot(
      tester,
      'toast',
      const Scaffold(body: SizedBox()),
      settleMs: 200,
      act: () async {
        BookToasts.error('Enter the age for seat 12.');
      },
      height: 300,
    );
  });
}
