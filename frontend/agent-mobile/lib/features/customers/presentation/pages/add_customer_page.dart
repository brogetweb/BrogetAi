import 'package:flutter/material.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:flutter/services.dart';
import 'package:beroget_agent/core/network/api.dart';
import 'package:beroget_agent/features/cibil/presentation/pages/cibil_fetch_page.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
import 'package:beroget_agent/features/customers/presentation/widgets/add_customer_widgets.dart';

class AddCustomerPage extends ConsumerStatefulWidget {
  const AddCustomerPage({this.existing, super.key});

  final Customer? existing;

  @override
  ConsumerState<AddCustomerPage> createState() => _AddCustomerPageState();
}

class _AddCustomerPageState extends ConsumerState<AddCustomerPage> {
  late final firstName = TextEditingController(text: _splitName(widget.existing?.name).$1);
  late final lastName = TextEditingController(text: _splitName(widget.existing?.name).$2);
  late final mobile = TextEditingController(text: widget.existing?.phone.replaceAll(RegExp(r'\D'), '') ?? '');
  late final email = TextEditingController(text: widget.existing?.email ?? '');
  late final pan = TextEditingController(text: widget.existing?.pan ?? '');
  var saving = false;
  var error = '';
  late DateTime? dob = widget.existing?.dob;

  bool get editing => widget.existing != null;

  @override
  void dispose() {
    firstName.dispose();
    lastName.dispose();
    mobile.dispose();
    email.dispose();
    pan.dispose();
    super.dispose();
  }

  String? problem() {
    if (firstName.text.trim().isEmpty) return 'Enter the first name.';
    if (lastName.text.trim().isEmpty) return 'Enter the last name.';
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(mobile.text.trim())) return 'Enter a 10-digit mobile number.';
    if (dob == null) return 'Choose the date of birth.';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.text.trim())) return 'Enter a valid email address.';
    if (!RegExp(r'^[A-Z]{5}\d{4}[A-Z]$').hasMatch(pan.text.trim().toUpperCase())) return 'Enter a 10-character PAN.';
    return null;
  }

  Future<void> save() async {
    final message = problem();
    if (message != null) {
      setState(() => error = message);
      return;
    }
    if (saving) return;
    setState(() {
      saving = true;
      error = '';
    });
    final store = ref.read(agentStoreProvider);
    try {
      if (editing) {
        await store.updateCustomerDetails(
          customer: widget.existing!,
          firstName: firstName.text.trim(),
          lastName: lastName.text.trim(),
          mobile: mobile.text.trim(),
          dob: dob!,
          email: email.text.trim(),
          pan: pan.text.trim().toUpperCase(),
        );
        store.showToast(true, 'Customer updated', '${firstName.text.trim()} ${lastName.text.trim()}');
        if (!mounted) return;
        Navigator.of(context).pop(true);
        return;
      }
      final saved = await createCustomer(
        accessToken: store.accessToken,
        firstName: firstName.text.trim(),
        lastName: lastName.text.trim(),
        mobile: mobile.text.trim(),
        dateOfBirth: addcustomerIso(dob!),
        email: email.text.trim(),
        pan: pan.text.trim().toUpperCase(),
      );
      final customer = store.addCustomer(id: saved.id, name: saved.name, phone: saved.mobile, dob: dob!, pan: saved.pan, email: saved.email);
      store.showToast(true, 'Customer added', saved.name);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => CibilFetchPage(id: customer.id)));
    } on ApiException catch (caught) {
      if (!mounted) return;
      setState(() {
        saving = false;
        error = caught.message;
      });
      store.showToast(false, editing ? 'Could not update' : 'Could not add the customer', caught.message);
    }
  }

  static (String, String) _splitName(String? full) {
    final parts = (full ?? '').trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return ('', '');
    if (parts.length == 1) return (parts.first, '');
    return (parts.first, parts.sublist(1).join(' '));
  }

  Future<void> pickDate() async {
    final picked = await showDatePicker(context: context, initialDate: dob ?? DateTime(1990, 1, 1), firstDate: DateTime(1940), lastDate: DateTime.now());
    if (picked == null || !mounted) return;
    setState(() => dob = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FB),
      appBar: AppBar(
        flexibleSpace: const DeskAppBarBackground(),
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: Text(editing ? 'Edit customer' : 'Add customer', style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          Text(
            editing ? 'Update details' : 'Credit analytics details',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.4, color: dashNavy),
          ),
          const SizedBox(height: 6),
          Text(
            editing ? 'Change name, mobile, email, DOB or PAN for this customer.' : 'Only these details are needed. Consent and the OTP come on the next step.',
            style: const TextStyle(color: Color(0xFF8B95A7), fontSize: 13, height: 1.35),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
            child: Column(
              children: [
                AddCustomerField(label: 'First name', controller: firstName, hint: 'First name', icon: Icons.person_outline, caps: TextCapitalization.words),
                const SizedBox(height: 14),
                AddCustomerField(label: 'Last name', controller: lastName, hint: 'Last name', icon: Icons.person_outline, caps: TextCapitalization.words),
                const SizedBox(height: 14),
                AddCustomerField(
                  label: 'Mobile',
                  controller: mobile,
                  hint: '10-digit mobile',
                  icon: Icons.phone_outlined,
                  keyboard: TextInputType.phone,
                  prefix: '+91',
                  formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                ),
                const SizedBox(height: 14),
                AddCustomerDateField(value: dob, onTap: pickDate),
                const SizedBox(height: 14),
                AddCustomerField(label: 'Email', controller: email, hint: 'name@email.com', icon: Icons.mail_outline, keyboard: TextInputType.emailAddress),
                const SizedBox(height: 14),
                AddCustomerField(
                  label: 'PAN',
                  controller: pan,
                  hint: 'ABCDE1234F',
                  icon: Icons.credit_card,
                  caps: TextCapitalization.characters,
                  formatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')), LengthLimitingTextInputFormatter(10), AddCustomerUpperCase()],
                ),
                if (error.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      error,
                      style: const TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: saving ? null : save,
            style: FilledButton.styleFrom(
              backgroundColor: dashBlue,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              textStyle: const TextStyle(fontWeight: FontWeight.w800),
            ),
            child: Text(saving ? 'Saving' : (editing ? 'Save changes' : 'Continue')),
          ),
        ],
      ),
    );
  }
}
