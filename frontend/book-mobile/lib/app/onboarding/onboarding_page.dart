import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:broget_book/app/onboarding/widgets/onboarding_widgets.dart';
import 'package:broget_book/app/shell/book_shell.dart';
import 'package:broget_book/core/config/app_info.dart';
import 'package:broget_book/core/navigation/app_nav.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/widgets/booking_ui.dart';
import 'package:broget_book/core/widgets/common_widgets.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';
import 'package:broget_book/features/auth/presentation/pages/login_page.dart';

/// Three short slides for first-time users. Shown once; Skip, Get started and Sign in all remember it.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _pages = PageController();
  var index = 0;

  static const slides = [
    OnboardingSlideData(
      image: 'assets/images/onboarding_santorini.jpg',
      icon: Icons.flight_rounded,
      color: bookBlueBright,
      chip: 'Live fares from airlines',
      title: 'Flights at live fares',
      body: 'Compare airlines and see the full price, taxes included, before you pay.',
    ),
    OnboardingSlideData(
      image: 'assets/images/banner_bus.jpg',
      icon: Icons.event_seat_rounded,
      color: bookBus,
      chip: 'Lower and upper decks',
      title: 'Pick your exact bus seat',
      body: 'Live seat maps, boarding points and timings for buses across India.',
    ),
    OnboardingSlideData(
      image: 'assets/images/banner_hotel.jpg',
      icon: Icons.confirmation_number_rounded,
      color: bookHotel,
      chip: 'E-tickets saved for you',
      title: 'All your trips in one place',
      body: 'Every booking stays in My Bookings with the e-ticket ready to download.',
    ),
  ];

  bool get _last => index == slides.length - 1;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _finish({bool signIn = false}) async {
    await FirstRun.markSeen();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => const BookShell(),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 380),
      ),
    );
    if (signIn) {
      // Open Sign in on top of Home once the shell is in place.
      WidgetsBinding.instance.addPostFrameCallback((_) => bookNavigatorKey.currentState?.push(MaterialPageRoute(builder: (_) => const LoginPage())));
    }
  }

  void _nextPage() {
    HapticFeedback.selectionClick();
    if (_last) {
      _finish();
    } else {
      _pages.nextPage(duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = slides[index].color;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.page, Space.sm, Space.sm, 0),
              child: Row(
                children: [
                  const BrandIcon(size: 28),
                  const SizedBox(width: 8),
                  const BrandMark(size: 15),
                  const Spacer(),
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: _last ? 0 : 1,
                    child: TextButton(
                      onPressed: _last ? null : () => _finish(),
                      child: Text(
                        'Skip',
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: bookMuted),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: slides.length,
                onPageChanged: (i) => setState(() => index = i),
                itemBuilder: (context, i) => OnboardingSlide(data: slides[i], controller: _pages, index: i),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.lg),
              child: Column(
                children: [
                  OnboardingDots(count: slides.length, index: index, color: color),
                  const SizedBox(height: Space.xl),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: GradientCta(
                      key: ValueKey(_last),
                      label: _last ? 'Get started' : 'Next',
                      icon: _last ? Icons.rocket_launch_rounded : Icons.arrow_forward_rounded,
                      colors: [color, Color.lerp(color, Colors.black, 0.2)!],
                      onTap: _nextPage,
                    ),
                  ),
                  const SizedBox(height: Space.md),
                  TextButton(
                    onPressed: () => _finish(signIn: true),
                    child: Text.rich(
                      TextSpan(
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w500, color: bookMuted, fontSize: 13),
                        children: [
                          const TextSpan(text: 'Already have an account? '),
                          TextSpan(
                            text: 'Sign in',
                            style: GoogleFonts.poppins(color: bookBlueBright, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
