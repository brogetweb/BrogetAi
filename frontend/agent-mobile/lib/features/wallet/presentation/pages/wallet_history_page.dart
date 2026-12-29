import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
import 'package:beroget_agent/features/wallet/presentation/widgets/wallet_widgets.dart';

class WalletHistoryPage extends ConsumerStatefulWidget {
  const WalletHistoryPage({super.key});

  @override
  ConsumerState<WalletHistoryPage> createState() => _WalletHistoryPageState();
}

class _WalletHistoryPageState extends ConsumerState<WalletHistoryPage> {
  var filter = 'All';

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(agentStoreProvider).wallet.where((entry) {
      if (filter == 'Top up') return entry.kind == WalletKind.topUp;
      if (filter == 'Usage') return entry.kind == WalletKind.usage;
      if (filter == 'Withdraw') return entry.kind == WalletKind.withdraw;
      return true;
    });
    return Scaffold(
      backgroundColor: dashWash,
      appBar: AppBar(
        flexibleSpace: const DeskAppBarBackground(),
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: const Text('Transactions', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Wrap(
            spacing: 8,
            children: ['All', 'Top up', 'Usage', 'Withdraw'].map((label) {
              final selected = filter == label;
              return ChoiceChip(
                label: Text(label),
                selected: selected,
                onSelected: (_) => setState(() => filter = label),
                selectedColor: const Color(0xFFEAF1FF),
                labelStyle: TextStyle(fontWeight: FontWeight.w800, color: selected ? dashBlue : dashNavy),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          if (entries.isEmpty) const WalletEmpty(text: 'Nothing in this list yet.') else ...entries.map((entry) => WalletEntryTile(entry: entry)),
        ],
      ),
    );
  }
}
