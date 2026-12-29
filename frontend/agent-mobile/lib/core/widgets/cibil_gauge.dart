import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:beroget_agent/core/theme/colors.dart';

class CibilBadge extends StatelessWidget {
  const CibilBadge({this.size = 40, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.24),
      child: Image.asset('assets/brand/mark.png', width: size, height: size, fit: BoxFit.cover, filterQuality: FilterQuality.high, gaplessPlayback: true),
    );
  }
}

class CibilGauge extends StatelessWidget {
  const CibilGauge({required this.width, super.key});

  final double width;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(size: Size(width, width * 0.62), painter: const CibilGaugePainter()),
    );
  }
}

class CibilGaugePainter extends CustomPainter {
  const CibilGaugePainter();

  static const colors = [Color(0xFFEF4444), Color(0xFFF97316), Color(0xFFEAB308), Color(0xFF22C55E), Color(0xFF15803D)];

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.16;
    final diameter = size.width - stroke;
    final rect = Rect.fromLTWH(stroke / 2, size.height - (diameter / 2) - 1, diameter, diameter);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;
    final sweep = math.pi / colors.length;
    const gap = 0.05;
    for (var i = 0; i < colors.length; i++) {
      paint.color = colors[i];
      canvas.drawArc(rect, math.pi - sweep * i, -(sweep - gap), false, paint);
    }
    final theta = math.pi * 0.28;
    final cx = size.width / 2;
    final cy = rect.center.dy;
    final len = diameter * 0.34;
    final needle = Paint()
      ..color = dashNavy
      ..strokeWidth = math.max(1.4, size.width * 0.055)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(cx, cy), Offset(cx + math.cos(theta) * len, cy - math.sin(theta) * len), needle);
    canvas.drawCircle(Offset(cx, cy), math.max(1.6, size.width * 0.07), Paint()..color = dashNavy);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class ScoreBand {
  const ScoreBand(this.label, this.color, this.wash, this.range);

  final String label;
  final Color color;
  final Color wash;
  final String range;
}

ScoreBand scoreBand(int score) {
  if (score >= 750) return const ScoreBand('Excellent', Color(0xFF16A34A), Color(0xFFE8F8EE), '750 to 900');
  if (score >= 700) return const ScoreBand('Good', Color(0xFF16A34A), Color(0xFFE8F8EE), '700 to 749');
  if (score >= 650) return const ScoreBand('Fair', Color(0xFFD97706), Color(0xFFFFF6D8), '650 to 699');
  return const ScoreBand('Poor', Color(0xFFDC2626), Color(0xFFFFF1F2), 'Under 650');
}
