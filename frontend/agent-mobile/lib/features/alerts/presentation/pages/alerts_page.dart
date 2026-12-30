import 'package:flutter/material.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
import 'package:beroget_agent/features/alerts/presentation/widgets/alerts_widgets.dart';

class AlertsPage extends ConsumerStatefulWidget {
  const AlertsPage({super.key});

  @override
  ConsumerState<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends ConsumerState<AlertsPage> {
  var unreadOnly = false;

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(agentStoreProvider);
    final notices = store.notices.where((notice) => !unreadOnly || !notice.read).toList();
    final unread = store.unread;

    return Scaffold(
      backgroundColor: dashWash,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded, color: dashNavy),
                  ),
                  const Expanded(
                    child: Text(
                      'Notifications',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: dashNavy, letterSpacing: -0.4),
                    ),
                  ),
                  TextButton(
                    onPressed: unread == 0 ? null : store.markAllRead,
                    style: TextButton.styleFrom(
                      foregroundColor: dashBlue,
                      disabledForegroundColor: const Color(0xFFB0B8C6),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Mark all read', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Text(
                unread == 0 ? 'You are caught up.' : '$unread unread on this desk',
                style: const TextStyle(color: Color(0xFF8B95A7), fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  AlertsAlertChip(label: 'All', count: store.notices.length, selected: !unreadOnly, onTap: () => setState(() => unreadOnly = false)),
                  const SizedBox(width: 8),
                  AlertsAlertChip(label: 'Unread', count: unread, selected: unreadOnly, onTap: () => setState(() => unreadOnly = true)),
                ],
              ),
            ),
            if (!store.alertsOn) const Padding(padding: EdgeInsets.fromLTRB(16, 12, 16, 0), child: AlertsPausedNote()),
            const SizedBox(height: 12),
            Expanded(
              child: notices.isEmpty
                  ? const AlertsEmptyAlerts()
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                      itemCount: notices.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 10),
                      itemBuilder: (context, index) => AlertsNoticeCard(notice: notices[index], onOpen: () => store.markRead(notices[index])),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
