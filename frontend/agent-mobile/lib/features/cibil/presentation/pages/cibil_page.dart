import 'package:flutter/material.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/features/customers/presentation/pages/add_customer_page.dart';
import 'package:beroget_agent/features/cibil/presentation/pages/cibil_fetch_page.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
import 'package:beroget_agent/features/wallet/presentation/pages/wallet_page.dart';
import 'package:beroget_agent/features/cibil/presentation/widgets/cibil_widgets.dart';

class CibilScreen extends ConsumerStatefulWidget {
  const CibilScreen({super.key});

  @override
  ConsumerState<CibilScreen> createState() => _CibilScreenState();
}

class _CibilScreenState extends ConsumerState<CibilScreen> {
  final search = TextEditingController();
  var panel = CibilPanel.none;
  var error = '';
  String? customerId;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void toggle(CibilPanel next) {
    setState(() {
      panel = panel == next ? CibilPanel.none : next;
      error = '';
    });
  }

  void check() {
    final id = customerId;
    final person = id == null ? null : ref.read(agentStoreProvider).customerById(id);
    if (person == null) {
      setState(() {
        customerId = null;
        error = 'Select a customer.';
      });
      return;
    }
    final store = ref.read(agentStoreProvider);
    if (store.lowBalance) {
      setState(() => error = 'Low balance. Add ${inr(store.chargeRupees)} before this credit check.');
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => CibilFetchPage(id: person.id)));
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(agentStoreProvider);
    final nav = DeskNav.of(context);
    final selected = customerId == null ? null : store.customerById(customerId!);
    final term = search.text.trim().toLowerCase();
    final people = store.customers.where((customer) {
      if (term.isEmpty) return true;
      return customer.name.toLowerCase().contains(term) || customer.phone.contains(term) || customer.pan.toLowerCase().contains(term);
    }).toList();

    return ColoredBox(
      color: const Color(0xFFF4F7FB),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            CibilBar(store: store, onBack: () => nav.go(0), onMenu: nav.openMenu),
            const SizedBox(height: 16),
            const Text(
              'Check CIBIL Report',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5, color: dashNavy),
            ),
            const SizedBox(height: 4),
            const Text(
              'CIBIL Broget uses the customer’s name, mobile, gender, and PAN. Customer consent is required. The ₹61.36 fee is taken from your wallet.',
              style: TextStyle(color: Color(0xFF8B95A7), fontSize: 13, height: 1.35),
            ),
            if (store.lowBalance) ...[const SizedBox(height: 12), const LowBalanceBanner()],
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFEEF1F6)),
                boxShadow: const [BoxShadow(color: Color(0x0F2F6BFF), blurRadius: 18, offset: Offset(0, 8))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CibilDrop(
                    label: 'Select Customer',
                    icon: const Icon(Icons.person_outline, size: 18, color: Color(0xFF8B95A7)),
                    value: selected?.name ?? 'Select Customer',
                    placeholder: selected == null,
                    open: panel == CibilPanel.customer,
                    onTap: () => toggle(CibilPanel.customer),
                    child: panel == CibilPanel.customer
                        ? Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                                child: TextField(
                                  controller: search,
                                  onChanged: (_) => setState(() {}),
                                  style: const TextStyle(fontWeight: FontWeight.w700, color: dashNavy, fontSize: 13),
                                  decoration: InputDecoration(
                                    hintText: 'Search by name, phone or PAN...',
                                    hintStyle: const TextStyle(color: Color(0xFFB0B8C6), fontWeight: FontWeight.w600, fontSize: 12),
                                    prefixIcon: const Icon(Icons.search, size: 18, color: Color(0xFF8B95A7)),
                                    isDense: true,
                                    filled: true,
                                    fillColor: const Color(0xFFF7F9FC),
                                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: const BorderSide(color: Color(0xFFEEF1F6)),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: const BorderSide(color: Color(0xFFEEF1F6)),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: const BorderSide(color: dashBlue),
                                    ),
                                  ),
                                ),
                              ),
                              if (people.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: Text('No customer matches that search.', style: TextStyle(color: muted, fontSize: 12)),
                                )
                              else
                                ConstrainedBox(
                                  constraints: const BoxConstraints(maxHeight: 280),
                                  child: ListView.separated(
                                    shrinkWrap: true,
                                    itemCount: people.length,
                                    separatorBuilder: (context, index) => const Divider(height: 1, color: Color(0xFFF1F5F9)),
                                    itemBuilder: (context, index) {
                                      final customer = people[index];
                                      return CibilPersonRow(
                                        customer: customer,
                                        tint: store.customers.indexOf(customer),
                                        selected: customer.id == customerId,
                                        onTap: () => setState(() {
                                          customerId = customer.id;
                                          panel = CibilPanel.none;
                                          error = '';
                                        }),
                                      );
                                    },
                                  ),
                                ),
                              const Divider(height: 1, color: Color(0xFFF1F5F9)),
                              InkWell(
                                onTap: () {
                                  setState(() => panel = CibilPanel.none);
                                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AddCustomerPage()));
                                },
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 12),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.add, size: 16, color: dashBlue),
                                      SizedBox(width: 6),
                                      Text(
                                        'Add New Customer',
                                        style: TextStyle(color: dashBlue, fontWeight: FontWeight.w800),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          )
                        : null,
                  ),
                  if (error.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      error,
                      style: const TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w700, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: check,
              style: FilledButton.styleFrom(
                backgroundColor: dashBlue,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              icon: const Icon(Icons.speed, size: 18),
              label: const Text('Get credit analytics report'),
            ),
            const SizedBox(height: 18),
            CibilWalletCard(
              balance: store.balanceRupees,
              charge: store.chargeRupees,
              onAdd: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AddMoneyPage())),
            ),
            const SizedBox(height: 14),
            const CibilSteps(),
            if (store.checks.isNotEmpty) ...[const SizedBox(height: 14), CibilRecentChecks(checks: store.checks.take(3).toList(), onViewAll: () => nav.go(0))],
          ],
        ),
      ),
    );
  }
}
