import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/core/network/api.dart';
import 'package:beroget_agent/features/loans/presentation/pages/loans_page.dart';
import 'package:beroget_agent/features/cibil/presentation/pages/cibil_fetch_page.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
export 'package:beroget_agent/features/customers/presentation/pages/add_customer_page.dart';
import 'package:beroget_agent/features/customers/presentation/widgets/customers_widgets.dart';
import 'package:beroget_agent/features/customers/presentation/pages/customers_page.dart';

class CustomerPage extends ConsumerWidget {
  const CustomerPage({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(agentStoreProvider);
    final customer = store.customerById(id);
    if (customer == null) {
      return const Scaffold(body: Center(child: Text('That customer is not on this desk.')));
    }
    final files = store.loansFor(customer.id);
    return Scaffold(
      backgroundColor: paper,
      appBar: AppBar(
        flexibleSpace: const DeskAppBarBackground(),
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: Text(customer.name, style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Delete customer',
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Delete this customer?', style: TextStyle(fontWeight: FontWeight.w800)),
                  content: Text('${customer.name} and their credit checks on your desk will be removed.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text(
                        'Delete',
                        style: TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              );
              if (ok != true || !context.mounted) return;
              try {
                await store.deleteCustomer(customer);
                if (!context.mounted) return;
                store.showToast(true, 'Deleted', '${customer.name} is gone from your list.');
                Navigator.of(context).pop();
              } on ApiException catch (error) {
                store.showToast(false, 'Delete', error.message);
              }
            },
            icon: const Icon(Icons.delete_outline, color: Colors.white),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(customer.city, style: const TextStyle(color: muted)),
                const SizedBox(height: 4),
                Text(
                  phoneLabel(customer.phone),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: ink),
                ),
                // KYC is paused.
                // const SizedBox(height: 12),
                // StatusChip(label: 'KYC ${customer.kyc.label}', color: kycColor(customer.kyc)),
                if (customer.sampleScore != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    'CIBIL ${customer.sampleScore}',
                    style: const TextStyle(fontWeight: FontWeight.w800, color: ink),
                  ),
                ],
                if (customersReportFor(store, customer) != null) ...[
                  const SizedBox(height: 12),
                  CreditReportActions(reportId: customersReportFor(store, customer)!.id),
                ],
                // if (customer.kyc == KycStatus.pending) ...[
                //   const SizedBox(height: 12),
                //   Text(
                //     customer.documents.isEmpty ? 'Add a document copy before you send KYC for review.' : 'The copy is on this device. Sending it marks the file in review. It does not verify the customer.',
                //     style: const TextStyle(color: muted, height: 1.4),
                //   ),
                //   const SizedBox(height: 12),
                //   DeskButton(label: 'Send KYC for review', onPressed: customer.documents.isEmpty ? null : () => store.sendKycForReview(customer)),
                // ],
              ],
            ),
          ),
          if (customer.pan.isNotEmpty || customer.email.isNotEmpty || customer.address.isNotEmpty) ...[
            const SizedBox(height: 18),
            sectionTitle('Profile'),
            SoftCard(
              child: Column(
                children: [
                  if (customer.gender.isNotEmpty) profileLine('Gender', customer.gender),
                  if (customer.dob != null) profileLine('DOB', prettyDate(customer.dob!)),
                  if (customer.fatherName.isNotEmpty) profileLine('Father', customer.fatherName),
                  if (customer.motherName.isNotEmpty) profileLine('Mother', customer.motherName),
                  if (customer.pan.isNotEmpty) profileLine('PAN', maskPan(customer.pan)),
                  if (customer.aadhaar.isNotEmpty) profileLine('Aadhaar', maskAadhaar(customer.aadhaar)),
                  if (customer.email.isNotEmpty) profileLine('Email', customer.email),
                  if (customer.address.isNotEmpty) profileLine('Address', customer.address),
                  if (customer.state.isNotEmpty) profileLine('State', customer.state),
                  if (customer.pin.isNotEmpty) profileLine('PIN', customer.pin),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          sectionTitle('Consent'),
          if (customer.consents.isEmpty)
            const Text('No consent yet.', style: TextStyle(color: muted))
          else
            for (final consent in customer.consents)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SoftCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        consent.purpose,
                        style: const TextStyle(fontWeight: FontWeight.w800, color: ink),
                      ),
                      const SizedBox(height: 4),
                      Text(stamp(consent.at), style: const TextStyle(color: muted, fontSize: 12)),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ConsentPage(id: customer.id))),
            child: const Text('Record consent'),
          ),
          // KYC documents are paused.
          // const SizedBox(height: 18),
          // sectionTitle('Documents'),
          // const Text('Copies stay on this device. They are not uploaded.', style: TextStyle(color: muted, height: 1.4)),
          // const SizedBox(height: 8),
          // if (customer.documents.isEmpty)
          //   const Text('No copies saved.', style: TextStyle(color: muted))
          // else
          //   for (final document in customer.documents)
          //     Padding(
          //       padding: const EdgeInsets.only(bottom: 8),
          //       child: SoftCard(child: Row(children: [
          //         Expanded(child: Text(document.name, style: const TextStyle(fontWeight: FontWeight.w700, color: ink))),
          //         Text(document.kind, style: const TextStyle(color: muted)),
          //       ])),
          //     ),
          // const SizedBox(height: 8),
          // OutlinedButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => DocumentPage(id: customer.id))), child: const Text('Save a copy')),
          const SizedBox(height: 18),
          sectionTitle('Loan files'),
          if (files.isEmpty)
            const Text('No loan file yet.', style: TextStyle(color: muted))
          else
            for (final loan in files)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SoftCard(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => LoanPage(id: loan.id))),
                  child: LoanRow(loan: loan, customerName: customer.name),
                ),
              ),
        ],
      ),
    );
  }
}
