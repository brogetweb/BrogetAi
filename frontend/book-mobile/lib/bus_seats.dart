import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'bus_api.dart';
import 'bus_checkout.dart';
import 'bus_search.dart';
import 'motion.dart';
import 'theme.dart';
import 'travel_ui.dart';
import 'widgets.dart';

/// Seat picker. Loads the operator's seat layout and draws it front-up, deck by deck.
class BusSeatsPage extends StatefulWidget {
  const BusSeatsPage({required this.searchId, required this.bus, required this.from, required this.to, required this.date, this.preloaded, super.key});

  final String searchId;
  final BusTrip bus;
  final BusCity from;
  final BusCity to;
  final DateTime date;

  /// Seat map already in hand (used by tests); skips the network call.
  final BusSeatMap? preloaded;

  @override
  State<BusSeatsPage> createState() => _BusSeatsPageState();
}

class _BusSeatsPageState extends State<BusSeatsPage> {
  BusSeatMap? map;
  String? error;
  var deck = 'lower';
  final selected = <String>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => error = null);
    try {
      final m = widget.preloaded ?? await BusApi.instance.seatMap(searchId: widget.searchId, busId: widget.bus.id);
      if (!mounted) return;
      setState(() {
        map = m;
        final decks = m.seats.map((s) => s.deck).toSet();
        deck = decks.contains('lower') ? 'lower' : 'upper';
      });
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  void _toggle(BusSeat seat) {
    if (!seat.available) return;
    setState(() {
      if (selected.contains(seat.number)) {
        selected.remove(seat.number);
      } else if (selected.length >= maxBusSeats) {
        showBookToast(context, 'You can book up to $maxBusSeats seats at a time.', kind: BookToastKind.info);
      } else {
        HapticFeedback.lightImpact();
        selected.add(seat.number);
      }
    });
  }

  List<BusSeat> get _chosen => (map?.seats ?? const <BusSeat>[]).where((s) => selected.contains(s.number)).toList();

  @override
  Widget build(BuildContext context) {
    final m = map;
    final bus = m?.bus ?? widget.bus;
    final price = priceBusSeats(_chosen.map((s) => s.price));
    final decks = m == null ? const <String>[] : ['lower', 'upper'].where((d) => m.seats.any((s) => s.deck == d)).toList();
    return Scaffold(
      backgroundColor: bookWash,
      appBar: AppBar(
        backgroundColor: Colors.white,
        titleSpacing: 0,
        centerTitle: false,
        title: Row(
          children: [
            Hero(
              tag: 'bus-photo-${widget.bus.id}-${widget.bus.depart}',
              child: ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.asset(widget.bus.photo, width: 38, height: 38, fit: BoxFit.cover)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(bus.operatorName, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 14.5, color: bookNavy)),
                  Text('${bus.depart} · ${shortDate(widget.date)} · ${bus.type}', maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 10.5, color: bookMuted)),
                ],
              ),
            ),
          ],
        ),
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 320),
        child: error != null
            ? Center(key: const ValueKey('e'), child: EmptyState(icon: Icons.event_seat_outlined, title: 'Seats could not be loaded', message: error!, color: bookBus, action: 'Try again', onAction: _load))
            : m == null
                ? const _SeatSkeleton(key: ValueKey('l'))
                : ListView(
                    key: const ValueKey('map'),
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 130),
                    children: [
                      if (m.isTest)
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(color: const Color(0xFFFFF7ED), borderRadius: BorderRadius.circular(12)),
                          child: Row(children: [
                            const Icon(Icons.science_outlined, size: 15, color: busDeep),
                            const SizedBox(width: 6),
                            Expanded(child: Text('Test mode. No money is taken.', style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: busDeep))),
                          ]),
                        ),
                      if (decks.length > 1) ...[
                        _DeckSwitch(value: deck, onChanged: (d) => setState(() => deck = d), counts: {for (final d in decks) d: m.seats.where((s) => s.deck == d && s.available).length}),
                        const SizedBox(height: 12),
                      ],
                      const _Legend(),
                      const SizedBox(height: 12),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 320),
                        transitionBuilder: (child, a) => FadeTransition(
                          opacity: a,
                          child: SlideTransition(position: Tween(begin: const Offset(0.06, 0), end: Offset.zero).animate(a), child: child),
                        ),
                        child: _DeckView(
                          key: ValueKey(deck),
                          seats: m.seats.where((s) => s.deck == deck).toList(),
                          alongIsColumn: m.seats.map((s) => s.column).fold(0, math.max) >= m.seats.map((s) => s.row).fold(0, math.max),
                          front: deck == 'lower',
                          selected: selected,
                          onToggle: _toggle,
                        ),
                      ),
                      if (bus.policy.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        _Policy(text: bus.policy),
                      ],
                    ],
                  ),
      ),
      bottomSheet: _SeatBar(
        visible: selected.isNotEmpty,
        seats: selected,
        total: price.total,
        onContinue: () {
          final mm = map;
          if (mm == null) return;
          Navigator.of(context).push(bookRoute(BusCheckoutPage(
            searchId: widget.searchId,
            map: mm,
            seats: _chosen,
            from: widget.from,
            to: widget.to,
            date: widget.date,
          )));
        },
      ),
    );
  }
}

class _DeckSwitch extends StatelessWidget {
  const _DeckSwitch({required this.value, required this.onChanged, required this.counts});
  final String value;
  final ValueChanged<String> onChanged;
  final Map<String, int> counts;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final half = (c.maxWidth - 8) / 2;
        return Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: bookShadowSoft),
          child: Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 300),
                curve: bookEase,
                left: value == 'lower' ? 0 : half,
                top: 0,
                bottom: 0,
                width: half,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: busGradient),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(color: bookBus.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                ),
              ),
              Row(
                children: [
                  for (final d in ['lower', 'upper'])
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onChanged(d),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          child: Column(
                            children: [
                              AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 220),
                                style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 13, color: value == d ? Colors.white : bookNavy),
                                child: Text(d == 'lower' ? 'Lower deck' : 'Upper deck'),
                              ),
                              AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 220),
                                style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 10, color: value == d ? Colors.white70 : bookMuted),
                                child: Text('${counts[d] ?? 0} free'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    Widget item(String label, Color fill, Color border) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 14, height: 14, decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(4), border: Border.all(color: border, width: 1.5))),
            const SizedBox(width: 5),
            Text(label, style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: bookMuted)),
          ],
        );
    return Wrap(
      spacing: 14,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: [
        item('Available', Colors.white, const Color(0xFF9DB4E8)),
        item('Selected', bookBus, bookBus),
        item('For women', const Color(0xFFFDF2F8), const Color(0xFFF472B6)),
        item('Booked', const Color(0xFFE3E8F1), bookLine),
      ],
    );
  }
}

class _Placed {
  _Placed(this.seat, this.along, this.across, this.alongSpan, this.acrossSpan);
  final BusSeat seat;
  final int along;
  final int across;
  final int alongSpan;
  final int acrossSpan;
}

/// One deck. Positions come from the operator's grid; columns with no seat become the aisle.
class _DeckView extends StatelessWidget {
  const _DeckView({required this.seats, required this.alongIsColumn, required this.front, required this.selected, required this.onToggle, super.key});

  final List<BusSeat> seats;
  final bool alongIsColumn;
  final bool front;
  final List<String> selected;
  final ValueChanged<BusSeat> onToggle;

  static const cell = 46.0;
  static const aisle = 22.0;
  static const gap = 6.0;

  @override
  Widget build(BuildContext context) {
    if (seats.isEmpty) return const SizedBox.shrink();
    final placed = seats
        .map((s) => alongIsColumn ? _Placed(s, s.column, s.row, s.length, s.width) : _Placed(s, s.row, s.column, s.width, s.length))
        .toList();
    final taken = <String>{};
    var clash = false;
    for (final p in placed) {
      for (var a = 0; a < p.alongSpan; a++) {
        for (var c = 0; c < p.acrossSpan; c++) {
          if (!taken.add('${p.along + a}:${p.across + c}')) clash = true;
        }
      }
    }

    Widget body;
    if (clash) {
      // The operator sent overlapping positions, so show a simple grid instead of a wrong picture.
      body = Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [for (final p in placed) SizedBox(width: cell, height: cell, child: _SeatTile(seat: p.seat, on: selected.contains(p.seat.number), long: false, onTap: () => onToggle(p.seat)))],
      );
    } else {
      final firstAlong = placed.map((p) => p.along).reduce(math.min);
      final lastAlong = placed.map((p) => p.along + p.alongSpan - 1).reduce(math.max);
      final firstAcross = placed.map((p) => p.across).reduce(math.min);
      final lastAcross = placed.map((p) => p.across + p.acrossSpan - 1).reduce(math.max);
      final used = <int>{for (final p in placed) for (var i = 0; i < p.acrossSpan; i++) p.across + i};
      final laneX = <int, double>{};
      var x = 0.0;
      for (var lane = firstAcross; lane <= lastAcross; lane++) {
        laneX[lane] = x;
        x += (used.contains(lane) ? cell : aisle) + gap;
      }
      final width = x - gap;
      final height = (lastAlong - firstAlong + 1) * (cell + gap) - gap;
      body = SizedBox(
        width: width,
        height: height,
        child: Stack(
          children: [
            for (final p in placed)
              Positioned(
                left: laneX[p.across],
                top: (p.along - firstAlong) * (cell + gap),
                width: (laneX[p.across + p.acrossSpan - 1]! + cell) - laneX[p.across]!,
                height: p.alongSpan * cell + (p.alongSpan - 1) * gap,
                child: _SeatTile(seat: p.seat, on: selected.contains(p.seat.number), long: p.alongSpan > 1, onTap: () => onToggle(p.seat)),
              ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(34), bottom: Radius.circular(20)),
        border: Border.all(color: bookLine, width: 1.5),
        boxShadow: bookShadowCard,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(front ? 'FRONT' : 'UPPER DECK', style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w700, color: bookMuted, letterSpacing: 1)),
              const Spacer(),
              if (front) const Icon(Icons.trip_origin_rounded, size: 22, color: Color(0xFF94A3B8)),
            ],
          ),
          const Divider(color: bookLine, height: 18),
          FittedBox(fit: BoxFit.scaleDown, child: body),
        ],
      ),
    );
  }
}

class _SeatTile extends StatelessWidget {
  const _SeatTile({required this.seat, required this.on, required this.long, required this.onTap});
  final BusSeat seat;
  final bool on;
  final bool long;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final free = seat.available;
    final fill = !free
        ? const Color(0xFFE3E8F1)
        : on
            ? bookBus
            : seat.ladies
                ? const Color(0xFFFDF2F8)
                : Colors.white;
    final border = !free
        ? bookLine
        : on
            ? bookBus
            : seat.ladies
                ? const Color(0xFFF472B6)
                : const Color(0xFF9DB4E8);
    final text = !free ? const Color(0xFF94A3B8) : (on ? Colors.white : (seat.ladies ? const Color(0xFF9D174D) : bookNavy));
    return GestureDetector(
      onTap: free ? onTap : null,
      child: AnimatedScale(
        scale: on ? 1.06 : 1,
        duration: const Duration(milliseconds: 260),
        curve: bookEaseBack,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: bookEase,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: border, width: 1.5),
            boxShadow: on ? [BoxShadow(color: bookBus.withValues(alpha: 0.45), blurRadius: 10, offset: const Offset(0, 4))] : null,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(seat.number, style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w700, color: text, height: 1)),
                  if (free) ...[
                    const SizedBox(height: 2),
                    Text('₹${seat.price.round()}', style: GoogleFonts.poppins(fontSize: 8.5, fontWeight: FontWeight.w600, color: text.withValues(alpha: 0.8), height: 1)),
                  ],
                ],
              ),
              Positioned(
                bottom: 4,
                child: Container(
                  width: long ? 26 : 22,
                  height: long ? 5 : 3.5,
                  decoration: BoxDecoration(
                    color: !free ? const Color(0xFFCDD5E3) : (on ? Colors.white54 : (seat.ladies ? const Color(0xFFFBCFE8) : const Color(0xFFD5E0FA))),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Policy extends StatelessWidget {
  const _Policy({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final rows = text.split(';').map((r) => r.trim()).where((r) => r.isNotEmpty).toList();
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: bookShadowSoft),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          leading: const Icon(Icons.policy_outlined, color: busDeep),
          title: Text('Cancellation charges', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 13, color: bookNavy)),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          children: [
            for (final r in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(padding: EdgeInsets.only(top: 6), child: Icon(Icons.circle, size: 5, color: bookMuted)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(r, style: GoogleFonts.poppins(fontSize: 12, color: bookMuted, height: 1.4))),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SeatBar extends StatelessWidget {
  const _SeatBar({required this.visible, required this.seats, required this.total, required this.onContinue});
  final bool visible;
  final List<String> seats;
  final double total;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return AnimatedSlide(
      offset: visible ? Offset.zero : const Offset(0, 1.2),
      duration: const Duration(milliseconds: 360),
      curve: bookEase,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: const Duration(milliseconds: 260),
        child: Container(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [BoxShadow(color: Color(0x1F0F172A), blurRadius: 24, offset: Offset(0, -6))],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(seats.isEmpty ? '' : 'Seat${seats.length > 1 ? 's' : ''} ${seats.join(', ')}', maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600, color: bookMuted)),
                    AnimatedCount(value: total, format: (v) => inr(v), style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w800, color: bookNavy, height: 1.15)),
                    Text('incl. fee and GST', style: GoogleFonts.poppins(fontSize: 9.5, fontWeight: FontWeight.w500, color: bookMuted)),
                  ],
                ),
              ),
              SizedBox(width: 160, child: GradientCta(label: 'Continue', colors: busGradient, onTap: onContinue, height: 50)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SeatSkeleton extends StatelessWidget {
  const _SeatSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            const SkeletonBox(height: 52, radius: 16),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26)),
              child: Column(
                children: List.generate(
                  7,
                  (_) => const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [SkeletonBox(width: 44, height: 44), SizedBox(width: 6), SkeletonBox(width: 44, height: 44), SizedBox(width: 28), SkeletonBox(width: 44, height: 44), SizedBox(width: 6), SkeletonBox(width: 44, height: 44)]),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
