import 'package:broget_book/core/theme/motion.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/widgets/airline_logo.dart';
import 'package:broget_book/features/flights/data/models/flight_offer.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class FlightFilterPill extends StatelessWidget {
  const FlightFilterPill({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? bookSoftBlue : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? const Color(0xFFB7D0FF) : bookLine),
        ),
        child: Text(
          label,
          style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w700, color: selected ? bookBlueBright : bookNavy),
        ),
      ),
    );
  }
}

class FlightRow extends StatelessWidget {
  const FlightRow({super.key, required this.flight, required this.onSelect});

  final FlightOffer flight;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onSelect,
        borderRadius: BorderRadius.circular(12),
        child: Ink(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: bookLine),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  AirlineLogo(code: flight.logoCode, name: flight.airline, size: 34),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          flight.airline,
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 12.5, color: bookNavy, height: 1.15),
                        ),
                        Text(
                          flight.code,
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 10.5, color: bookMuted, height: 1.15),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    inr(flight.price),
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w800, color: bookBlueBright, fontSize: 14.5),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  FlightTimeColumn(time: flight.depart, code: flight.fromCode),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Column(
                        children: [
                          Text(
                            flight.duration,
                            style: GoogleFonts.poppins(fontSize: 9.5, fontWeight: FontWeight.w600, color: bookMuted),
                          ),
                          const SizedBox(height: 2),
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(height: 1.2, color: const Color(0xFFD7E0EE)),
                              Container(
                                padding: const EdgeInsets.all(1),
                                color: Colors.white,
                                child: const Icon(Icons.flight_rounded, size: 13, color: bookBlueBright),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            flight.stops == 0 ? 'Non-stop' : '${flight.stops} stop',
                            style: GoogleFonts.poppins(fontSize: 9.5, fontWeight: FontWeight.w600, color: bookMuted),
                          ),
                        ],
                      ),
                    ),
                  ),
                  FlightTimeColumn(time: flight.arrive, code: flight.toCode, end: true),
                ],
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'Select  ›',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 11.5, color: bookBlueBright),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FlightTimeColumn extends StatelessWidget {
  const FlightTimeColumn({super.key, required this.time, required this.code, this.end = false});

  final String time;
  final String code;
  final bool end;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          time,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 17, color: bookNavy),
        ),
        Text(
          code,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 11.5, color: bookMuted),
        ),
      ],
    );
  }
}

/// Placeholder row while fares load, shaped like [FlightRow].
class FlightRowSkeleton extends StatelessWidget {
  const FlightRowSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        child: const Row(
          children: [
            SkeletonBox(width: 40, height: 40, radius: 20),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [SkeletonBox(width: 110, height: 13), SizedBox(height: 8), SkeletonBox(width: 170, height: 16)],
              ),
            ),
            SizedBox(width: 12),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [SkeletonBox(width: 64, height: 18), SizedBox(height: 8), SkeletonBox(width: 44)]),
          ],
        ),
      ),
    );
  }
}
