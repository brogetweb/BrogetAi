import 'package:broget_book/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class FlightLeg extends StatelessWidget {
  const FlightLeg({super.key, required this.time, required this.code, this.end = false});

  final String time;
  final String code;
  final bool end;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          time,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 22, color: bookNavy, height: 1.15),
        ),
        Text(
          code,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 12.5, color: bookMuted),
        ),
      ],
    );
  }
}

class FlightMeta extends StatelessWidget {
  const FlightMeta(this.icon, this.label, this.value, {super.key, this.valueColor = bookNavy});

  final IconData icon;
  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(color: bookField, borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, size: 17, color: bookBlueBright),
        ),
        const SizedBox(width: 12),
        Text(
          label,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 12.5, color: bookMuted),
        ),
        const Spacer(),
        Text(
          value,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 12.5, color: valueColor),
        ),
      ],
    );
  }
}
