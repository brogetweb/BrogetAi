import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:broget_book/core/state/provider_utils.dart';
import 'package:broget_book/features/hotels/data/models/hotel_models.dart';
import 'package:broget_book/features/hotels/data/repositories/hotel_repository.dart';

enum HotelSort { recommended, low, high, rating }

/// Filter and sort choices on the hotel list. Immutable: every change makes a new value.
class HotelFilters {
  const HotelFilters({this.sort = HotelSort.recommended, this.fiveStar = false, this.pool = false, this.freeCancel = false});

  final HotelSort sort;
  final bool fiveStar;
  final bool pool;
  final bool freeCancel;

  bool get any => fiveStar || pool || freeCancel;

  HotelFilters copyWith({HotelSort? sort, bool? fiveStar, bool? pool, bool? freeCancel}) =>
      HotelFilters(sort: sort ?? this.sort, fiveStar: fiveStar ?? this.fiveStar, pool: pool ?? this.pool, freeCancel: freeCancel ?? this.freeCancel);

  List<Hotel> apply(List<Hotel> hotels) {
    final list = hotels.where((h) {
      if (fiveStar && h.stars < 5) return false;
      if (pool && !h.amenities.contains('Pool')) return false;
      if (freeCancel && !h.rooms.any((r) => r.freeCancellation)) return false;
      return true;
    }).toList();
    switch (sort) {
      case HotelSort.recommended:
        break;
      case HotelSort.low:
        list.sort((a, b) => a.price.compareTo(b.price));
      case HotelSort.high:
        list.sort((a, b) => b.price.compareTo(a.price));
      case HotelSort.rating:
        list.sort((a, b) => b.rating.compareTo(a.rating));
    }
    return list;
  }

  /// Changes whenever the visible list does, so the list animates in again.
  String get key => '$sort$fiveStar$pool$freeCancel';
}

/// Hotels for a stay search, cached for [searchCacheTime].
final hotelResultsProvider = AsyncNotifierProvider.autoDispose.family<HotelResultsNotifier, List<Hotel>, StaySearch>(
  HotelResultsNotifier.new,
  retry: noAutoRetry,
);

class HotelResultsNotifier extends AsyncNotifier<List<Hotel>> {
  HotelResultsNotifier(this.search);

  final StaySearch search;

  @override
  Future<List<Hotel>> build() {
    ref.cacheFor(searchCacheTime);
    return ref.read(hotelRepositoryProvider).search(search);
  }
}

final hotelFiltersProvider = NotifierProvider.autoDispose.family<HotelFiltersNotifier, HotelFilters, StaySearch>(HotelFiltersNotifier.new);

class HotelFiltersNotifier extends Notifier<HotelFilters> {
  HotelFiltersNotifier(this.search);

  final StaySearch search;

  @override
  HotelFilters build() => const HotelFilters();

  void setSort(HotelSort sort) => state = state.copyWith(sort: sort);
  void toggleFiveStar() => state = state.copyWith(fiveStar: !state.fiveStar);
  void togglePool() => state = state.copyWith(pool: !state.pool);
  void toggleFreeCancel() => state = state.copyWith(freeCancel: !state.freeCancel);
  void clear() => state = HotelFilters(sort: state.sort);
}

/// Hotels after filters and sorting, with the search's loading and error states.
final visibleHotelsProvider = Provider.autoDispose.family<AsyncValue<List<Hotel>>, StaySearch>((ref, search) {
  final filters = ref.watch(hotelFiltersProvider(search));
  return ref.watch(hotelResultsProvider(search)).whenData(filters.apply);
});

/// Hearted hotels, shared by the list and the detail page for the whole session.
final likedHotelsProvider = NotifierProvider<LikedHotelsNotifier, Set<String>>(LikedHotelsNotifier.new);

class LikedHotelsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void toggle(String id) => state = state.contains(id) ? ({...state}..remove(id)) : {...state, id};
}
