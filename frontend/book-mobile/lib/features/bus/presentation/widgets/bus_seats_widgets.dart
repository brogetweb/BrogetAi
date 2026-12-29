import 'dart:math' as math;

import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/theme/motion.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';
import 'package:broget_book/features/bus/data/models/bus_models.dart';
import 'package:broget_book/features/bus/presentation/pages/bus_search_page.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class BusDeckSwitch extends StatelessWidget {
  const BusDeckSwitch({super.key, required this.value, required this.onChanged, required this.counts});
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

class BusLegend extends StatelessWidget {
  const BusLegend({super.key});

  @override
  Widget build(BuildContext context) {
    Widget item(String label, Color fill, Color border) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: border, width: 1.5),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: bookMuted),
        ),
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

class BusPlacedSeat {
  BusPlacedSeat(this.seat, this.along, this.across, this.alongSpan, this.acrossSpan);
  final BusSeat seat;
  final int along;
  final int across;
  final int alongSpan;
  final int acrossSpan;
}

/// One deck. Positions come from the operator's grid; columns with no seat become the aisle.
class BusDeckView extends StatelessWidget {
  const BusDeckView({required this.seats, required this.alongIsColumn, required this.front, required this.selected, required this.onToggle, super.key});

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
        .map((s) => alongIsColumn ? BusPlacedSeat(s, s.column, s.row, s.length, s.width) : BusPlacedSeat(s, s.row, s.column, s.width, s.length))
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
        children: [
          for (final p in placed)
            SizedBox(
              width: cell,
              height: cell,
              child: BusSeatTile(seat: p.seat, on: selected.contains(p.seat.number), long: false, onTap: () => onToggle(p.seat)),
            ),
        ],
      );
    } else {
      final firstAlong = placed.map((p) => p.along).reduce(math.min);
      final lastAlong = placed.map((p) => p.along + p.alongSpan - 1).reduce(math.max);
      final firstAcross = placed.map((p) => p.across).reduce(math.min);
      final lastAcross = placed.map((p) => p.across + p.acrossSpan - 1).reduce(math.max);
      final used = <int>{
        for (final p in placed)
          for (var i = 0; i < p.acrossSpan; i++) p.across + i,
      };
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
                child: BusSeatTile(seat: p.seat, on: selected.contains(p.seat.number), long: p.alongSpan > 1, onTap: () => onToggle(p.seat)),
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
              Text(
                front ? 'FRONT' : 'UPPER DECK',
                style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w700, color: bookMuted, letterSpacing: 1),
              ),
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

class BusSeatTile extends StatelessWidget {
  const BusSeatTile({super.key, required this.seat, required this.on, required this.long, required this.onTap});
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
                  Text(
                    seat.number,
                    style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w700, color: text, height: 1),
                  ),
                  if (free) ...[
                    const SizedBox(height: 2),
                    Text(
                      '₹${seat.price.round()}',
                      style: GoogleFonts.poppins(fontSize: 8.5, fontWeight: FontWeight.w600, color: text.withValues(alpha: 0.8), height: 1),
                    ),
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

class BusPolicy extends StatelessWidget {
  const BusPolicy({super.key, required this.text});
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
          title: Text(
            'Cancellation charges',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 13, color: bookNavy),
          ),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          children: [
            for (final r in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Icon(Icons.circle, size: 5, color: bookMuted),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(r, style: GoogleFonts.poppins(fontSize: 12, color: bookMuted, height: 1.4)),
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

class BusSeatBar extends StatelessWidget {
  const BusSeatBar({super.key, required this.visible, required this.seats, required this.total, required this.onContinue});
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
                    Text(
                      seats.isEmpty ? '' : 'Seat${seats.length > 1 ? 's' : ''} ${seats.join(', ')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600, color: bookMuted),
                    ),
                    AnimatedCount(
                      value: total,
                      format: (v) => inr(v),
                      style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w800, color: bookNavy, height: 1.15),
                    ),
                    Text(
                      'incl. fee and GST',
                      style: GoogleFonts.poppins(fontSize: 9.5, fontWeight: FontWeight.w500, color: bookMuted),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 160,
                child: GradientCta(label: 'Continue', colors: busGradient, onTap: onContinue, height: 50),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class BusSeatSkeleton extends StatelessWidget {
  const BusSeatSkeleton({super.key});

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
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SkeletonBox(width: 44, height: 44),
                        SizedBox(width: 6),
                        SkeletonBox(width: 44, height: 44),
                        SizedBox(width: 28),
                        SkeletonBox(width: 44, height: 44),
                        SizedBox(width: 6),
                        SkeletonBox(width: 44, height: 44),
                      ],
                    ),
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
