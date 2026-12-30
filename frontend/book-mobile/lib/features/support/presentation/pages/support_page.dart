import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:broget_book/core/config/app_info.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/theme/motion.dart';
import 'package:broget_book/core/widgets/booking_ui.dart';
import 'package:broget_book/core/widgets/common_widgets.dart';
import 'package:broget_book/features/auth/presentation/pages/change_password_page.dart';
import 'package:broget_book/features/bookings/presentation/pages/bookings_page.dart';
import 'package:broget_book/features/bus/presentation/pages/bus_trips_page.dart';
import 'package:broget_book/features/profile/data/profile_store.dart';
import 'package:broget_book/features/support/presentation/widgets/support_widgets.dart';

/// Help and support: email the team, jump to trips, and common questions.
class SupportPage extends StatelessWidget {
  const SupportPage({super.key});

  static const faqs = [
    (
      'Do I need an account to search?',
      'No. Anyone can search flights and buses and compare fares. You create a free profile only when you are ready to book.',
    ),
    (
      'How do I pay?',
      'Payments go through a secure checkout. You can use UPI, debit or credit cards, net banking and wallets. We never see your card details or UPI PIN.',
    ),
    (
      'Is the price I see the price I pay?',
      'Yes. The full price, with the convenience fee and GST, is shown before you pay. There are no extra charges at the end.',
    ),
    (
      'Where do I find my ticket?',
      'Flight bookings are in My Bookings and bus tickets in My bus trips. Open them any time to see the details and download your e-ticket.',
    ),
    ('Can I pick my bus seat?', 'Yes. Each bus shows a live seat map with lower and upper decks, so you choose the exact seat you want.'),
    (
      'I paid but have no ticket. What now?',
      'Wait a few minutes and open My Bookings again, the ticket is often still being issued. If it does not appear, email us with your booking ID. You will not be charged twice.',
    ),
  ];

  Future<void> _email(BuildContext context) async {
    final uri = Uri(scheme: 'mailto', path: supportEmail, query: 'subject=${Uri.encodeComponent('Help with my booking')}');
    final opened = await launchUrl(uri).catchError((_) => false);
    if (opened) return;
    await Clipboard.setData(const ClipboardData(text: supportEmail));
    BookToasts.info('No email app found. Address copied: $supportEmail', icon: Icons.copy_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = ProfileStore.instance.hasToken;
    return Scaffold(
      backgroundColor: bookWash,
      appBar: AppBar(flexibleSpace: const BookAppBarBackground(), title: const Text('Help and support')),
      body: HeaderBackdrop(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(Space.page, Space.lg, Space.page, Space.xl),
          children: [
            StaggeredColumn(
              children: [
                SupportHero(onEmail: () => _email(context)),
                BookSection(
                  title: 'Quick help',
                  icon: Icons.bolt_rounded,
                  padding: const EdgeInsets.fromLTRB(Space.page, Space.page, Space.page, Space.sm),
                  child: Column(
                    children: [
                      SupportLinkTile(
                        icon: Icons.flight_takeoff_rounded,
                        color: bookBlueBright,
                        title: 'My flight bookings',
                        subtitle: 'Tickets, PNR and e-ticket download',
                        onTap: () => Navigator.push(context, bookRoute(const BookingsPage(showBack: true))),
                      ),
                      SupportLinkTile(
                        icon: Icons.directions_bus_rounded,
                        color: bookBus,
                        title: 'My bus trips',
                        subtitle: 'Seats, boarding point and ticket',
                        onTap: () => Navigator.push(context, bookRoute(const BusTripsPage())),
                      ),
                      if (signedIn)
                        SupportLinkTile(
                          icon: Icons.lock_reset_rounded,
                          color: const Color(0xFF7C3AED),
                          title: 'Change password',
                          subtitle: 'Keep your account safe',
                          onTap: () => Navigator.push(context, bookRoute(const ChangePasswordPage())),
                        ),
                    ],
                  ),
                ),
                BookSection(
                  title: 'Common questions',
                  icon: Icons.help_outline_rounded,
                  padding: const EdgeInsets.fromLTRB(Space.page, Space.page, Space.page, Space.sm),
                  child: Column(
                    children: [
                      for (var i = 0; i < faqs.length; i++) ...[
                        if (i > 0) const Divider(height: 1, color: bookLine),
                        SupportFaqTile(question: faqs[i].$1, answer: faqs[i].$2),
                      ],
                    ],
                  ),
                ),
                const BookNotice('When you write to us, add your PNR or booking ID so we can help faster.'),
                Center(
                  child: Text(
                    'Book by Broget AI  ·  Version $appVersion ($appBuild)',
                    style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w500, color: bookMuted),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
