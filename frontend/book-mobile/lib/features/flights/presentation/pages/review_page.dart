import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:broget_book/core/widgets/booking_ui.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';
import 'package:broget_book/features/flights/presentation/pages/flight_detail_page.dart';
import 'package:broget_book/core/network/book_api.dart';
import 'package:broget_book/features/bookings/data/booking_store.dart';
import 'package:broget_book/features/flights/data/models/flight_offer.dart';
import 'package:broget_book/features/flights/data/models/passenger.dart';
import 'package:broget_book/features/flights/presentation/pages/payment_page.dart';
import 'package:broget_book/features/profile/presentation/pages/profile_page.dart';
import 'package:broget_book/features/profile/data/profile_store.dart';
import 'package:broget_book/app/shell/book_shell.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/widgets/common_widgets.dart';
import 'package:broget_book/features/flights/presentation/widgets/review_widgets.dart';
import 'package:broget_book/core/utils/errors.dart';

class ReviewPage extends StatefulWidget {
  const ReviewPage({
    required this.flight,
    required this.date,
    required this.cabin,
    required this.travellers,
    required this.base,
    required this.taxes,
    required this.total,
    required this.passengers,
    this.sector = 'domestic',
    super.key,
  });

  final FlightOffer flight;
  final String date;
  final String cabin;
  final int travellers;
  final int base;
  final int taxes;
  final int total;
  final List<Passenger> passengers;
  final String sector;

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  var paying = false;
  Map<String, dynamic>? quote;
  String? quoteError;

  @override
  void initState() {
    super.initState();
    _loadQuote();
  }

  Future<void> _loadQuote() async {
    try {
      final data = await BookApi.instance.quoteFlight(netFare: widget.total.toDouble(), sector: widget.sector);
      if (!mounted) return;
      setState(() {
        quote = data;
        quoteError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => quoteError = friendlyError(e));
    }
  }

  double get payTotal {
    final raw = quote?['total'];
    if (raw is num) return raw.toDouble();
    return widget.total.toDouble();
  }

  /// Stops a second tap from starting a second checkout while the first one is on its way.
  var _payStarted = false;

  Future<void> _pay() async {
    if (paying || _payStarted) return;
    _payStarted = true;
    try {
      await _startPay();
    } finally {
      _payStarted = false;
    }
  }

  Future<void> _startPay() async {
    final ok = await ensureProfileForBooking(context);
    if (!ok || !mounted) return;
    if (quote == null) {
      showBookToast(context, quoteError ?? 'Price not ready. Pull to refresh.', kind: BookToastKind.error);
      await _loadQuote();
      return;
    }

    setState(() => paying = true);
    final profile = ProfileStore.instance.profile!;
    final flight = widget.flight;
    final lead = widget.passengers.isNotEmpty ? widget.passengers.first : null;

    try {
      final checkout = await BookApi.instance.createFlightCheckout(
        netFare: widget.total.toDouble(),
        sector: widget.sector,
        flight: {
          'id': flight.id,
          'airline': flight.airline,
          'airlineCode': flight.logoCode,
          'flightCode': flight.code,
          'fromCode': flight.fromCode,
          'toCode': flight.toCode,
          'date': widget.date,
          'depart': flight.depart,
          'arrive': flight.arrive,
          'duration': flight.duration,
          'cabin': widget.cabin,
        },
        passengers: [
          for (final p in widget.passengers)
            {'fullName': p.fullName, 'title': p.title, if (p.email.isNotEmpty) 'email': p.email, if (p.phone.isNotEmpty) 'phone': digitsPhone(p.phone)},
        ],
        payMobile: lead?.phone.isNotEmpty == true ? lead!.phone : profile.phone,
      );

      if (!mounted) return;
      final requestId = '${checkout['requestId'] ?? ''}';
      final demo = checkout['demo'] == true;
      final paymentUrl = '${checkout['paymentUrl'] ?? ''}';
      final checkoutUrl = '${checkout['checkoutUrl'] ?? ''}';

      final paid = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => FlightPaymentPage(
            amount: payTotal,
            quote: quote!,
            demo: demo,
            paymentUrl: paymentUrl,
            checkoutUrl: checkoutUrl,
            requestId: requestId,
            routeLabel: '${flight.fromCode} to ${flight.toCode}',
            airline: flight.airline,
          ),
        ),
      );

      if (paid != true || !mounted) {
        if (mounted) setState(() => paying = false);
        if (paid == false && mounted) {
          showBookToast(context, 'Payment cancelled', kind: BookToastKind.info);
        }
        return;
      }

      final order = await BookApi.instance.flightOrderStatus(requestId);
      final pnr = '${order['pnr'] ?? ''}'.isNotEmpty ? '${order['pnr']}' : 'BG${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
      final booking = BookBooking(
        id: requestId,
        pnr: pnr,
        airline: flight.airline,
        airlineCode: flight.logoCode,
        flightCode: flight.code,
        fromCode: flight.fromCode,
        toCode: flight.toCode,
        date: widget.date,
        depart: flight.depart,
        arrive: flight.arrive,
        duration: flight.duration,
        total: payTotal.round(),
        travellerName: lead?.fullName.isNotEmpty == true ? '${lead!.title} ${lead.fullName}'.trim() : profile.fullName,
        email: lead?.email.isNotEmpty == true ? lead!.email : profile.email,
        phone: lead?.phone.isNotEmpty == true ? lead!.phone : profile.phone,
        cabin: widget.cabin,
        createdAt: DateTime.now(),
      );
      await BookingStore.instance.add(booking);

      String? pdfError;
      try {
        await BookApi.instance.saveAndOpenTicketPdf(booking);
      } catch (e) {
        pdfError = friendlyError(e);
      }

      if (!mounted) return;
      setState(() => paying = false);
      showBookToast(context, 'Ticket confirmed · PNR $pnr', kind: BookToastKind.success);

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => FlightBookedDialog(
          name: profile.firstName,
          pnr: pnr,
          from: flight.fromCode,
          to: flight.toCode,
          amount: inr(payTotal),
          pdfOpened: pdfError == null,
          onDone: () {
            Navigator.pop(context);
            Navigator.of(context).popUntil((route) => route.isFirst);
            BookShell.openBookings();
          },
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => paying = false);
      showBookToast(context, friendlyError(e), kind: BookToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ProfileStore.instance.profile;
    final flight = widget.flight;
    final markupPct = quote?['markupPercent'] ?? (widget.sector == 'international' ? 7 : 4);
    final net = (quote?['netFare'] as num?)?.toDouble() ?? widget.total.toDouble();
    final markup = (quote?['markup'] as num?)?.toDouble() ?? 0;
    final gst = (quote?['gst'] as num?)?.toDouble() ?? 0;
    final loading = quote == null && quoteError == null;
    final people = widget.passengers;
    final n = people.isEmpty ? widget.travellers : people.length;

    return Scaffold(
      backgroundColor: bookWash,
      appBar: AppBar(
        flexibleSpace: const BookAppBarBackground(),
        title: const Text('Review your trip'),
        bottom: const BookingSteps(steps: flightSteps, current: 2),
      ),
      body: RefreshIndicator(
        onRefresh: _loadQuote,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: Space.pageInsets,
          children: [
            StaggeredColumn(
              children: [
                FlightSummaryCard(
                  flight: flight,
                  date: widget.date,
                  cabin: widget.cabin,
                  travellers: n,
                  trailing: Pill(widget.sector == 'international' ? 'International' : 'Domestic'),
                ),
                BookSection(
                  title: 'Travellers',
                  subtitle: '$n traveller${n > 1 ? 's' : ''} on this booking',
                  icon: Icons.people_alt_rounded,
                  trailing: TextButton(onPressed: () => Navigator.maybePop(context), child: const Text('Edit')),
                  child: Column(
                    children: [
                      for (var i = 0; i < people.length; i++) ...[if (i > 0) const SectionDivider(), FlightTravellerRow(passenger: people[i], lead: i == 0)],
                      if (people.isEmpty && profile != null)
                        Text(
                          profile.fullName,
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: bookNavy),
                        ),
                    ],
                  ),
                ),
                BookSection(
                  title: 'Price details',
                  icon: Icons.receipt_long_rounded,
                  trailing: loading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : null,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 250),
                    opacity: loading ? 0.45 : 1,
                    child: Column(
                      children: [
                        FareLine('Airline fare', inr(net), hint: 'For $n traveller${n > 1 ? 's' : ''}, taxes included'),
                        FareLine('Convenience fee', quote == null ? 'Pending' : inr(markup), hint: '$markupPct% of the airline fare'),
                        FareLine('GST on convenience fee', quote == null ? 'Pending' : inr(gst), hint: '18%'),
                        const SectionDivider(vertical: Space.sm),
                        FareLine('You pay', inr(payTotal), strong: true, accent: bookBlueBright),
                      ],
                    ),
                  ),
                ),
                if (quoteError != null) BookNotice(quoteError!, kind: NoticeKind.warning, action: 'Retry', onAction: _loadQuote),
                const BookNotice('Secure payment. Your ticket is issued only after the payment succeeds.', kind: NoticeKind.success),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: BookBottomBar(
        caption: 'You pay',
        amount: inr(payTotal),
        note: 'UPI, cards, net banking',
        action: GradientCta(label: 'Pay securely', icon: Icons.lock_rounded, colors: flightGradient, busy: paying, onTap: loading ? null : _pay),
      ),
    );
  }
}
