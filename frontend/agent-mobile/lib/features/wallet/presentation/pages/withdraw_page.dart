import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/core/network/api.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
import 'package:beroget_agent/features/wallet/presentation/widgets/wallet_widgets.dart';
import 'package:beroget_agent/features/wallet/presentation/pages/wallet_page.dart';

class WithdrawPage extends ConsumerStatefulWidget {
  const WithdrawPage({super.key});

  @override
  ConsumerState<WithdrawPage> createState() => _WithdrawPageState();
}

class _WithdrawPageState extends ConsumerState<WithdrawPage> {
  final amount = TextEditingController();
  final holder = TextEditingController();
  final bank = TextEditingController();
  final account = TextEditingController();
  final ifsc = TextEditingController();
  final mobile = TextEditingController();
  String? error;
  var filled = false;
  var sending = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (filled) return;
    filled = true;
    final store = ref.read(agentStoreProvider);
    holder.text = store.agentName;
    final phone = store.agentPhone.replaceAll(RegExp(r'\D'), '');
    if (phone.length >= 10) mobile.text = phone.substring(phone.length - 10);
  }

  @override
  void dispose() {
    amount.dispose();
    holder.dispose();
    bank.dispose();
    account.dispose();
    ifsc.dispose();
    mobile.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final store = ref.read(agentStoreProvider);
    final parsed = double.tryParse(amount.text.trim());
    final code = ifsc.text.trim().toUpperCase();
    if (parsed == null || parsed < 1) {
      setState(() => error = 'Enter the amount to withdraw.');
      return;
    }
    if (parsed > store.walletBalance) {
      setState(() => error = 'Low balance');
      return;
    }
    if (holder.text.trim().length < 3 || bank.text.trim().length < 3) {
      setState(() => error = 'Enter the account holder and the bank name.');
      return;
    }
    if (!RegExp(r'^\d{9,18}$').hasMatch(account.text.trim())) {
      setState(() => error = 'Enter the bank account number.');
      return;
    }
    if (!RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$').hasMatch(code)) {
      setState(() => error = 'Enter a valid IFSC code.');
      return;
    }
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(mobile.text.trim())) {
      setState(() => error = 'Enter a 10-digit mobile number.');
      return;
    }
    setState(() {
      sending = true;
      error = null;
    });
    try {
      await createWalletPayout(
        accessToken: store.accessToken,
        amount: parsed,
        mobile: mobile.text.trim(),
        holderName: holder.text.trim(),
        bankName: bank.text.trim(),
        accountNumber: account.text.trim(),
        ifsc: code,
      );
      await store.loadWallet();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => WithdrawWaitingPage(amount: parsed)));
    } on ApiException catch (caught) {
      if (mounted) setState(() => error = caught.message);
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final balance = ref.watch(agentStoreProvider).walletBalance;
    return Scaffold(
      backgroundColor: dashWash,
      appBar: AppBar(
        flexibleSpace: const DeskAppBarBackground(),
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: const Text('Withdraw', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Text(
            'Available ${inr(balance)}',
            style: const TextStyle(color: Color(0xFF8B95A7), fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          WalletField(controller: amount, label: 'Amount', keyboard: const TextInputType.numberWithOptions(decimal: true)),
          WalletField(controller: holder, label: 'Account holder'),
          WalletField(controller: bank, label: 'Bank name'),
          WalletField(controller: account, label: 'Account number', keyboard: TextInputType.number),
          WalletField(controller: ifsc, label: 'IFSC'),
          WalletField(controller: mobile, label: 'Mobile', keyboard: TextInputType.phone),
          if (error != null)
            Text(
              error!,
              style: const TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w700),
            ),
          const SizedBox(height: 8),
          const Text(
            'Broget Pay sends this to the bank. The wallet is reduced only after the payout succeeds.',
            style: TextStyle(color: Color(0xFF8B95A7), fontSize: 12, height: 1.4),
          ),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: dashBlue,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: sending ? null : submit,
            child: const Text('Request payout', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}
