import 'package:flutter/material.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/core/network/api.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
export 'package:beroget_agent/features/customers/presentation/pages/add_customer_page.dart';
import 'package:beroget_agent/features/customers/presentation/pages/customers_page.dart';

enum CustomersDeskFilter { all, checked, progress, missed }

enum CustomersDeskSort { recent, name, score }

class CustomersListBar extends StatelessWidget {
  const CustomersListBar({super.key, required this.store, required this.onMenu});

  final AgentStore store;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          onPressed: onMenu,
          icon: const Icon(Icons.menu_rounded, color: dashNavy, size: 24),
        ),
        const CibilBadge(size: 34),
        const SizedBox(width: 8),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CIBIL Broget AI',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: dashNavy, height: 1.05),
              ),
              Text(
                'CREDIT INSIGHTS',
                style: TextStyle(fontSize: 8, fontWeight: FontWeight.w700, letterSpacing: 0.7, color: Color(0xFF8B95A7)),
              ),
            ],
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AlertsPage())),
          icon: Badge(
            isLabelVisible: store.unread > 0,
            label: Text('${store.unread}'),
            child: const Icon(Icons.notifications_none, color: dashNavy),
          ),
        ),
        InkWell(
          onTap: onMenu,
          borderRadius: BorderRadius.circular(20),
          child: Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: const Color(0xFFE8F0FF),
                child: Text(
                  store.agentName.isEmpty ? 'A' : store.agentName.substring(0, 1).toUpperCase(),
                  style: const TextStyle(color: dashBlue, fontWeight: FontWeight.w800, fontSize: 13),
                ),
              ),
              const Icon(Icons.keyboard_arrow_down, size: 18, color: Color(0xFF8B95A7)),
            ],
          ),
        ),
      ],
    );
  }
}

class CustomersCountCard extends StatelessWidget {
  const CustomersCountCard({super.key, required this.icon, required this.wash, required this.color, required this.value, required this.label});

  final IconData icon;
  final Color wash;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: deskShadow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFEEF1F6)),
        ),
        child: Column(
          children: [
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: wash, shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 15),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: dashNavy, height: 1),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: const TextStyle(fontSize: 9, height: 1.15, fontWeight: FontWeight.w600, color: Color(0xFF8B95A7)),
            ),
          ],
        ),
      ),
    );
  }
}

class CustomersFilterChip extends StatelessWidget {
  const CustomersFilterChip({super.key, required this.label, required this.count, required this.selected, required this.onTap});

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: selected ? const Color(0xFFEAF1FF) : Colors.white,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: selected ? const Color(0xFFD6E4FF) : const Color(0xFFEEF1F6)),
            ),
            child: Text(
              '$label ($count)',
              style: TextStyle(color: selected ? dashBlue : const Color(0xFF5C677A), fontWeight: FontWeight.w800, fontSize: 12),
            ),
          ),
        ),
      ),
    );
  }
}

class CustomersPersonCard extends ConsumerWidget {
  const CustomersPersonCard({super.key, required this.customer, required this.tint});

  final Customer customer;
  final int tint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final parts = customer.name.split(' ').where((part) => part.isNotEmpty).toList();
    final initials = parts.length > 1 ? '${parts.first[0]}${parts.last[0]}' : customer.name.substring(0, 1);
    const washes = [Color(0xFFE8F1FF), Color(0xFFFDE8F3), Color(0xFFE7F8EE), Color(0xFFF3E8FF), Color(0xFFFFF1E6)];
    const inks = [Color(0xFF3B82F6), Color(0xFFDB2777), Color(0xFF16A34A), Color(0xFF7C3AED), Color(0xFFEA580C)];
    final slot = tint < 0 ? 0 : tint % washes.length;
    final score = customer.sampleScore;
    final band = score == null ? null : scoreBand(score);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CustomerPage(id: customer.id))),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFEEF1F6)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: washes[slot],
                child: Text(
                  initials.toUpperCase(),
                  style: TextStyle(color: inks[slot], fontWeight: FontWeight.w800, fontSize: 12),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customer.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800, color: dashNavy, fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text('+91 ${phoneLabel(customer.phone)}', style: const TextStyle(color: Color(0xFF8B95A7), fontSize: 11)),
                    if (customer.pan.isNotEmpty) Text('PAN: ${customer.pan}', style: const TextStyle(color: Color(0xFF8B95A7), fontSize: 11)),
                    if (customer.dob != null) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(Icons.calendar_today_outlined, size: 11, color: Color(0xFF8B95A7)),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              customersListDate(customer.dob!),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Color(0xFF8B95A7), fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (customer.cibil == CibilState.ready && band != null && score != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(color: band.wash, borderRadius: BorderRadius.circular(10)),
                  child: Column(
                    children: [
                      Text(
                        '$score',
                        style: const TextStyle(fontWeight: FontWeight.w800, color: dashNavy, fontSize: 14, height: 1),
                      ),
                      Text(
                        band.label,
                        style: TextStyle(color: band.color, fontWeight: FontWeight.w800, fontSize: 10),
                      ),
                    ],
                  ),
                )
              else if (customer.cibil == CibilState.checking)
                const CustomersStatusMark(
                  icon: Icons.schedule,
                  color: Color(0xFF2563EB),
                  wash: Color(0xFFEAF1FF),
                  title: 'In Progress',
                  subtitle: 'Checking...',
                )
              else if (customer.cibil == CibilState.ready)
                const CustomersStatusMark(
                  icon: Icons.check_circle,
                  color: Color(0xFF16A34A),
                  wash: Color(0xFFE8F8EE),
                  title: 'Checked',
                  subtitle: 'Score saved',
                )
              else
                const CustomersStatusMark(icon: Icons.cancel, color: Color(0xFFDC2626), wash: Color(0xFFFFF1F2), title: 'Not Checked', subtitle: 'Not started'),
              PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                color: Colors.white,
                onSelected: (value) async {
                  if (value == 'open') {
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => CustomerPage(id: customer.id)));
                    return;
                  }
                  if (value == 'edit') {
                    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => AddCustomerPage(existing: customer)));
                    return;
                  }
                  if (value != 'delete') return;
                  final store = ref.read(agentStoreProvider);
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
                    store.showToast(true, 'Deleted', '${customer.name} is gone from your list.');
                  } on ApiException catch (error) {
                    store.showToast(false, 'Delete', error.message);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'open', child: Text('View profile')),
                  PopupMenuItem(value: 'edit', child: Text('Edit customer')),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete customer', style: TextStyle(color: Color(0xFFDC2626))),
                  ),
                ],
                icon: const Icon(Icons.more_vert, color: Color(0xFF8B95A7), size: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CustomersStatusMark extends StatelessWidget {
  const CustomersStatusMark({super.key, required this.icon, required this.color, required this.wash, required this.title, required this.subtitle});

  final IconData icon;
  final Color color;
  final Color wash;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: wash, shape: BoxShape.circle),
          child: Icon(icon, size: 14, color: color),
        ),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 10),
            ),
            Text(subtitle, style: const TextStyle(color: Color(0xFF8B95A7), fontSize: 9)),
          ],
        ),
      ],
    );
  }
}

String customersListDate(DateTime value) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final day = value.day.toString().padLeft(2, '0');
  return '$day ${months[value.month - 1]} ${value.year}';
}

AgentCreditCheck? customersReportFor(AgentStore store, Customer customer) {
  final mobile = customer.phone.replaceAll(RegExp(r'\D'), '');
  if (mobile.isEmpty) return null;
  for (final check in store.checks) {
    if (check.id.isEmpty) continue;
    if (check.mobile.replaceAll(RegExp(r'\D'), '') == mobile) return check;
  }
  return null;
}
