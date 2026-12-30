import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/theme/motion.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';
import 'package:broget_book/features/hotels/data/models/hotel_models.dart';
import 'package:broget_book/features/hotels/data/repositories/hotel_repository.dart';
import 'package:broget_book/features/hotels/presentation/pages/hotel_search_page.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class HotelStayStrip extends StatelessWidget {
  const HotelStayStrip({super.key, required this.search});
  final StaySearch search;

  @override
  Widget build(BuildContext context) {
    Widget col(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(fontSize: 10, color: bookMuted, fontWeight: FontWeight.w600),
          ),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(fontSize: 12.5, color: bookNavy, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: bookShadowSoft),
      child: Row(
        children: [
          col('Check-in', shortDate(search.checkIn)),
          Container(width: 1, height: 30, color: bookLine, margin: const EdgeInsets.symmetric(horizontal: 10)),
          col('Check-out', shortDate(search.checkOut)),
          Container(width: 1, height: 30, color: bookLine, margin: const EdgeInsets.symmetric(horizontal: 10)),
          col('Guests', search.guests),
        ],
      ),
    );
  }
}

class HotelRoomCard extends StatelessWidget {
  const HotelRoomCard({super.key, required this.room, required this.on, required this.onTap});
  final HotelRoom room;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.98,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: bookEase,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: on ? bookHotel : Colors.transparent, width: 2),
          boxShadow: on ? [BoxShadow(color: bookHotel.withValues(alpha: 0.22), blurRadius: 18, offset: const Offset(0, 8))] : bookShadowSoft,
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            SizedBox(width: 108, height: 132, child: Image.asset(room.photo, fit: BoxFit.cover)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            room.name,
                            style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 14, color: bookNavy),
                          ),
                        ),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: on ? bookHotel : Colors.transparent,
                            border: Border.all(color: on ? bookHotel : bookLine, width: 2),
                          ),
                          child: on ? const Icon(Icons.check_rounded, size: 14, color: Colors.white) : null,
                        ),
                      ],
                    ),
                    Text('${room.bed} · ${room.size} · sleeps ${room.sleeps}', style: GoogleFonts.poppins(fontSize: 10.5, color: bookMuted)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 5,
                      runSpacing: 4,
                      children: [
                        if (room.breakfast) const Pill('Breakfast', icon: Icons.free_breakfast_rounded, color: Color(0xFFB45309)),
                        if (room.freeCancellation) const Pill('Free cancellation', color: Color(0xFF059669)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          inr(room.price),
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 16, color: bookNavy, height: 1.1),
                        ),
                        Text(' / night', style: GoogleFonts.poppins(fontSize: 10.5, color: bookMuted)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HotelReserveSheet extends StatelessWidget {
  const HotelReserveSheet({super.key, required this.hotel, required this.room, required this.search, required this.total});
  final Hotel hotel;
  final HotelRoom room;
  final StaySearch search;
  final ({int nights, int base, int rate, double gst, double total}) total;

  @override
  Widget build(BuildContext context) {
    Widget row(String k, String v, {bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              k,
              style: GoogleFonts.poppins(fontSize: bold ? 14 : 12.5, color: bold ? bookNavy : bookMuted, fontWeight: bold ? FontWeight.w800 : FontWeight.w500),
            ),
          ),
          Text(
            v,
            style: GoogleFonts.poppins(fontSize: bold ? 16 : 13, color: bookNavy, fontWeight: bold ? FontWeight.w800 : FontWeight.w700),
          ),
        ],
      ),
    );
    return Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.paddingOf(context).bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4.5,
              decoration: BoxDecoration(color: bookLine, borderRadius: BorderRadius.circular(99)),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset(room.photo, width: 62, height: 62, fit: BoxFit.cover),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hotel.name,
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 15, color: bookNavy),
                    ),
                    Text('${room.name} · ${search.guests}', style: GoogleFonts.poppins(fontSize: 11.5, color: bookMuted)),
                    Text('${shortDate(search.checkIn)} to ${shortDate(search.checkOut)}', style: GoogleFonts.poppins(fontSize: 11.5, color: bookMuted)),
                  ],
                ),
              ),
            ],
          ),
          const Divider(color: bookLine, height: 26),
          row('${inr(room.price)} x ${total.nights} night${total.nights > 1 ? 's' : ''} x ${search.rooms} room${search.rooms > 1 ? 's' : ''}', inr(total.base)),
          row('GST (${total.rate}%)', inr(total.gst)),
          const Divider(color: bookLine, height: 18),
          row('Total', inr(total.total), bold: true),
          const SizedBox(height: 14),
          if (hotelsAreSamples)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFFFFF1F2), Color(0xFFFAF5FF)]),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(Icons.schedule_rounded, color: hotelDeep, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Hotel booking opens very soon. This is a preview, so nothing is booked or charged.',
                      style: GoogleFonts.poppins(fontSize: 11.5, color: hotelDeep, fontWeight: FontWeight.w600, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          GradientCta(label: 'Got it', icon: Icons.check_rounded, colors: hotelGradient, onTap: () => Navigator.pop(context)),
        ],
      ),
    );
  }
}
