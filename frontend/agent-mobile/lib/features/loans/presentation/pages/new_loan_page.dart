import 'package:flutter/material.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:flutter/services.dart';
import 'package:beroget_agent/core/widgets/ui.dart';

class NewLoanPage extends ConsumerStatefulWidget {
  const NewLoanPage({super.key});

  @override
  ConsumerState<NewLoanPage> createState() => _NewLoanPageState();
}

class _NewLoanPageState extends ConsumerState<NewLoanPage> {
  static const purposes = ['Travel', 'Personal'];
  final amount = TextEditingController();
  final note = TextEditingController();
  String? customerId;
  var purpose = purposes.first;
  var error = '';

  @override
  void dispose() {
    amount.dispose();
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(agentStoreProvider);
    if (store.customers.isEmpty) {
      return Scaffold(
        backgroundColor: paper,
        appBar: AppBar(
          flexibleSpace: const DeskAppBarBackground(),
          foregroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          systemOverlayStyle: SystemUiOverlayStyle.light,
          title: const Text('New loan file', style: TextStyle(fontWeight: FontWeight.w800)),
        ),
        body: const Center(
          child: Text(
            'Add a customer before you open a loan file.',
            style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF5C677A)),
          ),
        ),
      );
    }
    final selected = customerId ?? store.customers.first.id;
    return Scaffold(
      backgroundColor: paper,
      appBar: AppBar(
        flexibleSpace: const DeskAppBarBackground(),
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: const Text('New loan file', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          DropdownButtonFormField<String>(
            initialValue: selected,
            decoration: deskField('Customer', ''),
            items: [for (final customer in store.customers) DropdownMenuItem(value: customer.id, child: Text(customer.name))],
            onChanged: (value) => setState(() => customerId = value),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: amount,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: deskField('Amount', '250000'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: purpose,
            decoration: deskField('Purpose', ''),
            items: [for (final item in purposes) DropdownMenuItem(value: item, child: Text(item))],
            onChanged: (value) => setState(() => purpose = value ?? purpose),
          ),
          const SizedBox(height: 12),
          TextField(controller: note, minLines: 2, maxLines: 4, decoration: deskField('Note', 'What the trip or the request is for')),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              error,
              style: const TextStyle(color: Color(0xFFB45309), fontWeight: FontWeight.w600),
            ),
          ],
          const SizedBox(height: 20),
          DeskButton(
            label: 'Save as draft',
            onPressed: () {
              final value = int.tryParse(amount.text) ?? 0;
              if (value < 10000) {
                setState(() => error = 'Amount starts at ₹10,000.');
                return;
              }
              store.addLoan(customerId: customerId ?? selected, amount: value, purpose: purpose, note: note.text);
              Navigator.of(context).pop();
            },
          ),
          const SizedBox(height: 12),
          const Text('A draft stays on this device. It is not submitted to a lender.', style: TextStyle(color: muted, height: 1.4)),
        ],
      ),
    );
  }
}
