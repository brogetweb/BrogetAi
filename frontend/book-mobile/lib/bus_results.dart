import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'bus_api.dart';
import 'bus_search.dart';
import 'bus_seats.dart';
import 'motion.dart';
import 'theme.dart';
import 'travel_ui.dart';

enum _Sort { cheapest, earliest, fastest, seats }

/// Every bus on a route and date, with quick filters and sorting.
class BusResultsPage extends StatefulWidget {
  const BusResultsPage({required this.from, required this.to, required this.date, this.preloaded, super.key});

  final BusCity from;
  final BusCity to;
  final DateTime date;
  final BusSearchResult? preloaded;

  @override
  State<BusResultsPage> createState() => _BusResultsPageState();
}

class _BusResultsPageState extends State<BusResultsPage> {
  late DateTime date = widget.date;
  BusSearchResult? result;
  String? error;
  var loading = false;

  var ac = false;
  var nonAc = false;
  var sleeper = false;
  var seater = false;
  var evening = false;
  var sort = _Sort.cheapest;

  @override
  void initState() {
    super.initState();
    if (widget.preloaded != null) {
      result = widget.preloaded;
    } else {
      _search();
    }
  }

  Future<void> _search() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final r = await BusApi.instance.search(fromId: widget.from.id, toId: widget.to.id, date: isoDay(date));
      if (mounted) setState(() => result = r);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _changeDate(DateTime d) {
    if (dayOnly(d) == dayOnly(date)) return;
    setState(() {
      date = d;
      result = null;
    });
    _search();
  }

  List<BusTrip> get _rows {
    final list = (result?.buses ?? const <BusTrip>[]).where((b) {
      if (ac && !b.ac) return false;
      if (nonAc && b.ac) return false;
      if (sleeper && !b.sleeper) return false;
      if (seater && !b.seater) return false;
      if (evening && b.departMinutes < 18 * 60) return false;
      return true;
    }).toList();
    switch (sort) {
      case _Sort.cheapest:
        list.sort((a, b) => a.fromPrice.compareTo(b.fromPrice));
      case _Sort.earliest:
        list.sort((a, b) => a.departMinutes.compareTo(b.departMinutes));
      case _Sort.fastest:
        list.sort((a, b) => a.durationMinutes.compareTo(b.durationMinutes));
      case _Sort.seats:
        list.sort((a, b) => b.seatsLeft.compareTo(a.seatsLeft));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    final r = result;
    return Scaffold(
      backgroundColor: bookWash,
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          SliverAppBar(
            pinned: true,
            expandedHeight: 170,
            backgroundColor: busDeep,
            foregroundColor: Colors.white,
            leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => Navigator.pop(context)),
            title: Text('${widget.from.name} to ${widget.to.name}', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 15, color: Colors.white)),
            centerTitle: false,
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.parallax,
              background: Container(
                decoration: const BoxDecoration(gradient: LinearGradient(colors: busGradient, begin: Alignment.topLeft, end: Alignment.bottomRight)),
                padding: EdgeInsets.fromLTRB(14, MediaQuery.paddingOf(context).top + 60, 0, 12),
                alignment: Alignment.bottomLeft,
                child: _MiniDates(value: date, onChanged: _changeDate),
              ),
            ),
          ),
        ],
        body: Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    _SortButton(value: sort, onChanged: (s) => setState(() => sort = s)),
                    ToggleChip(label: 'AC', icon: Icons.ac_unit_rounded, on: ac, color: bookBus, onTap: () => setState(() { ac = !ac; if (ac) nonAc = false; })),
                    ToggleChip(label: 'Non AC', on: nonAc, color: bookBus, onTap: () => setState(() { nonAc = !nonAc; if (nonAc) ac = false; })),
                    ToggleChip(label: 'Sleeper', icon: Icons.bed_rounded, on: sleeper, color: bookBus, onTap: () => setState(() => sleeper = !sleeper)),
                    ToggleChip(label: 'Seater', icon: Icons.event_seat_rounded, on: seater, color: bookBus, onTap: () => setState(() => seater = !seater)),
                    ToggleChip(label: 'After 6 PM', icon: Icons.nights_stay_rounded, on: evening, color: bookBus, onTap: () => setState(() => evening = !evening)),
                  ],
                ),
              ),
            ),
            if (r != null && r.isTest) const _TestBanner(),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                child: _body(rows),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(List<BusTrip> rows) {
    if (loading || (result == null && error == null)) {
      return ListView(
        key: const ValueKey('loading'),
        padding: const EdgeInsets.all(14),
        children: List.generate(4, (_) => const Padding(padding: EdgeInsets.only(bottom: 12), child: _BusSkeleton())),
      );
    }
    if (error != null) {
      return Center(key: const ValueKey('error'), child: EmptyState(icon: Icons.cloud_off_rounded, title: 'Search did not work', message: error!, color: bookBus, action: 'Try again', onAction: _search));
    }
    if (rows.isEmpty) {
      final any = (result?.buses ?? const []).isNotEmpty;
      return Center(
        key: const ValueKey('empty'),
        child: EmptyState(
          icon: Icons.directions_bus_outlined,
          title: any ? 'No bus matches these filters' : 'No buses on this date',
          message: any ? 'Turn off a filter to see more buses.' : 'Try another date from the strip above.',
          color: bookBus,
          action: any ? 'Clear filters' : null,
          onAction: () => setState(() => ac = nonAc = sleeper = seater = evening = false),
        ),
      );
    }
    return ListView.builder(
      key: ValueKey('list-$sort-$ac$nonAc$sleeper$seater$evening-${result?.searchId}'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
      itemCount: rows.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10, left: 2),
            child: Text('${rows.length} bus${rows.length == 1 ? '' : 'es'} found', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700, color: bookMuted)),
          );
        }
        final bus = rows[i - 1];
        return FadeSlideIn(
          delay: FadeSlideIn.stagger(i - 1),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _BusCard(
              bus: bus,
              cheapest: i == 1 && sort == _Sort.cheapest,
              onTap: () => Navigator.of(context).push(bookRoute(BusSeatsPage(searchId: result!.searchId, bus: bus, from: widget.from, to: widget.to, date: date))),
            ),
          ),
        );
      },
    );
  }
}

class _MiniDates extends StatelessWidget {
  const _MiniDates({required this.value, required this.onChanged});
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
                  Text(i == 0 ? 'Today' : days[d.weekday - 1], style: GoogleFonts.poppins(fontSize: 9.5, fontWeight: FontWeight.w600, color: on ? busDeep : Colors.white70)),
                  Text('${d.day} ${monthOf(d)}', style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w800, color: on ? busDeep : Colors.white)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SortButton extends StatelessWidget {
  const _SortButton({required this.value, required this.onChanged});
  final _Sort value;
  final ValueChanged<_Sort> onChanged;

  static const labels = {_Sort.cheapest: 'Cheapest', _Sort.earliest: 'Earliest', _Sort.fastest: 'Fastest', _Sort.seats: 'Most seats'};

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_Sort>(
      initialValue: value,
      onSelected: onChanged,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      itemBuilder: (_) => [
        for (final e in labels.entries)
          PopupMenuItem(value: e.key, child: Text(e.value, style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: e.key == value ? bookBus : bookNavy))),
      ],
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(color: busDeep.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(99), border: Border.all(color: busDeep.withValues(alpha: 0.25))),
        child: Row(
          children: [
            const Icon(Icons.sort_rounded, size: 15, color: busDeep),
            const SizedBox(width: 5),
            Text(labels[value]!, style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w700, color: busDeep)),
          ],
        ),
      ),
    );
  }
}

class _TestBanner extends StatelessWidget {
  const _TestBanner();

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
          Expanded(child: Text('Test mode: bookings here are trial tickets and take no money.', style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: busDeep))),
        ],
      ),
    );
  }
}

class _BusCard extends StatelessWidget {
  const _BusCard({required this.bus, required this.onTap, this.cheapest = false});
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
                    child: ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.asset(bus.photo, width: 58, height: 58, fit: BoxFit.cover)),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(bus.operatorName, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 14, color: bookNavy)),
                        Text(bus.type, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 11, color: bookMuted)),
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
                      if (cheapest) const Padding(padding: EdgeInsets.only(bottom: 4), child: Pill('Cheapest', color: Color(0xFF059669), solid: true)),
                      Text('from', style: GoogleFonts.poppins(fontSize: 10, color: bookMuted)),
                      Text(inr(bus.fromPrice), style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 18, color: busDeep, height: 1.1)),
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
                  _Time(time: bus.depart, align: CrossAxisAlignment.start),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Column(
                        children: [
                          Text(longTime(bus.durationMinutes), style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w700, color: bookMuted)),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Container(width: 7, height: 7, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: bookBus, width: 1.6))),
                              Expanded(child: Container(height: 1.5, color: bookBus.withValues(alpha: 0.35))),
                              const Icon(Icons.directions_bus_rounded, size: 14, color: bookBus),
                              Expanded(child: Container(height: 1.5, color: bookBus.withValues(alpha: 0.35))),
                              Container(width: 7, height: 7, decoration: const BoxDecoration(shape: BoxShape.circle, color: bookBus)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  _Time(time: bus.arrive, align: CrossAxisAlignment.end),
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
                  Text('Select seats', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700, color: busDeep)),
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

class _Time extends StatelessWidget {
  const _Time({required this.time, required this.align});
  final String time;
  final CrossAxisAlignment align;

  @override
  Widget build(BuildContext context) {
    final parts = time.split(' ');
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(parts.first, style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 17, color: bookNavy, height: 1.1)),
        if (parts.length > 1) Text(parts.sublist(1).join(' '), style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 10, color: bookMuted)),
      ],
    );
  }
}

class _BusSkeleton extends StatelessWidget {
  const _BusSkeleton();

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
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [SkeletonBox(width: 130, height: 14), SizedBox(height: 6), SkeletonBox(width: 90), SizedBox(height: 6), SkeletonBox(width: 110, height: 16)])),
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
