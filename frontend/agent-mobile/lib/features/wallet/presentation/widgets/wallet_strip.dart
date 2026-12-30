import 'package:flutter/material.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
import 'package:beroget_agent/features/wallet/presentation/pages/wallet_page.dart';

class WalletStrip extends ConsumerWidget {
  const WalletStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(agentStoreProvider);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WalletPage())),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFEEF1F6)),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: const Color(0xFFEAF1FF), borderRadius: BorderRadius.circular(14)),
                child: const Icon(Icons.account_balance_wallet_outlined, color: dashBlue),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Wallet',
                      style: TextStyle(fontWeight: FontWeight.w800, color: dashNavy, fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      store.lowBalance ? 'Low balance · ${inr(store.walletBalance)}' : inr(store.walletBalance),
                      style: TextStyle(color: store.lowBalance ? const Color(0xFFDC2626) : const Color(0xFF8B95A7), fontWeight: FontWeight.w700, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Text(
                'Add money',
                style: TextStyle(color: dashBlue, fontWeight: FontWeight.w800, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
