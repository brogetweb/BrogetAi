import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:broget_book/features/hotels/presentation/viewmodels/hotel_results_view_model.dart';
import 'package:broget_book/features/hotels/presentation/widgets/hotel_results_widgets.dart';

import 'package:broget_book/features/hotels/data/repositories/hotel_repository.dart';
import 'package:broget_book/features/hotels/domain/hotel_rules.dart';
import 'package:broget_book/features/hotels/data/models/hotel_models.dart';
import 'package:broget_book/features/hotels/presentation/pages/hotel_search_page.dart';
import 'package:broget_book/core/theme/motion.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';
import 'package:broget_book/features/hotels/presentation/widgets/hotel_detail_widgets.dart';

/// One hotel: swipeable photo gallery, details, and the rooms to choose from.
class HotelDetailPage extends ConsumerStatefulWidget {
  const HotelDetailPage({required this.hotel, required this.search, super.key});
  final Hotel hotel;
  final StaySearch search;

  @override
  ConsumerState<HotelDetailPage> createState() => _HotelDetailPageState();
}

class _HotelDetailPageState extends ConsumerState<HotelDetailPage> {
  final _pages = PageController();
  var photo = 0;
  late HotelRoom room = widget.hotel.rooms.first;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _reserve() {
    final total = stayTotal(room, widget.search);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => HotelReserveSheet(hotel: widget.hotel, room: room, search: widget.search, total: total),
    );
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.hotel;
    final s = widget.search;
    final total = stayTotal(room, s);
    return Scaffold(
      backgroundColor: bookWash,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            pinned: true,
            stretch: true,
            expandedHeight: 300,
            backgroundColor: Colors.white,
            foregroundColor: bookNavy,
            automaticallyImplyLeading: false,
            title: null,
            flexibleSpace: LayoutBuilder(
              builder: (context, c) {
                final top = MediaQuery.paddingOf(context).top;
                final collapsed = c.maxHeight <= kToolbarHeight + top + 10;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    FlexibleSpaceBar(
                      stretchModes: const [StretchMode.zoomBackground],
                      background: Stack(
                        fit: StackFit.expand,
                        children: [
                          PageView.builder(
                            controller: _pages,
                            itemCount: h.photos.length,
                            onPageChanged: (i) => setState(() => photo = i),
                            itemBuilder: (context, i) {
                              final img = Image.asset(h.photos[i], fit: BoxFit.cover);
                              return i == 0 ? Hero(tag: 'hotel-${h.id}', child: img) : img;
                            },
                          ),
                          const IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Color(0x55000000), Color(0x00000000), Color(0x55000000)],
                                  stops: [0, 0.4, 1],
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 14,
                            left: 0,
                            right: 0,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (var i = 0; i < h.photos.length; i++)
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 260),
                                    curve: bookEase,
                                    margin: const EdgeInsets.symmetric(horizontal: 3),
                                    width: i == photo ? 20 : 7,
                                    height: 7,
                                    decoration: BoxDecoration(color: i == photo ? Colors.white : Colors.white54, borderRadius: BorderRadius.circular(99)),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      top: top + 8,
                      left: 12,
                      right: 12,
                      child: Row(
                        children: [
                          RoundIconButton(icon: Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: AnimatedOpacity(
                              opacity: collapsed ? 1 : 0,
                              duration: const Duration(milliseconds: 200),
                              child: Text(
                                h.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 15, color: bookNavy),
                              ),
                            ),
                          ),
                          HeartButton(
                            on: ref.watch(likedHotelsProvider).contains(widget.hotel.id),
                            onTap: () => ref.read(likedHotelsProvider.notifier).toggle(widget.hotel.id),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FadeSlideIn(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [for (var i = 0; i < h.stars; i++) const Icon(Icons.star_rounded, size: 15, color: Color(0xFFF59E0B))]),
                              Text(
                                h.name,
                                style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 21, color: bookNavy, height: 1.2),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  const Icon(Icons.location_on_rounded, size: 14, color: bookHotel),
                                  const SizedBox(width: 3),
                                  Text(
                                    '${h.area}, ${h.city}',
                                    style: GoogleFonts.poppins(fontSize: 12, color: bookMuted, fontWeight: FontWeight.w500),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Color(0xFF059669), Color(0xFF10B981)]),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            children: [
                              Text(
                                h.rating.toStringAsFixed(1),
                                style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16, height: 1.1),
                              ),
                              Text(
                                h.rating >= 4.5 ? 'Excellent' : 'Very good',
                                style: GoogleFonts.poppins(color: Colors.white70, fontWeight: FontWeight.w600, fontSize: 9),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (hotelsAreSamples)
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 60),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        decoration: BoxDecoration(color: const Color(0xFFFFF1F2), borderRadius: BorderRadius.circular(12)),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline_rounded, size: 16, color: hotelDeep),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Preview hotel. Names and prices are samples until live booking opens.',
                                style: GoogleFonts.poppins(fontSize: 11, color: hotelDeep, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 100),
                    child: HotelStayStrip(search: s),
                  ),
                  const SizedBox(height: 18),
                  const SectionTitle('About'),
                  const SizedBox(height: 6),
                  Text(h.about, style: GoogleFonts.poppins(fontSize: 12.5, color: bookMuted, height: 1.5)),
                  const SizedBox(height: 18),
                  const SectionTitle('Amenities'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (var i = 0; i < h.amenities.length; i++)
                        FadeSlideIn(
                          delay: FadeSlideIn.stagger(i, stepMs: 40),
                          child: Container(
                            width: (MediaQuery.sizeOf(context).width - 32 - 20) / 3,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: bookShadowSoft),
                            child: Column(
                              children: [
                                Icon(amenityIcon(h.amenities[i]), color: bookHotel, size: 22),
                                const SizedBox(height: 5),
                                Text(
                                  h.amenities[i],
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w600, color: bookNavy),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const SectionTitle('Choose your room'),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 130),
            sliver: SliverList.builder(
              itemCount: h.rooms.length,
              itemBuilder: (context, i) {
                final r = h.rooms[i];
                return FadeSlideIn(
                  delay: FadeSlideIn.stagger(i + 2),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: HotelRoomCard(room: r, on: r.id == room.id, onTap: () => setState(() => room = r)),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [BoxShadow(color: Color(0x1A0F172A), blurRadius: 20, offset: Offset(0, -6))],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${room.name} · ${total.nights} night${total.nights > 1 ? 's' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(fontSize: 11, color: bookMuted, fontWeight: FontWeight.w600),
                  ),
                  AnimatedCount(
                    value: total.total,
                    format: (v) => inr(v),
                    style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w800, color: bookNavy, height: 1.15),
                  ),
                  Text('incl. ${total.rate}% GST', style: GoogleFonts.poppins(fontSize: 9.5, color: bookMuted)),
                ],
              ),
            ),
            SizedBox(
              width: 160,
              child: GradientCta(label: 'Reserve', colors: hotelGradient, onTap: _reserve, height: 50),
            ),
          ],
        ),
      ),
    );
  }
}
