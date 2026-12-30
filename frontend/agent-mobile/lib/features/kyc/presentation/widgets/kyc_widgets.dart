import 'package:flutter/material.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/core/widgets/ui.dart';

class KycBar extends StatelessWidget {
  const KycBar({super.key, required this.store});

  final AgentStore store;

  @override
  Widget build(BuildContext context) {
    final initial = store.agentName.isEmpty ? 'R' : store.agentName.substring(0, 1);
    return Row(
      children: [
        IconButton(
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back, color: dashNavy, size: 22),
        ),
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
        CircleAvatar(
          radius: 16,
          backgroundColor: const Color(0xFFE8F0FF),
          child: Text(
            initial,
            style: const TextStyle(color: dashBlue, fontWeight: FontWeight.w800, fontSize: 13),
          ),
        ),
      ],
    );
  }
}

class KycSteps extends StatelessWidget {
  const KycSteps({super.key, required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    const labels = ['Upload\nDocuments', 'Verification\nIn Progress', 'Completed'];
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: Container(height: 2, color: i == 0 ? Colors.transparent : (i <= step ? dashBlue : const Color(0xFFE2E8F0)))),
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: i <= step ? dashBlue : Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: i <= step ? dashBlue : const Color(0xFFD5DDE8), width: 1.4),
                      ),
                      child: i < step
                          ? const Icon(Icons.check, size: 14, color: Colors.white)
                          : Text(
                              '${i + 1}',
                              style: TextStyle(color: i == step ? Colors.white : const Color(0xFF8B95A7), fontWeight: FontWeight.w800, fontSize: 12),
                            ),
                    ),
                    Expanded(child: Container(height: 2, color: i == labels.length - 1 ? Colors.transparent : (i < step ? dashBlue : const Color(0xFFE2E8F0)))),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  labels[i],
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, height: 1.2, fontWeight: FontWeight.w700, color: i == step ? dashBlue : const Color(0xFF8B95A7)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class KycDocCard extends StatelessWidget {
  const KycDocCard({
    super.key,
    required this.icon,
    required this.iconWash,
    required this.title,
    required this.required,
    required this.hint,
    required this.verified,
    required this.pending,
    required this.attached,
    required this.onUpload,
    required this.onRemove,
    required this.uploadLabel,
    required this.uploadNote,
    required this.preview,
    this.camera = false,
  });

  final Widget icon;
  final Color iconWash;
  final String title;
  final bool required;
  final String hint;
  final bool verified;
  final bool pending;
  final bool attached;
  final VoidCallback onUpload;
  final VoidCallback onRemove;
  final String uploadLabel;
  final String uploadNote;
  final Widget preview;
  final bool camera;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: deskShadow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEEF1F6)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: iconWash, borderRadius: BorderRadius.circular(10)),
                child: icon,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: title,
                            style: const TextStyle(fontWeight: FontWeight.w800, color: dashNavy, fontSize: 14),
                          ),
                          if (required)
                            const TextSpan(
                              text: ' *',
                              style: TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w800),
                            ),
                        ],
                      ),
                    ),
                    Text(hint, style: const TextStyle(color: Color(0xFF8B95A7), fontSize: 11, height: 1.3)),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              if (verified)
                const KycBadge(label: 'Verified', color: Color(0xFF16A34A), wash: Color(0xFFE8F8EE), icon: Icons.check_circle)
              else if (pending)
                const KycBadge(label: 'Pending', color: Color(0xFFD97706), wash: Color(0xFFFFF6E5), icon: Icons.schedule),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Material(
                  color: const Color(0xFFF7F9FC),
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: onUpload,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: 108,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(camera ? Icons.photo_camera_outlined : Icons.cloud_upload_outlined, color: const Color(0xFF8B95A7), size: 26),
                            const SizedBox(height: 6),
                            Text(
                              uploadLabel,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontWeight: FontWeight.w800, color: dashNavy, fontSize: 12),
                            ),
                            Text(
                              uploadNote,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              style: const TextStyle(color: Color(0xFF8B95A7), fontSize: 10, height: 1.2),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 108,
                  child: attached
                      ? Stack(
                          children: [
                            Positioned.fill(child: preview),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: Material(
                                color: Colors.white,
                                shape: const CircleBorder(),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: onRemove,
                                  child: const Padding(
                                    padding: EdgeInsets.all(2),
                                    child: Icon(Icons.close, size: 14, color: Color(0xFF64748B)),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      : Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF7F9FC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: const Text(
                            'No file yet',
                            style: TextStyle(color: Color(0xFF8B95A7), fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class KycBadge extends StatelessWidget {
  const KycBadge({super.key, required this.label, required this.color, required this.wash, required this.icon});

  final String label;
  final Color color;
  final Color wash;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: wash, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class KycPanMark extends StatelessWidget {
  const KycPanMark({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(color: dashBlue, borderRadius: BorderRadius.circular(4)),
      child: const Text(
        'PAN',
        style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w800),
      ),
    );
  }
}
