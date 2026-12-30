import 'package:flutter/material.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
import 'package:beroget_agent/features/loans/presentation/widgets/loan_row.dart';
export 'package:beroget_agent/features/loans/presentation/widgets/loan_row.dart';
import 'package:beroget_agent/features/loans/presentation/pages/loan_page.dart';
export 'package:beroget_agent/features/loans/presentation/pages/loan_page.dart';
import 'package:beroget_agent/features/loans/presentation/pages/new_loan_page.dart';
export 'package:beroget_agent/features/loans/presentation/pages/new_loan_page.dart';

class LoansScreen extends ConsumerWidget {
  const LoansScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(agentStoreProvider);
    final canPop = Navigator.of(context).canPop();
    return Scaffold(
      backgroundColor: paper,
      appBar: canPop
          ? AppBar(
              backgroundColor: paper,
              elevation: 0,
              foregroundColor: ink,
              title: const Text('Loan files', style: TextStyle(fontWeight: FontWeight.w800)),
            )
          : null,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: ink,
        foregroundColor: Colors.white,
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NewLoanPage())),
        icon: const Icon(Icons.add),
        label: const Text('New file'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 96),
          children: [
            if (!canPop)
              const Text(
                'Loan files',
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -1, color: ink),
              ),
            const SizedBox(height: 6),
            const Text('A file on this desk is not an approval.', style: TextStyle(color: muted)),
            const SizedBox(height: 16),
            for (final loan in store.loans)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SoftCard(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => LoanPage(id: loan.id))),
                  child: LoanRow(loan: loan, customerName: store.customerById(loan.customerId)?.name ?? 'Customer'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
