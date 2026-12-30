import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:broget_book/app/onboarding/onboarding_page.dart';
import 'package:broget_book/app/shell/book_shell.dart';
import 'package:broget_book/app/splash/widgets/splash_widgets.dart';
import 'package:broget_book/core/config/app_info.dart';
import 'package:broget_book/core/widgets/common_widgets.dart';

/// First screen: brand, the three services and a short progress line. Returning travellers
/// go straight to Home; first-time users see the intro slides.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with TickerProviderStateMixin {
  static const _hold = Duration(milliseconds: 2000);

  late final AnimationController _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..forward();
  late final AnimationController _glow = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat(reverse: true);
  late final AnimationController _progress = AnimationController(vsync: this, duration: _hold)..forward();
  late final Future<bool> _seen = FirstRun.seen();

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(_hold, _next);
  }

  Future<void> _next() async {
    final seen = await _seen;
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => seen ? const BookShell() : const OnboardingPage(),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 450),
      ),
    );
  }

  @override
  void dispose() {
    _intro.dispose();
    _glow.dispose();
    _progress.dispose();
    super.dispose();
  }

  Animation<double> _step(double from, double to) => CurvedAnimation(
    parent: _intro,
    curve: Interval(from, to, curve: Curves.easeOutCubic),
  );

  @override
  Widget build(BuildContext context) {
    final logo = _step(0, 0.55);
    final brand = _step(0.2, 0.7);
    final services = _step(0.45, 1);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: const Color(0xFF071530),
        body: Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF071530), Color(0xFF0B2A6B), Color(0xFF0052CC)],
                  stops: [0, 0.55, 1],
                ),
              ),
            ),
            Opacity(opacity: 0.18, child: Image.asset('assets/images/splash_bg.jpg', fit: BoxFit.cover)),
            const Positioned(top: -90, right: -70, child: SplashGlow(size: 260, color: Color(0x332F7BFF))),
            const Positioned(bottom: -60, left: -80, child: SplashGlow(size: 240, color: Color(0x26FF7A00))),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: Column(
                  children: [
                    const Spacer(flex: 5),
                    FadeTransition(
                      opacity: logo,
                      child: ScaleTransition(
                        scale: Tween(begin: 0.7, end: 1.0).animate(logo),
                        child: SplashLogo(glow: _glow),
                      ),
                    ),
                    const SizedBox(height: 28),
                    FadeTransition(
                      opacity: brand,
                      child: SlideTransition(
                        position: Tween(begin: const Offset(0, 0.25), end: Offset.zero).animate(brand),
                        child: Column(
                          children: [
                            const BrandMark(light: true, size: 36, hero: true),
                            const SizedBox(height: 16),
                            Text(
                              'Book smart. Travel easy.',
                              style: GoogleFonts.poppins(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontWeight: FontWeight.w500,
                                fontSize: 14,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(flex: 4),
                    FadeTransition(
                      opacity: services,
                      child: SlideTransition(
                        position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(services),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SplashService(icon: Icons.flight_rounded, label: 'Flights', color: Color(0xFF5B9BFF)),
                            SizedBox(width: 16),
                            SplashService(icon: Icons.directions_bus_rounded, label: 'Buses', color: Color(0xFFFF9A4D)),
                            SizedBox(width: 16),
                            SplashService(icon: Icons.hotel_rounded, label: 'Hotels', color: Color(0xFFFF6B8A)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    SplashProgress(progress: _progress),
                    const SizedBox(height: 12),
                    Text(
                      'Version $appVersion',
                      style: GoogleFonts.poppins(color: Colors.white38, fontWeight: FontWeight.w500, fontSize: 10.5),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
