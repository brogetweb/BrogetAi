import 'package:flutter/material.dart';
import 'package:beroget_agent/features/account/presentation/pages/edit_profile_page.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:flutter/services.dart';
import 'package:beroget_agent/core/widgets/ui.dart';

class AccountTop extends StatelessWidget {
  const AccountTop({super.key, required this.store});

  final AgentStore store;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const CibilBadge(size: 34),
        const SizedBox(width: 8),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CIBIL Broget AI',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: dashNavy, height: 1.05),
              ),
              Text(
                'CREDIT INSIGHTS',
                style: TextStyle(fontSize: 8, fontWeight: FontWeight.w700, letterSpacing: 0.7, color: Color(0xFF8B95A7)),
              ),
            ],
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AlertsPage())),
          icon: Badge(
            isLabelVisible: store.unread > 0,
            label: Text('${store.unread}'),
            child: const Icon(Icons.notifications_none, color: dashNavy),
          ),
        ),
      ],
    );
  }
}

class AccountHero extends StatelessWidget {
  const AccountHero({super.key, required this.store});

  final AgentStore store;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
      decoration: BoxDecoration(gradient: deskHeaderGradient, borderRadius: BorderRadius.circular(20), boxShadow: deskShadowLift),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AccountAvatar(),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  store.agentName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
                ),
                const SizedBox(height: 2),
                Text(
                  'Agent ID: ${store.agentCode}',
                  style: const TextStyle(color: Color(0xB3FFFFFF), fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                _meta(Icons.phone_outlined, '+91 ${phoneLabel(store.agentPhone)}'),
                const SizedBox(height: 3),
                _meta(Icons.mail_outline, store.agentEmail),
              ],
            ),
          ),
          Material(
            color: Colors.white.withValues(alpha: 0.16),
            shape: const CircleBorder(),
            child: IconButton(
              tooltip: 'Edit profile',
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EditProfilePage())),
              icon: const Icon(Icons.edit_outlined, size: 18, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _meta(IconData icon, String text) => Row(
    children: [
      Icon(icon, size: 14, color: const Color(0xB3FFFFFF)),
      const SizedBox(width: 6),
      Expanded(
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600),
        ),
      ),
    ],
  );
}

class AccountAvatar extends ConsumerWidget {
  const AccountAvatar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(agentStoreProvider.select((s) => s.agentName)).trim();
    final initial = name.isEmpty ? 'A' : name[0].toUpperCase();
    return SizedBox(
      width: 72,
      height: 72,
      child: Stack(
        children: [
          Container(
            width: 68,
            height: 68,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 2.5),
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF93C5FD), Color(0xFF2563EB)]),
            ),
            child: Text(
              initial,
              style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 2,
            child: Material(
              color: Colors.white,
              shape: const CircleBorder(),
              elevation: 1,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () {
                  showDialog<void>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text(
                        'Profile photo',
                        style: TextStyle(fontWeight: FontWeight.w800, color: dashNavy),
                      ),
                      content: const Text('The desk avatar stays on this device. A camera upload is not connected yet.'),
                      actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('OK'))],
                    ),
                  );
                },
                child: const Padding(
                  padding: EdgeInsets.all(5),
                  child: Icon(Icons.photo_camera_outlined, size: 14, color: dashBlue),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AccountMeta extends StatelessWidget {
  const AccountMeta({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 13, color: const Color(0xFF8B95A7)),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xFF5C677A), fontSize: 12),
          ),
        ),
      ],
    );
  }
}

class AccountStat extends StatelessWidget {
  const AccountStat({super.key, required this.icon, required this.wash, required this.color, required this.value, required this.label});

  final IconData icon;
  final Color wash;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: deskShadow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFEEF1F6)),
        ),
        child: Column(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: wash, borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, size: 16, color: color),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: dashNavy, height: 1),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: const TextStyle(fontSize: 9, height: 1.15, fontWeight: FontWeight.w600, color: Color(0xFF8B95A7)),
            ),
          ],
        ),
      ),
    );
  }
}

class AccountSection extends StatelessWidget {
  const AccountSection({super.key, required this.icon, required this.title, required this.children});

  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: deskShadow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEEF1F6)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Row(
              children: [
                Icon(icon, size: 16, color: dashNavy),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w800, color: dashNavy),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i != children.length - 1) const Divider(height: 1, indent: 46, color: Color(0xFFF1F5F9)),
          ],
        ],
      ),
    );
  }
}

class AccountLine extends StatelessWidget {
  const AccountLine({super.key, required this.icon, required this.label, this.value, this.onTap});

  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 18, color: const Color(0xFF8B95A7)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF3D4658), fontSize: 14),
              ),
            ),
            if (value != null) ...[
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  value!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: const TextStyle(color: Color(0xFF5C677A), fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            ],
            if (onTap != null) ...[const SizedBox(width: 4), const Icon(Icons.chevron_right, size: 18, color: Color(0xFFB0B8C6))],
          ],
        ),
      ),
    );
  }
}

class AccountSwitchLine extends StatelessWidget {
  const AccountSwitchLine({super.key, required this.icon, required this.label, required this.value, required this.onChanged});

  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 8, 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: const Color(0xFF8B95A7)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF3D4658), fontSize: 14),
            ),
          ),
          Switch(value: value, activeThumbColor: Colors.white, activeTrackColor: dashBlue, onChanged: onChanged),
        ],
      ),
    );
  }
}

class AccountField extends StatelessWidget {
  const AccountField({
    super.key,
    required this.label,
    required this.icon,
    this.controller,
    this.initial,
    this.readOnly = false,
    this.obscure = false,
    this.keyboard,
    this.caps,
    this.formatters,
  });

  final String label;
  final IconData icon;
  final TextEditingController? controller;
  final String? initial;
  final bool readOnly;
  final bool obscure;
  final TextInputType? keyboard;
  final TextCapitalization? caps;
  final List<TextInputFormatter>? formatters;

  @override
  Widget build(BuildContext context) {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: Color(0xFFE2E8F0)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: dashNavy),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          initialValue: controller == null ? initial : null,
          readOnly: readOnly,
          obscureText: obscure,
          keyboardType: keyboard,
          textCapitalization: caps ?? TextCapitalization.none,
          inputFormatters: formatters,
          style: TextStyle(fontWeight: FontWeight.w700, color: readOnly ? const Color(0xFF8B95A7) : dashNavy),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, size: 18, color: const Color(0xFF8B95A7)),
            filled: true,
            fillColor: readOnly ? const Color(0xFFF7F9FC) : Colors.white,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            border: border,
            enabledBorder: border,
            focusedBorder: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
              borderSide: BorderSide(color: dashBlue, width: 1.4),
            ),
          ),
        ),
      ],
    );
  }
}
