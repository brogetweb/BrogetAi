import 'package:flutter/material.dart';
import 'package:broget_book/core/widgets/booking_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:broget_book/core/layout/responsive.dart';
import 'package:broget_book/core/state/provider_utils.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';
import 'package:broget_book/features/flights/presentation/pages/flight_detail_page.dart';
import 'package:broget_book/features/flights/presentation/viewmodels/flight_results_view_model.dart';
import 'package:broget_book/features/flights/presentation/widgets/flight_results_widgets.dart';

/// Every fare for one route and day. State lives in [flightResultsProvider]; this page only draws it.
class FlightResultsPage extends ConsumerWidget {
  const FlightResultsPage({required this.from, required this.to, required this.date, required this.travellers, required this.cabin, super.key});

  final String from;
  final String to;
  final String date;
  final int travellers;
  final String cabin;

  FlightQuery get _query => (from: from, to: to, date: date, travellers: travellers, cabin: cabin);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = _query;
    final layout = BookLayout.of(context);
    final flights = ref.watch(visibleFlightsProvider(query));
    final nonStop = ref.watch(flightNonStopProvider(query));
    final total = ref.watch(flightResultsProvider(query)).value?.length;
    Future<void> refresh() => ref.refresh(flightResultsProvider(query).future).then((_) {}, onError: (_) {});

    return Scaffold(
      backgroundColor: bookWash,
      appBar: AppBar(
        flexibleSpace: const BookAppBarBackground(),
        title: Column(
          children: [
            Text(
              '${query.fromCode} to ${query.toCode}',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: layout.isCompact ? 14 : 15, color: Colors.white),
            ),
            Text(
              '$date · $travellers traveller${travellers > 1 ? 's' : ''}',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
        actions: [IconButton(tooltip: 'Refresh fares', onPressed: flights.isLoading ? null : refresh, icon: const Icon(Icons.refresh_rounded))],
      ),
      body: HeaderBackdrop(
        child: Column(
          children: [
            // Thin bar while fares refresh; the old list stays on screen.
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: flights.isLoading && flights.hasValue ? const LinearProgressIndicator(minHeight: 2, color: bookBlueBright) : const SizedBox(height: 2),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(layout.pagePad, 6, layout.pagePad, 2),
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      flights.hasValue ? '${flights.value!.length}${nonStop && total != null ? ' of $total' : ''} flights' : 'Finding fares…',
                      style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FlightFilterPill(label: 'Non-stop', selected: nonStop, onTap: ref.read(flightNonStopProvider(query).notifier).toggle),
                ],
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                child: switch (flights) {
                  _ when flights.isFirstLoad => ListView.separated(
                    key: const ValueKey('loading'),
                    padding: layout.listInsets,
                    itemCount: 5,
                    separatorBuilder: (_, _) => SizedBox(height: layout.sectionGap),
                    itemBuilder: (_, _) => const FlightRowSkeleton(),
                  ),
                  AsyncValue(:final error?) when !flights.hasValue => Center(
                    key: const ValueKey('error'),
                    child: EmptyState.error(error, color: bookBlueBright, title: 'Flights could not be loaded', onRetry: refresh),
                  ),
                  AsyncValue(:final value?) when value.isEmpty => Center(
                    key: const ValueKey('empty'),
                    child: nonStop && (total ?? 0) > 0
                        ? EmptyState(
                            icon: Icons.filter_alt_off_rounded,
                            title: 'No non-stop flights',
                            message: 'Every flight on this day has a stop. Show them all to compare.',
                            color: bookBlueBright,
                            action: 'Show all flights',
                            onAction: ref.read(flightNonStopProvider(query).notifier).toggle,
                          )
                        : EmptyState(
                            icon: Icons.flight_outlined,
                            title: 'No flights on this day',
                            message: 'Airlines have no seats for ${query.fromCode} to ${query.toCode} on $date. Try another date.',
                            color: bookBlueBright,
                            action: 'Change search',
                            onAction: () => Navigator.of(context).maybePop(),
                            secondaryAction: 'Check again',
                            onSecondary: refresh,
                          ),
                  ),
                  AsyncValue(:final value) => RefreshIndicator(
                    key: const ValueKey('list'),
                    color: bookBlueBright,
                    onRefresh: refresh,
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                      padding: layout.listInsets,
                      itemCount: value?.length ?? 0,
                      separatorBuilder: (_, _) => SizedBox(height: layout.sectionGap),
                      itemBuilder: (context, index) {
                        final flight = value![index];
                        return FlightRow(
                          flight: flight,
                          onSelect: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => FlightDetailPage(flight: flight, date: date, cabin: cabin, travellers: travellers),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
