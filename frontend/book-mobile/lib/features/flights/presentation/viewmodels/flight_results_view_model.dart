import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:broget_book/core/network/book_api.dart';
import 'package:broget_book/core/state/provider_utils.dart';
import 'package:broget_book/features/flights/data/flight_catalog.dart';
import 'package:broget_book/features/flights/data/models/flight_offer.dart';
import 'package:broget_book/features/flights/data/repositories/flight_repository.dart';

/// One flight search. Records compare by value, so the same search reuses the same cached result.
typedef FlightQuery = ({String from, String to, String date, int travellers, String cabin});

extension FlightQueryCodes on FlightQuery {
  String get fromCode => codeOf(from);
  String get toCode => codeOf(to);
}

/// Live fares for a search. Cached for [searchCacheTime], so going back and forth never reloads.
final flightResultsProvider = AsyncNotifierProvider.autoDispose.family<FlightResultsNotifier, List<FlightOffer>, FlightQuery>(
  FlightResultsNotifier.new,
  retry: noAutoRetry,
);

class FlightResultsNotifier extends AsyncNotifier<List<FlightOffer>> {
  FlightResultsNotifier(this.query);

  final FlightQuery query;

  @override
  Future<List<FlightOffer>> build() {
    ref.cacheFor(searchCacheTime);
    final cancel = ref.cancelOnDispose();
    return ref
        .read(flightRepositoryProvider)
        .search(
          origin: query.fromCode,
          destination: query.toCode,
          travelDateIso: toIsoDate(query.date),
          adults: query.travellers,
          cabin: cabinCode(query.cabin),
          cancel: cancel,
        );
  }
}

/// Non-stop filter for one search.
final flightNonStopProvider = NotifierProvider.autoDispose.family<FlightNonStopNotifier, bool, FlightQuery>(FlightNonStopNotifier.new);

class FlightNonStopNotifier extends Notifier<bool> {
  FlightNonStopNotifier(this.query);

  final FlightQuery query;

  @override
  bool build() => false;

  void toggle() => state = !state;
}

/// What the list shows: fares after filters, keeping loading and error states from the search.
final visibleFlightsProvider = Provider.autoDispose.family<AsyncValue<List<FlightOffer>>, FlightQuery>((ref, query) {
  final nonStop = ref.watch(flightNonStopProvider(query));
  return ref.watch(flightResultsProvider(query)).whenData((rows) => nonStop ? rows.where((f) => f.stops == 0).toList() : rows);
});
