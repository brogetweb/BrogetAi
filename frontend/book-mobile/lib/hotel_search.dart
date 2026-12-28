import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'hotel_data.dart';
import 'hotel_results.dart';
import 'motion.dart';
import 'theme.dart';
import 'travel_ui.dart';

const hotelGradient = [Color(0xFFE11D48), Color(0xFF9333EA)];
const hotelDeep = Color(0xFFBE123C);

/// The Hotels tab: city, dates, rooms and guests, then a photo grid of destinations.
class HotelSearchPage extends StatefulWidget {
  const HotelSearchPage({super.key});

  @override
  State<HotelSearchPage> createState() => _HotelSearchPageState();
}

class _HotelSearchPageState extends State<HotelSearchPage> {
  var city = 'Goa';
  late DateTime checkIn = dayOnly(DateTime.now().add(const Duration(days: 7)));
  late DateTime checkOut = checkIn.add(const Duration(days: 2));
  var rooms = 1;
  var adults = 2;

  int get nights => checkOut.difference(checkIn).inDays;

  Future<void> _pickCity() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CitySheet(selected: city),
    );
    if (picked != null) setState(() => city = picked);
  }

  Future<void> _pickDates() async {
    final now = dayOnly(DateTime.now());
    final range = await showDateRangePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 330)),
      initialDateRange: DateTimeRange(start: checkIn, end: checkOut),
      helpText: 'Check-in and check-out',
      saveText: 'Done',
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: bookHotel, onPrimary: Colors.white, surface: Colors.white, onSurface: bookNavy, secondaryContainer: Color(0xFFFFE4E6)),
        ),
        child: child!,
      ),
    );
    if (range == null) return;
    var end = range.end;
    if (!end.isAfter(range.start)) end = range.start.add(const Duration(days: 1));
    if (end.difference(range.start).inDays > 30) end = range.start.add(const Duration(days: 30));
    setState(() {
      checkIn = dayOnly(range.start);
      checkOut = dayOnly(end);
    });
  }

  Future<void> _pickGuests() async {
    final result = await showModalBottomSheet<(int, int)>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _GuestsSheet(rooms: rooms, adults: adults),
    );
    if (result == null) return;
    setState(() {
      rooms = result.$1;
      adults = result.$2;
    });
  }

  void _search([String? forCity]) {
    final s = StaySearch(city: forCity ?? city, checkIn: checkIn, checkOut: checkOut, rooms: rooms, adults: adults);
    if (forCity != null) setState(() => city = forCity);
    Navigator.of(context).push(bookRoute(HotelResultsPage(search: s)));
  }

  @override
  Widget build(BuildContext context) {
    final dests = hotelDestinations;
    return Scaffold(
      backgroundColor: bookWash,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          const SliverToBoxAdapter(
            child: ServiceHero(
              image: 'assets/images/banner_hotel.jpg',
              colors: [Color(0xEEE11D48), Color(0xBB7E22CE)],
              icon: Icons.hotel_rounded,
              title: 'Stays you will love',
              subtitle: 'Resorts, city hotels and hill stays',
              badge: hotelsAreSamples ? 'PREVIEW' : null,
            ),
          ),
          SliverToBoxAdapter(
            child: Transform.translate(
              offset: const Offset(0, -58),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: FadeSlideIn(
                  delay: const Duration(milliseconds: 120),
                  offset: 30,
                  child: FloatCard(
                    tint: bookHotel,
                    child: Column(
                      children: [
                        TapField(label: 'City or area', value: city, icon: Icons.location_on_rounded, color: bookHotel, onTap: _pickCity),
                        const SizedBox(height: 8),
                        Pressable(
                          onTap: _pickDates,
                          scale: 0.98,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                            decoration: BoxDecoration(color: bookField, borderRadius: BorderRadius.circular(16), border: Border.all(color: bookLine)),
                            child: Row(
                              children: [
                                Expanded(child: _DateCol(label: 'Check-in', date: checkIn)),
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 260),
                                  transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                                  child: Container(
                                    key: ValueKey(nights),
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(colors: hotelGradient),
                                      borderRadius: BorderRadius.circular(99),
                                      boxShadow: [BoxShadow(color: bookHotel.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 3))],
                                    ),
                                    child: Text('$nights night${nights > 1 ? 's' : ''}', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 10.5)),
                                  ),
                                ),
                                Expanded(child: _DateCol(label: 'Check-out', date: checkOut, end: true)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TapField(label: 'Rooms and guests', value: '$rooms room${rooms > 1 ? 's' : ''}, $adults adult${adults > 1 ? 's' : ''}', icon: Icons.people_alt_rounded, color: const Color(0xFF9333EA), onTap: _pickGuests),
                        const SizedBox(height: 14),
                        GradientCta(label: 'Search Hotels', colors: hotelGradient, icon: Icons.search_rounded, onTap: _search),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Transform.translate(
              offset: const Offset(0, -40),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hotelsAreSamples)
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 180),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Color(0xFFFFF1F2), Color(0xFFFAF5FF)]),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFFECDD3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.auto_awesome_rounded, color: hotelDeep, size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Hotel booking is in preview. Browse stays and rooms now, booking opens very soon.',
                                  style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600, color: hotelDeep, height: 1.35),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 18),
                    const SectionTitle('Popular destinations'),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 30),
            sliver: SliverToBoxAdapter(
              child: Transform.translate(
                offset: const Offset(0, -40),
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  itemCount: dests.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.82),
                  itemBuilder: (context, i) {
                    final d = dests[i];
                    return FadeSlideIn(
                      delay: FadeSlideIn.stagger(i, stepMs: 45),
                      child: Pressable(
                        onTap: () => _search(d.city),
                        child: Container(
                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), boxShadow: bookShadowCard),
                          clipBehavior: Clip.antiAlias,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.asset(d.photo, fit: BoxFit.cover),
                              const DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0x11000000), Color(0xDD1A0A14)], stops: [0, 0.45, 1]),
                                ),
                              ),
                              Positioned(
                                left: 12,
                                right: 12,
                                bottom: 12,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(d.city, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                                    Text('from ${inr(d.from)} / night', style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.85), fontWeight: FontWeight.w600, fontSize: 10.5)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DateCol extends StatelessWidget {
  const _DateCol({required this.label, required this.date, this.end = false});
  final String label;
  final DateTime date;
  final bool end;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.w600, color: bookMuted)),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          child: Text(shortDate(date), key: ValueKey(date), style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w700, color: bookNavy)),
        ),
      ],
    );
  }
}

class _CitySheet extends StatefulWidget {
  const _CitySheet({required this.selected});
  final String selected;

  @override
  State<_CitySheet> createState() => _CitySheetState();
}

class _CitySheetState extends State<_CitySheet> {
  var q = '';

  @override
  Widget build(BuildContext context) {
    final cities = hotelCityNames.where((c) => c.toLowerCase().contains(q.toLowerCase())).toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        height: MediaQuery.sizeOf(context).height * 0.75,
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(width: 42, height: 4.5, decoration: BoxDecoration(color: bookLine, borderRadius: BorderRadius.circular(99))),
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
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: bookLine)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: bookLine)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: bookHotel, width: 1.6)),
                ),
              ),
            ),
            Expanded(
              child: cities.isEmpty
                  ? const EmptyState(icon: Icons.search_off_rounded, title: 'City not listed yet', message: 'More cities are coming with live hotel booking.', color: bookHotel)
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
                            title: Text(c, style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: bookNavy)),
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

class _GuestsSheet extends StatefulWidget {
  const _GuestsSheet({required this.rooms, required this.adults});
  final int rooms;
  final int adults;

  @override
  State<_GuestsSheet> createState() => _GuestsSheetState();
}

class _GuestsSheetState extends State<_GuestsSheet> {
  late var rooms = widget.rooms;
  late var adults = widget.adults;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.paddingOf(context).bottom),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 42, height: 4.5, decoration: BoxDecoration(color: bookLine, borderRadius: BorderRadius.circular(99))),
          const SizedBox(height: 16),
          Align(alignment: Alignment.centerLeft, child: Text('Rooms and guests', style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 18, color: bookNavy))),
          const SizedBox(height: 14),
          _Stepper(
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
          _Stepper(label: 'Adults', note: 'Up to 4 in a room', value: adults, min: rooms, max: rooms * 4, onChanged: (v) => setState(() => adults = v)),
          const SizedBox(height: 22),
          GradientCta(label: 'Done', icon: Icons.check_rounded, colors: hotelGradient, onTap: () => Navigator.pop(context, (rooms, adults))),
        ],
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.label, required this.note, required this.value, required this.min, required this.max, required this.onChanged});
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
              Text(label, style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 14.5, color: bookNavy)),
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
            child: Text('$value', key: ValueKey(value), textAlign: TextAlign.center, style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 18, color: bookNavy)),
          ),
        ),
        btn(Icons.add_rounded, value < max, value + 1),
      ],
    );
  }
}
