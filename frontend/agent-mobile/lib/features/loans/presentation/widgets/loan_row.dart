import 'package:flutter/material.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/core/widgets/ui.dart';

class LoanRow extends StatelessWidget {
  const LoanRow({required this.loan, required this.customerName, super.key});

  final LoanFile loan;
  final String customerName;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                loan.id,
                style: const TextStyle(fontWeight: FontWeight.w800, color: ink),
              ),
            ),
            StatusChip(label: loan.status.label, color: loanColor(loan.status)),
          ],
        ),
        const SizedBox(height: 6),
        Text('$customerName · ${loan.purpose}', style: const TextStyle(color: muted)),
        const SizedBox(height: 4),
        Text(
          inr(loan.amount),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: ink),
        ),
      ],
    );
  }
}
