import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:broget_book/features/hotels/data/repositories/hotel_repository.dart';
import 'package:broget_book/features/hotels/data/models/hotel_models.dart';
import 'package:broget_book/features/hotels/presentation/pages/hotel_results_page.dart';
import 'package:broget_book/core/theme/motion.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';
import 'package:broget_book/features/hotels/presentation/widgets/hotel_search_widgets.dart';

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
      builder: (_) => HotelCitySheet(selected: city),
    );
    if (picked != null) setState(() => city = picked);
  }

  Future<void> _pickDates() async {
    final now = dayOnly(DateTime.now());
    final last = now.add(const Duration(days: 330));
    // If the app stayed open past midnight the saved stay can start before today; move it forward.
    final start = checkIn.isBefore(now) ? now : (checkIn.isAfter(last) ? last.subtract(const Duration(days: 1)) : checkIn);
    var end = checkOut.isAfter(start) ? checkOut : start.add(const Duration(days: 1));
    if (end.isAfter(last)) end = last;
    final range = await showDateRangePicker(
      context: context,
      firstDate: now,
      lastDate: last,
      initialDateRange: DateTimeRange(start: start, end: end),
      helpText: 'Check-in and check-out',
      saveText: 'Done',
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: bookHotel,
            onPrimary: Colors.white,
            surface: Colors.white,
            onSurface: bookNavy,
            secondaryContainer: Color(0xFFFFE4E6),
          ),
        ),
        child: child!,
      ),
    );
    if (range == null || !mounted) return;
    end = range.end;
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
      builder: (_) => HotelGuestsSheet(rooms: rooms, adults: adults),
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
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch, // Hero and form card share one box so the card paints above the hero curve.
              children: [
                const ServiceHero(
                  image: 'assets/images/banner_hotel.jpg',
                  colors: [Color(0xEEE11D48), Color(0xBB7E22CE)],
                  icon: Icons.hotel_rounded,
                  title: 'Stays you will love',
                  subtitle: 'Resorts, city hotels and hill stays',
                  badge: hotelsAreSamples ? 'PREVIEW' : null,
                ),
                Transform.translate(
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
                                decoration: BoxDecoration(
                                  color: bookField,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: bookLine),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: HotelDateCol(label: 'Check-in', date: checkIn),
                                    ),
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
                                        child: Text(
                                          '$nights night${nights > 1 ? 's' : ''}',
                                          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 10.5),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: HotelDateCol(label: 'Check-out', date: checkOut, end: true),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            TapField(
                              label: 'Rooms and guests',
                              value: '$rooms room${rooms > 1 ? 's' : ''}, $adults adult${adults > 1 ? 's' : ''}',
                              icon: Icons.people_alt_rounded,
                              color: const Color(0xFF9333EA),
                              onTap: _pickGuests,
                            ),
                            const SizedBox(height: 14),
                            GradientCta(label: 'Search Hotels', colors: hotelGradient, icon: Icons.search_rounded, onTap: _search),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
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
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.82,
                  ),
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
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [Color(0x00000000), Color(0x11000000), Color(0xDD1A0A14)],
                                    stops: [0, 0.45, 1],
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 12,
                                right: 12,
                                bottom: 12,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      d.city,
                                      style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
                                    ),
                                    Text(
                                      'from ${inr(d.from)} / night',
                                      style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.85), fontWeight: FontWeight.w600, fontSize: 10.5),
                                    ),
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
