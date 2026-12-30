import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:broget_book/app/app.dart';
import 'package:broget_book/features/bookings/data/booking_store.dart';
import 'package:broget_book/features/profile/data/profile_store.dart';

/// Entry point: lock orientation, style the system bars, load saved data, start the app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  await Future.wait([ProfileStore.instance.hydrate(), BookingStore.instance.hydrate()]);
  // ProviderScope holds every Riverpod provider (screen state and caches) for the whole app.
  runApp(const ProviderScope(child: BrogetBookApp()));
}
