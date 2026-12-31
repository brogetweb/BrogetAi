import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:broget_book/core/network/book_api.dart';
import 'package:broget_book/features/bus/data/repositories/bus_repository.dart';
import 'package:broget_book/features/bus/domain/bus_rules.dart';
import 'package:broget_book/features/bus/data/models/bus_models.dart';
import 'package:broget_book/features/bus/presentation/pages/bus_search_page.dart';
import 'package:broget_book/features/bus/presentation/pages/bus_trips_page.dart';
import 'package:broget_book/features/auth/presentation/pages/login_page.dart';
import 'package:broget_book/core/theme/motion.dart';
import 'package:broget_book/features/profile/data/profile_store.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';
import 'package:broget_book/core/widgets/booking_ui.dart';
import 'package:broget_book/core/widgets/common_widgets.dart';
import 'package:broget_book/features/bus/presentation/widgets/bus_checkout_widgets.dart';
import 'package:broget_book/core/utils/errors.dart';

/// Boarding and dropping points, passenger details and the fare, on one smooth page.
class BusCheckoutPage extends StatefulWidget {
  const BusCheckoutPage({required this.searchId, required this.map, required this.seats, required this.from, required this.to, required this.date, super.key});

  final String searchId;
  final BusSeatMap map;
  final List<BusSeat> seats;
  final BusCity from;
  final BusCity to;
  final DateTime date;

  @override
  State<BusCheckoutPage> createState() => _BusCheckoutPageState();
}

class _BusCheckoutPageState extends State<BusCheckoutPage> {
  late final BusTrip bus = widget.map.bus;
  String? boarding;
  String? dropping;
  late final List<BusPassengerInput> people = [for (final s in widget.seats) BusPassengerInput(seat: s.number, gender: s.ladies ? 'female' : 'male')];
  late final List<TextEditingController> names;
  late final List<TextEditingController> ages;
  final mobile = TextEditingController();
  var busy = false;

  @override
  void initState() {
    super.initState();
    if (bus.boarding.length == 1) boarding = bus.boarding.first.id;
    if (bus.dropping.length == 1) dropping = bus.dropping.first.id;
    final profile = ProfileStore.instance.profile;
    names = [for (var i = 0; i < people.length; i++) TextEditingController(text: i == 0 ? (profile?.fullName ?? '') : '')];
    ages = [for (var i = 0; i < people.length; i++) TextEditingController()];
    mobile.text = digitsPhone(profile?.phone ?? '');
  }

  @override
  void dispose() {
    for (final c in [...names, ...ages, mobile]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _problem() {
    if (bus.boarding.isNotEmpty && boarding == null) return 'Choose a boarding point.';
    if (bus.dropping.isNotEmpty && dropping == null) return 'Choose a dropping point.';
    final nameRule = RegExp(r"^[A-Za-z][A-Za-z .']{1,59}$");
    for (var i = 0; i < people.length; i++) {
      final name = names[i].text.trim();
      final age = int.tryParse(ages[i].text.trim()) ?? 0;
      if (!nameRule.hasMatch(name)) return 'Enter the name for seat ${people[i].seat} in English letters, as on the ID.';
      if (age < 1 || age > 110) return 'Enter the age for seat ${people[i].seat}.';
      if (widget.seats[i].ladies && people[i].gender != 'female') return 'Seat ${people[i].seat} is for women only.';
      people[i]
        ..name = name
        ..age = age;
    }
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(mobile.text.trim())) return 'Enter a valid 10-digit mobile number.';
    return null;
  }

  /// Stops a second tap from holding the seats twice while the first request is on its way.
  var _bookStarted = false;

  Future<void> _book() async {
    if (busy || _bookStarted) return;
    _bookStarted = true;
    try {
      await _startBook();
    } finally {
      _bookStarted = false;
    }
  }

  Future<void> _startBook() async {
    FocusScope.of(context).unfocus();
    final problem = _problem();
    if (problem != null) {
      HapticFeedback.mediumImpact();
      showBookToast(context, problem, kind: BookToastKind.error);
      return;
    }
    if (!widget.map.isTest) {
      showBookToast(context, 'Online payment for buses is coming to the app soon. Please book this bus on our website for now.', kind: BookToastKind.info);
      return;
    }
    if (!ProfileStore.instance.hasToken) {
      await Navigator.of(context).push(bookRoute(const LoginPage()));
      if (!mounted || !ProfileStore.instance.hasToken) return;
    }
    setState(() => busy = true);
    try {
      final fare = widget.seats.fold<double>(0, (sum, s) => sum + s.price);
      final held = await BusRepository.instance.hold(
        searchId: widget.searchId,
        busId: bus.id,
        boardingId: boarding,
        droppingId: dropping,
        passengers: people,
        mobile: mobile.text,
        expectedFare: fare,
      );
      final done = held.testBooking ? await BusRepository.instance.confirmTest(held.requestId) : held;
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      Navigator.of(context).pushAndRemoveUntil(bookRoute(BusTicketPage(order: done)), (route) => route.isFirst);
    } catch (e) {
      if (mounted) showBookToast(context, friendlyError(e), kind: BookToastKind.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final price = priceBusSeats(widget.seats.map((s) => s.price));
    final n = widget.seats.length;
    final hasStops = bus.boarding.isNotEmpty || bus.dropping.isNotEmpty;
    return Scaffold(
      backgroundColor: bookWash,
      appBar: AppBar(
        flexibleSpace: const BookAppBarBackground(colors: busHeaderGradient),
        title: const Text('Passenger details'),
        bottom: const BookingSteps(steps: ['Seats', 'Details', 'Ticket'], current: 1, color: bookBus),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          physics: const BouncingScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: Space.pageInsets,
          children: [
            StaggeredColumn(
              children: [
                BusTripCard(bus: bus, from: widget.from.name, to: widget.to.name, date: widget.date, seats: widget.seats.map((s) => s.number).toList()),
                if (widget.map.isTest) const BookNotice('Test mode: this is a trial booking. No money is taken.', kind: NoticeKind.test),
                if (hasStops)
                  BookSection(
                    title: 'Boarding and dropping',
                    subtitle: 'Where you get on and off the bus',
                    icon: Icons.alt_route_rounded,
                    color: bookBus,
                    child: Column(
                      children: [
                        if (bus.boarding.isNotEmpty)
                          BusStopPicker(
                            title: 'Boarding point',
                            icon: Icons.trip_origin_rounded,
                            stops: bus.boarding,
                            value: boarding,
                            onChanged: (v) => setState(() => boarding = v),
                          ),
                        if (bus.boarding.isNotEmpty && bus.dropping.isNotEmpty) const SizedBox(height: Space.md),
                        if (bus.dropping.isNotEmpty)
                          BusStopPicker(
                            title: 'Dropping point',
                            icon: Icons.location_on_rounded,
                            stops: bus.dropping,
                            value: dropping,
                            onChanged: (v) => setState(() => dropping = v),
                          ),
                      ],
                    ),
                  ),
                BookSection(
                  title: 'Passengers',
                  subtitle: 'Enter names in English, as on a government ID',
                  icon: Icons.people_alt_rounded,
                  color: bookBus,
                  child: Column(
                    children: [
                      for (var i = 0; i < people.length; i++) ...[
                        if (i > 0) const SectionDivider(vertical: Space.lg),
                        BusPassengerCard(index: i, seat: widget.seats[i], person: people[i], name: names[i], age: ages[i], onChanged: () => setState(() {})),
                      ],
                    ],
                  ),
                ),
                BookSection(
                  title: 'Contact details',
                  subtitle: 'Your ticket and bus updates go to this number',
                  icon: Icons.phone_iphone_rounded,
                  color: bookBus,
                  child: BusInput(
                    controller: mobile,
                    label: 'Mobile number',
                    hint: '10-digit mobile',
                    icon: Icons.call_outlined,
                    keyboard: TextInputType.phone,
                    formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                    onChanged: () => setState(() {}),
                  ),
                ),
                BookSection(
                  title: 'Fare details',
                  icon: Icons.receipt_long_rounded,
                  color: bookBus,
                  child: Column(
                    children: [
                      FareLine('Seat fare ($n seat${n > 1 ? 's' : ''})', inr(price.fare)),
                      FareLine('Service fee and GST', inr(price.fee)),
                      const SectionDivider(vertical: Space.sm),
                      FareLine('Total to pay', inr(price.total), strong: true, accent: busDeep),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: BookBottomBar(
        caption: 'Seat${n > 1 ? 's' : ''} ${widget.seats.map((s) => s.number).join(', ')}',
        amount: inr(price.total),
        note: 'Incl. fee and GST',
        action: GradientCta(
          label: widget.map.isTest ? 'Book (test)' : 'Book now',
          icon: Icons.lock_rounded,
          colors: busGradient,
          busy: busy,
          onTap: _book,
          height: 52,
        ),
      ),
    );
  }
}

/// Shown after booking: an animated tick, then the ticket. Keeps checking while the ticket is being issued.
class BusTicketPage extends StatefulWidget {
  const BusTicketPage({required this.order, super.key});
  final BusOrder order;

  @override
  State<BusTicketPage> createState() => _BusTicketPageState();
}

class _BusTicketPageState extends State<BusTicketPage> {
  late BusOrder order = widget.order;
  Timer? _poll;
  var _checks = 0;
  var downloading = false;

  @override
  void initState() {
    super.initState();
    if (order.working) _poll = Timer.periodic(const Duration(seconds: 4), (_) => _refresh());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (++_checks > 20) {
      _poll?.cancel();
      return;
    }
    try {
      final next = await BusRepository.instance.order(order.requestId);
      if (!mounted) return;
      setState(() => order = next);
      if (!next.working) _poll?.cancel();
    } catch (_) {}
  }

  Future<void> _download() async {
    setState(() => downloading = true);
    try {
      await BusRepository.instance.openTicket(order);
    } catch (e) {
      if (mounted) showBookToast(context, friendlyError(e), kind: BookToastKind.error);
    } finally {
      if (mounted) setState(() => downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ok = order.ticketed;
    final bad = order.status == 'failed' || order.status == 'review' || order.status == 'expired';
    final color = ok ? const Color(0xFF059669) : (bad ? bookHotel : bookBus);
    return Scaffold(
      backgroundColor: bookWash,
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(Space.page, Space.xl, Space.page, Space.xl),
          children: [
            Center(
              child: BusStatusBadge(color: color, ok: ok, bad: bad),
            ),
            const SizedBox(height: 16),
            FadeSlideIn(
              delay: const Duration(milliseconds: 300),
              child: Text(
                ok ? 'Your bus is booked!' : (bad ? 'Booking needs attention' : 'Issuing your ticket'),
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 22, color: bookNavy),
              ),
            ),
            FadeSlideIn(
              delay: const Duration(milliseconds: 360),
              child: Text(
                ok
                    ? (order.testBooking ? 'Test ticket issued. No money was taken.' : 'Have a safe journey.')
                    : (bad ? 'Our team will check this booking. You will not be charged twice.' : 'This takes a few seconds. You can stay on this screen.'),
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(fontSize: 12.5, color: bookMuted, height: 1.4),
              ),
            ),
            const SizedBox(height: 20),
            FadeSlideIn(
              delay: const Duration(milliseconds: 440),
              offset: 30,
              child: BusTicketCard(order: order),
            ),
            const SizedBox(height: Space.xl),
            if (ok) ...[
              FadeSlideIn(
                delay: const Duration(milliseconds: 520),
                child: GradientCta(label: 'Download e-ticket', icon: Icons.download_rounded, colors: busGradient, busy: downloading, onTap: _download),
              ),
              const SizedBox(height: Space.md),
            ],
            FadeSlideIn(
              delay: const Duration(milliseconds: 580),
              child: Row(
                children: [
                  Expanded(
                    child: SecondaryButton(
                      label: 'My trips',
                      icon: Icons.confirmation_number_outlined,
                      onPressed: () => Navigator.of(context).pushReplacement(bookRoute(const BusTripsPage())),
                    ),
                  ),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: SecondaryButton(label: 'Done', icon: Icons.home_outlined, onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ticket-shaped card with a perforated middle.
class BusTicketCard extends StatelessWidget {
  const BusTicketCard({required this.order, super.key});
  final BusOrder order;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: bookShadowCard),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        order.operatorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 14.5, color: bookNavy),
                      ),
                    ),
                    Pill(order.statusLabel, color: order.ticketed ? const Color(0xFF059669) : busDeep, solid: order.ticketed),
                  ],
                ),
                Text(order.type, style: GoogleFonts.poppins(fontSize: 11, color: bookMuted)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: BusStopRow(time: order.depart, city: order.fromCity, point: order.boarding, align: CrossAxisAlignment.start),
                    ),
                    const Icon(Icons.arrow_forward_rounded, color: bookBus, size: 18),
                    Expanded(
                      child: BusStopRow(time: order.arrive, city: order.toCity, point: order.dropping, align: CrossAxisAlignment.end),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(
            height: 20,
            child: Row(
              children: [
                const BusTicketNotch(left: true),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, c) => Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate((c.maxWidth / 9).floor(), (_) => Container(width: 4, height: 1.5, color: bookLine)),
                    ),
                  ),
                ),
                const BusTicketNotch(left: false),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Row(
              children: [
                BusTicketInfo('Date', niceIso(order.date)),
                BusTicketInfo('Seats', order.seats.join(', ')),
                BusTicketInfo('PNR', order.pnr.isEmpty ? 'Pending' : order.pnr),
                BusTicketInfo('Paid', inr(order.total)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
