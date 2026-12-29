import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/widgets/airline_logo.dart';
import 'package:broget_book/core/widgets/booking_ui.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';
import 'package:broget_book/features/flights/data/models/flight_offer.dart';
import 'package:broget_book/features/flights/presentation/pages/passenger_form_page.dart';
import 'package:broget_book/features/flights/presentation/widgets/flight_detail_widgets.dart';
import 'package:broget_book/features/profile/presentation/pages/profile_page.dart';

class FlightDetailPage extends StatelessWidget {
  const FlightDetailPage({required this.flight, required this.date, required this.cabin, required this.travellers, super.key});

  final FlightOffer flight;
  final String date;
  final String cabin;
  final int travellers;

  @override
  Widget build(BuildContext context) {
    final taxes = flight.taxes > 0 ? flight.taxes : (flight.price * 0.12).round();
    final base = flight.baseFare > 0 ? flight.baseFare : flight.price - taxes;
    final perPerson = flight.price > 0 ? flight.price : base + taxes;
    // The server checks this against the fare it showed, times the number of travellers.
    final total = perPerson * travellers;
    final people = '$travellers traveller${travellers > 1 ? 's' : ''}';

    return Scaffold(
      backgroundColor: bookWash,
      appBar: AppBar(
        flexibleSpace: const BookAppBarBackground(),
        title: const Text('Flight details'),
        bottom: const BookingSteps(steps: flightSteps, current: 0),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: Space.pageInsets,
        children: [
          StaggeredColumn(
            children: [
              FlightSummaryCard(flight: flight, date: date, cabin: cabin, travellers: travellers),
              BookSection(
                title: 'Baggage and fare rules',
                subtitle: 'Per traveller, as given by the airline',
                icon: Icons.luggage_rounded,
                child: Column(
                  children: [
                    FlightMeta(Icons.work_outline_rounded, 'Cabin bag', flight.cabinBaggage),
                    const SizedBox(height: Space.md),
                    FlightMeta(Icons.luggage_outlined, 'Check-in bag', flight.checkInBaggage),
                    const SizedBox(height: Space.md),
                    FlightMeta(
                      flight.refundable ? Icons.verified_outlined : Icons.block_rounded,
                      'Cancellation',
                      flight.refundable ? 'Refundable' : 'Non-refundable',
                      valueColor: flight.refundable ? const Color(0xFF059669) : const Color(0xFFDC2626),
                    ),
                  ],
                ),
              ),
              BookSection(
                title: 'Fare summary',
                icon: Icons.receipt_long_rounded,
                child: Column(
                  children: [
                    FareLine('Base fare', inr(base), hint: 'per traveller'),
                    FareLine('Taxes and airline fees', inr(taxes), hint: 'per traveller'),
                    if (travellers > 1) FareLine('Travellers', '$travellers x ${inr(perPerson)}'),
                    const SectionDivider(vertical: Space.sm),
                    FareLine('Total', inr(total), strong: true, accent: bookBlueBright),
                  ],
                ),
              ),
              const BookNotice('Keep a government ID ready. Names must match the ID exactly.'),
            ],
          ),
        ],
      ),
      bottomNavigationBar: BookBottomBar(
        caption: 'Total for $people',
        amount: inr(total),
        note: 'Fee added at review',
        action: GradientCta(
          label: 'Continue',
          colors: flightGradient,
          onTap: () async {
            final ok = await ensureProfileForBooking(context);
            if (!ok || !context.mounted) return;
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PassengerFormPage(flight: flight, date: date, cabin: cabin, travellers: travellers, base: base, taxes: taxes, total: total),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Airline, date and the departure to arrival line. Used on the detail and review steps.
class FlightSummaryCard extends StatelessWidget {
  const FlightSummaryCard({required this.flight, required this.date, required this.cabin, required this.travellers, this.trailing, super.key});

  final FlightOffer flight;
  final String date;
  final String cabin;
  final int travellers;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return BookSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AirlineLogo(code: flight.logoCode, name: flight.airline, size: 44),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      flight.airline,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 15, color: bookNavy),
                    ),
                    Text(
                      '${flight.code}  ·  $cabin',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 11.5, color: bookMuted),
                    ),
                  ],
                ),
              ),
              trailing ?? Pill(flight.stops == 0 ? 'Non-stop' : '${flight.stops} stop', color: const Color(0xFF059669)),
            ],
          ),
          const SectionDivider(vertical: Space.lg),
          Row(
            children: [
              FlightLeg(time: flight.depart, code: flight.fromCode),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.md),
                  child: Column(
                    children: [
                      Text(
                        flight.duration,
                        style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: bookMuted),
                      ),
                      const SizedBox(height: Space.xs),
                      Row(
                        children: [
                          _end(),
                          Expanded(child: Container(height: 1.4, color: const Color(0xFFD7E0EE))),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: Space.xs),
                            child: Icon(Icons.flight_rounded, size: 18, color: bookBlueBright),
                          ),
                          Expanded(child: Container(height: 1.4, color: const Color(0xFFD7E0EE))),
                          _end(),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              FlightLeg(time: flight.arrive, code: flight.toCode, end: true),
            ],
          ),
          const SizedBox(height: Space.lg),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 10),
            decoration: BoxDecoration(color: bookField, borderRadius: BorderRadius.circular(12)),
            child: Row(
              children: [
                const Icon(Icons.calendar_today_rounded, size: 14, color: bookBlueBright),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Text(
                    prettyDate(date),
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 12, color: bookNavy),
                  ),
                ),
                const Icon(Icons.person_outline_rounded, size: 15, color: bookBlueBright),
                const SizedBox(width: Space.xs),
                Text(
                  '$travellers traveller${travellers > 1 ? 's' : ''}',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 12, color: bookNavy),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _end() => Container(
    width: 7,
    height: 7,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: bookBlueBright, width: 1.6),
    ),
  );
}
