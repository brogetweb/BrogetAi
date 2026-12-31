import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:broget_book/features/bus/presentation/pages/bus_results_page.dart';
import 'package:broget_book/features/bus/presentation/viewmodels/bus_search_view_model.dart';
import 'package:broget_book/features/bus/presentation/pages/bus_trips_page.dart';
import 'package:broget_book/core/theme/motion.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';
import 'package:broget_book/core/widgets/common_widgets.dart';
import 'package:broget_book/features/bus/presentation/widgets/bus_search_widgets.dart';

const busGradient = [Color(0xFFF97316), Color(0xFFE11D48)];
const busDeep = Color(0xFFC2410C);

/// The Buses tab: search card over a photo header, then the buses running right now.
class BusSearchPage extends ConsumerStatefulWidget {
  const BusSearchPage({super.key});

  @override
  ConsumerState<BusSearchPage> createState() => _BusSearchPageState();
}

class _BusSearchPageState extends ConsumerState<BusSearchPage> {
  late BusSearchForm _form;
  late AsyncValue<BusAvailability> _routes;

  BusSearchFormNotifier get _formN => ref.read(busSearchFormProvider.notifier);

  Future<void> _refreshRoutes() => ref.refresh(busRoutesProvider.future).then((_) {}, onError: (_) {});

  Future<void> _pickCity(bool isFrom) async {
    final picked = await showBusCityPicker(context, title: isFrom ? 'Leaving from' : 'Going to', selected: isFrom ? _form.from : _form.to);
    if (picked == null || !mounted) return;
    isFrom ? _formN.setFrom(picked) : _formN.setTo(picked);
  }

  void _search() {
    if (!_form.canSearch) {
      showBookToast(context, 'Choose where you are leaving from and going to.', kind: BookToastKind.info);
      return;
    }
    if (_form.from == _form.to) {
      showBookToast(context, 'From and To cannot be the same city.', kind: BookToastKind.error);
      return;
    }
    Navigator.of(context).push(bookRoute(BusResultsPage(from: _form.from!, to: _form.to!, date: _form.date)));
  }

  @override
  Widget build(BuildContext context) {
    _form = ref.watch(busSearchFormProvider);
    _routes = ref.watch(busRoutesProvider);
    return _view(context);
  }

  Widget _view(BuildContext context) {
    return Scaffold(
      backgroundColor: bookWash,
      body: RefreshIndicator(
        color: bookBus,
        onRefresh: _refreshRoutes,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch, // Hero and form card share one box so the card paints above the hero curve.
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      ServiceHero(
                        image: 'assets/images/banner_bus.jpg',
                        colors: const [Color(0xEEF97316), Color(0xCCE11D48)],
                        icon: Icons.directions_bus_rounded,
                        title: 'Bus tickets',
                        subtitle: 'Pick your seat on buses across India',
                        badge: _isLive ? 'LIVE SEATS' : 'TEST MODE',
                      ),
                      Positioned(
                        right: 14,
                        top: MediaQuery.paddingOf(context).top + 14,
                        child: Pressable(
                          onTap: () => Navigator.of(context).push(bookRoute(const BusTripsPage())),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(99),
                              boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 4))],
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.confirmation_number_outlined, size: 15, color: busDeep),
                                const SizedBox(width: 5),
                                Text(
                                  'My trips',
                                  style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w700, color: busDeep),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Transform.translate(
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
                                      TapField(
                                        label: 'From',
                                        value: _form.from?.name ?? '',
                                        hint: 'Leaving from',
                                        icon: Icons.trip_origin_rounded,
                                        color: bookBus,
                                        onTap: () => _pickCity(true),
                                      ),
                                      const SizedBox(height: 8),
                                      TapField(
                                        label: 'To',
                                        value: _form.to?.name ?? '',
                                        hint: 'Going to',
                                        icon: Icons.location_on_rounded,
                                        color: bookHotel,
                                        onTap: () => _pickCity(false),
                                      ),
                                    ],
                                  ),
                                  Positioned(
                                    right: 14,
                                    child: Pressable(
                                      onTap: _formN.swap,
                                      child: AnimatedRotation(
                                        turns: _form.swapTurns,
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
                              Text(
                                'Journey date',
                                style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w700, color: bookMuted),
                              ),
                              const SizedBox(height: 6),
                              DateStrip(
                                value: _form.date,
                                color: bookBus,
                                onChanged: _formN.setDate,
                                onCalendar: () async {
                                  final d = await pickDay(
                                    context,
                                    initial: _form.date,
                                    first: dayOnly(DateTime.now()),
                                    color: bookBus,
                                    help: 'Journey date',
                                    days: 90,
                                  );
                                  if (d != null) _formN.setDate(d);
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
                ],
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
                      const FadeSlideIn(delay: Duration(milliseconds: 200), child: BusPerks()),
                      const SizedBox(height: 18),
                      SectionTitle('Buses running now', action: _routes.hasValue ? 'Refresh' : null, onAction: _refreshRoutes, color: bookBus),
                      const SizedBox(height: 3),
                      Text(
                        'Tap a route to see every bus and pick seats',
                        style: GoogleFonts.poppins(fontSize: 11.5, color: bookMuted, fontWeight: FontWeight.w500),
                      ),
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

  bool get _isLive {
    final env = _routes.value?.environment ?? '';
    return env.isEmpty || env == 'production';
  }

  Widget _routesView() {
    final data = _routes.value;
    if (data == null && _routes.hasError) {
      return EmptyState.error(_routes.error!, color: bookBus, title: 'Could not load buses', onRetry: _refreshRoutes, compact: true);
    }
    // Still loading, or the server is still preparing the list after a restart.
    if (data == null || (data.checking && data.routes.isEmpty)) {
      return Column(
        children: List.generate(2, (_) => const Padding(padding: EdgeInsets.only(bottom: 10), child: BusRouteSkeleton())),
      );
    }
    final list = data.routes;
    if (list.isEmpty) {
      return EmptyState(
        icon: Icons.directions_bus_outlined,
        title: 'No buses listed right now',
        message: 'Search any route above to see every bus for your date.',
        color: bookBus,
        action: 'Search a route',
        onAction: _search,
        compact: true,
      );
    }
    return Column(
      children: [
        for (var i = 0; i < list.length; i++)
          FadeSlideIn(
            delay: FadeSlideIn.stagger(i),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: BusRouteCard(
                route: list[i],
                onTap: () {
                  final r = list[i];
                  Navigator.of(context).push(bookRoute(BusResultsPage(from: r.from, to: r.to, date: DateTime.tryParse(r.date) ?? _form.date)));
                },
              ),
            ),
          ),
      ],
    );
  }
}
