import 'package:flutter/material.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/core/widgets/ui.dart';

class AlertsAlertChip extends StatelessWidget {
  const AlertsAlertChip({super.key, required this.label, required this.count, required this.selected, required this.onTap});

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? dashBlue : Colors.white,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: selected ? dashBlue : const Color(0xFFEEF1F6)),
          ),
          child: Text(
            '$label ($count)',
            style: TextStyle(color: selected ? Colors.white : const Color(0xFF5C677A), fontWeight: FontWeight.w800, fontSize: 13),
          ),
        ),
      ),
    );
  }
}

class AlertsPausedNote extends StatelessWidget {
  const AlertsPausedNote({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: const Color(0xFFFFF6E5), borderRadius: BorderRadius.circular(14)),
      child: const Row(
        children: [
          Icon(Icons.notifications_off_outlined, color: Color(0xFFD97706), size: 18),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Alerts are paused in Profile. Older notices stay here.',
              style: TextStyle(color: Color(0xFF8A6A2F), fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class AlertsEmptyAlerts extends StatelessWidget {
  const AlertsEmptyAlerts({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AlertsToneIcon(icon: Icons.notifications_none_rounded, color: dashBlue, wash: Color(0xFFEAF1FF), size: 56),
            SizedBox(height: 14),
            Text(
              'Nothing new',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: dashNavy),
            ),
            SizedBox(height: 4),
            Text(
              'New desk notices will show up here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF8B95A7), fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class AlertsNoticeCard extends StatelessWidget {
  const AlertsNoticeCard({super.key, required this.notice, required this.onOpen});

  final DeskNotice notice;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final tone = _toneFor(notice.title);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: notice.read ? const Color(0xFFEEF1F6) : const Color(0xFFD6E4FF)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AlertsToneIcon(icon: tone.icon, color: tone.color, wash: tone.wash),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notice.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w800, color: dashNavy, fontSize: 14),
                          ),
                        ),
                        if (!notice.read)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(left: 8, top: 2),
                            decoration: const BoxDecoration(color: dashBlue, shape: BoxShape.circle),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(notice.body, style: const TextStyle(color: Color(0xFF5C677A), fontSize: 13, height: 1.35)),
                    const SizedBox(height: 8),
                    Text(
                      alertsAgo(notice.at),
                      style: const TextStyle(color: Color(0xFF8B95A7), fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AlertsToneIcon extends StatelessWidget {
  const AlertsToneIcon({super.key, required this.icon, required this.color, required this.wash, this.size = 42});

  final IconData icon;
  final Color color;
  final Color wash;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: wash, borderRadius: BorderRadius.circular(size > 48 ? 16 : 12)),
      child: Icon(icon, color: color, size: size > 48 ? 26 : 20),
    );
  }
}

({IconData icon, Color color, Color wash}) _toneFor(String title) {
  final text = title.toLowerCase();
  if (text.contains('cibil') || text.contains('score')) {
    return (icon: Icons.speed, color: const Color(0xFF16A34A), wash: const Color(0xFFE8F8EE));
  }
  if (text.contains('consent')) {
    return (icon: Icons.verified_user_outlined, color: dashBlue, wash: const Color(0xFFEAF1FF));
  }
  if (text.contains('kyc') || text.contains('document') || text.contains('income')) {
    return (icon: Icons.badge_outlined, color: const Color(0xFFD97706), wash: const Color(0xFFFFF6E5));
  }
  if (text.contains('customer')) {
    return (icon: Icons.person_add_alt_1, color: dashBlue, wash: const Color(0xFFEAF1FF));
  }
  if (text.contains('review') || text.contains('submitted')) {
    return (icon: Icons.description_outlined, color: const Color(0xFF7C3AED), wash: const Color(0xFFF3E8FF));
  }
  return (icon: Icons.notifications_none_rounded, color: dashBlue, wash: const Color(0xFFEAF1FF));
}

String alertsAgo(DateTime value) {
  final delta = DateTime.now().difference(value);
  if (delta.inMinutes < 1) return 'Just now';
  if (delta.inMinutes < 60) return '${delta.inMinutes}m ago';
  if (delta.inHours < 24) return '${delta.inHours}h ago';
  if (delta.inDays == 1) return 'Yesterday';
  if (delta.inDays < 7) return '${delta.inDays}d ago';
  return prettyDate(value);
}
