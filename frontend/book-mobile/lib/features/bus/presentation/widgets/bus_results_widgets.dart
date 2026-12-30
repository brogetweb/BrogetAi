import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/theme/motion.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';
import 'package:broget_book/features/bus/data/models/bus_models.dart';
import 'package:broget_book/features/bus/domain/bus_rules.dart';
import 'package:broget_book/features/bus/presentation/pages/bus_search_page.dart';
import 'package:broget_book/features/bus/presentation/viewmodels/bus_results_view_model.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class BusMiniDates extends StatelessWidget {
  const BusMiniDates({super.key, required this.value, required this.onChanged});
  final DateTime value;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final today = dayOnly(DateTime.now());
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return SizedBox(
      height: 54,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: 14,
        padding: const EdgeInsets.only(right: 14),
        separatorBuilder: (_, _) => const SizedBox(width: 7),
        itemBuilder: (context, i) {
          final d = today.add(Duration(days: i));
          final on = dayOnly(value) == d;
          return Pressable(
            onTap: () => onChanged(d),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              curve: bookEase,
              width: 52,
              decoration: BoxDecoration(
                color: on ? Colors.white : Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withValues(alpha: on ? 1 : 0.3)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    i == 0 ? 'Today' : days[d.weekday - 1],
                    style: GoogleFonts.poppins(fontSize: 9.5, fontWeight: FontWeight.w600, color: on ? busDeep : Colors.white70),
                  ),
                  Text(
                    '${d.day} ${monthOf(d)}',
                    style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w800, color: on ? busDeep : Colors.white),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class BusSortButton extends StatelessWidget {
  const BusSortButton({super.key, required this.value, required this.onChanged});
  final BusSort value;
  final ValueChanged<BusSort> onChanged;

  static const labels = {BusSort.cheapest: 'Cheapest', BusSort.earliest: 'Earliest', BusSort.fastest: 'Fastest', BusSort.seats: 'Most seats'};

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<BusSort>(
      initialValue: value,
      onSelected: onChanged,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      itemBuilder: (_) => [
        for (final e in labels.entries)
          PopupMenuItem(
            value: e.key,
            child: Text(
              e.value,
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: e.key == value ? bookBus : bookNavy),
            ),
          ),
      ],
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: busDeep.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: busDeep.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            const Icon(Icons.sort_rounded, size: 15, color: busDeep),
            const SizedBox(width: 5),
            Text(
              labels[value]!,
              style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w700, color: busDeep),
            ),
          ],
        ),
      ),
    );
  }
}

class BusTestBanner extends StatelessWidget {
  const BusTestBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      color: const Color(0xFFFFF7ED),
      child: Row(
        children: [
          const Icon(Icons.science_outlined, size: 15, color: busDeep),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              'Test mode: bookings here are trial tickets and take no money.',
              style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: busDeep),
            ),
          ),
        ],
      ),
    );
  }
}

class BusCard extends StatelessWidget {
  const BusCard({super.key, required this.bus, required this.onTap, this.cheapest = false});
  final BusTrip bus;
  final VoidCallback onTap;
  final bool cheapest;

  @override
  Widget build(BuildContext context) {
    final few = bus.seatsLeft > 0 && bus.seatsLeft <= 8;
    return Pressable(
      onTap: onTap,
      scale: 0.97,
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: bookShadowCard),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 14, 10),
              child: Row(
                children: [
                  Hero(
                    tag: 'bus-photo-${bus.id}-${bus.depart}',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.asset(bus.photo, width: 58, height: 58, fit: BoxFit.cover),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bus.operatorName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 14, color: bookNavy),
                        ),
                        Text(
                          bus.type,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 11, color: bookMuted),
                        ),
                        const SizedBox(height: 5),
                        Wrap(
                          spacing: 5,
                          runSpacing: 4,
                          children: [
                            if (bus.ac) const Pill('AC', icon: Icons.ac_unit_rounded, color: Color(0xFF0284C7)),
                            if (bus.sleeper) const Pill('Sleeper', color: Color(0xFF7C3AED)),
                            if (bus.seater) const Pill('Seater', color: Color(0xFF059669)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (cheapest)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 4),
                          child: Pill('Cheapest', color: Color(0xFF059669), solid: true),
                        ),
                      Text('from', style: GoogleFonts.poppins(fontSize: 10, color: bookMuted)),
                      Text(
                        inr(bus.fromPrice),
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 18, color: busDeep, height: 1.1),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              color: const Color(0xFFFFFAF5),
              child: Row(
                children: [
                  BusTimeColumn(time: bus.depart, align: CrossAxisAlignment.start),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Column(
                        children: [
                          Text(
                            longTime(bus.durationMinutes),
                            style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w700, color: bookMuted),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: bookBus, width: 1.6),
                                ),
                              ),
                              Expanded(child: Container(height: 1.5, color: bookBus.withValues(alpha: 0.35))),
                              const Icon(Icons.directions_bus_rounded, size: 14, color: bookBus),
                              Expanded(child: Container(height: 1.5, color: bookBus.withValues(alpha: 0.35))),
                              Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(shape: BoxShape.circle, color: bookBus),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  BusTimeColumn(time: bus.arrive, align: CrossAxisAlignment.end),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
              child: Row(
                children: [
                  Icon(Icons.event_seat_rounded, size: 14, color: few ? bookHotel : const Color(0xFF059669)),
                  const SizedBox(width: 4),
                  Text(
                    bus.seatsLeft <= 0 ? 'Check seats' : '${bus.seatsLeft} seats left',
                    style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w700, color: few ? bookHotel : const Color(0xFF059669)),
                  ),
                  const Spacer(),
                  Text(
                    'Select seats',
                    style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700, color: busDeep),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: busDeep, size: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BusTimeColumn extends StatelessWidget {
  const BusTimeColumn({super.key, required this.time, required this.align});
  final String time;
  final CrossAxisAlignment align;

  @override
  Widget build(BuildContext context) {
    final parts = time.split(' ');
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(
          parts.first,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 17, color: bookNavy, height: 1.1),
        ),
        if (parts.length > 1)
          Text(
            parts.sublist(1).join(' '),
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 10, color: bookMuted),
          ),
      ],
    );
  }
}

class BusSkeleton extends StatelessWidget {
  const BusSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: const Column(
          children: [
            Row(
              children: [
                SkeletonBox(width: 58, height: 58, radius: 14),
                SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(width: 130, height: 14),
                      SizedBox(height: 6),
                      SkeletonBox(width: 90),
                      SizedBox(height: 6),
                      SkeletonBox(width: 110, height: 16),
                    ],
                  ),
                ),
                SkeletonBox(width: 56, height: 22),
              ],
            ),
            SizedBox(height: 14),
            Row(children: [SkeletonBox(width: 50, height: 18), Spacer(), SkeletonBox(width: 120, height: 8), Spacer(), SkeletonBox(width: 50, height: 18)]),
          ],
        ),
      ),
    );
  }
}
