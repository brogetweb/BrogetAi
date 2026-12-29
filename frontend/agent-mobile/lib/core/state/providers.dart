import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import 'package:beroget_agent/core/state/agent_store.dart';

export 'package:flutter_riverpod/flutter_riverpod.dart';
export 'package:beroget_agent/core/state/agent_store.dart';

/// The signed-in agent's desk. Widgets `ref.watch` it in `build` and `ref.read` it in callbacks.
final agentStoreProvider = ChangeNotifierProvider<AgentStore>((ref) => AgentStore());

/// Small slices, so a badge or a header rebuilds only when its own value changes.
final signedInProvider = Provider<bool>((ref) => ref.watch(agentStoreProvider.select((s) => s.signedIn)));
final unreadNoticesProvider = Provider<int>((ref) => ref.watch(agentStoreProvider.select((s) => s.unread)));
final walletBalanceProvider = Provider<double>((ref) => ref.watch(agentStoreProvider.select((s) => s.balanceRupees)));
final lowBalanceProvider = Provider<bool>((ref) => ref.watch(agentStoreProvider.select((s) => s.lowBalance)));
final checkChargeProvider = Provider<double>((ref) => ref.watch(agentStoreProvider.select((s) => s.chargeRupees)));

/// Reads the store once, without rebuilding. For helpers outside a Consumer's `build`.
extension AgentStoreContext on BuildContext {
  AgentStore get agentStore => ProviderScope.containerOf(this, listen: false).read(agentStoreProvider);
}
