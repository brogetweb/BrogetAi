import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'bus_api.dart';
import 'bus_checkout.dart';
import 'bus_search.dart';
import 'login.dart';
import 'motion.dart';
import 'profile_store.dart';
import 'theme.dart';
import 'travel_ui.dart';

/// The traveller's bus bookings, newest first.
class BusTripsPage extends StatefulWidget {
  const BusTripsPage({super.key});

  @override
  State<BusTripsPage> createState() => _BusTripsPageState();
}

class _BusTripsPageState extends State<BusTripsPage> {
  List<BusOrder>? orders;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!ProfileStore.instance.hasToken) {
      setState(() => orders = null);
      return;
    }
    setState(() => error = null);
    try {
      final list = await BusApi.instance.orders();
      if (mounted) setState(() => orders = list);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = ProfileStore.instance.hasToken;
    final list = orders;
    Widget body;
    if (!signedIn) {
      body = Center(
        child: EmptyState(
          icon: Icons.lock_outline_rounded,
          title: 'Sign in to see your trips',
          message: 'Your bus tickets are saved to your account.',
          color: bookBus,
          action: 'Sign in',
          onAction: () async {
            await Navigator.of(context).push(bookRoute(const LoginPage()));
            if (mounted) _load();
          },
        ),
      );
    } else if (error != null && list == null) {
      body = Center(child: EmptyState(icon: Icons.cloud_off_rounded, title: 'Could not load trips', message: error!, color: bookBus, action: 'Try again', onAction: _load));
    } else if (list == null) {
      body = const Center(child: CircularProgressIndicator(color: bookBus));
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
        onRefresh: _load,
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
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.directions_bus_rounded, color: busDeep, size: 20),
            const SizedBox(width: 6),
            Text('My bus trips', style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 16, color: bookNavy)),
          ],
        ),
      ),
      body: AnimatedSwitcher(duration: const Duration(milliseconds: 300), child: KeyedSubtree(key: ValueKey('$signedIn-${list?.length}-$error'), child: body)),
    );
  }
}
