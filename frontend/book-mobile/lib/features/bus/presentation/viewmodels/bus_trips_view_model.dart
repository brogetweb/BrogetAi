import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:broget_book/core/state/provider_utils.dart';
import 'package:broget_book/core/state/session_providers.dart';
import 'package:broget_book/features/bus/data/models/bus_models.dart';
import 'package:broget_book/features/bus/data/repositories/bus_repository.dart';

/// The signed-in traveller's bus orders. Null when signed out.
/// Watches [signedInProvider], so it reloads by itself after login or logout.
final busTripsProvider = AsyncNotifierProvider.autoDispose<BusTripsNotifier, List<BusOrder>?>(BusTripsNotifier.new, retry: noAutoRetry);

class BusTripsNotifier extends AsyncNotifier<List<BusOrder>?> {
  @override
  Future<List<BusOrder>?> build() async {
    if (!ref.watch(signedInProvider)) return null;
    ref.cacheFor(const Duration(minutes: 2));
    return ref.read(busRepositoryProvider).orders();
  }
}
