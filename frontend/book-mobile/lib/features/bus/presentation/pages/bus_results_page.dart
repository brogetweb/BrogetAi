import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:broget_book/core/state/provider_utils.dart';

import 'package:broget_book/features/bus/data/models/bus_models.dart';
import 'package:broget_book/features/bus/presentation/pages/bus_search_page.dart';
import 'package:broget_book/features/bus/presentation/pages/bus_seats_page.dart';
import 'package:broget_book/features/bus/presentation/viewmodels/bus_results_view_model.dart';
import 'package:broget_book/core/theme/motion.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';
import 'package:broget_book/features/bus/presentation/widgets/bus_results_widgets.dart';

/// Every bus on a route and date, with quick filters and sorting.
/// Results come from [busResultsProvider] (cached), filters from [busFiltersProvider].
class BusResultsPage extends ConsumerStatefulWidget {
  const BusResultsPage({required this.from, required this.to, required this.date, this.preloaded, super.key});

  final BusCity from;
  final BusCity to;
  final DateTime date;

  /// Buses the caller already has (from "Buses running now"), shown at once with no loading.
  final BusSearchResult? preloaded;

  @override
  ConsumerState<BusResultsPage> createState() => _BusResultsPageState();
}

class _BusResultsPageState extends ConsumerState<BusResultsPage> {
  /// The day picked in the strip. Pure screen state, so it lives here.
  late DateTime _date = widget.date;

  BusQuery get _query => (from: widget.from, to: widget.to, date: isoDay(_date));

  @override
  void initState() {
    super.initState();
    final seed = widget.preloaded;
    if (seed != null) ref.read(busSearchCacheProvider)[_query] = seed;
  }

  void _changeDate(DateTime d) {
    if (dayOnly(d) != dayOnly(_date)) setState(() => _date = d);
  }

  @override
  Widget build(BuildContext context) {
    final query = _query;
    final buses = ref.watch(visibleBusesProvider(query));
    final result = ref.watch(busResultsProvider(query)).value;
    final f = ref.watch(busFiltersProvider(busRouteKey(query)));
    final filters = ref.read(busFiltersProvider(busRouteKey(query)).notifier);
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
            title: Text(
              '${widget.from.name} to ${widget.to.name}',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 15, color: Colors.white),
            ),
            centerTitle: false,
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.parallax,
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: busGradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
                ),
                padding: EdgeInsets.fromLTRB(14, MediaQuery.paddingOf(context).top + 60, 0, 12),
                alignment: Alignment.bottomLeft,
                child: BusMiniDates(value: _date, onChanged: _changeDate),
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
                    BusSortButton(value: f.sort, onChanged: filters.setSort),
                    ToggleChip(label: 'AC', icon: Icons.ac_unit_rounded, on: f.ac, color: bookBus, onTap: filters.toggleAc),
                    ToggleChip(label: 'Non AC', on: f.nonAc, color: bookBus, onTap: filters.toggleNonAc),
                    ToggleChip(label: 'Sleeper', icon: Icons.bed_rounded, on: f.sleeper, color: bookBus, onTap: filters.toggleSleeper),
                    ToggleChip(label: 'Seater', icon: Icons.event_seat_rounded, on: f.seater, color: bookBus, onTap: filters.toggleSeater),
                    ToggleChip(label: 'After 6 PM', icon: Icons.nights_stay_rounded, on: f.evening, color: bookBus, onTap: filters.toggleEvening),
                  ],
                ),
              ),
            ),
            if (r != null && r.isTest) const BusTestBanner(),
            Expanded(
              child: AnimatedSwitcher(duration: const Duration(milliseconds: 320), child: _body(buses, result, f, filters)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(AsyncValue<List<BusTrip>> buses, BusSearchResult? result, BusFilters f, BusFiltersNotifier filters) {
    final query = _query;
    return switch (buses) {
      _ when buses.isFirstLoad => ListView(
        key: const ValueKey('loading'),
        padding: const EdgeInsets.all(14),
        children: List.generate(4, (_) => const Padding(padding: EdgeInsets.only(bottom: 12), child: BusSkeleton())),
      ),
      AsyncValue(:final error?) when !buses.hasValue => Center(
        key: const ValueKey('error'),
        child: EmptyState.error(error, color: bookBus, title: 'Search did not work', onRetry: () => ref.invalidate(busResultsProvider(query))),
      ),
      AsyncValue(:final value?) when value.isEmpty => Center(
        key: const ValueKey('empty'),
        child: f.any && (result?.buses.isNotEmpty ?? false)
            ? EmptyState(
                icon: Icons.filter_alt_off_rounded,
                title: 'No bus matches these filters',
                message: '${result!.buses.length} buses run on this day. Turn off a filter to see them.',
                color: bookBus,
                action: 'Clear filters',
                onAction: filters.clear,
              )
            : EmptyState(
                icon: Icons.directions_bus_outlined,
                title: 'No buses on ${shortDate(_date)}',
                message: 'Operators have no seats on this day yet. Pick another date from the strip above.',
                color: bookBus,
                action: 'Try next day',
                onAction: () => _changeDate(_date.add(const Duration(days: 1))),
              ),
      ),
      AsyncValue(:final value) => RefreshIndicator(
        key: ValueKey('list-${f.key}-${result?.searchId}'),
        color: bookBus,
        onRefresh: () => ref.refresh(busResultsProvider(query).future).then((_) {}, onError: (_) {}),
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
          itemCount: (value?.length ?? 0) + 1,
          itemBuilder: (context, i) {
            final rows = value!;
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10, left: 2),
                child: Text(
                  '${rows.length} bus${rows.length == 1 ? '' : 'es'} found',
                  style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700, color: bookMuted),
                ),
              );
            }
            final bus = rows[i - 1];
            return FadeSlideIn(
              delay: FadeSlideIn.stagger(i - 1),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: BusCard(
                  bus: bus,
                  cheapest: i == 1 && f.sort == BusSort.cheapest,
                  onTap: () =>
                      Navigator.of(context).push(bookRoute(BusSeatsPage(searchId: result!.searchId, bus: bus, from: widget.from, to: widget.to, date: _date))),
                ),
              ),
            );
          },
        ),
      ),
    };
  }
}
