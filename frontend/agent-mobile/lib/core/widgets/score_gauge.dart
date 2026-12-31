import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:beroget_agent/core/theme/app_colors.dart';
import 'package:beroget_agent/core/theme/app_motion.dart';
import 'package:beroget_agent/core/theme/app_spacing.dart';
import 'package:beroget_agent/core/theme/app_typography.dart';
import 'package:beroget_agent/core/widgets/cibil_gauge.dart' show ScoreBand, scoreBand;

const scoreMin = 300;
const scoreMax = 900;

/// Semicircle CIBIL gauge, 300 to 900. The arc and the number count up together once
/// (900 ms, easeOutCubic). A missing score and a score outside 300 to 900 get their own look
/// and are never drawn as 300 or 0.
class ScoreGauge extends StatelessWidget {
  const ScoreGauge({required this.score, this.width = 260, super.key});

  final int? score;
  final double width;

  static const duration = Duration(milliseconds: 900);

  @override
  Widget build(BuildContext context) {
    final value = score;
    final inRange = value != null && value >= scoreMin && value <= scoreMax;
    final band = inRange ? scoreBand(value) : null;
    final height = width * 0.62;
    final semantics = value == null
        ? 'No credit score available'
        : inRange
        ? 'Credit score $value out of $scoreMax, ${band!.label}'
        : 'Reported score $value is outside the $scoreMin to $scoreMax range';

    return Semantics(
      label: semantics,
      excludeSemantics: true,
      child: SizedBox(
        width: width,
        height: height,
        child: inRange
            ? TweenAnimationBuilder<double>(
                tween: Tween(begin: AppMotion.reduced(context) ? 1 : 0, end: 1),
                duration: AppMotion.of(context, duration),
                curve: Curves.easeOutCubic,
                builder: (context, t, _) {
                  final shown = (scoreMin + (value - scoreMin) * t).round();
                  return _Face(
                    progress: ((value - scoreMin) / (scoreMax - scoreMin)) * t,
                    color: band!.color,
                    center: Text('$shown', style: AppText.figures(AppText.display).copyWith(fontSize: width * 0.2, height: 1, letterSpacing: -1)),
                    caption: 'out of $scoreMax',
                  );
                },
              )
            : _Face(
                progress: null,
                color: AppColors.textSecondary,
                center: value == null
                    ? Icon(Icons.hourglass_empty_rounded, size: width * 0.14, color: AppColors.textSecondary)
                    : Text('$value', style: AppText.figures(AppText.title).copyWith(color: AppColors.textSecondary)),
                caption: value == null ? 'No score' : 'Outside 300 to 900',
              ),
      ),
    );
  }
}

class _Face extends StatelessWidget {
  const _Face({required this.progress, required this.color, required this.center, required this.caption});

  final double? progress;
  final Color color;
  final Widget center;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: ScoreGaugePainter(progress: progress, color: color),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: AppSpace.lg,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              center,
              const SizedBox(height: AppSpace.xs),
              Text(caption, style: AppText.caption),
            ],
          ),
        ),
        Positioned(left: 0, bottom: 0, child: Text('$scoreMin', style: AppText.figures(AppText.caption))),
        Positioned(right: 0, bottom: 0, child: Text('$scoreMax', style: AppText.figures(AppText.caption))),
      ],
    );
  }
}

/// Draws the grey track, five band ticks and (when [progress] is set) the coloured arc with a knob.
class ScoreGaugePainter extends CustomPainter {
  const ScoreGaugePainter({required this.progress, required this.color});

  /// 0 to 1 along the arc, or null for no arc.
  final double? progress;
  final Color color;

  static const _bandStops = [AppColors.scorePoor, AppColors.scoreFair, AppColors.scoreGood, AppColors.scoreExcellent];

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.075;
    final radius = math.min(size.width / 2 - stroke / 2, size.height - stroke / 2 - 20);
    final center = Offset(size.width / 2, stroke / 2 + radius);
    final rect = Rect.fromCircle(center: center, radius: radius);

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = AppColors.gaugeTrack;
    canvas.drawArc(rect, math.pi, math.pi, false, track);

    // Faint band colours under the track: Poor to 650, Fair to 700, Good to 750, Excellent to 900.
    const edges = [300, 650, 700, 750, 900];
    final hint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke * 0.22
      ..strokeCap = StrokeCap.butt;
    for (var i = 0; i < 4; i++) {
      final a = (edges[i] - 300) / 600;
      final b = (edges[i + 1] - 300) / 600;
      hint.color = _bandStops[i].withValues(alpha: 0.35);
      canvas.drawArc(Rect.fromCircle(center: center, radius: radius - stroke * 0.95), math.pi + math.pi * a + 0.02, math.pi * (b - a) - 0.04, false, hint);
    }

    final p = progress;
    if (p == null || p <= 0) return;
    final sweep = math.pi * p.clamp(0.0, 1.0);
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(startAngle: math.pi, endAngle: math.pi * 2, colors: [color.withValues(alpha: 0.55), color]).createShader(rect);
    canvas.drawArc(rect, math.pi, sweep, false, arc);

    final knob = Offset(center.dx + radius * math.cos(math.pi + sweep), center.dy + radius * math.sin(math.pi + sweep));
    canvas.drawCircle(knob, stroke * 0.62, Paint()..color = Colors.white);
    canvas.drawCircle(
      knob,
      stroke * 0.62,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke * 0.28
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant ScoreGaugePainter oldDelegate) => oldDelegate.progress != progress || oldDelegate.color != color;
}

/// Band name chip shown under the gauge.
class ScoreBandChip extends StatelessWidget {
  const ScoreBandChip({required this.band, super.key});

  final ScoreBand band;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: AppSpace.xs),
      decoration: BoxDecoration(color: band.wash, borderRadius: const BorderRadius.all(Radius.circular(999))),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(band.icon, size: 16, color: band.color),
          const SizedBox(width: AppSpace.xs),
          Text('${band.label} · ${band.range}', style: AppText.label.copyWith(color: band.color)),
        ],
      ),
    );
  }
}
