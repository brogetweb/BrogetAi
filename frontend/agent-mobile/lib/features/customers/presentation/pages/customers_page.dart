import 'package:flutter/material.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
export 'package:beroget_agent/features/customers/presentation/pages/add_customer_page.dart';
import 'package:beroget_agent/features/customers/presentation/widgets/customers_widgets.dart';
export 'package:beroget_agent/features/customers/presentation/pages/customer_page.dart';
export 'package:beroget_agent/features/customers/presentation/pages/consent_page.dart';
export 'package:beroget_agent/features/customers/presentation/pages/document_page.dart';

class CustomersScreen extends ConsumerStatefulWidget {
  const CustomersScreen({super.key});

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends ConsumerState<CustomersScreen> {
  final query = TextEditingController();
  var filter = CustomersDeskFilter.all;
  var sort = CustomersDeskSort.recent;

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(agentStoreProvider);
    final nav = DeskNav.of(context);
    final term = query.text.trim().toLowerCase();
    final checked = store.customers.where((customer) => customer.cibil == CibilState.ready).length;
    final progress = store.customers.where((customer) => customer.cibil == CibilState.checking).length;
    final missed = store.customers.where((customer) => customer.cibil == CibilState.pending).length;
    final visible = store.customers.where((customer) {
      final matches = switch (filter) {
        CustomersDeskFilter.all => true,
        CustomersDeskFilter.checked => customer.cibil == CibilState.ready,
        CustomersDeskFilter.progress => customer.cibil == CibilState.checking,
        CustomersDeskFilter.missed => customer.cibil == CibilState.pending,
      };
      if (!matches) return false;
      if (term.isEmpty) return true;
      return customer.name.toLowerCase().contains(term) ||
          customer.city.toLowerCase().contains(term) ||
          customer.phone.contains(term) ||
          customer.pan.toLowerCase().contains(term);
    }).toList();
    visible.sort((a, b) {
      return switch (sort) {
        CustomersDeskSort.name => a.name.compareTo(b.name),
        CustomersDeskSort.score => (b.sampleScore ?? -1).compareTo(a.sampleScore ?? -1),
        CustomersDeskSort.recent => 0,
      };
    });

    return ColoredBox(
      color: const Color(0xFFF4F7FB),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            CustomersListBar(store: store, onMenu: nav.openMenu),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Customer List',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.4, color: dashNavy),
                      ),
                      SizedBox(height: 2),
                      Text('View and manage all your customers.', style: TextStyle(color: Color(0xFF8B95A7), fontSize: 12)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AddCustomerPage())),
                  style: FilledButton.styleFrom(
                    backgroundColor: dashBlue,
                    foregroundColor: Colors.white,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add Customer'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: query,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(fontWeight: FontWeight.w700, color: dashNavy, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'Search by name, phone or PAN...',
                      hintStyle: const TextStyle(color: Color(0xFFB0B8C6), fontWeight: FontWeight.w600, fontSize: 13),
                      prefixIcon: const Icon(Icons.search, color: Color(0xFF8B95A7), size: 20),
                      filled: true,
                      fillColor: Colors.white,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xFFEEF1F6)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xFFEEF1F6)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: dashBlue, width: 1.4),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                PopupMenuButton<CustomersDeskSort>(
                  initialValue: sort,
                  onSelected: (value) => setState(() => sort = value),
                  color: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: CustomersDeskSort.recent, child: Text('Recent')),
                    PopupMenuItem(value: CustomersDeskSort.name, child: Text('Name')),
                    PopupMenuItem(value: CustomersDeskSort.score, child: Text('Highest score')),
                  ],
                  child: Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: deskShadow,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFEEF1F6)),
                    ),
                    child: const Icon(Icons.tune, color: Color(0xFF5C677A), size: 20),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                CustomersCountCard(
                  icon: Icons.people_alt_outlined,
                  wash: const Color(0xFFEAF1FF),
                  color: dashBlue,
                  value: '${store.customers.length}',
                  label: 'Total Customers',
                ),
                const SizedBox(width: 8),
                CustomersCountCard(
                  icon: Icons.check_circle,
                  wash: const Color(0xFFE8F8EE),
                  color: const Color(0xFF16A34A),
                  value: '$checked',
                  label: 'CIBIL Checked',
                ),
                const SizedBox(width: 8),
                CustomersCountCard(
                  icon: Icons.schedule,
                  wash: const Color(0xFFFFF6E5),
                  color: const Color(0xFFD97706),
                  value: '$progress',
                  label: 'In Progress',
                ),
                const SizedBox(width: 8),
                CustomersCountCard(icon: Icons.cancel, wash: const Color(0xFFFFF1F2), color: const Color(0xFFDC2626), value: '$missed', label: 'Not Checked'),
              ],
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  CustomersFilterChip(
                    label: 'All',
                    count: store.customers.length,
                    selected: filter == CustomersDeskFilter.all,
                    onTap: () => setState(() => filter = CustomersDeskFilter.all),
                  ),
                  CustomersFilterChip(
                    label: 'Checked',
                    count: checked,
                    selected: filter == CustomersDeskFilter.checked,
                    onTap: () => setState(() => filter = CustomersDeskFilter.checked),
                  ),
                  CustomersFilterChip(
                    label: 'In Progress',
                    count: progress,
                    selected: filter == CustomersDeskFilter.progress,
                    onTap: () => setState(() => filter = CustomersDeskFilter.progress),
                  ),
                  CustomersFilterChip(
                    label: 'Not Checked',
                    count: missed,
                    selected: filter == CustomersDeskFilter.missed,
                    onTap: () => setState(() => filter = CustomersDeskFilter.missed),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (visible.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 28),
                child: Text(
                  term.isEmpty ? 'No customers yet. Add one and it shows on the super admin list.' : 'No customer matches that search.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: muted),
                ),
              )
            else
              for (var i = 0; i < visible.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: CustomersPersonCard(customer: visible[i], tint: store.customers.indexOf(visible[i])),
                ),
          ],
        ),
      ),
    );
  }
}

Widget profileLine(String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 78,
          child: Text(label, style: const TextStyle(color: muted, fontSize: 13)),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w700, color: ink),
          ),
        ),
      ],
    ),
  );
}

Widget sectionTitle(String text) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: ink),
    ),
  );
}
