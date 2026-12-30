import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:broget_book/app/shell/book_shell.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/theme/motion.dart';
import 'package:broget_book/core/widgets/airline_logo.dart';
import 'package:broget_book/core/widgets/booking_ui.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';
import 'package:broget_book/features/auth/presentation/pages/login_page.dart';
import 'package:broget_book/features/bookings/data/booking_store.dart';
import 'package:broget_book/features/bookings/presentation/pages/bookings_page.dart';
import 'package:broget_book/features/profile/data/profile_store.dart';

/// Flight bookings that have not flown yet, soonest first. Drives the bell and the Updates screen.
List<BookBooking> upcomingBookings() {
  final today = dayOnly(DateTime.now());
  final list = BookingStore.instance.items.where((b) {
    final d = DateTime.tryParse(b.date);
    return d != null && !dayOnly(d).isBefore(today);
  }).toList()..sort((a, b) => a.date.compareTo(b.date));
  return list;
}

/// "Today", "Tomorrow" or "In 5 days".
String daysUntil(String iso) {
  final d = DateTime.tryParse(iso);
  if (d == null) return '';
  final n = dayOnly(d).difference(dayOnly(DateTime.now())).inDays;
  return switch (n) {
    0 => 'Today',
    1 => 'Tomorrow',
    _ => 'In $n days',
  };
}

/// Trip reminders and account notes.
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bookWash,
      appBar: AppBar(flexibleSpace: const BookAppBarBackground(), title: const Text('Updates')),
      body: HeaderBackdrop(
        child: AnimatedBuilder(
          animation: Listenable.merge([BookingStore.instance, ProfileStore.instance]),
          builder: (context, _) {
            final trips = upcomingBookings();
            final signedIn = ProfileStore.instance.hasToken;
            if (trips.isEmpty && signedIn) {
              return EmptyState(
                icon: Icons.notifications_none_rounded,
                title: 'You are all caught up',
                message: 'Reminders for your upcoming trips will show here.',
                color: bookBlueBright,
                action: 'Search flights',
                onAction: () {
                  Navigator.of(context).popUntil((r) => r.isFirst);
                  BookShell.openFlights();
                },
              );
            }
            return ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(Space.page, Space.lg, Space.page, Space.xl),
              children: [
                StaggeredColumn(
                  gap: Space.md,
                  children: [
                    if (!signedIn)
                      UpdateCard(
                        icon: Icons.person_outline_rounded,
                        color: bookOrange,
                        title: 'Sign in to keep your trips',
                        body: 'Bus tickets and your profile are saved to your account.',
                        action: 'Sign in',
                        onTap: () => Navigator.push(context, bookRoute(const LoginPage())),
                      ),
                    if (trips.isNotEmpty)
                      Text(
                        'Upcoming trips',
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 12.5, color: Colors.white.withValues(alpha: 0.85)),
                      ),
                    for (final b in trips) TripReminderCard(booking: b),
                    if (trips.isNotEmpty) const TravelChecklistCard(),
                    if (trips.isEmpty && !signedIn) const BookNotice('Reminders for your upcoming flights will show here after you book.'),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Reminder for one upcoming flight.
class TripReminderCard extends StatelessWidget {
  const TripReminderCard({super.key, required this.booking});
  final BookBooking booking;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final when = daysUntil(b.date);
    final soon = when == 'Today' || when == 'Tomorrow';
    return Pressable(
      scale: 0.98,
      onTap: () => Navigator.push(context, bookRoute(const BookingsPage(showBack: true))),
      child: BookSection(
        child: Row(
          children: [
            AirlineLogo(code: b.airlineCode, name: b.airline, size: 42),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RouteLabel(b.fromCode, b.toCode, size: 14, weight: FontWeight.w800),
                  const SizedBox(height: 2),
                  Text(
                    '${prettyDate(b.date)}  ·  ${b.depart}',
                    style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w500, color: bookMuted),
                  ),
                  Text(
                    b.pnr.isEmpty ? b.airline : '${b.airline}  ·  PNR ${b.pnr}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w500, color: bookMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Space.sm),
            Pill(when, color: soon ? bookOrange : bookBlueBright, solid: soon),
          ],
        ),
      ),
    );
  }
}

/// General note with an action, such as Sign in.
class UpdateCard extends StatelessWidget {
  const UpdateCard({super.key, required this.icon, required this.color, required this.title, required this.body, required this.action, required this.onTap});

  final IconData icon;
  final Color color;
  final String title;
  final String body;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BookSection(
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 21),
          ),
          const SizedBox(width: Space.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 13.5, color: bookNavy),
                ),
                Text(
                  body,
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 11.5, color: bookMuted, height: 1.35),
                ),
              ],
            ),
          ),
          TextButton(onPressed: onTap, child: Text(action)),
        ],
      ),
    );
  }
}

/// Short "before you fly" checklist shown under upcoming trips.
class TravelChecklistCard extends StatelessWidget {
  const TravelChecklistCard({super.key});

  static const _items = [
    (Icons.badge_outlined, 'Carry a government photo ID', 'The name must match your ticket.'),
    (Icons.phone_android_rounded, 'Web check-in on the airline site', 'Most airlines open it 48 hours before.'),
    (Icons.schedule_rounded, 'Reach the airport 2 hours early', 'Bag drop closes about 45 minutes before.'),
    (Icons.luggage_outlined, 'Check your bag limits', 'Shown on your e-ticket and flight details.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Space.lg),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: bookLine),
        boxShadow: bookShadowSoft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(color: const Color(0xFFE8F8EF), borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.checklist_rounded, size: 18, color: Color(0xFF059669)),
              ),
              const SizedBox(width: Space.md),
              Text(
                'Before you fly',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 14, color: bookNavy),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          for (final (icon, title, hint) in _items)
            Padding(
              padding: const EdgeInsets.only(top: Space.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(icon, size: 18, color: bookBlueBright),
                  ),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 12.5, color: bookNavy),
                        ),
                        Text(
                          hint,
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 11, color: bookMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
