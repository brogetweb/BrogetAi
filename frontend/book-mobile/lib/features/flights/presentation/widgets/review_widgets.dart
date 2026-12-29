import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/widgets/booking_ui.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';
import 'package:broget_book/features/flights/data/models/passenger.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Name, type and (for the lead) contact of one traveller on the review step.
class FlightTravellerRow extends StatelessWidget {
  const FlightTravellerRow({super.key, required this.passenger, this.lead = false});

  final Passenger passenger;
  final bool lead;

  @override
  Widget build(BuildContext context) {
    final p = passenger;
    final contact = [p.email, p.phone].where((v) => v.trim().isNotEmpty).join('  ·  ');
    return Row(
      children: [
        InitialsAvatar(p.fullName),
        const SizedBox(width: Space.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${p.title} ${p.fullName}'.trim(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 13.5, color: bookNavy),
              ),
              Text(
                [p.typeLabel, if (p.dob != null) 'Born ${formatDob(p.dob)}'].join('  ·  '),
                style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 11, color: bookMuted),
              ),
              if (lead && contact.isNotEmpty)
                Text(
                  contact,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 11, color: bookMuted),
                ),
            ],
          ),
        ),
        if (lead) const Pill('Lead'),
      ],
    );
  }
}

/// Shown once the ticket is confirmed.
class FlightBookedDialog extends StatelessWidget {
  const FlightBookedDialog({
    super.key,
    required this.name,
    required this.pnr,
    required this.from,
    required this.to,
    required this.amount,
    required this.pdfOpened,
    required this.onDone,
  });

  final String name;
  final String pnr;
  final String from;
  final String to;
  final String amount;
  final bool pdfOpened;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: Space.xl),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.xl, Space.xl, Space.xl, Space.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFECFDF5)),
              child: const Icon(Icons.check_circle_rounded, size: 40, color: Color(0xFF059669)),
            ),
            const SizedBox(height: Space.lg),
            Text(
              'Booking confirmed',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 19, color: bookNavy),
            ),
            const SizedBox(height: Space.xs),
            Text(
              'Have a great trip, $name!',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 12.5, color: bookMuted),
            ),
            const SizedBox(height: Space.lg),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(Space.md),
              decoration: BoxDecoration(
                color: bookField,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: bookLine),
              ),
              child: Column(
                children: [
                  Text(
                    'PNR',
                    style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w600, color: bookMuted),
                  ),
                  Text(
                    pnr,
                    style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.w800, color: bookNavy, letterSpacing: 2),
                  ),
                  const SizedBox(height: Space.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      RouteLabel(from, to, size: 12.5),
                      Text(
                        '  ·  $amount',
                        style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w700, color: bookNavy),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: Space.md),
            Text(
              pdfOpened ? 'Your e-ticket PDF is open. It is also saved in My Bookings.' : 'You can download the e-ticket from My Bookings.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(fontSize: 11.5, color: bookMuted, height: 1.4),
            ),
            const SizedBox(height: Space.lg),
            GradientCta(label: 'Go to My Bookings', colors: flightGradient, onTap: onDone, height: 50),
          ],
        ),
      ),
    );
  }
}
