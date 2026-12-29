import 'dart:async';

import 'package:broget_book/app/shell/book_shell.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/theme/motion.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class HomeOfferChip extends StatelessWidget {
  const HomeOfferChip({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: bookLine),
      ),
      child: Row(
        children: [
          Icon(Icons.local_fire_department_rounded, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 10, color: bookNavy),
          ),
        ],
      ),
    );
  }
}

class HomeTrustItem extends StatelessWidget {
  const HomeTrustItem({super.key, required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 16, color: bookBlueBright),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 9.5, color: bookMuted),
        ),
      ],
    );
  }
}

class HomeCircleBtn extends StatelessWidget {
  const HomeCircleBtn({super.key, required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            border: Border.all(color: bookLine),
          ),
          child: Icon(icon, size: 18, color: bookBlue),
        ),
      ),
    );
  }
}

/// Three big tiles at the top, like the service grid on leading Indian travel apps.
class HomeServiceRow extends StatelessWidget {
  const HomeServiceRow({super.key});

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.flight_takeoff_rounded, 'Flights', 'Live fares', [Color(0xFF0066FF), Color(0xFF0B3D91)], 0),
      (Icons.directions_bus_rounded, 'Buses', 'Pick seats', [Color(0xFFF97316), Color(0xFFE11D48)], 1),
      (Icons.hotel_rounded, 'Hotels', 'Preview', [Color(0xFFE11D48), Color(0xFF9333EA)], 2),
    ];
    return Row(
      children: [
        for (final (icon, title, note, colors, tab) in items)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: tab == 2 ? 0 : 8),
              child: Pressable(
                onTap: () {
                  if (tab == 1) BookShell.openBuses();
                  if (tab == 2) BookShell.openHotels();
                },
                child: Container(
                  height: 92,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: colors.first.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 6))],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      Positioned(right: -18, bottom: -18, child: Icon(icon, size: 74, color: Colors.white.withValues(alpha: 0.14))),
                      Padding(
                        padding: const EdgeInsets.all(11),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(10)),
                              child: Icon(icon, color: Colors.white, size: 18),
                            ),
                            const Spacer(),
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14, height: 1.1),
                            ),
                            Text(
                              note,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.8), fontWeight: FontWeight.w600, fontSize: 9.5),
                            ),
                          ],
                        ),
                      ),
                      if (tab == 0)
                        Positioned(
                          top: 9,
                          right: 9,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99)),
                            child: Text(
                              'HERE',
                              style: GoogleFonts.poppins(color: const Color(0xFF0B3D91), fontWeight: FontWeight.w800, fontSize: 8),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Auto-sliding promo banners with a slight parallax on the photo.
class HomePromoCarousel extends StatefulWidget {
  const HomePromoCarousel({super.key, required this.height, required this.radius});
  final double height;
  final double radius;

  @override
  State<HomePromoCarousel> createState() => HomePromoCarouselState();
}

class HomePromoCarouselState extends State<HomePromoCarousel> {
  final _pages = PageController(viewportFraction: 0.92);
  var index = 0;
  Timer? _timer;

  static const slides = [
    ('assets/images/banner_plane.jpg', 'LIVE FARES', 'Fly more, explore more', 'Compare airlines across India', [Color(0xF5003EB3), Color(0x550052CC)], 0),
    ('assets/images/banner_bus.jpg', 'NEW', 'Bus tickets are here', 'Choose your seat and boarding point', [Color(0xF5C2410C), Color(0x55F97316)], 1),
    ('assets/images/banner_hotel.jpg', 'PREVIEW', 'Find your perfect stay', 'Resorts, city hotels and hill stays', [Color(0xF5BE123C), Color(0x559333EA)], 2),
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_pages.hasClients) return;
      final next = (index + 1) % slides.length;
      _pages.animateToPage(next, duration: const Duration(milliseconds: 650), curve: Curves.easeInOutCubic);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: widget.height,
          child: PageView.builder(
            controller: _pages,
            padEnds: false,
            itemCount: slides.length,
            onPageChanged: (i) => setState(() => index = i),
            itemBuilder: (context, i) {
              final (image, tag, title, sub, colors, tab) = slides[i];
              return AnimatedBuilder(
                animation: _pages,
                builder: (context, child) {
                  final page = _pages.hasClients && _pages.position.haveDimensions ? (_pages.page ?? 0) : 0.0;
                  final delta = (page - i).clamp(-1.0, 1.0);
                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Transform.scale(
                      scale: 1 - delta.abs() * 0.05,
                      child: Pressable(
                        scale: 0.98,
                        onTap: () {
                          if (tab == 1) BookShell.openBuses();
                          if (tab == 2) BookShell.openHotels();
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(widget.radius),
                            boxShadow: [BoxShadow(color: colors.first.withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 8))],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Transform.translate(
                                offset: Offset(delta * 40, 0),
                                child: Transform.scale(scale: 1.15, child: Image.asset(image, fit: BoxFit.cover)),
                              ),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: colors),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(99),
                                        border: Border.all(color: Colors.white30),
                                      ),
                                      child: Text(
                                        tag,
                                        style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 9, letterSpacing: 0.5),
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17, height: 1.1),
                                        ),
                                        Text(
                                          sub,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.poppins(color: Colors.white70, fontWeight: FontWeight.w500, fontSize: 10.5),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < slides.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == index ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(color: i == index ? bookBlueBright : const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(99)),
              ),
          ],
        ),
      ],
    );
  }
}

/// Route card in "Popular routes": airport codes with a plane between them.
class HomeRouteCard extends StatelessWidget {
  const HomeRouteCard({super.key, required this.from, required this.to, required this.index, required this.onTap});

  final String from;
  final String to;
  final int index;
  final VoidCallback onTap;

  static const _tints = [Color(0xFF0066FF), Color(0xFF0EA5E9), Color(0xFF7C3AED), Color(0xFF059669), Color(0xFFEA580C), Color(0xFFE11D48)];

  static String _code(String place) => RegExp(r'\(([^)]+)\)').firstMatch(place)?.group(1) ?? place;
  static String _city(String place) => place.split(' (').first;

  @override
  Widget build(BuildContext context) {
    final tint = _tints[index % _tints.length];
    return Pressable(
      onTap: onTap,
      child: Container(
        width: 150,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: bookLine),
          boxShadow: bookShadowSoft,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Text(
                  _code(from),
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 16, color: bookNavy),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Row(
                      children: [
                        Expanded(child: Container(height: 1.2, color: tint.withValues(alpha: 0.35))),
                        Icon(Icons.flight_rounded, size: 14, color: tint),
                        Expanded(child: Container(height: 1.2, color: tint.withValues(alpha: 0.35))),
                      ],
                    ),
                  ),
                ),
                Text(
                  _code(to),
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 16, color: bookNavy),
                ),
              ],
            ),
            Text(
              '${_city(from)} to ${_city(to)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 10.5, color: bookMuted),
            ),
            Row(
              children: [
                Text(
                  'See fares',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 11, color: tint),
                ),
                const SizedBox(width: 2),
                Icon(Icons.arrow_forward_rounded, size: 13, color: tint),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom card on Home: create a profile when signed out, or reach help when signed in.
class HomeHelpCard extends StatelessWidget {
  const HomeHelpCard({super.key, required this.signedIn, required this.onCreate, required this.onHelp});

  final bool signedIn;
  final VoidCallback onCreate;
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, String title, String body, String action, VoidCallback tap) = signedIn
        ? (Icons.support_agent_rounded, 'Need help with a trip?', 'Write to us and a real person replies.', 'Get help', onHelp)
        : (Icons.person_add_alt_1_rounded, 'Book faster next time', 'Create a free profile once. Every booking after that is quicker.', 'Create', onCreate);
    return Pressable(
      onTap: tap,
      scale: 0.98,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(colors: [Color(0xFFFFF4E8), Color(0xFFFFE8D6)]),
          border: Border.all(color: const Color(0xFFFFD8B5)),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: bookOrange, size: 21),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 13, color: bookNavy),
                  ),
                  Text(
                    body,
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 11, color: bookMuted, height: 1.35),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(color: bookOrange, borderRadius: BorderRadius.circular(99)),
              child: Text(
                action,
                style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 11.5, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
