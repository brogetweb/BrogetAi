import 'package:flutter/material.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/core/widgets/ui.dart';

String walletWhen(DateTime at) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final hour = at.hour % 12 == 0 ? 12 : at.hour % 12;
  final minute = at.minute.toString().padLeft(2, '0');
  final mark = at.hour < 12 ? 'AM' : 'PM';
  return '${at.day} ${months[at.month - 1]} ${at.year}, $hour:$minute $mark';
}

Uri? walletPaymentUri(String url) {
  final value = url.trim();
  if (value.isEmpty) return null;
  try {
    return walletPaymentUriParsed(value);
  } catch (_) {
    return Uri.tryParse(value);
  }
}

Uri? walletPaymentUriParsed(String value) {
  if (value.startsWith('upi:')) {
    final query = value.contains('?') ? value.substring(value.indexOf('?') + 1) : '';
    final params = <String, String>{};
    for (final part in query.split('&')) {
      if (part.isEmpty) continue;
      final eq = part.indexOf('=');
      final key = Uri.decodeQueryComponent(eq >= 0 ? part.substring(0, eq) : part);
      final raw = eq >= 0 ? part.substring(eq + 1) : '';
      params[key] = Uri.decodeQueryComponent(raw.replaceAll('+', '%20'));
    }
    return Uri(scheme: 'upi', host: 'pay', queryParameters: params);
  }
  return Uri.tryParse(value);
}

class WalletUpiChoice extends StatelessWidget {
  const WalletUpiChoice({super.key, required this.label, required this.mark, required this.color, required this.busy, required this.onTap});

  final String label;
  final String mark;
  final Color color;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: busy ? null : onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE6EAF0)),
            ),
            child: Column(
              children: [
                CircleAvatar(
                  backgroundColor: color,
                  radius: 20,
                  child: Text(
                    mark,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w800, color: dashNavy, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class WalletWhiteAction extends StatelessWidget {
  const WalletWhiteAction({super.key, required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              children: [
                Icon(icon, color: dashBlue, size: 18),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: const TextStyle(color: dashNavy, fontSize: 11, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class WalletSummary extends StatelessWidget {
  const WalletSummary({super.key, required this.label, required this.value, required this.color, required this.icon});

  final String label;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: deskShadow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFEEF1F6)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(color: Color(0xFF8B95A7), fontSize: 11, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(color: dashNavy, fontWeight: FontWeight.w800, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class WalletEntryTile extends StatelessWidget {
  const WalletEntryTile({super.key, required this.entry});

  final WalletEntry entry;

  @override
  Widget build(BuildContext context) {
    final topUp = entry.kind == WalletKind.topUp;
    final title = entry.note == 'Test balance'
        ? 'Test balance'
        : switch (entry.kind) {
            WalletKind.topUp => 'Wallet top up',
            WalletKind.usage => 'Service usage',
            WalletKind.withdraw => 'Withdraw',
          };
    final color = entry.status == WalletStatus.failed
        ? const Color(0xFFDC2626)
        : entry.status == WalletStatus.pending
        ? const Color(0xFFD97706)
        : topUp
        ? const Color(0xFF16A34A)
        : const Color(0xFFDC2626);
    final status = switch (entry.status) {
      WalletStatus.pending => 'Pending',
      WalletStatus.success => 'Success',
      WalletStatus.failed => 'Failed',
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: deskShadow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEEF1F6)),
      ),
      child: Row(
        children: [
          Icon(topUp ? Icons.south_west : Icons.north_east, color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w800, color: dashNavy),
                ),
                Text(
                  '${walletWhen(entry.at)} · ${entry.id}',
                  style: const TextStyle(color: Color(0xFF8B95A7), fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${topUp ? '+' : '-'}${inr(entry.amount)}',
                style: TextStyle(fontWeight: FontWeight.w800, color: color),
              ),
              Text(
                status,
                style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class WalletField extends StatelessWidget {
  const WalletField({super.key, required this.controller, required this.label, this.keyboard});

  final TextEditingController controller;
  final String label;
  final TextInputType? keyboard;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: controller,
        keyboardType: keyboard,
        textCapitalization: label == 'IFSC' ? TextCapitalization.characters : TextCapitalization.words,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            borderSide: BorderSide(color: Color(0xFFEEF1F6)),
          ),
        ),
      ),
    );
  }
}

class WalletEmpty extends StatelessWidget {
  const WalletEmpty({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: deskShadow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEEF1F6)),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Color(0xFF8B95A7), height: 1.4, fontWeight: FontWeight.w600),
      ),
    );
  }
}
