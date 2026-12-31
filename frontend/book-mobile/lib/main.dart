import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:broget_book/app/app.dart';
import 'package:broget_book/core/errors/error_boundary.dart';
import 'package:broget_book/features/bookings/data/booking_store.dart';
import 'package:broget_book/features/profile/data/profile_store.dart';

/// Entry point: lock orientation, style the system bars, load saved data, start the app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  installErrorBoundary();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  try {
    await Future.wait([ProfileStore.instance.hydrate(), BookingStore.instance.hydrate()]);
  } catch (error) {
    // Saved data could not be read. Start anyway (signed out, no saved trips) instead of hanging on the splash.
    debugPrint('[app error] startup: ${error.runtimeType}');
  }
  // ProviderScope holds every Riverpod provider (screen state and caches) for the whole app.
  runApp(const ProviderScope(child: BrogetBookApp()));
}
