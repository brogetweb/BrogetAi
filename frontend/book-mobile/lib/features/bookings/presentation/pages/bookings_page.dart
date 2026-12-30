import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:broget_book/app/shell/book_shell.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/widgets/booking_ui.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';
import 'package:broget_book/features/bookings/data/booking_store.dart';
import 'package:broget_book/features/bookings/presentation/widgets/bookings_widgets.dart';

class BookingsPage extends StatelessWidget {
  const BookingsPage({this.showBack = false, super.key});

  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return Scaffold(
      backgroundColor: bookWash,
      appBar: AppBar(
        flexibleSpace: const BookAppBarBackground(),
        leading: (showBack || canPop) ? IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => Navigator.maybePop(context)) : null,
        automaticallyImplyLeading: false,
        title: const Text('My Bookings'),
      ),
      body: HeaderBackdrop(
        child: AnimatedBuilder(
          animation: BookingStore.instance,
          builder: (context, _) {
            final items = BookingStore.instance.items;
            if (items.isEmpty) {
              return Center(
                child: SingleChildScrollView(
                  child: EmptyState(
                    icon: Icons.confirmation_number_outlined,
                    title: 'No trips yet',
                    message: 'Flights you book in the app show up here, with the e-ticket ready to download.',
                    color: bookBlueBright,
                    action: 'Search flights',
                    onAction: () {
                      if (canPop) Navigator.of(context).popUntil((r) => r.isFirst);
                      BookShell.openFlights();
                    },
                  ),
                ),
              );
            }

            return ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(Space.page, Space.lg, Space.page, Space.xl),
              children: [
                Text(
                  '${items.length} flight booking${items.length > 1 ? 's' : ''}',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 12.5, color: Colors.white.withValues(alpha: 0.85)),
                ),
                const SizedBox(height: Space.md),
                StaggeredColumn(children: [for (final b in items) BookingTicketCard(booking: b)]),
              ],
            );
          },
        ),
      ),
    );
  }
}
