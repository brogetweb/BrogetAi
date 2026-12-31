import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:broget_book/features/flights/data/models/flight_offer.dart';
import 'package:broget_book/features/flights/data/models/passenger.dart';
import 'package:broget_book/features/profile/data/profile_store.dart';
import 'package:broget_book/core/widgets/airline_logo.dart';
import 'package:broget_book/core/widgets/booking_ui.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';
import 'package:broget_book/features/flights/presentation/pages/review_page.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/widgets/common_widgets.dart';
import 'package:broget_book/features/flights/presentation/widgets/passenger_form_widgets.dart';

class PassengerFormPage extends StatefulWidget {
  const PassengerFormPage({
    required this.flight,
    required this.date,
    required this.cabin,
    required this.travellers,
    required this.base,
    required this.taxes,
    required this.total,
    super.key,
  });

  final FlightOffer flight;
  final String date;
  final String cabin;
  final int travellers;
  final int base;
  final int taxes;
  final int total;

  @override
  State<PassengerFormPage> createState() => _PassengerFormPageState();
}

class _PassengerFormPageState extends State<PassengerFormPage> {
  final formKey = GlobalKey<FormState>();
  late final List<Passenger> passengers;
  late final bool international;

  @override
  void initState() {
    super.initState();
    international = isInternationalRoute(widget.flight.fromCode, widget.flight.toCode);
    final profile = ProfileStore.instance.profile;
    final count = widget.travellers.clamp(1, 9);
    passengers = List.generate(count, (index) {
      if (index == 0 && profile != null) return Passenger.fromProfile(profile);
      return Passenger();
    });
  }

  Future<void> _pickDob(int index) async {
    final pax = passengers[index];
    final now = DateTime.now();
    DateTime first;
    DateTime last;
    DateTime initial;
    switch (pax.type) {
      case PassengerType.adult:
        first = DateTime(now.year - 100);
        last = DateTime(now.year - 12, now.month, now.day);
        initial = pax.dob ?? DateTime(now.year - 25);
        break;
      case PassengerType.child:
        first = DateTime(now.year - 12, now.month, now.day);
        last = DateTime(now.year - 2, now.month, now.day);
        initial = pax.dob ?? DateTime(now.year - 6);
        break;
      case PassengerType.infant:
        first = DateTime(now.year - 2, now.month, now.day);
        last = now;
        initial = pax.dob ?? DateTime(now.year - 1);
        break;
    }
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      helpText: 'Date of birth',
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: bookBlueBright, onPrimary: Colors.white, surface: Colors.white, onSurface: bookNavy),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => passengers[index].dob = picked);
  }

  Future<void> _pickPassportExpiry(int index) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: () {
        final saved = passengers[index].passportExpiry;
        final last = DateTime(now.year + 20);
        // An old (already expired) or far date from the profile would crash the picker.
        if (saved == null || saved.isBefore(now) || saved.isAfter(last)) return now.add(const Duration(days: 365));
        return saved;
      }(),
      firstDate: now,
      lastDate: DateTime(now.year + 20),
      helpText: 'Passport expiry',
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: bookBlueBright, onPrimary: Colors.white, surface: Colors.white, onSurface: bookNavy),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => passengers[index].passportExpiry = picked);
  }

  void _continue() {
    if (!(formKey.currentState?.validate() ?? false)) return;

    for (var i = 0; i < passengers.length; i++) {
      final p = passengers[i];
      if (p.dob == null) {
        showBookToast(context, 'Add date of birth for passenger ${i + 1}', kind: BookToastKind.error);
        return;
      }
      if (international) {
        if (p.passportNumber.trim().length < 6) {
          showBookToast(context, 'Passport number required for passenger ${i + 1}', kind: BookToastKind.error);
          return;
        }
        if (p.passportExpiry == null) {
          showBookToast(context, 'Passport expiry required for passenger ${i + 1}', kind: BookToastKind.error);
          return;
        }
      }
    }

    // Contact must exist on first adult
    final lead = passengers.first;
    if (!lead.email.contains('@') || lead.phone.replaceAll(RegExp(r'\D'), '').length < 10) {
      showBookToast(context, 'Lead passenger needs valid email and 10-digit mobile', kind: BookToastKind.error);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReviewPage(
          flight: widget.flight,
          date: widget.date,
          cabin: widget.cabin,
          travellers: widget.travellers,
          base: widget.base,
          taxes: widget.taxes,
          total: widget.total,
          sector: international ? 'international' : 'domestic',
          passengers: List<Passenger>.from(passengers),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.flight;
    final n = passengers.length;
    return Scaffold(
      backgroundColor: bookWash,
      appBar: AppBar(
        flexibleSpace: const BookAppBarBackground(),
        title: const Text('Traveller details'),
        bottom: const BookingSteps(steps: flightSteps, current: 1),
      ),
      body: Form(
        key: formKey,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: Space.pageInsets,
          children: [
            StaggeredColumn(
              children: [
                BookSection(
                  padding: const EdgeInsets.symmetric(horizontal: Space.page, vertical: Space.md),
                  child: Row(
                    children: [
                      AirlineLogo(code: f.logoCode, name: f.airline, size: 36),
                      const SizedBox(width: Space.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            RouteLabel(f.fromCode, f.toCode, size: 13.5, weight: FontWeight.w800),
                            Text(
                              '${prettyDate(widget.date)}  ·  ${f.depart}',
                              style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w500, color: bookMuted),
                            ),
                          ],
                        ),
                      ),
                      Pill('$n traveller${n > 1 ? 's' : ''}', icon: Icons.person_outline_rounded),
                    ],
                  ),
                ),
                if (international)
                  const BookNotice('International trip. Add passport details exactly as printed on the passport.', kind: NoticeKind.warning)
                else
                  const BookNotice('Enter names exactly as on a government ID. Name changes are not allowed later.'),
                for (var index = 0; index < n; index++)
                  FlightPassengerCard(
                    index: index,
                    passenger: passengers[index],
                    international: international,
                    isLead: index == 0,
                    onChanged: () => setState(() {}),
                    onPickDob: () => _pickDob(index),
                    onPickPassportExpiry: () => _pickPassportExpiry(index),
                  ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: BookBottomBar(
        caption: 'Total for $n traveller${n > 1 ? 's' : ''}',
        amount: inr(widget.total),
        action: GradientCta(label: 'Review trip', colors: flightGradient, onTap: _continue),
      ),
    );
  }
}
