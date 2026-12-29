import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:beroget_agent/core/widgets/ui.dart';

class WithdrawWaitingPage extends StatelessWidget {
  const WithdrawWaitingPage({required this.amount, super.key});

  final double amount;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: dashWash,
      appBar: AppBar(
        flexibleSpace: const DeskAppBarBackground(),
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: const Text('Payout', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.account_balance_outlined, color: dashBlue, size: 40),
            const SizedBox(height: 12),
            const Text(
              'Payout requested',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: dashNavy),
            ),
            const SizedBox(height: 6),
            Text(
              inr(amount),
              style: const TextStyle(color: Color(0xFF8B95A7), fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            const Text(
              'The amount is held. If Broget Pay marks the payout failed, it returns to the wallet.',
              style: TextStyle(color: Color(0xFF64748B), height: 1.45),
            ),
            const Spacer(),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: dashBlue,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Back to wallet', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }
}
