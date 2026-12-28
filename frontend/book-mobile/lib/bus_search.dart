import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'bus_api.dart';
import 'bus_results.dart';
import 'bus_trips.dart';
import 'motion.dart';
import 'theme.dart';
import 'travel_ui.dart';
import 'widgets.dart';

const busGradient = [Color(0xFFF97316), Color(0xFFE11D48)];
const busDeep = Color(0xFFC2410C);

/// The Buses tab: search card over a photo header, then the buses running right now.
class BusSearchPage extends StatefulWidget {
  const BusSearchPage({super.key});

  @override
  State<BusSearchPage> createState() => _BusSearchPageState();
}

class _BusSearchPageState extends State<BusSearchPage> {
  BusCity? from = const BusCity('4', 'Mumbai');
  BusCity? to = const BusCity('51', 'Pune');
  DateTime date = dayOnly(DateTime.now().add(const Duration(days: 1)));
  var swapTurns = 0.0;

  List<BusRoute>? routes;
  String environment = '';
  String? routesError;
  Timer? _retry;

  @override
  void initState() {
    super.initState();
    _loadRoutes();
  }

  @override
  void dispose() {
    _retry?.cancel();
    super.dispose();
  }

  Future<void> _loadRoutes() async {
    setState(() => routesError = null);
    try {
      final r = await BusApi.instance.available();
      if (!mounted) return;
      setState(() {
        routes = r.routes;
        environment = r.environment;
      });
      // The server fills this list in the background after a restart. Look again shortly.
      if (r.checking && r.routes.isEmpty) {
        _retry?.cancel();
        _retry = Timer(const Duration(seconds: 6), _loadRoutes);
      }
    } catch (e) {
      if (mounted) setState(() => routesError = '$e');
    }
  }

  Future<void> _pickCity(bool isFrom) async {
    final picked = await showBusCityPicker(context, title: isFrom ? 'Leaving from' : 'Going to', selected: isFrom ? from : to);
    if (picked == null || !mounted) return;
    setState(() {
      if (isFrom) {
        from = picked;
        if (to == picked) to = null;
      } else {
        to = picked;
        if (from == picked) from = null;
      }
    });
  }

  void _swap() {
    setState(() {
      swapTurns += 0.5;
      final old = from;
      from = to;
      to = old;
    });
  }

  void _search() {
    if (from == null || to == null) {
      showBookToast(context, 'Choose where you are leaving from and going to.', kind: BookToastKind.info);
      return;
    }
    Navigator.of(context).push(bookRoute(BusResultsPage(from: from!, to: to!, date: date)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bookWash,
      body: RefreshIndicator(
        color: bookBus,
        onRefresh: _loadRoutes,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            SliverToBoxAdapter(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  ServiceHero(
                    image: 'assets/images/banner_bus.jpg',
                    colors: const [Color(0xEEF97316), Color(0xCCE11D48)],
                    icon: Icons.directions_bus_rounded,
                    title: 'Bus tickets',
                    subtitle: 'Pick your seat on buses across India',
                    badge: environment.isEmpty || environment == 'production' ? 'LIVE SEATS' : 'TEST MODE',
                  ),
                  Positioned(
                    right: 14,
                    top: MediaQuery.paddingOf(context).top + 14,
                    child: Pressable(
                      onTap: () => Navigator.of(context).push(bookRoute(const BusTripsPage())),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99), boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 4))]),
                        child: Row(
                          children: [
                            const Icon(Icons.confirmation_number_outlined, size: 15, color: busDeep),
                            const SizedBox(width: 5),
                            Text('My trips', style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w700, color: busDeep)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SliverToBoxAdapter(
              child: Transform.translate(
                offset: const Offset(0, -58),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: FadeSlideIn(
                    delay: const Duration(milliseconds: 120),
                    offset: 30,
                    child: FloatCard(
                      tint: bookBus,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Stack(
                            alignment: Alignment.centerRight,
                            children: [
                              Column(
                                children: [
                                  TapField(label: 'From', value: from?.name ?? '', hint: 'Leaving from', icon: Icons.trip_origin_rounded, color: bookBus, onTap: () => _pickCity(true)),
                                  const SizedBox(height: 8),
                                  TapField(label: 'To', value: to?.name ?? '', hint: 'Going to', icon: Icons.location_on_rounded, color: bookHotel, onTap: () => _pickCity(false)),
                                ],
                              ),
                              Positioned(
                                right: 14,
                                child: Pressable(
                                  onTap: _swap,
                                  child: AnimatedRotation(
                                    turns: swapTurns,
                                    duration: const Duration(milliseconds: 420),
                                    curve: bookEaseBack,
                                    child: Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(colors: busGradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white, width: 3),
                                        boxShadow: [BoxShadow(color: bookBus.withValues(alpha: 0.4), blurRadius: 12, offset: const Offset(0, 4))],
                                      ),
                                      child: const Icon(Icons.swap_vert_rounded, color: Colors.white, size: 20),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text('Journey date', style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w700, color: bookMuted)),
                          const SizedBox(height: 6),
                          DateStrip(
                            value: date,
                            color: bookBus,
                            onChanged: (d) => setState(() => date = d),
                            onCalendar: () async {
                              final d = await pickDay(context, initial: date, first: dayOnly(DateTime.now()), color: bookBus, help: 'Journey date', days: 90);
                              if (d != null) setState(() => date = d);
                            },
                          ),
                          const SizedBox(height: 14),
                          GradientCta(label: 'Search Buses', colors: busGradient, icon: Icons.search_rounded, onTap: _search),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Transform.translate(
                offset: const Offset(0, -40),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const FadeSlideIn(delay: Duration(milliseconds: 200), child: _Perks()),
                      const SizedBox(height: 18),
                      SectionTitle('Buses running now', action: routes == null ? null : 'Refresh', onAction: _loadRoutes, color: bookBus),
                      const SizedBox(height: 3),
                      Text('Tap a route to see every bus and pick seats', style: GoogleFonts.poppins(fontSize: 11.5, color: bookMuted, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 10),
                      _routesView(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _routesView() {
    if (routesError != null && routes == null) {
      return EmptyState(icon: Icons.wifi_off_rounded, title: 'Could not load buses', message: routesError!, color: bookBus, action: 'Try again', onAction: _loadRoutes);
    }
    final list = routes;
    if (list == null || (list.isEmpty && _retry?.isActive == true)) {
      return Column(children: List.generate(2, (_) => const Padding(padding: EdgeInsets.only(bottom: 10), child: _RouteSkeleton())));
    }
    if (list.isEmpty) {
      return const EmptyState(icon: Icons.directions_bus_outlined, title: 'No buses listed right now', message: 'Search any route above to see buses for your date.', color: bookBus);
    }
    return Column(
      children: [
        for (var i = 0; i < list.length; i++)
          FadeSlideIn(
            delay: FadeSlideIn.stagger(i),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _RouteCard(
                route: list[i],
                onTap: () {
                  final r = list[i];
                  Navigator.of(context).push(bookRoute(BusResultsPage(
                    from: r.from,
                    to: r.to,
                    date: DateTime.tryParse(r.date) ?? date,
                    preloaded: BusSearchResult(searchId: r.searchId, environment: environment, buses: r.buses),
                  )));
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _Perks extends StatelessWidget {
  const _Perks();

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.event_seat_rounded, 'Choose\nyour seat', Color(0xFFF97316)),
      (Icons.place_rounded, 'Boarding\npoints', Color(0xFFE11D48)),
      (Icons.female_rounded, 'Women\nseats shown', Color(0xFFDB2777)),
      (Icons.picture_as_pdf_rounded, 'Instant\ne-ticket', Color(0xFF0066FF)),
    ];
    return Row(
      children: [
        for (final (icon, label, color) in items)
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: bookShadowSoft),
              child: Column(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(11)),
                    child: Icon(icon, size: 17, color: color),
                  ),
                  const SizedBox(height: 5),
                  Text(label, textAlign: TextAlign.center, style: GoogleFonts.poppins(fontSize: 9.5, fontWeight: FontWeight.w600, color: bookNavy, height: 1.25)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _RouteCard extends StatelessWidget {
  const _RouteCard({required this.route, required this.onTap});

  final BusRoute route;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final buses = route.buses;
    final cheapest = buses.isEmpty ? 0.0 : buses.map((b) => b.fromPrice).reduce((a, b) => a < b ? a : b);
    final photo = buses.isEmpty ? 'assets/images/buses/coach.jpg' : buses.first.photo;
    final operators = buses.map((b) => b.operatorName).toSet();
    return Pressable(
      onTap: onTap,
      scale: 0.97,
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: bookShadowCard),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            SizedBox(
              height: 112,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(photo, fit: BoxFit.cover),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x10000000), Color(0xD9140A05)]),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 12,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(niceIso(route.date), style: GoogleFonts.poppins(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600)),
                              Row(
                                children: [
                                  Flexible(child: Text(route.from.name, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800))),
                                  const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 16)),
                                  Flexible(child: Text(route.to.name, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800))),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Pill('${buses.length} buses', color: bookBus, solid: true),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      operators.take(2).join(', ') + (operators.length > 2 ? ' and more' : ''),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600, color: bookMuted),
                    ),
                  ),
                  Text('from ', style: GoogleFonts.poppins(fontSize: 11, color: bookMuted)),
                  Text(inr(cheapest), style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w800, color: busDeep)),
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_right_rounded, color: busDeep),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RouteSkeleton extends StatelessWidget {
  const _RouteSkeleton();

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBox(height: 112, radius: 20),
            Padding(
              padding: EdgeInsets.all(14),
              child: Row(children: [SkeletonBox(width: 140), Spacer(), SkeletonBox(width: 60, height: 16)]),
            ),
          ],
        ),
      ),
    );
  }
}

/// Full-height sheet with a search box. Results come from the server as you type.
Future<BusCity?> showBusCityPicker(BuildContext context, {required String title, BusCity? selected}) {
  return showModalBottomSheet<BusCity>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _CitySheet(title: title, selected: selected),
  );
}

class _CitySheet extends StatefulWidget {
  const _CitySheet({required this.title, this.selected});
  final String title;
  final BusCity? selected;

  @override
  State<_CitySheet> createState() => _CitySheetState();
}

class _CitySheetState extends State<_CitySheet> {
  final _text = TextEditingController();
  Timer? _debounce;
  List<BusCity>? cities;
  String? error;
  var _seq = 0;

  @override
  void initState() {
    super.initState();
    _load('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    super.dispose();
  }

  Future<void> _load(String q) async {
    final mine = ++_seq;
    try {
      final list = await BusApi.instance.cities(q);
      if (mounted && mine == _seq) setState(() { cities = list; error = null; });
    } catch (e) {
      if (mounted && mine == _seq) setState(() => error = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height * 0.86;
    final list = cities;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        height: height,
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(width: 42, height: 4.5, decoration: BoxDecoration(color: bookLine, borderRadius: BorderRadius.circular(99))),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
              child: Row(
                children: [
                  Expanded(child: Text(widget.title, style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 18, color: bookNavy))),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded, color: bookMuted)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: TextField(
                controller: _text,
                autofocus: true,
                textInputAction: TextInputAction.search,
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14.5, color: bookNavy),
                decoration: InputDecoration(
                  hintText: 'Search city, for example Pune',
                  hintStyle: GoogleFonts.poppins(color: const Color(0xFF94A3B8), fontWeight: FontWeight.w500, fontSize: 14),
                  prefixIcon: const Icon(Icons.search_rounded, color: bookBus),
                  filled: true,
                  fillColor: bookField,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: bookLine)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: bookLine)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: bookBus, width: 1.6)),
                ),
                onChanged: (v) {
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 250), () => _load(v));
                },
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(_text.text.trim().isEmpty ? 'POPULAR CITIES' : 'MATCHING CITIES', style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w700, color: bookMuted, letterSpacing: 0.8)),
              ),
            ),
            Expanded(
              child: error != null && list == null
                  ? EmptyState(icon: Icons.wifi_off_rounded, title: 'Could not load cities', message: error!, color: bookBus, action: 'Retry', onAction: () => _load(_text.text))
                  : list == null
                      ? const Center(child: CircularProgressIndicator(color: bookBus))
                      : list.isEmpty
                          ? const EmptyState(icon: Icons.search_off_rounded, title: 'No city found', message: 'Check the spelling or try a nearby big city.', color: bookBus)
                          : ListView.builder(
                              physics: const BouncingScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(10, 0, 10, 20),
                              itemCount: list.length,
                              itemBuilder: (context, i) {
                                final city = list[i];
                                final on = city == widget.selected;
                                return FadeSlideIn(
                                  key: ValueKey('${_text.text}-${city.id}'),
                                  delay: FadeSlideIn.stagger(i, stepMs: 25),
                                  offset: 10,
                                  child: ListTile(
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                    tileColor: on ? bookBus.withValues(alpha: 0.07) : null,
                                    leading: Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(color: bookBus.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                                      child: const Icon(Icons.location_city_rounded, size: 18, color: bookBus),
                                    ),
                                    title: Text(city.name, style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 14, color: bookNavy)),
                                    trailing: on ? const Icon(Icons.check_circle_rounded, color: bookBus) : const Icon(Icons.north_west_rounded, size: 16, color: Color(0xFFCBD5E1)),
                                    onTap: () => Navigator.pop(context, city),
                                  ),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
