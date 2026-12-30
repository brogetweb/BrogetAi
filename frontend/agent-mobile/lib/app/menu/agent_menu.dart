import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:beroget_agent/core/config/app_info.dart';
import 'package:flutter/services.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/features/cibil/presentation/pages/cibil_fetch_page.dart';
import 'package:beroget_agent/features/customers/presentation/pages/customers_page.dart';
import 'package:beroget_agent/features/support/presentation/pages/support_pages.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
import 'package:beroget_agent/features/wallet/presentation/pages/wallet_page.dart';
import 'package:beroget_agent/app/menu/widgets/menu_widgets.dart';

class AgentMenu extends ConsumerWidget {
  const AgentMenu({required this.index, required this.onTab, required this.onClose, super.key});

  final int index;
  final ValueChanged<int> onTab;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(agentStoreProvider);
    final width = MediaQuery.sizeOf(context).width;
    return Drawer(
      width: width > 520 ? 320 : math.min(292, width * 0.78),
      backgroundColor: dashWash,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.horizontal(right: Radius.circular(28))),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0E1B4D), Color(0xFF2F6BFF)]),
                ),
                child: Row(
                  children: [
                    const CibilBadge(size: 58),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'CIBIL Broget AI',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Colors.white, height: 1.1, letterSpacing: -0.3),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'CIBIL DESK',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.9, color: Color(0xFFD6E4FF)),
                          ),
                        ],
                      ),
                    ),
                    Material(
                      color: const Color(0x33FFFFFF),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: onClose,
                        child: const SizedBox(width: 34, height: 34, child: Icon(Icons.close_rounded, color: Colors.white, size: 18)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 2),
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  onTap: () => onTab(3),
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFEEF1F6)),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: const Color(0xFFEAF1FF),
                          child: Text(
                            store.agentName.isEmpty ? 'A' : store.agentName.substring(0, 1).toUpperCase(),
                            style: const TextStyle(color: dashBlue, fontWeight: FontWeight.w800, fontSize: 18),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                store.agentName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w800, color: dashNavy, fontSize: 15),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Agent ID ${store.agentCode}',
                                style: const TextStyle(color: Color(0xFF8B95A7), fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(color: const Color(0xFFE8F8EE), borderRadius: BorderRadius.circular(999)),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.verified_rounded, size: 13, color: Color(0xFF16A34A)),
                                    SizedBox(width: 4),
                                    Text(
                                      'Verified Agent',
                                      style: TextStyle(color: Color(0xFF16A34A), fontSize: 11, fontWeight: FontWeight.w800),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: Color(0xFFB0B8C6)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                children: [
                  MenuGroup(
                    title: 'Main',
                    children: [
                      MenuItem(icon: Icons.home_outlined, label: 'Home', selected: index == 0, onTap: () => onTab(0)),
                      MenuItem(icon: Icons.person_add_alt_1, label: 'Add Customer', onTap: () => _push(context, const AddCustomerPage())),
                      MenuItem(icon: Icons.speed, label: 'Check CIBIL Report', selected: index == 2, onTap: () => onTab(2)),
                      MenuItem(icon: Icons.people_outline, label: 'Customer List', selected: index == 1, onTap: () => onTab(1)),
                    ],
                  ),
                  MenuGroup(
                    title: 'Manage',
                    children: [
                      MenuItem(icon: Icons.account_balance_wallet_outlined, label: 'Wallet', onTap: () => _push(context, const WalletPage())),
                      MenuItem(icon: Icons.person_outline, label: 'My Profile', selected: index == 3, onTap: () => onTab(3)),
                      // MenuItem(icon: Icons.badge_outlined, label: 'KYC & Documents', onTap: () => _push(context, const KycDocumentsPage())),
                    ],
                  ),
                  MenuGroup(
                    title: 'Support',
                    children: [
                      MenuItem(icon: Icons.headset_mic_outlined, label: 'Help & Support', onTap: () => _push(context, const HelpSupportPage())),
                      MenuItem(icon: Icons.article_outlined, label: 'Terms & Conditions', onTap: () => _push(context, const TermsPage())),
                      MenuItem(icon: Icons.shield_outlined, label: 'Privacy Policy', onTap: () => _push(context, const PrivacyPage())),
                      MenuItem(icon: Icons.info_outline, label: 'About CIBIL Broget AI', onTap: () => _push(context, const AboutPage())),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
              child: Material(
                color: const Color(0xFFFFF1F2),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  onTap: store.signOut,
                  borderRadius: BorderRadius.circular(14),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 13),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.logout_rounded, color: Color(0xFFDC2626), size: 18),
                        SizedBox(width: 8),
                        Text(
                          'Logout',
                          style: TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w800, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text(
                'Version $appVersion',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF8B95A7), fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _push(BuildContext context, Widget page) {
    onClose();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }
}

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(agentStoreProvider);
    final rows = store.checks.where((check) => check.id.isNotEmpty).toList();
    return ColoredBox(
      color: dashWash,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            const Text(
              'Reports',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.6, color: dashNavy),
            ),
            const SizedBox(height: 6),
            const Text('Print, download, or delete any credit check you already ran.', style: TextStyle(color: Color(0xFF5C677A), height: 1.4)),
            const SizedBox(height: 16),
            if (rows.isEmpty)
              const Text(
                'No credit checks yet.',
                style: TextStyle(color: muted, fontWeight: FontWeight.w700),
              )
            else
              for (final check in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SoftCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                check.name,
                                style: const TextStyle(fontWeight: FontWeight.w800, color: dashNavy),
                              ),
                            ),
                            Text(
                              check.score == null ? check.status : '${check.score}',
                              style: const TextStyle(fontWeight: FontWeight.w800, color: dashNavy),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        CreditReportActions(reportId: check.id),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class InfoPage extends StatelessWidget {
  const InfoPage({required this.title, required this.body, super.key});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: dashWash,
      appBar: AppBar(
        flexibleSpace: const DeskAppBarBackground(),
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [Text(body, style: const TextStyle(color: Color(0xFF3D4658), height: 1.5, fontSize: 15))],
      ),
    );
  }
}
