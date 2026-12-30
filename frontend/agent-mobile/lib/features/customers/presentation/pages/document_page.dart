import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
export 'package:beroget_agent/features/customers/presentation/pages/add_customer_page.dart';

class DocumentPage extends ConsumerStatefulWidget {
  const DocumentPage({required this.id, super.key});

  final String id;

  @override
  ConsumerState<DocumentPage> createState() => _DocumentPageState();
}

class _DocumentPageState extends ConsumerState<DocumentPage> {
  static const kinds = ['Identity', 'Address', 'Income'];
  final name = TextEditingController();
  var kind = kinds.first;
  var error = '';

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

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
        title: const Text('Document copy', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          TextField(controller: name, decoration: deskField('Label', 'Identity copy')),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: kind,
            decoration: deskField('Kind', ''),
            items: [for (final item in kinds) DropdownMenuItem(value: item, child: Text(item))],
            onChanged: (value) => setState(() => kind = value ?? kind),
          ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              error,
              style: const TextStyle(color: Color(0xFFB45309), fontWeight: FontWeight.w600),
            ),
          ],
          const SizedBox(height: 20),
          DeskButton(
            label: 'Save on this device',
            onPressed: customer == null
                ? null
                : () {
                    if (name.text.trim().length < 2) {
                      setState(() => error = 'Add a short label. Do not type the full ID number.');
                      return;
                    }
                    store.addDocument(customer, name.text, kind);
                    Navigator.of(context).pop();
                  },
          ),
          const SizedBox(height: 12),
          const Text('The file itself is not uploaded. Keep the ID number out of the label.', style: TextStyle(color: muted, height: 1.4)),
        ],
      ),
    );
  }
}
