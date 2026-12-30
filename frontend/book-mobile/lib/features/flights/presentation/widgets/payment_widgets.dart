import 'package:broget_book/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class FlightPayTile extends StatelessWidget {
  const FlightPayTile({super.key, required this.selected, required this.icon, required this.title, required this.subtitle, required this.onTap, this.badge});

  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? bookSoftBlue : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? const Color(0xFF93C5FD) : bookLine, width: selected ? 1.5 : 1),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: selected ? Colors.white : bookField,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: bookLine),
                ),
                child: Icon(icon, color: bookBlueBright, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 13.5, color: bookNavy),
                          ),
                        ),
                        if (badge != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(color: const Color(0xFFFFF4E8), borderRadius: BorderRadius.circular(99)),
                            child: Text(
                              badge!,
                              style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 9, color: bookOrange),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      subtitle,
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 11, color: bookMuted),
                    ),
                  ],
                ),
              ),
              Icon(
                selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                color: selected ? bookBlueBright : const Color(0xFFB0B8C6),
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
