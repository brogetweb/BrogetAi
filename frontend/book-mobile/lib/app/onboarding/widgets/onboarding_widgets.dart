import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/widgets/booking_ui.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class OnboardingSlideData {
  const OnboardingSlideData({required this.image, required this.icon, required this.color, required this.chip, required this.title, required this.body});

  final String image;
  final IconData icon;
  final Color color;
  final String chip;
  final String title;
  final String body;
}

/// Photo card with a floating label, then the title and one line of help. The photo drifts
/// slightly as the page is swiped.
class OnboardingSlide extends StatelessWidget {
  const OnboardingSlide({super.key, required this.data, required this.controller, required this.index});

  final OnboardingSlideData data;
  final PageController controller;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.xl),
      child: Column(
        children: [
          const SizedBox(height: Space.lg),
          Expanded(
            child: AnimatedBuilder(
              animation: controller,
              builder: (context, child) {
                final page = controller.hasClients && controller.position.haveDimensions ? (controller.page ?? 0) : 0.0;
                final delta = (page - index).clamp(-1.0, 1.0);
                return Transform.scale(scale: 1 - delta.abs() * 0.06, child: child);
              },
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [BoxShadow(color: data.color.withValues(alpha: 0.25), blurRadius: 30, offset: const Offset(0, 16))],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(color: data.color.withValues(alpha: 0.15)),
                      Image.asset(data.image, fit: BoxFit.cover),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, data.color.withValues(alpha: 0.75)],
                            stops: const [0.45, 1],
                          ),
                        ),
                      ),
                      Positioned(
                        left: Space.lg,
                        bottom: Space.lg,
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(99),
                            boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 16, offset: Offset(0, 6))],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(color: data.color, shape: BoxShape.circle),
                                child: Icon(data.icon, color: Colors.white, size: 16),
                              ),
                              const SizedBox(width: Space.sm),
                              Text(
                                data.chip,
                                style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 12, color: bookNavy),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: Space.xl),
          Text(
            data.title,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.w800, color: bookNavy, height: 1.2, letterSpacing: -0.4),
          ),
          const SizedBox(height: Space.sm),
          Text(
            data.body,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w500, color: bookMuted, height: 1.5),
          ),
          const SizedBox(height: Space.xl),
        ],
      ),
    );
  }
}

/// Page dots; the active one stretches into a pill in the slide colour.
class OnboardingDots extends StatelessWidget {
  const OnboardingDots({super.key, required this.count, required this.index, required this.color});

  final int count;
  final int index;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == index ? 26 : 8,
            height: 8,
            decoration: BoxDecoration(color: i == index ? color : bookLine, borderRadius: BorderRadius.circular(99)),
          ),
      ],
    );
  }
}
