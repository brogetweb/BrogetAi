import 'package:flutter/material.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:flutter/services.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
import 'package:beroget_agent/features/account/presentation/widgets/account_widgets.dart';

class ChangePasswordPage extends ConsumerStatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  ConsumerState<ChangePasswordPage> createState() => _PasswordPageState();
}

class _PasswordPageState extends ConsumerState<ChangePasswordPage> {
  final current = TextEditingController();
  final next = TextEditingController();
  final again = TextEditingController();
  var error = '';

  @override
  void dispose() {
    current.dispose();
    next.dispose();
    again.dispose();
    super.dispose();
  }

  void save() {
    if (current.text.length < 6) {
      setState(() => error = 'Enter your current password.');
      return;
    }
    if (next.text.length < 6) {
      setState(() => error = 'Use at least 6 characters.');
      return;
    }
    if (next.text != again.text) {
      setState(() => error = 'The new passwords do not match.');
      return;
    }
    final store = ref.read(agentStoreProvider);
    Navigator.of(context).pop();
    store.showToast(true, 'Password updated', 'Saved on this device.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        flexibleSpace: const DeskAppBarBackground(),
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: const Text('Change Password', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          AccountField(label: 'Current Password', controller: current, icon: Icons.lock_outline, obscure: true),
          const SizedBox(height: 12),
          AccountField(label: 'New Password', controller: next, icon: Icons.key_outlined, obscure: true),
          const SizedBox(height: 12),
          AccountField(label: 'Confirm Password', controller: again, icon: Icons.key_outlined, obscure: true),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              error,
              style: const TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w700),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: save,
            style: FilledButton.styleFrom(
              backgroundColor: dashBlue,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              textStyle: const TextStyle(fontWeight: FontWeight.w800),
            ),
            child: const Text('Update Password'),
          ),
        ],
      ),
    );
  }
}
