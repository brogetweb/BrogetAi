import 'package:flutter/material.dart';
import 'package:beroget_agent/features/account/presentation/pages/change_password_page.dart';
import 'package:beroget_agent/features/account/presentation/pages/edit_profile_page.dart';
import 'package:beroget_agent/core/config/app_info.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/features/support/presentation/pages/support_pages.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
import 'package:beroget_agent/features/account/presentation/widgets/account_widgets.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(agentStoreProvider);
    final checked = store.customers.where((customer) => customer.cibil == CibilState.ready).length;
    final progress = store.customers.where((customer) => customer.cibil == CibilState.checking).length;
    final now = DateTime.now();
    final month = store.customers.where((customer) => customer.noted != null && customer.noted!.year == now.year && customer.noted!.month == now.month).length;

    return ColoredBox(
      color: const Color(0xFFF4F7FB),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            AccountTop(store: store),
            const SizedBox(height: 14),
            AccountHero(store: store),
            const SizedBox(height: 12),
            Row(
              children: [
                AccountStat(
                  icon: Icons.people_alt_outlined,
                  wash: const Color(0xFFEAF1FF),
                  color: dashBlue,
                  value: '${store.customers.length}',
                  label: 'Total Customers',
                ),
                const SizedBox(width: 8),
                AccountStat(
                  icon: Icons.description_outlined,
                  wash: const Color(0xFFE8F8EE),
                  color: const Color(0xFF16A34A),
                  value: '$checked',
                  label: 'Reports Checked',
                ),
                const SizedBox(width: 8),
                AccountStat(icon: Icons.schedule, wash: const Color(0xFFFFF6E5), color: const Color(0xFFD97706), value: '$progress', label: 'In Progress'),
                const SizedBox(width: 8),
                AccountStat(
                  icon: Icons.assignment_outlined,
                  wash: const Color(0xFFF3E8FF),
                  color: const Color(0xFF7C3AED),
                  value: '$month',
                  label: 'This Month',
                ),
              ],
            ),
            const SizedBox(height: 16),
            AccountSection(
              icon: Icons.person_outline,
              title: 'Account Information',
              children: [
                AccountLine(icon: Icons.person_outline, label: 'Name', value: store.agentName, onTap: () => _edit(context)),
                AccountLine(icon: Icons.badge_outlined, label: 'Agent ID', value: store.agentCode, onTap: () => _edit(context)),
                AccountLine(icon: Icons.phone_outlined, label: 'Mobile Number', value: '+91 ${phoneLabel(store.agentPhone)}', onTap: () => _edit(context)),
                AccountLine(icon: Icons.mail_outline, label: 'Email Address', value: store.agentEmail, onTap: () => _edit(context)),
                AccountLine(icon: Icons.apartment_outlined, label: 'Company / Branch', value: store.company, onTap: () => _edit(context)),
              ],
            ),
            const SizedBox(height: 12),
            AccountSection(
              icon: Icons.lock_outline,
              title: 'Security',
              children: [
                AccountLine(
                  icon: Icons.key_outlined,
                  label: 'Change Password',
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChangePasswordPage())),
                ),
                AccountSwitchLine(icon: Icons.fingerprint, label: 'Enable Biometric Login', value: store.biometricOn, onChanged: store.setBiometric),
              ],
            ),
            const SizedBox(height: 12),
            AccountSection(
              icon: Icons.settings_outlined,
              title: 'App Settings',
              children: [
                AccountLine(
                  icon: Icons.notifications_none,
                  label: 'Notifications',
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AlertsPage())),
                ),
                AccountLine(
                  icon: Icons.language,
                  label: 'Language',
                  value: store.language,
                  onTap: () => _pick(context, 'Language', const ['English', 'Hindi'], store.language, store.setLanguage),
                ),
                AccountLine(
                  icon: Icons.dark_mode_outlined,
                  label: 'Theme',
                  value: store.themeLabel,
                  onTap: () => _pick(context, 'Theme', const ['Light', 'Dark'], store.themeLabel, store.setThemeLabel),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AccountSection(
              icon: Icons.headset_mic_outlined,
              title: 'Support',
              children: [
                AccountLine(
                  icon: Icons.help_outline,
                  label: 'Help & Support',
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HelpSupportPage())),
                ),
                AccountLine(
                  icon: Icons.article_outlined,
                  label: 'Terms & Conditions',
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TermsPage())),
                ),
                AccountLine(
                  icon: Icons.shield_outlined,
                  label: 'Privacy Policy',
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PrivacyPage())),
                ),
                AccountLine(
                  icon: Icons.info_outline,
                  label: 'About App',
                  value: 'Version $appVersion',
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AboutPage())),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: store.signOut,
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFDC2626),
                backgroundColor: const Color(0xFFFFF1F2),
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              icon: const Icon(Icons.logout),
              label: const Text('Logout'),
            ),
          ],
        ),
      ),
    );
  }

  void _edit(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EditProfilePage()));
  }

  void _pick(BuildContext context, String title, List<String> options, String current, ValueChanged<String> onPick) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: dashNavy),
                ),
                const SizedBox(height: 6),
                for (final option in options)
                  ListTile(
                    title: Text(
                      option,
                      style: const TextStyle(fontWeight: FontWeight.w700, color: dashNavy),
                    ),
                    trailing: option == current ? const Icon(Icons.check_circle, color: dashBlue) : null,
                    onTap: () {
                      onPick(option);
                      Navigator.of(context).pop();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
