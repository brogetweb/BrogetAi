import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:broget_book/core/network/book_api.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/widgets/booking_ui.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';
import 'package:broget_book/features/flights/presentation/widgets/payment_widgets.dart';
import 'package:broget_book/core/utils/errors.dart';

enum PayMethod { upi, card, netbanking, wallet }

/// Full-screen checkout: amount, payment methods, then Broget Pay (or the demo confirm).
class FlightPaymentPage extends StatefulWidget {
  const FlightPaymentPage({
    required this.amount,
    required this.quote,
    required this.demo,
    required this.paymentUrl,
    required this.checkoutUrl,
    required this.requestId,
    required this.routeLabel,
    required this.airline,
    super.key,
  });

  final double amount;
  final Map<String, dynamic> quote;
  final bool demo;
  final String paymentUrl;
  final String checkoutUrl;
  final String requestId;
  final String routeLabel;
  final String airline;

  @override
  State<FlightPaymentPage> createState() => _FlightPaymentPageState();
}

class _FlightPaymentPageState extends State<FlightPaymentPage> {
  var method = PayMethod.upi;
  var busy = false;
  var waitingGateway = false;
  String? note;
  Timer? _poll;

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  String get _methodLabel => switch (method) {
    PayMethod.upi => 'UPI',
    PayMethod.card => 'Credit / Debit Card',
    PayMethod.netbanking => 'Net Banking',
    PayMethod.wallet => 'PhonePe / GPay / Paytm',
  };

  String get _ctaLabel {
    if (busy) return 'Please wait...';
    if (widget.demo) return 'Pay ${inr(widget.amount)} · Demo';
    if (waitingGateway) return 'I’ve paid · Verify';
    return 'Pay ${inr(widget.amount)} via $_methodLabel';
  }

  Future<void> _submit() async {
    if (busy) return;
    if (widget.demo) {
      await _demoPay();
      return;
    }
    if (waitingGateway) {
      await _checkPaid();
      return;
    }
    await _openGateway();
  }

  Future<void> _openGateway() async {
    final url = (widget.paymentUrl.isNotEmpty ? widget.paymentUrl : widget.checkoutUrl).trim();
    if (url.isEmpty) {
      setState(() => note = 'Payment link missing. Try again from review.');
      return;
    }
    setState(() {
      busy = true;
      note = null;
    });
    try {
      final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!mounted) return;
      if (!ok) {
        setState(() {
          busy = false;
          note = 'Could not open Broget Pay. Install a browser / UPI app.';
        });
        return;
      }
      setState(() {
        busy = false;
        waitingGateway = true;
        note = 'Finish $_methodLabel in Broget Pay, then tap “I’ve paid · Verify”.';
      });
      _startPoll();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        busy = false;
        note = friendlyError(e);
      });
    }
  }

  void _startPoll() {
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(seconds: 4), (_) async {
      try {
        final order = await BookApi.instance.flightOrderStatus(widget.requestId);
        final status = '${order['status'] ?? ''}';
        if (status == 'paid' || status == 'ticketed') {
          _poll?.cancel();
          if (!mounted) return;
          Navigator.pop(context, true);
        }
      } catch (_) {}
    });
  }

  Future<void> _demoPay() async {
    setState(() {
      busy = true;
      note = null;
    });
    try {
      await BookApi.instance.confirmDemoFlightPay(widget.requestId);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        busy = false;
        note = friendlyError(e);
      });
    }
  }

  Future<void> _checkPaid() async {
    setState(() {
      busy = true;
      note = null;
    });
    try {
      final order = await BookApi.instance.flightOrderStatus(widget.requestId);
      final status = '${order['status'] ?? ''}';
      if (status == 'paid' || status == 'ticketed') {
        if (!mounted) return;
        Navigator.pop(context, true);
        return;
      }
      if (!mounted) return;
      setState(() {
        busy = false;
        note = 'Still pending. Complete payment in Broget Pay, then verify again.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        busy = false;
        note = friendlyError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final money = widget.quote['moneyTo'] as Map? ?? {};
    final top = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: bookWash,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(Space.page, top + Space.sm, Space.page, Space.xl),
            decoration: const BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0B1F3A), Color(0xFF0052CC), Color(0xFF0066FF)]),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: busy ? null : () => Navigator.pop(context, false),
                      style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.12), foregroundColor: Colors.white),
                      icon: const Icon(Icons.close_rounded),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(99)),
                      child: Text(
                        widget.demo ? 'DEMO MODE' : 'SECURE · BROGET PAY',
                        style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 10, letterSpacing: 0.4),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Step 4 of 4  ·  Payment',
                  style: GoogleFonts.poppins(color: Colors.white70, fontWeight: FontWeight.w600, fontSize: 12),
                ),
                Text(
                  inr(widget.amount),
                  style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 32, height: 1.1),
                ),
                const SizedBox(height: 4),
                Text(
                  '${widget.airline} · ${widget.routeLabel}',
                  style: GoogleFonts.poppins(color: Colors.white70, fontWeight: FontWeight.w500, fontSize: 12.5),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(Space.page, Space.lg, Space.page, Space.xl),
              children: [
                BookSection(
                  title: 'Amount break-up',
                  icon: Icons.receipt_long_rounded,
                  child: Column(
                    children: [
                      FareLine('Airline fare', inr(money['aoPayWallet'] ?? widget.quote['netFare'] ?? 0)),
                      FareLine('Convenience fee (${widget.quote['markupPercent'] ?? 0}%)', inr(money['brogetFee'] ?? widget.quote['markup'] ?? 0)),
                      FareLine('GST on convenience fee', inr(money['gst'] ?? widget.quote['gst'] ?? 0)),
                      const SectionDivider(vertical: Space.sm),
                      FareLine('Total payable', inr(widget.amount), strong: true, accent: bookBlueBright),
                    ],
                  ),
                ),
                const SizedBox(height: Space.xl),
                Text(
                  'Choose payment option',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 14, color: bookNavy),
                ),
                const SizedBox(height: 4),
                Text(
                  'Select how you want to pay. Broget Pay opens with that checkout.',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 11.5, color: bookMuted),
                ),
                const SizedBox(height: Space.md),
                FlightPayTile(
                  selected: method == PayMethod.upi,
                  icon: Icons.qr_code_2_rounded,
                  title: 'UPI',
                  subtitle: 'GPay, PhonePe, Paytm, BHIM',
                  badge: 'Popular',
                  onTap: () => setState(() => method = PayMethod.upi),
                ),
                const SizedBox(height: 8),
                FlightPayTile(
                  selected: method == PayMethod.card,
                  icon: Icons.credit_card_rounded,
                  title: 'Credit / Debit Card',
                  subtitle: 'Visa, Mastercard, RuPay',
                  onTap: () => setState(() => method = PayMethod.card),
                ),
                const SizedBox(height: 8),
                FlightPayTile(
                  selected: method == PayMethod.netbanking,
                  icon: Icons.account_balance_rounded,
                  title: 'Net Banking',
                  subtitle: 'All major Indian banks',
                  onTap: () => setState(() => method = PayMethod.netbanking),
                ),
                const SizedBox(height: 8),
                FlightPayTile(
                  selected: method == PayMethod.wallet,
                  icon: Icons.account_balance_wallet_rounded,
                  title: 'Wallets',
                  subtitle: 'PhonePe, Amazon Pay, etc.',
                  onTap: () => setState(() => method = PayMethod.wallet),
                ),
                if (note != null) ...[const SizedBox(height: Space.lg), BookNotice(note!, kind: NoticeKind.warning)],
                const SizedBox(height: Space.lg),
                const BookNotice('Encrypted checkout. Your ticket is issued only after the payment succeeds.', kind: NoticeKind.success),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(Space.page, Space.md, Space.page, Space.md),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
              boxShadow: [BoxShadow(color: Color(0x140F172A), blurRadius: 20, offset: Offset(0, -6))],
            ),
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  if (!widget.demo && waitingGateway)
                    Padding(
                      padding: const EdgeInsets.only(bottom: Space.sm),
                      child: SecondaryButton(label: 'Open Broget Pay again', icon: Icons.open_in_new_rounded, onPressed: busy ? null : _openGateway),
                    ),
                  GradientCta(label: _ctaLabel, icon: Icons.lock_rounded, colors: flightGradient, busy: busy, onTap: _submit),
                  if (widget.demo)
                    Padding(
                      padding: const EdgeInsets.only(top: Space.sm),
                      child: Text(
                        'Demo mode. No real money is charged.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 10.5, color: bookMuted),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
