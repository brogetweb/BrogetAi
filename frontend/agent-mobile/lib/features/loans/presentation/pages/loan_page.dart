import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/core/widgets/ui.dart';

class LoanPage extends ConsumerWidget {
  const LoanPage({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(agentStoreProvider);
    LoanFile? loan;
    for (final item in store.loans) {
      if (item.id == id) loan = item;
    }
    if (loan == null) return const Scaffold(body: Center(child: Text('That file is not on this desk.')));
    final file = loan;
    final customer = store.customerById(file.customerId);
    final steps = ['Draft', 'Submitted', 'In review'];
    final active = switch (file.status) {
      LoanStatus.draft => 0,
      LoanStatus.submitted => 1,
      LoanStatus.review || LoanStatus.needsDocs => 2,
    };
    final next = switch (file.status) {
      LoanStatus.draft => 'Mark submitted',
      LoanStatus.submitted => 'Send for review',
      _ => null,
    };
    return Scaffold(
      backgroundColor: paper,
      appBar: AppBar(
        flexibleSpace: const DeskAppBarBackground(),
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: Text(file.id, style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            customer?.name ?? 'Customer',
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.8, color: ink),
          ),
          const SizedBox(height: 6),
          Text('${file.purpose} · ${inr(file.amount)}', style: const TextStyle(color: muted, fontSize: 16)),
          const SizedBox(height: 8),
          Text(stamp(file.created), style: const TextStyle(color: muted, fontSize: 13)),
          if (file.note.isNotEmpty) ...[const SizedBox(height: 12), Text(file.note, style: const TextStyle(height: 1.45, color: ink))],
          const SizedBox(height: 20),
          const Text(
            'Tracking',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: ink),
          ),
          const SizedBox(height: 10),
          for (var index = 0; index < steps.length; index++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Icon(index <= active ? Icons.check_circle : Icons.circle_outlined, color: index <= active ? indigo : const Color(0xFFCBD5E1), size: 20),
                  const SizedBox(width: 10),
                  Text(
                    steps[index],
                    style: TextStyle(fontWeight: index == active ? FontWeight.w800 : FontWeight.w500, color: index <= active ? ink : muted),
                  ),
                ],
              ),
            ),
          if (file.status == LoanStatus.needsDocs)
            const Padding(
              padding: EdgeInsets.only(top: 4, bottom: 8),
              child: Text('This file is waiting on a document. Add the copy on the customer page.', style: TextStyle(color: Color(0xFFB45309), height: 1.4)),
            ),
          const SizedBox(height: 8),
          if (next != null) DeskButton(label: next, onPressed: () => store.advance(file)),
          if (file.status == LoanStatus.review)
            const Text('Waiting on the desk. Approval is not decided in this app.', style: TextStyle(color: muted, height: 1.4)),
        ],
      ),
    );
  }
}
