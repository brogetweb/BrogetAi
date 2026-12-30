import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:broget_book/core/state/provider_utils.dart';
import 'package:broget_book/features/bus/data/models/bus_models.dart';
import 'package:broget_book/features/bus/data/repositories/bus_repository.dart';

/// One bus search: route and ISO day. Compares by value (BusCity compares by id).
typedef BusQuery = ({BusCity from, BusCity to, String date});

enum BusSort { cheapest, earliest, fastest, seats }

/// Results already known without a network call (from "Buses running now").
final busSearchCacheProvider = Provider<Map<BusQuery, BusSearchResult>>((ref) => {});

/// Buses for a route and day. Uses a known result when there is one, otherwise searches.
/// Cached for [searchCacheTime], so changing dates back and forth does not reload.
final busResultsProvider = AsyncNotifierProvider.autoDispose.family<BusResultsNotifier, BusSearchResult, BusQuery>(BusResultsNotifier.new, retry: noAutoRetry);

class BusResultsNotifier extends AsyncNotifier<BusSearchResult> {
  BusResultsNotifier(this.query);

  final BusQuery query;

  @override
  Future<BusSearchResult> build() async {
    ref.cacheFor(searchCacheTime);
    final known = ref.read(busSearchCacheProvider).remove(query);
    if (known != null) return known;
    return ref.read(busRepositoryProvider).search(fromId: query.from.id, toId: query.to.id, date: query.date, cancel: ref.cancelOnDispose());
  }
}

/// Filter and sort choices. Immutable.
class BusFilters {
  const BusFilters({this.sort = BusSort.cheapest, this.ac = false, this.nonAc = false, this.sleeper = false, this.seater = false, this.evening = false});

  final BusSort sort;
  final bool ac;
  final bool nonAc;
  final bool sleeper;
  final bool seater;
  final bool evening;

  bool get any => ac || nonAc || sleeper || seater || evening;

  BusFilters copyWith({BusSort? sort, bool? ac, bool? nonAc, bool? sleeper, bool? seater, bool? evening}) => BusFilters(
    sort: sort ?? this.sort,
    ac: ac ?? this.ac,
    nonAc: nonAc ?? this.nonAc,
    sleeper: sleeper ?? this.sleeper,
    seater: seater ?? this.seater,
    evening: evening ?? this.evening,
  );

  List<BusTrip> apply(List<BusTrip> buses) {
    final list = buses.where((b) {
      if (ac && !b.ac) return false;
      if (nonAc && b.ac) return false;
      if (sleeper && !b.sleeper) return false;
      if (seater && !b.seater) return false;
      if (evening && b.departMinutes < 18 * 60) return false;
      return true;
    }).toList();
    switch (sort) {
      case BusSort.cheapest:
        list.sort((a, b) => a.fromPrice.compareTo(b.fromPrice));
      case BusSort.earliest:
        list.sort((a, b) => a.departMinutes.compareTo(b.departMinutes));
      case BusSort.fastest:
        list.sort((a, b) => a.durationMinutes.compareTo(b.durationMinutes));
      case BusSort.seats:
        list.sort((a, b) => b.seatsLeft.compareTo(a.seatsLeft));
    }
    return list;
  }

  String get key => '$sort$ac$nonAc$sleeper$seater$evening';
}

/// Filters per route ("fromId-toId"), so they stay the same when the date changes.
final busFiltersProvider = NotifierProvider.autoDispose.family<BusFiltersNotifier, BusFilters, String>(BusFiltersNotifier.new);

class BusFiltersNotifier extends Notifier<BusFilters> {
  BusFiltersNotifier(this.route);

  final String route;

  @override
  BusFilters build() => const BusFilters();

  void setSort(BusSort sort) => state = state.copyWith(sort: sort);
  void toggleAc() => state = state.copyWith(ac: !state.ac, nonAc: state.ac ? state.nonAc : false);
  void toggleNonAc() => state = state.copyWith(nonAc: !state.nonAc, ac: state.nonAc ? state.ac : false);
  void toggleSleeper() => state = state.copyWith(sleeper: !state.sleeper);
  void toggleSeater() => state = state.copyWith(seater: !state.seater);
  void toggleEvening() => state = state.copyWith(evening: !state.evening);
  void clear() => state = BusFilters(sort: state.sort);
}

String busRouteKey(BusQuery q) => '${q.from.id}-${q.to.id}';

/// Buses after filters and sorting, keeping the search's loading and error states.
final visibleBusesProvider = Provider.autoDispose.family<AsyncValue<List<BusTrip>>, BusQuery>((ref, query) {
  final filters = ref.watch(busFiltersProvider(busRouteKey(query)));
  return ref.watch(busResultsProvider(query)).whenData((r) => filters.apply(r.buses));
});
