import 'package:flutter/material.dart';
import 'package:broget_book/core/widgets/booking_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:broget_book/core/state/session_providers.dart';
import 'package:broget_book/features/bus/presentation/widgets/bus_search_widgets.dart';

import 'package:broget_book/features/bus/presentation/pages/bus_checkout_page.dart';
import 'package:broget_book/features/bus/presentation/viewmodels/bus_trips_view_model.dart';
import 'package:broget_book/features/auth/presentation/pages/login_page.dart';
import 'package:broget_book/core/theme/motion.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';

/// The traveller's bus bookings, newest first.
class BusTripsPage extends ConsumerWidget {
  const BusTripsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trips = ref.watch(busTripsProvider);
    final signedIn = ref.watch(signedInProvider);
    final list = trips.value;
    Future<void> refresh() => ref.refresh(busTripsProvider.future).then((_) {}, onError: (_) {});
    Widget body;
    if (!signedIn) {
      body = Center(
        child: EmptyState(
          icon: Icons.lock_outline_rounded,
          title: 'Sign in to see your trips',
          message: 'Your bus tickets are saved to your account.',
          color: bookBus,
          action: 'Sign in',
          // Trips reload by themselves after login (busTripsProvider watches the session).
          onAction: () => Navigator.of(context).push(bookRoute(const LoginPage())),
        ),
      );
    } else if (trips.hasError && list == null) {
      body = Center(
        child: EmptyState.error(trips.error!, color: bookBus, title: 'Could not load trips', onRetry: refresh),
      );
    } else if (list == null) {
      body = ListView(
        padding: const EdgeInsets.all(14),
        children: List.generate(3, (_) => const Padding(padding: EdgeInsets.only(bottom: 12), child: BusRouteSkeleton())),
      );
    } else if (list.isEmpty) {
      body = Center(
        child: EmptyState(
          icon: Icons.confirmation_number_outlined,
          title: 'No bus trips yet',
          message: 'Book a bus and your ticket will show here.',
          color: bookBus,
          action: 'Find buses',
          onAction: () => Navigator.of(context).popUntil((r) => r.isFirst),
        ),
      );
    } else {
      body = RefreshIndicator(
        color: bookBus,
        onRefresh: refresh,
        child: ListView.builder(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
          itemCount: list.length,
          itemBuilder: (context, i) => FadeSlideIn(
            delay: FadeSlideIn.stagger(i),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Pressable(
                scale: 0.98,
                onTap: () => Navigator.of(context).push(bookRoute(BusTicketPage(order: list[i]))),
                child: BusTicketCard(order: list[i]),
              ),
            ),
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: bookWash,
      appBar: AppBar(
        flexibleSpace: const BookAppBarBackground(colors: busHeaderGradient),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.directions_bus_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 6),
            Text(
              'My bus trips',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 16, color: Colors.white),
            ),
          ],
        ),
      ),
      body: HeaderBackdrop(
        colors: busHeaderGradient,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: KeyedSubtree(key: ValueKey('$signedIn-${list?.length}-${trips.hasError}'), child: body),
        ),
      ),
    );
  }
}
