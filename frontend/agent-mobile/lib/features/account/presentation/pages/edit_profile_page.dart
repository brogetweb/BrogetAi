import 'package:flutter/material.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:flutter/services.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
import 'package:beroget_agent/features/account/presentation/widgets/account_widgets.dart';

class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({super.key});

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage> {
  final name = TextEditingController();
  final phone = TextEditingController();
  final mail = TextEditingController();
  var error = '';
  var ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ready) return;
    ready = true;
    final store = ref.read(agentStoreProvider);
    name.text = store.agentName;
    phone.text = store.agentPhone;
    mail.text = store.agentEmail;
  }

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    mail.dispose();
    super.dispose();
  }

  void save() {
    if (name.text.trim().length < 2) {
      setState(() => error = 'Enter your name.');
      return;
    }
    if (phone.text.replaceAll(RegExp(r'\D'), '').length != 10) {
      setState(() => error = 'Use a 10-digit mobile number.');
      return;
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(mail.text.trim())) {
      setState(() => error = 'Enter a valid email address.');
      return;
    }
    ref.read(agentStoreProvider).updateProfile(name: name.text, phone: phone.text, mail: mail.text);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(agentStoreProvider);
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        flexibleSpace: const DeskAppBarBackground(),
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: const Text('Edit Profile', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          AccountField(label: 'Name', controller: name, icon: Icons.person_outline, caps: TextCapitalization.words),
          const SizedBox(height: 12),
          AccountField(label: 'Agent ID', initial: store.agentCode, icon: Icons.badge_outlined, readOnly: true),
          const SizedBox(height: 12),
          AccountField(
            label: 'Mobile Number',
            controller: phone,
            icon: Icons.phone_outlined,
            keyboard: TextInputType.phone,
            formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
          ),
          const SizedBox(height: 12),
          AccountField(label: 'Email Address', controller: mail, icon: Icons.mail_outline, keyboard: TextInputType.emailAddress),
          const SizedBox(height: 12),
          AccountField(label: 'Company / Branch', initial: store.company, icon: Icons.apartment_outlined, readOnly: true),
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
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
