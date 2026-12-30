import 'package:broget_book/core/config/app_info.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/theme/motion.dart';
import 'package:broget_book/core/widgets/booking_ui.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Blue card at the top of Help with the email button.
class SupportHero extends StatelessWidget {
  const SupportHero({super.key, required this.onEmail});
  final VoidCallback onEmail;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Space.page + 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0B1F3A), Color(0xFF0052CC), Color(0xFF1A7BFF)]),
        boxShadow: bookShadowBlue,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.support_agent_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(height: Space.lg),
          Text(
            'How can we help?',
            style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 21, height: 1.2),
          ),
          const SizedBox(height: Space.xs),
          Text(
            'Write to us about a booking, a payment or your account. A real person replies.',
            style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.82), fontWeight: FontWeight.w500, fontSize: 12.5, height: 1.45),
          ),
          const SizedBox(height: Space.lg),
          Pressable(
            onTap: onEmail,
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: Space.lg),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  const Icon(Icons.mail_rounded, color: bookBlueBright, size: 20),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: Text(
                      supportEmail,
                      style: GoogleFonts.poppins(color: bookNavy, fontWeight: FontWeight.w700, fontSize: 13.5),
                    ),
                  ),
                  const Icon(Icons.arrow_forward_rounded, color: bookBlueBright, size: 18),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Row that opens another screen.
class SupportLinkTile extends StatelessWidget {
  const SupportLinkTile({super.key, required this.icon, required this.color, required this.title, required this.subtitle, required this.onTap});

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.sm),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 13.5, color: bookNavy),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 11, color: bookMuted),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8)),
          ],
        ),
      ),
    );
  }
}

/// Question that opens to show its answer.
class SupportFaqTile extends StatefulWidget {
  const SupportFaqTile({super.key, required this.question, required this.answer});
  final String question;
  final String answer;

  @override
  State<SupportFaqTile> createState() => _SupportFaqTileState();
}

class _SupportFaqTileState extends State<SupportFaqTile> {
  var open = false;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => setState(() => open = !open),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.question,
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 13, color: bookNavy, height: 1.35),
                  ),
                ),
                const SizedBox(width: Space.sm),
                AnimatedRotation(
                  turns: open ? 0.125 : 0,
                  duration: const Duration(milliseconds: 220),
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(color: open ? bookBlueBright : bookSoftBlue, shape: BoxShape.circle),
                    child: Icon(Icons.add_rounded, size: 17, color: open ? Colors.white : bookBlueBright),
                  ),
                ),
              ],
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 260),
              curve: bookEase,
              alignment: Alignment.topLeft,
              child: open
                  ? Padding(
                      padding: const EdgeInsets.only(top: Space.sm, right: Space.xl),
                      child: Text(
                        widget.answer,
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 12.5, color: bookMuted, height: 1.5),
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }
}
