import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
export 'package:beroget_agent/features/customers/presentation/pages/add_customer_page.dart';

class ConsentPage extends ConsumerStatefulWidget {
  const ConsentPage({required this.id, super.key});

  final String id;

  @override
  ConsumerState<ConsentPage> createState() => _ConsentPageState();
}

class _ConsentPageState extends ConsumerState<ConsentPage> {
  static const purposes = ['Travel booking', 'Loan application', 'Keeping identity documents'];
  var purpose = purposes.first;
  var agreed = false;

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(agentStoreProvider);
    final customer = store.customerById(widget.id);
    return Scaffold(
      backgroundColor: paper,
      appBar: AppBar(
        flexibleSpace: const DeskAppBarBackground(),
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: const Text('Consent', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Text(
            customer?.name ?? 'Customer',
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.8, color: ink),
          ),
          const SizedBox(height: 8),
          const Text('Record a yes you already heard from the customer, on a call or in person.', style: TextStyle(color: muted, height: 1.4)),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: purpose,
            decoration: deskField('Purpose', ''),
            items: [for (final item in purposes) DropdownMenuItem(value: item, child: Text(item))],
            onChanged: (value) => setState(() => purpose = value ?? purpose),
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: agreed,
            activeColor: indigo,
            onChanged: (value) => setState(() => agreed = value ?? false),
            title: const Text('The customer agreed to this purpose.'),
            controlAffinity: ListTileControlAffinity.leading,
          ),
          const SizedBox(height: 12),
          DeskButton(
            label: 'Save consent',
            onPressed: !agreed || customer == null
                ? null
                : () {
                    store.addConsent(customer, purpose);
                    Navigator.of(context).pop();
                  },
          ),
          const SizedBox(height: 12),
          const Text('Saved on this device. It is not sent to a bureau.', style: TextStyle(color: muted, height: 1.4)),
        ],
      ),
    );
  }
}
