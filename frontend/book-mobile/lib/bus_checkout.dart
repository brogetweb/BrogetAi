import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'api.dart';
import 'bus_api.dart';
import 'bus_search.dart';
import 'bus_trips.dart';
import 'login.dart';
import 'motion.dart';
import 'profile_store.dart';
import 'theme.dart';
import 'travel_ui.dart';
import 'widgets.dart';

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

  double get _progress {
    var done = 0;
    var total = 1;
    if (bus.boarding.isNotEmpty) {
      total++;
      if (boarding != null) done++;
    }
    if (bus.dropping.isNotEmpty) {
      total++;
      if (dropping != null) done++;
    }
    total += people.length;
    for (var i = 0; i < people.length; i++) {
      if (names[i].text.trim().length >= 2 && (int.tryParse(ages[i].text) ?? 0) > 0) done++;
    }
    if (RegExp(r'^[6-9]\d{9}$').hasMatch(mobile.text.trim())) done++;
    return done / total;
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

  Future<void> _book() async {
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
      final held = await BusApi.instance.hold(
        searchId: widget.searchId,
        busId: bus.id,
        boardingId: boarding,
        droppingId: dropping,
        passengers: people,
        mobile: mobile.text,
        expectedFare: fare,
      );
      final done = held.testBooking ? await BusApi.instance.confirmTest(held.requestId) : held;
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      Navigator.of(context).pushAndRemoveUntil(bookRoute(BusTicketPage(order: done)), (route) => route.isFirst);
    } catch (e) {
      if (mounted) showBookToast(context, '$e', kind: BookToastKind.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final price = priceBusSeats(widget.seats.map((s) => s.price));
    return Scaffold(
      backgroundColor: bookWash,
      appBar: AppBar(
        title: const Text('Review and book'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: _progress),
            duration: const Duration(milliseconds: 420),
            curve: bookEase,
            builder: (context, v, _) => LinearProgressIndicator(value: v, minHeight: 4, color: bookBus, backgroundColor: const Color(0xFFFFEDD5)),
          ),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 120),
        children: [
          FadeSlideIn(child: _TripCard(bus: bus, from: widget.from.name, to: widget.to.name, date: widget.date, seats: widget.seats.map((s) => s.number).toList())),
          if (bus.boarding.isNotEmpty) ...[
            const SizedBox(height: 16),
            FadeSlideIn(
              delay: const Duration(milliseconds: 60),
              child: _StopPicker(title: 'Boarding point', icon: Icons.trip_origin_rounded, stops: bus.boarding, value: boarding, onChanged: (v) => setState(() => boarding = v)),
            ),
          ],
          if (bus.dropping.isNotEmpty) ...[
            const SizedBox(height: 12),
            FadeSlideIn(
              delay: const Duration(milliseconds: 100),
              child: _StopPicker(title: 'Dropping point', icon: Icons.location_on_rounded, stops: bus.dropping, value: dropping, onChanged: (v) => setState(() => dropping = v)),
            ),
          ],
          const SizedBox(height: 18),
          const SectionTitle('Passengers'),
          const SizedBox(height: 8),
          for (var i = 0; i < people.length; i++)
            FadeSlideIn(
              delay: FadeSlideIn.stagger(i + 2),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _PassengerCard(
                  index: i,
                  seat: widget.seats[i],
                  person: people[i],
                  name: names[i],
                  age: ages[i],
                  onChanged: () => setState(() {}),
                ),
              ),
            ),
          const SizedBox(height: 8),
          const SectionTitle('Contact'),
          const SizedBox(height: 8),
          _Box(
            child: _Input(
              controller: mobile,
              label: 'Mobile number',
              hint: '10-digit mobile',
              icon: Icons.phone_iphone_rounded,
              keyboard: TextInputType.phone,
              formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
              onChanged: () => setState(() {}),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
            child: Text('Your ticket and bus updates are sent to this number.', style: GoogleFonts.poppins(fontSize: 11, color: bookMuted)),
          ),
          const SizedBox(height: 18),
          const SectionTitle('Fare details'),
          const SizedBox(height: 8),
          _Box(
            child: Column(
              children: [
                _FareRow('Seat fare (${widget.seats.length})', inr(price.fare)),
                _FareRow('Service fee and GST', inr(price.fee)),
                const Divider(color: bookLine, height: 18),
                _FareRow('Total', inr(price.total), bold: true),
              ],
            ),
          ),
          if (widget.map.isTest)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                children: [
                  const Icon(Icons.science_outlined, size: 15, color: busDeep),
                  const SizedBox(width: 6),
                  Expanded(child: Text('Test mode: this is a trial booking. No money is taken.', style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: busDeep))),
                ],
              ),
            ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [BoxShadow(color: Color(0x1A0F172A), blurRadius: 20, offset: Offset(0, -6))],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Total to pay', style: GoogleFonts.poppins(fontSize: 11, color: bookMuted, fontWeight: FontWeight.w600)),
                  Text(inr(price.total), style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w800, color: bookNavy)),
                ],
              ),
            ),
            SizedBox(
              width: 180,
              child: GradientCta(
                label: widget.map.isTest ? 'Book (test)' : 'Book now',
                icon: Icons.lock_rounded,
                colors: busGradient,
                busy: busy,
                onTap: _book,
                height: 50,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: bookShadowSoft),
        child: child,
      );
}

class _TripCard extends StatelessWidget {
  const _TripCard({required this.bus, required this.from, required this.to, required this.date, required this.seats});
  final BusTrip bus;
  final String from;
  final String to;
  final DateTime date;
  final List<String> seats;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: busGradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: bookBus.withValues(alpha: 0.35), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(bus.operatorName, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15))),
              Text(shortDate(date), style: GoogleFonts.poppins(color: Colors.white70, fontWeight: FontWeight.w600, fontSize: 11.5)),
            ],
          ),
          Text(bus.type, style: GoogleFonts.poppins(color: Colors.white70, fontSize: 11)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _End(time: bus.depart, place: from, align: CrossAxisAlignment.start)),
              Column(
                children: [
                  const Icon(Icons.directions_bus_rounded, color: Colors.white, size: 18),
                  Text(longTime(bus.durationMinutes), style: GoogleFonts.poppins(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w600)),
                ],
              ),
              Expanded(child: _End(time: bus.arrive, place: to, align: CrossAxisAlignment.end)),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(10)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.event_seat_rounded, size: 14, color: Colors.white),
                const SizedBox(width: 5),
                Text('Seat${seats.length > 1 ? 's' : ''} ${seats.join(', ')}', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _End extends StatelessWidget {
  const _End({required this.time, required this.place, required this.align});
  final String time;
  final String place;
  final CrossAxisAlignment align;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: align,
        children: [
          Text(time, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
          Text(place, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(color: Colors.white70, fontWeight: FontWeight.w600, fontSize: 11)),
        ],
      );
}

class _StopPicker extends StatefulWidget {
  const _StopPicker({required this.title, required this.icon, required this.stops, required this.value, required this.onChanged});
  final String title;
  final IconData icon;
  final List<BusStop> stops;
  final String? value;
  final ValueChanged<String> onChanged;

  @override
  State<_StopPicker> createState() => _StopPickerState();
}

class _StopPickerState extends State<_StopPicker> {
  late var open = widget.value == null;

  @override
  Widget build(BuildContext context) {
    final chosen = widget.stops.where((s) => s.id == widget.value).firstOrNull;
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: bookShadowSoft),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => setState(() => open = !open),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: bookBus.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(11)),
                    child: Icon(widget.icon, size: 18, color: bookBus),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.title, style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w600, color: bookMuted)),
                        Text(chosen == null ? 'Choose one' : '${chosen.time}  ${chosen.name}', maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w700, color: chosen == null ? bookHotel : bookNavy)),
                      ],
                    ),
                  ),
                  AnimatedRotation(turns: open ? 0.5 : 0, duration: const Duration(milliseconds: 260), child: const Icon(Icons.keyboard_arrow_down_rounded, color: bookMuted)),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 320),
            curve: bookEase,
            alignment: Alignment.topCenter,
            child: !open
                ? const SizedBox(width: double.infinity)
                : Column(
                    children: [
                      const Divider(height: 1, color: bookLine),
                      for (final s in widget.stops)
                        InkWell(
                          onTap: () {
                            widget.onChanged(s.id);
                            setState(() => open = false);
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            child: Row(
                              children: [
                                SizedBox(width: 62, child: Text(s.time, style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 12.5, color: bookNavy))),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(s.name, style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 12.5, color: bookNavy)),
                                      if (s.address.isNotEmpty || s.landmark.isNotEmpty)
                                        Text([s.landmark, s.address].where((t) => t.isNotEmpty).join(', '), maxLines: 2, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontSize: 10.5, color: bookMuted)),
                                    ],
                                  ),
                                ),
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width: 20,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: widget.value == s.id ? bookBus : Colors.transparent,
                                    border: Border.all(color: widget.value == s.id ? bookBus : bookLine, width: 2),
                                  ),
                                  child: widget.value == s.id ? const Icon(Icons.check_rounded, size: 13, color: Colors.white) : null,
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _PassengerCard extends StatelessWidget {
  const _PassengerCard({required this.index, required this.seat, required this.person, required this.name, required this.age, required this.onChanged});
  final int index;
  final BusSeat seat;
  final BusPassengerInput person;
  final TextEditingController name;
  final TextEditingController age;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return _Box(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(radius: 13, backgroundColor: bookBus.withValues(alpha: 0.12), child: Text('${index + 1}', style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w800, color: busDeep))),
              const SizedBox(width: 8),
              Text('Passenger ${index + 1}', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 13, color: bookNavy)),
              const Spacer(),
              Pill('Seat ${seat.number}', color: busDeep, icon: Icons.event_seat_rounded),
              if (seat.ladies) const Padding(padding: EdgeInsets.only(left: 5), child: Pill('Women', color: Color(0xFFDB2777))),
            ],
          ),
          const SizedBox(height: 12),
          _Input(controller: name, label: 'Full name', hint: 'As on ID proof', icon: Icons.person_outline_rounded, caps: TextCapitalization.words, onChanged: onChanged),
          const SizedBox(height: 10),
          Row(
            children: [
              SizedBox(
                width: 100,
                child: _Input(
                  controller: age,
                  label: 'Age',
                  hint: 'Years',
                  icon: Icons.cake_outlined,
                  keyboard: TextInputType.number,
                  formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
                  onChanged: onChanged,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _GenderToggle(
                  value: person.gender,
                  lockFemale: seat.ladies,
                  onChanged: (g) {
                    person.gender = g;
                    onChanged();
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GenderToggle extends StatelessWidget {
  const _GenderToggle({required this.value, required this.onChanged, this.lockFemale = false});
  final String value;
  final ValueChanged<String> onChanged;
  final bool lockFemale;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: bookField, borderRadius: BorderRadius.circular(14), border: Border.all(color: bookLine)),
      child: Row(
        children: [
          for (final g in ['male', 'female'])
            Expanded(
              child: GestureDetector(
                onTap: lockFemale && g == 'male' ? null : () => onChanged(g),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: bookEase,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: value == g ? (g == 'female' ? const Color(0xFFDB2777) : bookBlueBright) : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(g == 'male' ? Icons.male_rounded : Icons.female_rounded, size: 16, color: value == g ? Colors.white : (lockFemale && g == 'male' ? const Color(0xFFCBD5E1) : bookMuted)),
                      const SizedBox(width: 4),
                      Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(g == 'male' ? 'Male' : 'Female', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700, color: value == g ? Colors.white : (lockFemale && g == 'male' ? const Color(0xFFCBD5E1) : bookMuted))))),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Input extends StatelessWidget {
  const _Input({required this.controller, required this.label, required this.hint, required this.icon, required this.onChanged, this.keyboard, this.formatters, this.caps = TextCapitalization.none});
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final VoidCallback onChanged;
  final TextInputType? keyboard;
  final List<TextInputFormatter>? formatters;
  final TextCapitalization caps;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: bookLine));
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      inputFormatters: formatters,
      textCapitalization: caps,
      onChanged: (_) => onChanged(),
      style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14, color: bookNavy),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: GoogleFonts.poppins(color: bookMuted, fontSize: 12.5),
        hintStyle: GoogleFonts.poppins(color: const Color(0xFF94A3B8), fontSize: 13),
        prefixIcon: Icon(icon, size: 18, color: bookMuted),
        filled: true,
        fillColor: bookField,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 12),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(borderSide: const BorderSide(color: bookBus, width: 1.6)),
      ),
    );
  }
}

class _FareRow extends StatelessWidget {
  const _FareRow(this.label, this.value, {this.bold = false});
  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Expanded(child: Text(label, style: GoogleFonts.poppins(fontSize: bold ? 14 : 12.5, fontWeight: bold ? FontWeight.w800 : FontWeight.w500, color: bold ? bookNavy : bookMuted))),
            Text(value, style: GoogleFonts.poppins(fontSize: bold ? 16 : 13, fontWeight: bold ? FontWeight.w800 : FontWeight.w700, color: bookNavy)),
          ],
        ),
      );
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
      final next = await BusApi.instance.order(order.requestId);
      if (!mounted) return;
      setState(() => order = next);
      if (!next.working) _poll?.cancel();
    } catch (_) {}
  }

  Future<void> _download() async {
    setState(() => downloading = true);
    try {
      await BusApi.instance.openTicket(order);
    } catch (e) {
      if (mounted) showBookToast(context, '$e', kind: BookToastKind.error);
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
          padding: const EdgeInsets.fromLTRB(18, 24, 18, 24),
          children: [
            Center(child: _StatusBadge(color: color, ok: ok, bad: bad)),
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
            FadeSlideIn(delay: const Duration(milliseconds: 440), offset: 30, child: BusTicketCard(order: order)),
            const SizedBox(height: 20),
            if (ok)
              FadeSlideIn(
                delay: const Duration(milliseconds: 520),
                child: GradientCta(label: 'Download e-ticket', icon: Icons.download_rounded, colors: busGradient, busy: downloading, onTap: _download),
              ),
            const SizedBox(height: 10),
            FadeSlideIn(
              delay: const Duration(milliseconds: 580),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), foregroundColor: bookNavy, side: const BorderSide(color: bookLine), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                      onPressed: () => Navigator.of(context).pushReplacement(bookRoute(const BusTripsPage())),
                      child: Text('My trips', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), foregroundColor: bookNavy, side: const BorderSide(color: bookLine), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                      onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                      child: Text('Done', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
                    ),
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

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.color, required this.ok, required this.bad});
  final Color color;
  final bool ok;
  final bool bad;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.elasticOut,
      builder: (context, t, _) => Stack(
        alignment: Alignment.center,
        children: [
          Container(width: 120 * t.clamp(0, 1.2), height: 120 * t.clamp(0, 1.2), decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: 0.10))),
          Container(width: 92 * t.clamp(0, 1.2), height: 92 * t.clamp(0, 1.2), decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: 0.18))),
          Transform.scale(
            scale: t,
            child: Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(shape: BoxShape.circle, color: color, boxShadow: [BoxShadow(color: color.withValues(alpha: 0.45), blurRadius: 20, offset: const Offset(0, 8))]),
              child: ok || bad
                  ? Icon(ok ? Icons.check_rounded : Icons.priority_high_rounded, color: Colors.white, size: 38)
                  : const Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white)),
            ),
          ),
        ],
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
                    Expanded(child: Text(order.operatorName, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 14.5, color: bookNavy))),
                    Pill(order.statusLabel, color: order.ticketed ? const Color(0xFF059669) : busDeep, solid: order.ticketed),
                  ],
                ),
                Text(order.type, style: GoogleFonts.poppins(fontSize: 11, color: bookMuted)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _Stop(time: order.depart, city: order.fromCity, point: order.boarding, align: CrossAxisAlignment.start)),
                    const Icon(Icons.arrow_forward_rounded, color: bookBus, size: 18),
                    Expanded(child: _Stop(time: order.arrive, city: order.toCity, point: order.dropping, align: CrossAxisAlignment.end)),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(
            height: 20,
            child: Row(
              children: [
                const _Notch(left: true),
                Expanded(child: LayoutBuilder(builder: (context, c) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: List.generate((c.maxWidth / 9).floor(), (_) => Container(width: 4, height: 1.5, color: bookLine))))),
                const _Notch(left: false),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Row(
              children: [
                _Info('Date', niceIso(order.date)),
                _Info('Seats', order.seats.join(', ')),
                _Info('PNR', order.pnr.isEmpty ? 'Pending' : order.pnr),
                _Info('Paid', inr(order.total)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Notch extends StatelessWidget {
  const _Notch({required this.left});
  final bool left;

  @override
  Widget build(BuildContext context) => Container(
        width: 10,
        height: 20,
        decoration: BoxDecoration(
          color: bookWash,
          borderRadius: left ? const BorderRadius.horizontal(right: Radius.circular(10)) : const BorderRadius.horizontal(left: Radius.circular(10)),
        ),
      );
}

class _Stop extends StatelessWidget {
  const _Stop({required this.time, required this.city, required this.point, required this.align});
  final String time;
  final String city;
  final String point;
  final CrossAxisAlignment align;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: align,
        children: [
          Text(time, style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 16, color: bookNavy)),
          Text(city, style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 12, color: bookNavy)),
          if (point.isNotEmpty) Text(point, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: align == CrossAxisAlignment.end ? TextAlign.end : TextAlign.start, style: GoogleFonts.poppins(fontSize: 10.5, color: bookMuted)),
        ],
      );
}

class _Info extends StatelessWidget {
  const _Info(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: GoogleFonts.poppins(fontSize: 10, color: bookMuted, fontWeight: FontWeight.w600)),
            Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontSize: 12, color: bookNavy, fontWeight: FontWeight.w800)),
          ],
        ),
      );
}
