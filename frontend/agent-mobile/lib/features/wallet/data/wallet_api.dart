import 'package:beroget_agent/core/network/api_client.dart';

class WalletRow {
  WalletRow({required this.id, required this.kind, required this.amount, required this.status, required this.note, required this.createdAt});

  final String id;
  final String kind;
  final double amount;
  final String status;
  final String note;
  final DateTime createdAt;
}

class WalletView {
  WalletView({
    required this.balance,
    required this.added,
    required this.spent,
    required this.fee,
    required this.gst,
    required this.charge,
    required this.lowBalance,
    required this.entries,
  });

  final double balance;
  final double added;
  final double spent;
  final double fee;
  final double gst;
  final double charge;
  final bool lowBalance;
  final List<WalletRow> entries;

  factory WalletView.fromJson(Map<String, dynamic> json) {
    final rows = json['entries'];
    final entries = rows is List
        ? rows.whereType<Map>().map((row) {
            final item = Map<String, dynamic>.from(row);
            return WalletRow(
              id: '${item['id'] ?? ''}',
              kind: '${item['kind'] ?? ''}',
              amount: double.tryParse('${item['amount'] ?? 0}') ?? 0,
              status: '${item['status'] ?? ''}',
              note: '${item['note'] ?? ''}',
              createdAt: DateTime.tryParse('${item['createdAt'] ?? ''}')?.toLocal() ?? DateTime.now(),
            );
          }).toList()
        : <WalletRow>[];
    return WalletView(
      balance: double.tryParse('${json['balance'] ?? 0}') ?? 0,
      added: double.tryParse('${json['added'] ?? 0}') ?? 0,
      spent: double.tryParse('${json['spent'] ?? 0}') ?? 0,
      fee: double.tryParse('${json['fee'] ?? 52}') ?? 52,
      gst: double.tryParse('${json['gst'] ?? 9.36}') ?? 9.36,
      charge: double.tryParse('${json['charge'] ?? 61.36}') ?? 61.36,
      lowBalance: json['lowBalance'] == true,
      entries: entries,
    );
  }
}

Future<WalletView> fetchWallet(String accessToken) async {
  final body = await AgentApi.instance.getMap('/wallet', token: accessToken, fallback: 'Could not load the wallet.');
  return WalletView.fromJson(body);
}

class WalletPayLink {
  const WalletPayLink({required this.paymentUrl, this.requestId = '', this.upiUrl = '', this.checkoutUrl = ''});

  final String paymentUrl;
  final String requestId;
  final String upiUrl;
  final String checkoutUrl;
}

Future<WalletPayLink> createWalletTopup({required String accessToken, required double amount, required String mobile}) async {
  final body = await AgentApi.instance.post(
    '/wallet/topups',
    {'amount': amount, 'mobile': mobile},
    token: accessToken,
    fallback: 'Could not start the payment.',
    timeout: const Duration(seconds: 35),
  );
  final url = '${body['paymentUrl'] ?? ''}';
  if (url.isEmpty) throw ApiException('Razorpay did not return a payment link.');
  return WalletPayLink(
    paymentUrl: url,
    requestId: '${body['requestId'] ?? ''}',
    upiUrl: '${body['upiUrl'] ?? ''}',
    checkoutUrl: '${body['checkoutUrl'] ?? ''}',
  );
}

/// Asks the server to fetch the latest Razorpay status for this top-up. Returns pending, success or failed.
Future<String> checkWalletTopup({required String accessToken, required String requestId}) async {
  final body = await AgentApi.instance.post(
    '/wallet/topups/${Uri.encodeComponent(requestId)}/check',
    {},
    token: accessToken,
    fallback: 'Could not check the payment.',
    timeout: const Duration(seconds: 35),
  );
  return '${body['status'] ?? 'pending'}';
}

Future<void> createWalletPayout({
  required String accessToken,
  required double amount,
  required String mobile,
  required String holderName,
  required String bankName,
  required String accountNumber,
  required String ifsc,
}) async {
  await AgentApi.instance.post(
    '/wallet/payouts',
    {'amount': amount, 'mobile': mobile, 'holderName': holderName, 'bankName': bankName, 'accountNumber': accountNumber, 'ifsc': ifsc},
    token: accessToken,
    fallback: 'Could not send the withdrawal.',
    timeout: const Duration(seconds: 35),
  );
}
