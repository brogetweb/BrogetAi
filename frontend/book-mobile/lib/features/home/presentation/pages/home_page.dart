import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:broget_book/features/flights/data/flight_catalog.dart';
import 'package:broget_book/features/flights/presentation/pages/flight_results_page.dart';
import 'package:broget_book/app/menu/menu_drawer.dart';
import 'package:broget_book/core/theme/motion.dart';
import 'package:broget_book/features/profile/data/profile_store.dart';
import 'package:broget_book/core/layout/responsive.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/widgets/common_widgets.dart';
import 'package:broget_book/features/home/presentation/widgets/home_widgets.dart';
import 'package:broget_book/core/widgets/booking_ui.dart';
import 'package:broget_book/features/bookings/data/booking_store.dart';
import 'package:broget_book/features/notifications/presentation/pages/notifications_page.dart';
import 'package:broget_book/features/profile/presentation/pages/profile_page.dart';
import 'package:broget_book/features/support/presentation/pages/support_page.dart';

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

  /// Busy domestic routes; tapping one searches it for the chosen date.
  static const popularRoutes = [
    ('New Delhi (DEL)', 'Mumbai (BOM)'),
    ('Mumbai (BOM)', 'Goa (GOI)'),
    ('Bengaluru (BLR)', 'New Delhi (DEL)'),
    ('Hyderabad (HYD)', 'Mumbai (BOM)'),
    ('Chennai (MAA)', 'Bengaluru (BLR)'),
    ('New Delhi (DEL)', 'Jaipur (JAI)'),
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
      initialDate: _clampDay(departDate, DateTime(now.year, now.month, now.day), now.add(const Duration(days: 365))),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
      helpText: 'Select departure date',
      confirmText: 'Done',
      cancelText: 'Cancel',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: bookBlueBright, onPrimary: Colors.white, surface: Colors.white, onSurface: bookNavy),
            datePickerTheme: DatePickerThemeData(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              headerBackgroundColor: bookBlueBright,
              headerForegroundColor: Colors.white,
              dayStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
              weekdayStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 12),
              yearStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: bookBlueBright,
                textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w700),
              ),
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
    // The return can be up to a year after departure; never let the window end before it starts.
    final last = first.add(const Duration(days: 365));
    final initial = returnDate ?? departDate.add(const Duration(days: 3));
    final picked = await showDatePicker(
      context: context,
      initialDate: _clampDay(initial, first, last),
      firstDate: first,
      lastDate: last,
      helpText: 'Select return date',
      confirmText: 'Done',
      cancelText: 'Cancel',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: bookBlueBright, onPrimary: Colors.white, surface: Colors.white, onSurface: bookNavy),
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
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: HeaderBackdrop(
          height: MediaQuery.paddingOf(context).top + 150,
          child: SafeArea(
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
                          builder: (context) => HomeCircleBtn(icon: Icons.menu_rounded, onTap: () => Scaffold.of(context).openDrawer()),
                        ),
                        Expanded(
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  BrandIcon(size: layout.isCompact ? 28 : 30),
                                  const SizedBox(width: 8),
                                  BrandMark(light: true, size: layout.isCompact ? 15 : 16),
                                ],
                              ),
                            ),
                          ),
                        ),
                        AnimatedBuilder(
                          animation: BookingStore.instance,
                          builder: (context, _) {
                            final due = upcomingBookings().isNotEmpty;
                            return Stack(
                              children: [
                                HomeCircleBtn(
                                  icon: Icons.notifications_none_rounded,
                                  onTap: () => Navigator.push(context, bookRoute(const NotificationsPage())),
                                ),
                                if (due)
                                  Positioned(
                                    right: 7,
                                    top: 7,
                                    child: Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: bookHotel,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white, width: 1.5),
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      name == null ? 'Where next?' : 'Hi $name',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w800,
                        fontSize: layout.titleSize,
                        color: Colors.white,
                        letterSpacing: -0.3,
                        height: 1.05,
                      ),
                    ),
                    Text(
                      'Flights, buses and hotels in one app',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 11, color: Colors.white70, height: 1.2),
                    ),
                    const SizedBox(height: 8),
                    const HomeServiceRow(),
                    const SizedBox(height: 12),
                    HomePromoCarousel(height: layout.bannerHeight + 18, radius: layout.cardRadius),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 28,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: const [
                          HomeOfferChip(label: 'Live airline fares', color: bookBlueBright),
                          HomeOfferChip(label: 'Full price before you pay', color: bookOrange),
                          HomeOfferChip(label: 'Pick your bus seat', color: bookBus),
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
                              Text(
                                'Search Flights',
                                style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 13.5, color: bookNavy),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(color: const Color(0xFFFFF4E8), borderRadius: BorderRadius.circular(99)),
                                child: Text(
                                  'Live fares',
                                  style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 9, color: bookOrange),
                                ),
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
                                  elevation: 3,
                                  shadowColor: const Color(0x660066FF),
                                  color: bookBlueBright,
                                  shape: const CircleBorder(side: BorderSide(color: Colors.white, width: 2.5)),
                                  child: InkWell(
                                    customBorder: const CircleBorder(),
                                    onTap: () => setState(() {
                                      final old = from;
                                      from = to;
                                      to = old;
                                    }),
                                    child: const SizedBox(width: 34, height: 34, child: Icon(Icons.swap_vert_rounded, color: Colors.white, size: 18)),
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
                                  child: FieldBox(label: 'Departure', value: departLabel, icon: Icons.calendar_month_rounded, onTap: _pickDepart),
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: FieldBox(label: 'Return', value: returnLabel, icon: Icons.event_rounded, onTap: _pickReturn),
                                ),
                              ],
                            )
                          else
                            FieldBox(label: 'Departure Date', value: departLabel, icon: Icons.calendar_month_rounded, onTap: _pickDepart),
                          const SizedBox(height: 5),
                          FieldBox(
                            label: 'Travellers & Class',
                            value: '$travellers Traveller · $cabin',
                            icon: Icons.airline_seat_recline_normal_rounded,
                            onTap: () async {
                              final nextCabin = await pickList(
                                context: context,
                                title: 'Class',
                                items: const ['Economy', 'Premium economy', 'Business'],
                                labelOf: (item) => item,
                                selected: cabin,
                              );
                              if (nextCabin != null) setState(() => cabin = nextCabin);
                              if (!context.mounted) return;
                              final nextCount = await pickList(
                                context: context,
                                title: 'Travellers',
                                items: const [1, 2, 3, 4, 5, 6],
                                labelOf: (item) => '$item Traveller${item > 1 ? 's' : ''}',
                                selected: travellers,
                              );
                              if (nextCount != null) setState(() => travellers = nextCount);
                            },
                          ),
                          const SizedBox(height: 10),
                          PrimaryCta(
                            label: 'Search Flights',
                            onPressed: () {
                              if (from == to) {
                                showBookToast(context, 'From and To cannot be the same city.', kind: BookToastKind.error);
                                return;
                              }
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => FlightResultsPage(from: from, to: to, date: departLabel, travellers: travellers, cabin: cabin),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    SoftCard(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                      child: Row(
                        children: const [
                          Expanded(
                            child: HomeTrustItem(icon: Icons.lock_outline_rounded, label: 'Secure'),
                          ),
                          Expanded(
                            child: HomeTrustItem(icon: Icons.support_agent_rounded, label: 'Real help'),
                          ),
                          Expanded(
                            child: HomeTrustItem(icon: Icons.receipt_long_rounded, label: 'No surprises'),
                          ),
                          Expanded(
                            child: HomeTrustItem(icon: Icons.confirmation_number_outlined, label: 'Trips saved'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Popular routes',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 14, color: bookNavy),
                    ),
                    const SizedBox(height: Space.sm),
                    SizedBox(
                      height: 92,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: popularRoutes.length,
                        separatorBuilder: (_, _) => const SizedBox(width: Space.sm),
                        itemBuilder: (context, i) {
                          final (a, b) = popularRoutes[i];
                          return HomeRouteCard(
                            from: a,
                            to: b,
                            index: i,
                            onTap: () {
                              setState(() {
                                from = a;
                                to = b;
                              });
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => FlightResultsPage(from: a, to: b, date: departLabel, travellers: travellers, cabin: cabin),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: Space.lg),
                    HomeHelpCard(
                      signedIn: ProfileStore.instance.hasToken,
                      onCreate: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateProfilePage())),
                      onHelp: () => Navigator.push(context, bookRoute(const SupportPage())),
                    ),
                  ]),
                );
              },
            ),
          ),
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

/// Keeps a date picker's starting date inside its window (the picker asserts otherwise).
DateTime _clampDay(DateTime value, DateTime first, DateTime last) {
  if (value.isBefore(first)) return first;
  if (value.isAfter(last)) return last;
  return value;
}
