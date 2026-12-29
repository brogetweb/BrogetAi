import 'package:flutter/material.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:flutter/services.dart';
import 'package:beroget_agent/core/network/api.dart';
import 'package:beroget_agent/features/wallet/presentation/pages/razorpay_pay_page.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
import 'package:beroget_agent/features/wallet/presentation/pages/wallet_page.dart';

class AddMoneyPage extends ConsumerStatefulWidget {
  const AddMoneyPage({super.key});

  @override
  ConsumerState<AddMoneyPage> createState() => _AddMoneyPageState();
}

class _AddMoneyPageState extends ConsumerState<AddMoneyPage> {
  final amount = TextEditingController();
  final mobile = TextEditingController();
  String? error;
  var filledPhone = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (filledPhone) return;
    filledPhone = true;
    final phone = ref.read(agentStoreProvider).agentPhone.replaceAll(RegExp(r'\D'), '');
    if (phone.length >= 10) mobile.text = phone.substring(phone.length - 10);
  }

  @override
  void dispose() {
    amount.dispose();
    mobile.dispose();
    super.dispose();
  }

  void pick(int value) => setState(() => amount.text = '$value');

  var sending = false;

  Future<void> next() async {
    final parsed = double.tryParse(amount.text.trim());
    final phone = mobile.text.trim();
    if (parsed == null || parsed < 65) {
      setState(() => error = 'Top-up accepts ₹65 or more.');
      return;
    }
    if (parsed > 500000) {
      setState(() => error = 'The most you can add in one payment is ₹5,00,000.');
      return;
    }
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(phone)) {
      setState(() => error = 'Enter a 10-digit mobile number.');
      return;
    }
    final store = ref.read(agentStoreProvider);
    setState(() {
      sending = true;
      error = null;
    });
    try {
      final link = await createWalletTopup(accessToken: store.accessToken, amount: parsed, mobile: phone);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => link.upiUrl.isEmpty
              ? RazorpayPayPage(amount: parsed, requestId: link.requestId, paymentUrl: link.paymentUrl)
              : PayinWaitingPage(amount: parsed, requestId: link.requestId, paymentUrl: link.paymentUrl, upiUrl: link.upiUrl, checkoutUrl: link.checkoutUrl),
        ),
      );
    } on ApiException catch (caught) {
      if (mounted) setState(() => error = caught.message);
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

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
        title: const Text('Add money', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          const Text(
            'Enter amount',
            style: TextStyle(fontWeight: FontWeight.w800, color: dashNavy),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
            decoration: const InputDecoration(
              prefixText: '₹ ',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(14)),
                borderSide: BorderSide(color: Color(0xFFEEF1F6)),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [100, 500, 1000, 5000].map((value) {
              final selected = amount.text == '$value';
              return ChoiceChip(
                label: Text('₹$value'),
                selected: selected,
                onSelected: (_) => pick(value),
                selectedColor: const Color(0xFFEAF1FF),
                labelStyle: TextStyle(fontWeight: FontWeight.w800, color: selected ? dashBlue : dashNavy),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          const Text(
            'Mobile for the payment',
            style: TextStyle(fontWeight: FontWeight.w800, color: dashNavy),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: mobile,
            keyboardType: TextInputType.phone,
            maxLength: 10,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              counterText: '',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(14)),
                borderSide: BorderSide(color: Color(0xFFEEF1F6)),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: const Color(0xFFFFF6E5), borderRadius: BorderRadius.circular(16)),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Razorpay secure checkout',
                  style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF92400E)),
                ),
                SizedBox(height: 6),
                Text(
                  'Pay with UPI, cards, net banking, or wallets on the Razorpay page.',
                  style: TextStyle(color: Color(0xFF92400E), height: 1.4, fontSize: 13),
                ),
                SizedBox(height: 4),
                Text('This wallet updates only after Razorpay confirms the payment.', style: TextStyle(color: Color(0xFF92400E), height: 1.4, fontSize: 13)),
              ],
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(
              error!,
              style: const TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w700),
            ),
          ],
          const SizedBox(height: 18),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: dashBlue,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: sending ? null : next,
            child: Text(sending ? 'Opening payment…' : 'Proceed to pay', style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}
