import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/theme/motion.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';
import 'package:broget_book/features/hotels/data/repositories/hotel_repository.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:broget_book/features/hotels/presentation/pages/hotel_search_page.dart';

class HotelDateCol extends StatelessWidget {
  const HotelDateCol({super.key, required this.label, required this.date, this.end = false});
  final String label;
  final DateTime date;
  final bool end;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.w600, color: bookMuted),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          child: Text(
            shortDate(date),
            key: ValueKey(date),
            style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w700, color: bookNavy),
          ),
        ),
      ],
    );
  }
}

class HotelCitySheet extends StatefulWidget {
  const HotelCitySheet({super.key, required this.selected});
  final String selected;

  @override
  State<HotelCitySheet> createState() => HotelCitySheetState();
}

class HotelCitySheetState extends State<HotelCitySheet> {
  var q = '';

  @override
  Widget build(BuildContext context) {
    final cities = hotelCityNames.where((c) => c.toLowerCase().contains(q.toLowerCase())).toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        height: MediaQuery.sizeOf(context).height * 0.75,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4.5,
              decoration: BoxDecoration(color: bookLine, borderRadius: BorderRadius.circular(99)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
              child: TextField(
                autofocus: true,
                onChanged: (v) => setState(() => q = v.trim()),
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14.5, color: bookNavy),
                decoration: InputDecoration(
                  hintText: 'Search city',
                  prefixIcon: const Icon(Icons.search_rounded, color: bookHotel),
                  filled: true,
                  fillColor: bookField,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: bookLine),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: bookLine),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: bookHotel, width: 1.6),
                  ),
                ),
              ),
            ),
            Expanded(
              child: cities.isEmpty
                  ? const EmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'City not listed yet',
                      message: 'More cities are coming with live hotel booking.',
                      color: bookHotel,
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(10, 0, 10, 20),
                      itemCount: cities.length,
                      itemBuilder: (context, i) {
                        final c = cities[i];
                        final on = c == widget.selected;
                        return FadeSlideIn(
                          key: ValueKey('$q-$c'),
                          delay: FadeSlideIn.stagger(i, stepMs: 25),
                          offset: 10,
                          child: ListTile(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            tileColor: on ? bookHotel.withValues(alpha: 0.07) : null,
                            leading: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(color: bookHotel.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                              child: const Icon(Icons.location_city_rounded, size: 18, color: bookHotel),
                            ),
                            title: Text(
                              c,
                              style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: bookNavy),
                            ),
                            trailing: on ? const Icon(Icons.check_circle_rounded, color: bookHotel) : null,
                            onTap: () => Navigator.pop(context, c),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class HotelGuestsSheet extends StatefulWidget {
  const HotelGuestsSheet({super.key, required this.rooms, required this.adults});
  final int rooms;
  final int adults;

  @override
  State<HotelGuestsSheet> createState() => HotelGuestsSheetState();
}

class HotelGuestsSheetState extends State<HotelGuestsSheet> {
  late var rooms = widget.rooms;
  late var adults = widget.adults;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.paddingOf(context).bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 42,
            height: 4.5,
            decoration: BoxDecoration(color: bookLine, borderRadius: BorderRadius.circular(99)),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Rooms and guests',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 18, color: bookNavy),
            ),
          ),
          const SizedBox(height: 14),
          HotelStepper(
            label: 'Rooms',
            note: 'Up to 4',
            value: rooms,
            min: 1,
            max: 4,
            onChanged: (v) => setState(() {
              rooms = v;
              adults = adults.clamp(rooms, rooms * 4);
            }),
          ),
          const Divider(color: bookLine, height: 26),
          HotelStepper(label: 'Adults', note: 'Up to 4 in a room', value: adults, min: rooms, max: rooms * 4, onChanged: (v) => setState(() => adults = v)),
          const SizedBox(height: 22),
          GradientCta(label: 'Done', icon: Icons.check_rounded, colors: hotelGradient, onTap: () => Navigator.pop(context, (rooms, adults))),
        ],
      ),
    );
  }
}

class HotelStepper extends StatelessWidget {
  const HotelStepper({super.key, required this.label, required this.note, required this.value, required this.min, required this.max, required this.onChanged});
  final String label;
  final String note;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData icon, bool enabled, int next) => Pressable(
      onTap: enabled ? () => onChanged(next) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: enabled ? bookHotel.withValues(alpha: 0.1) : bookField,
          border: Border.all(color: enabled ? bookHotel.withValues(alpha: 0.4) : bookLine),
        ),
        child: Icon(icon, size: 18, color: enabled ? bookHotel : const Color(0xFFCBD5E1)),
      ),
    );
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 14.5, color: bookNavy),
              ),
              Text(note, style: GoogleFonts.poppins(fontSize: 11, color: bookMuted)),
            ],
          ),
        ),
        btn(Icons.remove_rounded, value > min, value - 1),
        SizedBox(
          width: 44,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
            child: Text(
              '$value',
              key: ValueKey(value),
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 18, color: bookNavy),
            ),
          ),
        ),
        btn(Icons.add_rounded, value < max, value + 1),
      ],
    );
  }
}
