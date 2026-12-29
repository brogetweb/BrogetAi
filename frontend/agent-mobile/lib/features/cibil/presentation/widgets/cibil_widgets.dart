import 'package:flutter/material.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
import 'package:beroget_agent/features/cibil/data/credit_api.dart';

enum CibilPanel { none, customer }

class CibilBar extends StatelessWidget {
  const CibilBar({super.key, required this.store, required this.onBack, required this.onMenu});

  final AgentStore store;
  final VoidCallback onBack;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back, color: dashNavy, size: 22),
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
          child: CircleAvatar(
            radius: 16,
            backgroundColor: const Color(0xFFE8F0FF),
            child: Text(
              store.agentName.isEmpty ? 'A' : store.agentName.substring(0, 1).toUpperCase(),
              style: const TextStyle(color: dashBlue, fontWeight: FontWeight.w800, fontSize: 13),
            ),
          ),
        ),
      ],
    );
  }
}

class CibilDrop extends StatelessWidget {
  const CibilDrop({
    super.key,
    required this.label,
    required this.icon,
    required this.value,
    required this.open,
    required this.onTap,
    this.placeholder = false,
    this.child,
  });

  final String label;
  final Widget icon;
  final String value;
  final bool open;
  final bool placeholder;
  final VoidCallback onTap;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: label,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: dashNavy),
              ),
              const TextSpan(
                text: ' *',
                style: TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: deskShadow,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: open ? dashBlue : const Color(0xFFE2E8F0)),
          ),
          child: Column(
            children: [
              InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  child: Row(
                    children: [
                      icon,
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontWeight: FontWeight.w700, color: placeholder ? const Color(0xFFB0B8C6) : dashNavy, fontSize: 14),
                        ),
                      ),
                      Icon(open ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, color: const Color(0xFF8B95A7)),
                    ],
                  ),
                ),
              ),
              ?child,
            ],
          ),
        ),
      ],
    );
  }
}

class CibilPersonRow extends StatelessWidget {
  const CibilPersonRow({super.key, required this.customer, required this.tint, required this.selected, required this.onTap});

  final Customer customer;
  final int tint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final parts = customer.name.split(' ').where((part) => part.isNotEmpty).toList();
    final initials = parts.length > 1 ? '${parts.first[0]}${parts.last[0]}' : customer.name.substring(0, 1);
    const washes = [Color(0xFFE8F1FF), Color(0xFFFDE8F3), Color(0xFFE7F8EE), Color(0xFFF3E8FF), Color(0xFFFFF1E6)];
    const inks = [Color(0xFF3B82F6), Color(0xFFDB2777), Color(0xFF16A34A), Color(0xFF7C3AED), Color(0xFFEA580C)];
    final slot = tint < 0 ? 0 : tint % washes.length;
    final score = customer.sampleScore;
    final band = score == null ? null : scoreBand(score);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: washes[slot],
              child: Text(
                initials.toUpperCase(),
                style: TextStyle(color: inks[slot], fontSize: 10, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    customer.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800, color: dashNavy, fontSize: 13),
                  ),
                  Text(
                    '+91 ${phoneLabel(customer.phone)}${customer.pan.isEmpty ? '' : '  ·  PAN: ${customer.pan}'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFF8B95A7), fontSize: 10),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            if (customer.cibil == CibilState.ready && band != null && score != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(color: band.wash, borderRadius: BorderRadius.circular(8)),
                child: Column(
                  children: [
                    Text(
                      '$score',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: dashNavy, height: 1),
                    ),
                    Text(
                      band.label,
                      style: TextStyle(color: band.color, fontSize: 9, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              )
            else if (customer.cibil == CibilState.checking)
              const CibilMini(icon: Icons.schedule, color: Color(0xFF2563EB), wash: Color(0xFFEAF1FF), label: 'In Progress')
            else if (customer.cibil == CibilState.ready)
              const CibilMini(icon: Icons.check_circle, color: Color(0xFF16A34A), wash: Color(0xFFE8F8EE), label: 'Checked')
            else
              const CibilMini(icon: Icons.cancel, color: Color(0xFFDC2626), wash: Color(0xFFFFF1F2), label: 'Not Checked'),
            const SizedBox(width: 6),
            Icon(Icons.check_circle, size: 18, color: selected ? dashBlue : const Color(0xFFE2E8F0)),
          ],
        ),
      ),
    );
  }
}

class CibilMini extends StatelessWidget {
  const CibilMini({super.key, required this.icon, required this.color, required this.wash, required this.label});

  final IconData icon;
  final Color color;
  final Color wash;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(color: wash, borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

/// Wallet balance against the per-check fee, with how many checks it still covers.
class CibilWalletCard extends StatelessWidget {
  const CibilWalletCard({super.key, required this.balance, required this.charge, required this.onAdd});

  final double balance;
  final double charge;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final left = charge <= 0 ? 0 : (balance / charge).floor();
    final low = left == 0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(gradient: deskHeaderGradient, borderRadius: BorderRadius.circular(20), boxShadow: deskShadowLift),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.account_balance_wallet_outlined, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Wallet balance',
                      style: TextStyle(color: Color(0xB3FFFFFF), fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      inr(balance),
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.4),
                    ),
                  ],
                ),
              ),
              Material(
                color: Colors.white,
                shape: const StadiumBorder(),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: onAdd,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Text(
                      'Add money',
                      style: TextStyle(color: dashBlue, fontWeight: FontWeight.w800, fontSize: 12.5),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(12)),
            child: Row(
              children: [
                Expanded(child: _fact('Per check', inr(charge))),
                Container(width: 1, height: 26, color: Colors.white24),
                Expanded(child: _fact('Checks left', low ? 'Top up' : '$left')),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _fact(String label, String value) => Column(
    children: [
      Text(
        value,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15),
      ),
      Text(
        label,
        style: const TextStyle(color: Color(0xB3FFFFFF), fontWeight: FontWeight.w600, fontSize: 11),
      ),
    ],
  );
}

/// Three short steps so a new agent knows what happens before tapping the button.
class CibilSteps extends StatelessWidget {
  const CibilSteps({super.key});

  static const _steps = [
    (Icons.person_search_outlined, 'Pick the customer', 'Name, mobile and PAN come from the saved profile.'),
    (Icons.verified_user_outlined, 'Take consent', 'Tick consent and choose gender as per PAN.'),
    (Icons.speed_rounded, 'Get the report', 'The score usually arrives within a minute.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEEF1F6)),
        boxShadow: deskShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'How it works',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: dashNavy),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < _steps.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == _steps.length - 1 ? 0 : 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(color: const Color(0xFFEEF3FF), borderRadius: BorderRadius.circular(10)),
                    child: Icon(_steps[i].$1, size: 18, color: dashBlue),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${i + 1}. ${_steps[i].$2}',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: dashNavy),
                        ),
                        const SizedBox(height: 2),
                        Text(_steps[i].$3, style: const TextStyle(color: Color(0xFF8B95A7), fontSize: 12, height: 1.3)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The agent's latest checks with score and band.
class CibilRecentChecks extends StatelessWidget {
  const CibilRecentChecks({super.key, required this.checks, required this.onViewAll});

  final List<AgentCreditCheck> checks;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEEF1F6)),
        boxShadow: deskShadow,
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Recent checks',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: dashNavy),
                ),
              ),
              TextButton(
                onPressed: onViewAll,
                child: const Text('View all', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          for (final check in checks)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          check.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: dashNavy),
                        ),
                        Text(stamp(check.checkedAt), style: const TextStyle(color: Color(0xFF8B95A7), fontSize: 11.5)),
                      ],
                    ),
                  ),
                  if (check.score != null)
                    _ScorePill(score: check.score!)
                  else
                    Text(
                      check.status,
                      style: const TextStyle(color: muted, fontWeight: FontWeight.w700, fontSize: 12),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ScorePill extends StatelessWidget {
  const _ScorePill({required this.score});
  final int score;

  @override
  Widget build(BuildContext context) {
    final band = scoreBand(score);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: band.wash, borderRadius: BorderRadius.circular(99)),
      child: Text(
        '$score · ${band.label}',
        style: TextStyle(color: band.color, fontWeight: FontWeight.w800, fontSize: 12),
      ),
    );
  }
}
