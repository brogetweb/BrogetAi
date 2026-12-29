import 'package:broget_book/core/network/book_api.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/utils/errors.dart';
import 'package:broget_book/core/widgets/airline_logo.dart';
import 'package:broget_book/core/widgets/booking_ui.dart';
import 'package:broget_book/core/widgets/common_widgets.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';
import 'package:broget_book/features/bookings/data/booking_store.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Ticket-style card for one saved flight booking, with the e-ticket download.
class BookingTicketCard extends StatefulWidget {
  const BookingTicketCard({super.key, required this.booking});
  final BookBooking booking;

  @override
  State<BookingTicketCard> createState() => _BookingTicketCardState();
}

class _BookingTicketCardState extends State<BookingTicketCard> {
  var downloading = false;

  Future<void> _download() async {
    setState(() => downloading = true);
    try {
      await BookApi.instance.saveAndOpenTicketPdf(widget.booking);
    } catch (e) {
      BookToasts.error(friendlyError(e));
    } finally {
      if (mounted) setState(() => downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.booking;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: bookLine),
        boxShadow: bookShadowSoft,
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.page, Space.page, Space.page, Space.md),
            child: Column(
              children: [
                Row(
                  children: [
                    AirlineLogo(code: b.airlineCode, name: b.airline, size: 40),
                    const SizedBox(width: Space.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            b.airline,
                            style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 14, color: bookNavy),
                          ),
                          Text(
                            '${b.flightCode}  ·  ${b.cabin}',
                            style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 11, color: bookMuted),
                          ),
                        ],
                      ),
                    ),
                    const Pill('Confirmed', color: Color(0xFF059669), icon: Icons.check_circle_rounded),
                  ],
                ),
                const SizedBox(height: Space.lg),
                Row(
                  children: [
                    BookingCity(code: b.fromCode, time: b.depart),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: Space.md),
                        child: Column(
                          children: [
                            Text(
                              b.duration,
                              style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w600, color: bookMuted),
                            ),
                            const SizedBox(height: Space.xs),
                            Row(
                              children: [
                                Expanded(child: Container(height: 1.2, color: const Color(0xFFD7E0EE))),
                                const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: Space.xs),
                                  child: Icon(Icons.flight_rounded, size: 16, color: bookBlueBright),
                                ),
                                Expanded(child: Container(height: 1.2, color: const Color(0xFFD7E0EE))),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    BookingCity(code: b.toCode, time: b.arrive, end: true),
                  ],
                ),
              ],
            ),
          ),
          const _Perforation(),
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.page, Space.md, Space.page, Space.page),
            child: Column(
              children: [
                Row(children: [_Info('Date', prettyDate(b.date)), _Info('PNR', b.pnr.isEmpty ? 'Pending' : b.pnr), _Info('Paid', inr(b.total), end: true)]),
                const SizedBox(height: Space.md),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        b.travellerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600, color: bookMuted),
                      ),
                    ),
                    const SizedBox(width: Space.sm),
                    SizedBox(
                      height: 38,
                      child: FilledButton.icon(
                        onPressed: downloading ? null : _download,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          backgroundColor: bookSoftBlue,
                          foregroundColor: bookBlueBright,
                        ),
                        icon: downloading
                            ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.download_rounded, size: 17),
                        label: Text('E-ticket', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 12.5)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info(this.label, this.value, {this.end = false});
  final String label;
  final String value;
  final bool end;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(fontSize: 10, color: bookMuted, fontWeight: FontWeight.w600),
        ),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(fontSize: 12, color: bookNavy, fontWeight: FontWeight.w800),
        ),
      ],
    ),
  );
}

class _Perforation extends StatelessWidget {
  const _Perforation();

  @override
  Widget build(BuildContext context) {
    Widget notch(bool left) => Container(
      width: 10,
      height: 20,
      decoration: BoxDecoration(
        color: bookWash,
        borderRadius: left ? const BorderRadius.horizontal(right: Radius.circular(10)) : const BorderRadius.horizontal(left: Radius.circular(10)),
      ),
    );
    return SizedBox(
      height: 20,
      child: Row(
        children: [
          notch(true),
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) => Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate((c.maxWidth / 9).floor(), (_) => Container(width: 4, height: 1.5, color: bookLine)),
              ),
            ),
          ),
          notch(false),
        ],
      ),
    );
  }
}

class BookingCity extends StatelessWidget {
  const BookingCity({super.key, required this.code, required this.time, this.end = false});

  final String code;
  final String time;
  final bool end;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          time,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 18, color: bookNavy, height: 1.2),
        ),
        Text(
          code,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 12, color: bookMuted),
        ),
      ],
    );
  }
}
