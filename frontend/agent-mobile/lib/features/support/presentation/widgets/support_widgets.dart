import 'package:flutter/material.dart';
import 'package:beroget_agent/core/config/app_info.dart';
import 'package:flutter/services.dart';
import 'package:beroget_agent/core/widgets/ui.dart';

class SupportSupportFrame extends StatelessWidget {
  const SupportSupportFrame({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        flexibleSpace: const DeskAppBarBackground(),
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        leading: IconButton(onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.arrow_back)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 28), children: children),
    );
  }
}

class SupportIntro extends StatelessWidget {
  const SupportIntro({super.key, required this.icon, required this.wash, required this.color, required this.title, required this.body});

  final IconData icon;
  final Color wash;
  final Color color;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: deskShadow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEEF1F6)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: wash, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: dashNavy),
                ),
                const SizedBox(height: 4),
                Text(body, style: const TextStyle(color: Color(0xFF5C677A), height: 1.4, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SupportFaq extends StatefulWidget {
  const SupportFaq({super.key, required this.question, required this.answer});

  final String question;
  final String answer;

  @override
  State<SupportFaq> createState() => _FaqState();
}

class _FaqState extends State<SupportFaq> {
  var open = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: () => setState(() => open = !open),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFEEF1F6)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.question,
                        style: const TextStyle(fontWeight: FontWeight.w800, color: dashNavy, fontSize: 14),
                      ),
                    ),
                    Icon(open ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, color: const Color(0xFF8B95A7)),
                  ],
                ),
                if (open) ...[const SizedBox(height: 8), Text(widget.answer, style: const TextStyle(color: Color(0xFF5C677A), height: 1.4, fontSize: 13))],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SupportContactCard extends StatelessWidget {
  const SupportContactCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: deskShadow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEEF1F6)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Contact',
            style: TextStyle(fontWeight: FontWeight.w800, color: dashNavy),
          ),
          SizedBox(height: 10),
          SupportContactRow(icon: Icons.mail_outline, label: 'Email', value: 'support@brogetai.com'),
          SizedBox(height: 8),
          SupportContactRow(icon: Icons.schedule, label: 'Hours', value: 'Mon to Sat, 10:00 to 18:00'),
        ],
      ),
    );
  }
}

class SupportContactRow extends StatelessWidget {
  const SupportContactRow({super.key, required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: dashBlue),
        const SizedBox(width: 10),
        Text(label, style: const TextStyle(color: Color(0xFF8B95A7), fontSize: 13)),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w700, color: dashNavy, fontSize: 13),
        ),
      ],
    );
  }
}

class SupportClause extends StatelessWidget {
  const SupportClause({super.key, required this.index, required this.title, required this.body});

  final String index;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: deskShadow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFEEF1F6)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              index,
              style: const TextStyle(color: dashBlue, fontWeight: FontWeight.w800, fontSize: 13),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w800, color: dashNavy),
                  ),
                  const SizedBox(height: 4),
                  Text(body, style: const TextStyle(color: Color(0xFF5C677A), height: 1.4, fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SupportAboutHero extends StatelessWidget {
  const SupportAboutHero({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1E4ED8), Color(0xFF2F6BFF)]),
      ),
      child: const Column(
        children: [
          SupportPlane(),
          SizedBox(height: 10),
          Text(
            'CIBIL Broget AI',
            style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
          ),
          Text(
            'CREDIT INSIGHTS',
            style: TextStyle(color: Color(0xFFD6E4FF), fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1),
          ),
          SizedBox(height: 8),
          Text(
            'Agent desk for customers and CIBIL checks.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFFD6E4FF), height: 1.35),
          ),
          // Text('Agent desk for customers, KYC, and CIBIL checks.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFD6E4FF), height: 1.35)),
          SizedBox(height: 10),
          SupportVersionPill(),
        ],
      ),
    );
  }
}

class SupportPlane extends StatelessWidget {
  const SupportPlane({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: const CibilBadge(size: 52),
    );
  }
}

class SupportVersionPill extends StatelessWidget {
  const SupportVersionPill({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(999)),
      child: const Text(
        'Version $appVersion',
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
      ),
    );
  }
}

class SupportFeature extends StatelessWidget {
  const SupportFeature({super.key, required this.icon, required this.wash, required this.color, required this.title, required this.body});

  final IconData icon;
  final Color wash;
  final Color color;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: deskShadow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFEEF1F6)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: wash, borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w800, color: dashNavy),
                  ),
                  const SizedBox(height: 2),
                  Text(body, style: const TextStyle(color: Color(0xFF5C677A), height: 1.35, fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
