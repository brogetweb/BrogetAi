import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// App icon in a glass tile with a slow breathing glow behind it.
class SplashLogo extends StatelessWidget {
  const SplashLogo({super.key, required this.glow});
  final Animation<double> glow;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: glow,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(glow.value);
        return Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 150 + 16 * t,
              height: 150 + 16 * t,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.05 + 0.03 * t),
              ),
            ),
            Container(
              width: 118,
              height: 118,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.07)),
            ),
            child!,
          ],
        );
      },
      child: Container(
        width: 88,
        height: 88,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: LinearGradient(colors: [Colors.white.withValues(alpha: 0.6), Colors.white.withValues(alpha: 0.15)]),
          boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 30, offset: Offset(0, 14))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(23),
          child: Image.asset(
            'assets/images/app_icon.png',
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const ColoredBox(
              color: Color(0xFF0052CC),
              child: Icon(Icons.flight_takeoff_rounded, color: Colors.white, size: 36),
            ),
          ),
        ),
      ),
    );
  }
}

/// One service in the row under the brand.
class SplashService extends StatelessWidget {
  const SplashService({super.key, required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.9), fontWeight: FontWeight.w600, fontSize: 11.5),
        ),
      ],
    );
  }
}

/// Thin line that fills while the app gets ready.
class SplashProgress extends StatelessWidget {
  const SplashProgress({super.key, required this.progress});
  final Animation<double> progress;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 140,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: AnimatedBuilder(
          animation: progress,
          builder: (context, _) => LinearProgressIndicator(
            value: Curves.easeInOut.transform(progress.value),
            minHeight: 4,
            backgroundColor: Colors.white.withValues(alpha: 0.14),
            valueColor: const AlwaysStoppedAnimation(Color(0xFFFF8A3D)),
          ),
        ),
      ),
    );
  }
}

/// Soft coloured circle used for background depth.
class SplashGlow extends StatelessWidget {
  const SplashGlow({super.key, required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
    ),
  );
}
