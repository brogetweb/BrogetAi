import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:broget_book/core/state/provider_utils.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';
import 'package:broget_book/features/bus/data/models/bus_models.dart';
import 'package:broget_book/features/bus/data/repositories/bus_repository.dart';
import 'package:broget_book/features/bus/presentation/viewmodels/bus_results_view_model.dart';

/// The route form on the Buses tab. Immutable; kept for the whole session so it survives tab switches.
class BusSearchForm {
  const BusSearchForm({required this.from, required this.to, required this.date, this.swapTurns = 0});

  final BusCity? from;
  final BusCity? to;
  final DateTime date;

  /// Turns for the swap button animation.
  final double swapTurns;

  bool get canSearch => from != null && to != null;
}

final busSearchFormProvider = NotifierProvider<BusSearchFormNotifier, BusSearchForm>(BusSearchFormNotifier.new);

class BusSearchFormNotifier extends Notifier<BusSearchForm> {
  @override
  BusSearchForm build() =>
      BusSearchForm(from: const BusCity('4', 'Mumbai'), to: const BusCity('51', 'Pune'), date: dayOnly(DateTime.now().add(const Duration(days: 1))));

  void setFrom(BusCity city) => state = BusSearchForm(from: city, to: state.to == city ? null : state.to, date: state.date, swapTurns: state.swapTurns);

  void setTo(BusCity city) => state = BusSearchForm(from: state.from == city ? null : state.from, to: city, date: state.date, swapTurns: state.swapTurns);

  void swap() => state = BusSearchForm(from: state.to, to: state.from, date: state.date, swapTurns: state.swapTurns + 0.5);

  void setDate(DateTime date) => state = BusSearchForm(from: state.from, to: state.to, date: date, swapTurns: state.swapTurns);
}

typedef BusAvailability = ({bool checking, String environment, List<BusRoute> routes});

/// "Buses running now". Loaded once and kept for the session, so the tab never reloads on its own.
/// Pull to refresh asks again. Each route's buses are also put in [busSearchCacheProvider],
/// so tapping a route opens its list instantly.
final busRoutesProvider = AsyncNotifierProvider<BusRoutesNotifier, BusAvailability>(BusRoutesNotifier.new, retry: noAutoRetry);

class BusRoutesNotifier extends AsyncNotifier<BusAvailability> {
  @override
  Future<BusAvailability> build() async {
    final r = await ref.read(busRepositoryProvider).available();
    final cache = ref.read(busSearchCacheProvider);
    for (final route in r.routes) {
      cache[(from: route.from, to: route.to, date: route.date)] = BusSearchResult(searchId: route.searchId, environment: r.environment, buses: route.buses);
    }
    // The server fills this list in the background after a restart. Ask again shortly.
    if (r.checking && r.routes.isEmpty) {
      final timer = Timer(const Duration(seconds: 6), ref.invalidateSelf);
      ref.onDispose(timer.cancel);
    }
    return r;
  }
}
