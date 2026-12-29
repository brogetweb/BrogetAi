import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:broget_book/features/bookings/presentation/pages/bookings_page.dart';
import 'package:broget_book/features/bus/presentation/pages/bus_search_page.dart';
import 'package:broget_book/features/home/presentation/pages/home_page.dart';
import 'package:broget_book/features/hotels/presentation/pages/hotel_search_page.dart';
import 'package:broget_book/app/shell/widgets/book_shell_widgets.dart';

class BookShell extends StatefulWidget {
  const BookShell({super.key});

  /// 0 Home · 1 Buses · 2 Hotels · 3 Profile
  static final ValueNotifier<int> tabRequest = ValueNotifier(0);
  static final ValueNotifier<int> bookingsRequest = ValueNotifier(0);

  static void openHome() => _setTab(0);
  static void openFlights() => openHome();
  static void openBuses() => _setTab(1);
  static void openHotels() => _setTab(2);
  static void openProfile() => _setTab(3);

  /// Opens My Bookings as a pushed screen (hamburger / post-pay).
  static void openBookings() => bookingsRequest.value++;

  static void _setTab(int index) {
    if (tabRequest.value == index) {
      tabRequest.value = -1;
    }
    tabRequest.value = index;
  }

  @override
  State<BookShell> createState() => _BookShellState();
}

class _BookShellState extends State<BookShell> {
  var tab = 0;

  @override
  void initState() {
    super.initState();
    BookShell.tabRequest.addListener(_onTabRequest);
    BookShell.bookingsRequest.addListener(_onBookingsRequest);
  }

  @override
  void dispose() {
    BookShell.tabRequest.removeListener(_onTabRequest);
    BookShell.bookingsRequest.removeListener(_onBookingsRequest);
    super.dispose();
  }

  void _onTabRequest() {
    final next = BookShell.tabRequest.value;
    if (next < 0 || next == tab || !mounted) return;
    setState(() => tab = next);
  }

  void _onBookingsRequest() {
    if (!mounted) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BookingsPage(showBack: true)));
  }

  @override
  Widget build(BuildContext context) {
    const pages = [BookHomePage(), BusSearchPage(), HotelSearchPage(), ShellProfileTab()];

    return Scaffold(
      body: Stack(
        children: [for (var i = 0; i < pages.length; i++) ShellTabLayer(active: i == tab, child: pages[i])],
      ),
      bottomNavigationBar: ShellBottomBar(
        index: tab,
        onChanged: (value) {
          if (value != tab) HapticFeedback.selectionClick();
          setState(() => tab = value);
        },
      ),
    );
  }
}
