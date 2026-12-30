import 'package:flutter/material.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/core/widgets/ui.dart';

class LowBalanceBanner extends ConsumerWidget {
  const LowBalanceBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(agentStoreProvider);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Low balance',
            style: TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 4),
          Text(
            'A credit check needs ${inr(store.chargeRupees)}. Add money before the next API hit.',
            style: const TextStyle(color: Color(0xFF991B1B), height: 1.4, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
