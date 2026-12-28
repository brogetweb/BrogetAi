import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'data.dart';
import 'flight_results.dart';
import 'menu_drawer.dart';
import 'motion.dart';
import 'shell.dart';
import 'profile_store.dart';
import 'responsive.dart';
import 'theme.dart';
import 'widgets.dart';

class BookHomePage extends StatefulWidget {
  const BookHomePage({super.key});

  @override
  State<BookHomePage> createState() => _BookHomePageState();
}

class _BookHomePageState extends State<BookHomePage> {
  var trip = 'one';
  var from = 'Mumbai (BOM)';
  var to = 'Chennai (MAA)';
  late DateTime departDate = DateTime.now().add(const Duration(days: 7));
  DateTime? returnDate;
  var travellers = 1;
  var cabin = 'Economy';
  final liked = <String>{};

  static const destinations = [
    ('Dubai', 'From ₹12,499', 'assets/images/dest_dubai.jpg'),
    ('Singapore', 'From ₹15,999', 'assets/images/dest_singapore.jpg'),
    ('Bangkok', 'From ₹9,899', 'assets/images/dest_bangkok.jpg'),
    ('London', 'From ₹42,499', 'assets/images/dest_london.jpg'),
  ];

  String get departLabel => _fmtDate(departDate);
  String get returnLabel => returnDate == null ? 'Select date' : _fmtDate(returnDate!);

  static String _fmtDate(DateTime d) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${names[d.weekday - 1]}, ${d.day} ${months[d.month - 1]} ${d.year}';
  }

  Future<void> _pickDepart() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: departDate.isBefore(now) ? now : departDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
      helpText: 'Select departure date',
      confirmText: 'Done',
      cancelText: 'Cancel',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: bookBlueBright,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: bookNavy,
            ),
            datePickerTheme: DatePickerThemeData(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              headerBackgroundColor: bookBlueBright,
              headerForegroundColor: Colors.white,
              dayStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
              weekdayStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 12),
              yearStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(foregroundColor: bookBlueBright, textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null) return;
    setState(() {
      departDate = picked;
      if (returnDate != null && returnDate!.isBefore(picked)) {
        returnDate = picked.add(const Duration(days: 3));
      }
    });
  }

  Future<void> _pickReturn() async {
    final first = departDate;
    final initial = returnDate ?? departDate.add(const Duration(days: 3));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(first) ? first : initial,
      firstDate: first,
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: 'Select return date',
      confirmText: 'Done',
      cancelText: 'Cancel',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: bookBlueBright,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: bookNavy,
            ),
            datePickerTheme: DatePickerThemeData(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              headerBackgroundColor: bookBlueBright,
              headerForegroundColor: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => returnDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    final layout = BookLayout.of(context);
    return Scaffold(
      backgroundColor: bookWash,
      drawer: const BookMenuDrawer(),
      body: SafeArea(
        child: AnimatedBuilder(
          animation: ProfileStore.instance,
          builder: (context, _) {
            final name = ProfileStore.instance.profile?.firstName;
            return ListView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(layout.pagePad, 4, layout.pagePad, 12),
              children: _staggered([
                Row(
                  children: [
                    Builder(
                      builder: (context) => _CircleBtn(
                        icon: Icons.menu_rounded,
                        onTap: () => Scaffold.of(context).openDrawer(),
                      ),
                    ),
                    Expanded(child: Center(child: BrandMark(size: layout.isCompact ? 15 : 16))),
                    Stack(
                      children: [
                        _CircleBtn(icon: Icons.notifications_none_rounded, onTap: () {}),
                        Positioned(
                          right: 7,
                          top: 7,
                          child: Container(width: 7, height: 7, decoration: const BoxDecoration(color: bookHotel, shape: BoxShape.circle)),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  name == null ? 'Where next?' : 'Hi $name',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: layout.titleSize, color: bookNavy, letterSpacing: -0.3, height: 1.05),
                ),
                Text(
                  'Flights, buses and hotels in one app',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 11, color: bookMuted, height: 1.2),
                ),
                const SizedBox(height: 8),
                const _ServiceRow(),
                const SizedBox(height: 12),
                _PromoCarousel(height: layout.bannerHeight + 18, radius: layout.cardRadius),
                const SizedBox(height: 8),
                SizedBox(
                  height: 28,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: const [
                      _OfferChip(label: 'BOM → MAA deals', color: bookBlueBright),
                      _OfferChip(label: 'Zero convenience fee', color: bookOrange),
                      _OfferChip(label: 'Easy cancel', color: bookHotel),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SoftCard(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('Search Flights', style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 13.5, color: bookNavy)),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(color: const Color(0xFFFFF4E8), borderRadius: BorderRadius.circular(99)),
                            child: Text('Best price', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 9, color: bookOrange)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SegmentTabs(
                        value: trip,
                        onChanged: (value) => setState(() {
                          trip = value;
                          if (value == 'round' && returnDate == null) {
                            returnDate = departDate.add(const Duration(days: 3));
                          }
                        }),
                        items: const [('one', 'One Way'), ('round', 'Round Trip'), ('multi', 'Multi City')],
                      ),
                      const SizedBox(height: 8),
                      Stack(
                        alignment: Alignment.centerRight,
                        children: [
                          Column(
                            children: [
                              FieldBox(
                                label: 'From',
                                value: from,
                                icon: Icons.flight_takeoff_rounded,
                                onTap: () async {
                                  final value = await pickList(context: context, title: 'From', items: cities, labelOf: (item) => item, selected: from);
                                  if (value != null) setState(() => from = value);
                                },
                              ),
                              const SizedBox(height: 5),
                              FieldBox(
                                label: 'To',
                                value: to,
                                icon: Icons.flight_land_rounded,
                                onTap: () async {
                                  final value = await pickList(context: context, title: 'To', items: cities, labelOf: (item) => item, selected: to);
                                  if (value != null) setState(() => to = value);
                                },
                              ),
                            ],
                          ),
                          Positioned(
                            right: 8,
                            child: Material(
                              elevation: 2,
                              color: bookBlueBright,
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => setState(() {
                                  final old = from;
                                  from = to;
                                  to = old;
                                }),
                                child: const SizedBox(width: 30, height: 30, child: Icon(Icons.swap_vert_rounded, color: Colors.white, size: 16)),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      if (trip == 'round')
                        Row(
                          children: [
                            Expanded(
                              child: FieldBox(
                                label: 'Departure',
                                value: departLabel,
                                icon: Icons.calendar_month_rounded,
                                onTap: _pickDepart,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: FieldBox(
                                label: 'Return',
                                value: returnLabel,
                                icon: Icons.event_rounded,
                                onTap: _pickReturn,
                              ),
                            ),
                          ],
                        )
                      else
                        FieldBox(
                          label: 'Departure Date',
                          value: departLabel,
                          icon: Icons.calendar_month_rounded,
                          onTap: _pickDepart,
                        ),
                      const SizedBox(height: 5),
                      FieldBox(
                        label: 'Travellers & Class',
                        value: '$travellers Traveller · $cabin',
                        icon: Icons.airline_seat_recline_normal_rounded,
                        onTap: () async {
                          final nextCabin = await pickList(context: context, title: 'Class', items: const ['Economy', 'Premium economy', 'Business'], labelOf: (item) => item, selected: cabin);
                          if (nextCabin != null) setState(() => cabin = nextCabin);
                          if (!context.mounted) return;
                          final nextCount = await pickList(context: context, title: 'Travellers', items: const [1, 2, 3, 4, 5, 6], labelOf: (item) => '$item Traveller${item > 1 ? 's' : ''}', selected: travellers);
                          if (nextCount != null) setState(() => travellers = nextCount);
                        },
                      ),
                      const SizedBox(height: 10),
                      PrimaryCta(
                        label: 'Search Flights',
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => FlightResultsPage(
                              from: from,
                              to: to,
                              date: departLabel,
                              travellers: travellers,
                              cabin: cabin,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SoftCard(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  child: Row(
                    children: const [
                      Expanded(child: _TrustItem(icon: Icons.lock_outline_rounded, label: 'Secure')),
                      Expanded(child: _TrustItem(icon: Icons.support_agent_rounded, label: '24/7')),
                      Expanded(child: _TrustItem(icon: Icons.bolt_rounded, label: 'Instant')),
                      Expanded(child: _TrustItem(icon: Icons.verified_rounded, label: 'Trusted')),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: Text('Popular Destinations', style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 13.5, color: bookNavy))),
                    Text('View All', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 11, color: bookBlueBright)),
                  ],
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 118,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: destinations.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final item = destinations[index];
                      final on = liked.contains(item.$1);
                      return Container(
                        width: 104,
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), boxShadow: bookShadowSoft),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.asset(item.$3, fit: BoxFit.cover),
                              const DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [Color(0x14000000), Color(0xE0081A3A)],
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 8,
                                right: 8,
                                child: InkWell(
                                  onTap: () => setState(() {
                                    if (on) {
                                      liked.remove(item.$1);
                                    } else {
                                      liked.add(item.$1);
                                    }
                                  }),
                                  child: CircleAvatar(
                                    radius: 12,
                                    backgroundColor: Colors.white.withValues(alpha: 0.95),
                                    child: Icon(on ? Icons.favorite_rounded : Icons.favorite_border_rounded, size: 12, color: on ? bookHotel : bookNavy),
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 10,
                                right: 10,
                                bottom: 10,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.$1, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5)),
                                    Text(item.$2, style: GoogleFonts.poppins(color: Colors.white70, fontWeight: FontWeight.w600, fontSize: 9.5)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: const LinearGradient(colors: [Color(0xFFFFF4E8), Color(0xFFFFE8D6)]),
                    border: Border.all(color: const Color(0xFFFFD8B5)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.local_offer_rounded, color: bookOrange, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Use code BROGET25', style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 12.5, color: bookNavy)),
                            Text('Extra savings on first booking', style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 10.5, color: bookMuted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ]),
            );
          },
        ),
      ),
    );
  }

  /// Lifts each home section in one after another on first open.
  static List<Widget> _staggered(List<Widget> items) => [
        for (var i = 0; i < items.length; i++)
          items[i] is SizedBox ? items[i] : FadeSlideIn(delay: FadeSlideIn.stagger(i, stepMs: 35, maxSteps: 14), offset: 14, child: items[i]),
      ];
}

class _OfferChip extends StatelessWidget {
  const _OfferChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: bookLine),
      ),
      child: Row(
        children: [
          Icon(Icons.local_fire_department_rounded, size: 12, color: color),
          const SizedBox(width: 4),
          Text(label, style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 10, color: bookNavy)),
        ],
      ),
    );
  }
}

class _TrustItem extends StatelessWidget {
  const _TrustItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 16, color: bookBlueBright),
        const SizedBox(height: 2),
        Text(label, textAlign: TextAlign.center, style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 9.5, color: bookMuted)),
      ],
    );
  }
}

class _CircleBtn extends StatelessWidget {
  const _CircleBtn({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white, border: Border.all(color: bookLine)),
          child: Icon(icon, size: 18, color: bookBlue),
        ),
      ),
    );
  }
}



/// Three big tiles at the top, like the service grid on leading Indian travel apps.
class _ServiceRow extends StatelessWidget {
  const _ServiceRow();

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.flight_takeoff_rounded, 'Flights', 'Live fares', [Color(0xFF0066FF), Color(0xFF0B3D91)], 0),
      (Icons.directions_bus_rounded, 'Buses', 'Pick seats', [Color(0xFFF97316), Color(0xFFE11D48)], 1),
      (Icons.hotel_rounded, 'Hotels', 'Preview', [Color(0xFFE11D48), Color(0xFF9333EA)], 2),
    ];
    return Row(
      children: [
        for (final (icon, title, note, colors, tab) in items)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: tab == 2 ? 0 : 8),
              child: Pressable(
                onTap: () {
                  if (tab == 1) BookShell.openBuses();
                  if (tab == 2) BookShell.openHotels();
                },
                child: Container(
                  height: 92,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: colors.first.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 6))],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      Positioned(right: -18, bottom: -18, child: Icon(icon, size: 74, color: Colors.white.withValues(alpha: 0.14))),
                      Padding(
                        padding: const EdgeInsets.all(11),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(10)),
                              child: Icon(icon, color: Colors.white, size: 18),
                            ),
                            const Spacer(),
                            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14, height: 1.1)),
                            Text(note, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.8), fontWeight: FontWeight.w600, fontSize: 9.5)),
                          ],
                        ),
                      ),
                      if (tab == 0)
                        Positioned(
                          top: 9,
                          right: 9,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99)),
                            child: Text('HERE', style: GoogleFonts.poppins(color: const Color(0xFF0B3D91), fontWeight: FontWeight.w800, fontSize: 8)),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Auto-sliding promo banners with a slight parallax on the photo.
class _PromoCarousel extends StatefulWidget {
  const _PromoCarousel({required this.height, required this.radius});
  final double height;
  final double radius;

  @override
  State<_PromoCarousel> createState() => _PromoCarouselState();
}

class _PromoCarouselState extends State<_PromoCarousel> {
  final _pages = PageController(viewportFraction: 0.92);
  var index = 0;
  Timer? _timer;

  static const slides = [
    ('assets/images/banner_plane.jpg', 'UP TO 25% OFF', 'Fly more, explore more', 'Great fares on flights across India', [Color(0xF5003EB3), Color(0x550052CC)], 0),
    ('assets/images/banner_bus.jpg', 'NEW', 'Bus tickets are here', 'Choose your seat and boarding point', [Color(0xF5C2410C), Color(0x55F97316)], 1),
    ('assets/images/banner_hotel.jpg', 'PREVIEW', 'Find your perfect stay', 'Resorts, city hotels and hill stays', [Color(0xF5BE123C), Color(0x559333EA)], 2),
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_pages.hasClients) return;
      final next = (index + 1) % slides.length;
      _pages.animateToPage(next, duration: const Duration(milliseconds: 650), curve: Curves.easeInOutCubic);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: widget.height,
          child: PageView.builder(
            controller: _pages,
            padEnds: false,
            itemCount: slides.length,
            onPageChanged: (i) => setState(() => index = i),
            itemBuilder: (context, i) {
              final (image, tag, title, sub, colors, tab) = slides[i];
              return AnimatedBuilder(
                animation: _pages,
                builder: (context, child) {
                  final page = _pages.hasClients && _pages.position.haveDimensions ? (_pages.page ?? 0) : 0.0;
                  final delta = (page - i).clamp(-1.0, 1.0);
                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Transform.scale(
                      scale: 1 - delta.abs() * 0.05,
                      child: Pressable(
                        scale: 0.98,
                        onTap: () {
                          if (tab == 1) BookShell.openBuses();
                          if (tab == 2) BookShell.openHotels();
                        },
                        child: Container(
                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(widget.radius), boxShadow: [BoxShadow(color: colors.first.withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 8))]),
                          clipBehavior: Clip.antiAlias,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Transform.translate(offset: Offset(delta * 40, 0), child: Transform.scale(scale: 1.15, child: Image.asset(image, fit: BoxFit.cover))),
                              DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: colors))),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(99), border: Border.all(color: Colors.white30)),
                                      child: Text(tag, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 9, letterSpacing: 0.5)),
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17, height: 1.1)),
                                        Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(color: Colors.white70, fontWeight: FontWeight.w500, fontSize: 10.5)),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < slides.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == index ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(color: i == index ? bookBlueBright : const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(99)),
              ),
          ],
        ),
      ],
    );
  }
}
