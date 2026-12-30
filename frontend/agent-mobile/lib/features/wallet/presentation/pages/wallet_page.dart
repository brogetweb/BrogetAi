import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
import 'package:beroget_agent/features/wallet/presentation/widgets/wallet_widgets.dart';
export 'package:beroget_agent/features/wallet/presentation/widgets/wallet_strip.dart';
import 'package:beroget_agent/features/wallet/presentation/pages/add_money_page.dart';
export 'package:beroget_agent/features/wallet/presentation/pages/add_money_page.dart';
export 'package:beroget_agent/features/wallet/presentation/pages/payin_waiting_page.dart';
import 'package:beroget_agent/features/wallet/presentation/pages/withdraw_page.dart';
export 'package:beroget_agent/features/wallet/presentation/pages/withdraw_page.dart';
export 'package:beroget_agent/features/wallet/presentation/pages/withdraw_waiting_page.dart';
import 'package:beroget_agent/features/wallet/presentation/pages/wallet_history_page.dart';
export 'package:beroget_agent/features/wallet/presentation/pages/wallet_history_page.dart';
import 'package:beroget_agent/features/wallet/presentation/widgets/low_balance_banner.dart';
export 'package:beroget_agent/features/wallet/presentation/widgets/low_balance_banner.dart';

class WalletPage extends ConsumerWidget {
  const WalletPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(agentStoreProvider);
    final last = store.lastWalletEntry;
    return Scaffold(
      backgroundColor: dashWash,
      appBar: AppBar(
        flexibleSpace: const DeskAppBarBackground(),
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: const Text('Wallet', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1D4ED8), Color(0xFF2F6BFF)]),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.account_balance_wallet_outlined, color: Colors.white, size: 18),
                    SizedBox(width: 8),
                    Text(
                      'Current balance',
                      style: TextStyle(color: Color(0xFFD6E4FF), fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  inr(store.walletBalance),
                  style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -0.8),
                ),
                const SizedBox(height: 6),
                Text(
                  'Each credit check takes ${inr(store.chargeRupees)} from this wallet. Add money here before the next check.',
                  style: const TextStyle(color: Color(0xFFD6E4FF), fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    WalletWhiteAction(
                      icon: Icons.add,
                      label: 'Add money',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AddMoneyPage())),
                    ),
                    const SizedBox(width: 8),
                    WalletWhiteAction(
                      icon: Icons.receipt_long_outlined,
                      label: 'History',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WalletHistoryPage())),
                    ),
                    const SizedBox(width: 8),
                    WalletWhiteAction(
                      icon: Icons.south_west,
                      label: 'Withdraw',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WithdrawPage())),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (store.lowBalance) ...[const SizedBox(height: 12), const LowBalanceBanner()],
          const SizedBox(height: 16),
          const Text(
            'Wallet summary',
            style: TextStyle(fontWeight: FontWeight.w800, color: dashNavy, fontSize: 16),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              WalletSummary(label: 'Total added', value: inr(store.walletAdded), color: const Color(0xFF16A34A), icon: Icons.arrow_downward),
              const SizedBox(width: 10),
              WalletSummary(label: 'Total used', value: inr(store.walletUsed), color: const Color(0xFFDC2626), icon: Icons.arrow_upward),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              WalletSummary(label: 'Current balance', value: inr(store.walletBalance), color: dashBlue, icon: Icons.account_balance_wallet_outlined),
              const SizedBox(width: 10),
              WalletSummary(
                label: 'Last movement',
                value: last == null ? 'None yet' : walletWhen(last.at),
                color: const Color(0xFF64748B),
                icon: Icons.schedule,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Recent',
                  style: TextStyle(fontWeight: FontWeight.w800, color: dashNavy, fontSize: 16),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WalletHistoryPage())),
                child: const Text('View all'),
              ),
            ],
          ),
          if (store.wallet.isEmpty)
            const WalletEmpty(text: 'No wallet movement yet. Add money to get started.')
          else
            ...store.wallet.take(5).map((entry) => WalletEntryTile(entry: entry)),
          const SizedBox(height: 8),
          const Text(
            'Add money opens Razorpay. The balance changes only after Razorpay confirms the payment.',
            style: TextStyle(color: Color(0xFF8B95A7), fontSize: 12, height: 1.4),
          ),
        ],
      ),
    );
  }
}
