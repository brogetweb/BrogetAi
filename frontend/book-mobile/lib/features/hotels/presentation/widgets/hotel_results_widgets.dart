import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/theme/motion.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';
import 'package:broget_book/features/hotels/data/models/hotel_models.dart';
import 'package:broget_book/features/hotels/presentation/pages/hotel_search_page.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class HotelCard extends StatelessWidget {
  const HotelCard({super.key, required this.hotel, required this.nights, required this.liked, required this.onLike, required this.onTap});
  final Hotel hotel;
  final int nights;
  final bool liked;
  final VoidCallback onLike;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final freeCancel = hotel.rooms.any((r) => r.freeCancellation);
    return Pressable(
      onTap: onTap,
      scale: 0.975,
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: bookShadowCard),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 180,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'hotel-${hotel.id}',
                    child: Image.asset(hotel.photos.first, fit: BoxFit.cover),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x33000000), Color(0x00000000), Color(0x66000000)],
                        stops: [0, 0.4, 1],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                      child: Row(
                        children: [
                          const Icon(Icons.star_rounded, size: 14, color: Color(0xFFF59E0B)),
                          const SizedBox(width: 3),
                          Text(
                            hotel.rating.toStringAsFixed(1),
                            style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 11.5, color: bookNavy),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: HeartButton(on: liked, onTap: onLike),
                  ),
                  Positioned(
                    left: 12,
                    bottom: 10,
                    child: Row(children: [for (var i = 0; i < hotel.stars; i++) const Icon(Icons.star_rounded, size: 14, color: Colors.white)]),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hotel.name,
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 16, color: bookNavy),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, size: 13, color: bookMuted),
                      const SizedBox(width: 3),
                      Text(
                        '${hotel.area}, ${hotel.city}',
                        style: GoogleFonts.poppins(fontSize: 11.5, color: bookMuted, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final a in hotel.amenities.take(3)) Pill(a, icon: amenityIcon(a), color: const Color(0xFF475569)),
                      if (freeCancel) const Pill('Free cancellation', color: Color(0xFF059669)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    inr(hotel.price),
                                    style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 19, color: bookNavy, height: 1.1),
                                  ),
                                  Text(' / night', style: GoogleFonts.poppins(fontSize: 11, color: bookMuted)),
                                ],
                              ),
                            ),
                            Text(
                              '${inr(hotel.price * nights)} for $nights night${nights > 1 ? 's' : ''} + taxes',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(fontSize: 10.5, color: bookMuted),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: hotelGradient),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'View rooms',
                          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
                        ),
                      ),
                    ],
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

class HotelSkeleton extends StatelessWidget {
  const HotelSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBox(height: 180, radius: 22),
            Padding(
              padding: EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 170, height: 16),
                  SizedBox(height: 8),
                  SkeletonBox(width: 120),
                  SizedBox(height: 12),
                  Row(children: [SkeletonBox(width: 90, height: 22), Spacer(), SkeletonBox(width: 90, height: 34, radius: 12)]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

IconData amenityIcon(String a) => switch (a) {
  'Pool' => Icons.pool_rounded,
  'Spa' => Icons.spa_rounded,
  'Free Wi-Fi' => Icons.wifi_rounded,
  'Restaurant' => Icons.restaurant_rounded,
  'Gym' => Icons.fitness_center_rounded,
  'Airport pickup' => Icons.airport_shuttle_rounded,
  'Parking' => Icons.local_parking_rounded,
  'Air conditioning' => Icons.ac_unit_rounded,
  'Room service' => Icons.room_service_rounded,
  _ => Icons.check_circle_outline_rounded,
};

/// Heart that pops when tapped.
class HeartButton extends StatelessWidget {
  const HeartButton({required this.on, required this.onTap, super.key});
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.85,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.95),
          shape: BoxShape.circle,
          boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 8, offset: Offset(0, 2))],
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (c, a) => ScaleTransition(
            scale: CurvedAnimation(parent: a, curve: Curves.elasticOut),
            child: c,
          ),
          child: Icon(on ? Icons.favorite_rounded : Icons.favorite_border_rounded, key: ValueKey(on), size: 18, color: on ? bookHotel : bookNavy),
        ),
      ),
    );
  }
}
