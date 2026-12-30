import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:beroget_agent/core/network/api.dart';
import 'package:beroget_agent/core/utils/pay_launch.dart' if (dart.library.html) 'package:beroget_agent/core/utils/pay_launch_web.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
import 'package:beroget_agent/features/wallet/presentation/widgets/wallet_widgets.dart';

class PayinWaitingPage extends ConsumerStatefulWidget {
  const PayinWaitingPage({super.key, required this.amount, required this.paymentUrl, this.requestId = '', this.upiUrl = '', this.checkoutUrl = ''});

  final double amount;
  final String requestId;
  final String paymentUrl;
  final String upiUrl;
  final String checkoutUrl;

  @override
  ConsumerState<PayinWaitingPage> createState() => _PayinWaitingPageState();
}

class _PayinWaitingPageState extends ConsumerState<PayinWaitingPage> {
  var refreshing = false;
  String? opening;
  String? openError;

  Future<void> choose(String label, String? package) async {
    final uri = walletPaymentUri(widget.upiUrl);
    if (uri == null) {
      setState(() => openError = 'The QR is not ready yet. Start the payment again.');
      return;
    }
    setState(() {
      opening = label;
      openError = null;
    });
    final opened = await launchPayment(uri, package: package);
    if (!mounted) return;
    setState(() {
      opening = null;
      openError = opened ? null : 'No UPI app is installed on this device. Scan the QR with another phone.';
    });
  }

  Future<void> refresh() async {
    setState(() => refreshing = true);
    try {
      final store = ref.read(agentStoreProvider);
      if (widget.requestId.isNotEmpty) {
        final status = await checkWalletTopup(accessToken: store.accessToken, requestId: widget.requestId);
        if (mounted && status == 'success') store.showToast(true, 'Payment received', '${inr(widget.amount)} added to your wallet.');
        if (mounted && status == 'failed') store.showToast(false, 'Payment failed', 'The payment failed. No money was added.');
      }
      await store.loadWallet();
    } on ApiException catch (caught) {
      if (mounted) ref.read(agentStoreProvider).showToast(false, 'Wallet', caught.message);
    } finally {
      if (mounted) setState(() => refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final qr = walletPaymentUri(widget.upiUrl)?.toString();
    return Scaffold(
      backgroundColor: dashWash,
      appBar: AppBar(
        flexibleSpace: const DeskAppBarBackground(),
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: const Text('Pay', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: deskShadow,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFE6EAF0)),
            ),
            child: Column(
              children: [
                const Text(
                  'AMOUNT',
                  style: TextStyle(color: Color(0xFF8B95A7), fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 0.6),
                ),
                const SizedBox(height: 4),
                Text(
                  inr(widget.amount),
                  style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: dashNavy),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Complete this within 5 minutes',
                  style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                if (qr != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: deskShadow,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFE6EAF0)),
                    ),
                    child: QrImageView(
                      data: qr,
                      size: 210,
                      backgroundColor: Colors.white,
                      eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: dashNavy),
                      dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: dashNavy),
                    ),
                  )
                else
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Text(
                      'QR is not ready. Start the payment again.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w700),
                    ),
                  ),
                const SizedBox(height: 10),
                const Text(
                  'Scan with any UPI app',
                  style: TextStyle(color: dashNavy, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Choose an app',
            style: TextStyle(fontWeight: FontWeight.w800, color: dashNavy, fontSize: 16),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              WalletUpiChoice(
                label: 'PhonePe',
                mark: 'Pe',
                color: const Color(0xFF5F259F),
                busy: opening != null,
                onTap: () => choose('PhonePe', 'com.phonepe.app'),
              ),
              const SizedBox(width: 8),
              WalletUpiChoice(
                label: 'GPay',
                mark: 'G',
                color: const Color(0xFF1A73E8),
                busy: opening != null,
                onTap: () => choose('GPay', 'com.google.android.apps.nbu.paisa.user'),
              ),
              const SizedBox(width: 8),
              WalletUpiChoice(
                label: 'Paytm',
                mark: 'P',
                color: const Color(0xFF002970),
                busy: opening != null,
                onTap: () => choose('Paytm', 'net.one97.paytm'),
              ),
              const SizedBox(width: 8),
              WalletUpiChoice(label: 'Other', mark: '+', color: dashNavy, busy: opening != null, onTap: () => choose('Another UPI app', null)),
            ],
          ),
          if (openError != null) ...[
            const SizedBox(height: 12),
            Text(
              openError!,
              style: const TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w700),
            ),
          ],
          const SizedBox(height: 16),
          const Text(
            'After the UPI payment succeeds, come back and refresh. The wallet updates when the payment is confirmed.',
            style: TextStyle(color: Color(0xFF64748B), height: 1.4),
          ),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: dashBlue,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: refreshing ? null : refresh,
            child: Text(refreshing ? 'Checking…' : 'Refresh wallet', style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}
