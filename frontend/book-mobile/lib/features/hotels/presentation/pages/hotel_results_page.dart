import 'package:flutter/material.dart';
import 'package:broget_book/core/widgets/booking_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:broget_book/core/state/provider_utils.dart';

import 'package:broget_book/features/hotels/data/models/hotel_models.dart';
import 'package:broget_book/features/hotels/presentation/pages/hotel_detail_page.dart';
import 'package:broget_book/features/hotels/presentation/pages/hotel_search_page.dart';
import 'package:broget_book/features/hotels/presentation/viewmodels/hotel_results_view_model.dart';
import 'package:broget_book/core/theme/motion.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';
import 'package:broget_book/features/hotels/presentation/widgets/hotel_results_widgets.dart';

class HotelResultsPage extends ConsumerWidget {
  const HotelResultsPage({required this.search, super.key});
  final StaySearch search;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hotels = ref.watch(visibleHotelsProvider(search));
    final f = ref.watch(hotelFiltersProvider(search));
    final filters = ref.read(hotelFiltersProvider(search).notifier);
    final liked = ref.watch(likedHotelsProvider);
    final s = search;
    return Scaffold(
      backgroundColor: bookWash,
      appBar: AppBar(
        flexibleSpace: const BookAppBarBackground(),
        centerTitle: false,
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hotels in ${s.city}',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 15.5, color: Colors.white),
            ),
            Text(
              '${shortDate(s.checkIn)} to ${shortDate(s.checkOut)} · ${s.guests}',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 10.5, color: Colors.white70),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(14, 6, 6, 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  PopupMenuButton<HotelSort>(
                    initialValue: f.sort,
                    onSelected: filters.setSort,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: HotelSort.recommended, child: Text('Recommended')),
                      PopupMenuItem(value: HotelSort.low, child: Text('Price: low to high')),
                      PopupMenuItem(value: HotelSort.high, child: Text('Price: high to low')),
                      PopupMenuItem(value: HotelSort.rating, child: Text('Guest rating')),
                    ],
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                      decoration: BoxDecoration(
                        color: hotelDeep.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: hotelDeep.withValues(alpha: 0.25)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.sort_rounded, size: 15, color: hotelDeep),
                          const SizedBox(width: 5),
                          Text(
                            'Sort',
                            style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w700, color: hotelDeep),
                          ),
                        ],
                      ),
                    ),
                  ),
                  ToggleChip(label: '5 star', icon: Icons.star_rounded, on: f.fiveStar, color: bookHotel, onTap: filters.toggleFiveStar),
                  ToggleChip(label: 'Pool', icon: Icons.pool_rounded, on: f.pool, color: bookHotel, onTap: filters.togglePool),
                  ToggleChip(label: 'Free cancellation', on: f.freeCancel, color: bookHotel, onTap: filters.toggleFreeCancel),
                ],
              ),
            ),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              child: switch (hotels) {
                _ when hotels.isFirstLoad => ListView(
                  key: const ValueKey('loading'),
                  padding: const EdgeInsets.all(14),
                  children: List.generate(3, (_) => const Padding(padding: EdgeInsets.only(bottom: 14), child: HotelSkeleton())),
                ),
                AsyncValue(:final error?) when !hotels.hasValue => Center(
                  key: const ValueKey('error'),
                  child: EmptyState.error(
                    error,
                    color: bookHotel,
                    title: 'Hotels could not be loaded',
                    onRetry: () => ref.invalidate(hotelResultsProvider(search)),
                  ),
                ),
                AsyncValue(:final value?) when value.isEmpty => Center(
                  key: const ValueKey('empty'),
                  child: f.any
                      ? EmptyState(
                          icon: Icons.filter_alt_off_rounded,
                          title: 'No stay matches these filters',
                          message: 'Turn off a filter to see more hotels in ${s.city}.',
                          color: bookHotel,
                          action: 'Clear filters',
                          onAction: filters.clear,
                        )
                      : EmptyState(
                          icon: Icons.hotel_outlined,
                          title: 'No hotels in ${s.city} yet',
                          message: 'We are adding more cities soon. Try another destination.',
                          color: bookHotel,
                          action: 'Change city',
                          onAction: () => Navigator.of(context).maybePop(),
                        ),
                ),
                AsyncValue(:final value) => ListView.builder(
                  key: ValueKey(f.key),
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                  itemCount: value?.length ?? 0,
                  itemBuilder: (context, i) {
                    final h = value![i];
                    return FadeSlideIn(
                      delay: FadeSlideIn.stagger(i, stepMs: 70),
                      offset: 24,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: HotelCard(
                          hotel: h,
                          nights: s.nights,
                          liked: liked.contains(h.id),
                          onLike: () => ref.read(likedHotelsProvider.notifier).toggle(h.id),
                          onTap: () => Navigator.of(context).push(bookRoute(HotelDetailPage(hotel: h, search: s))),
                        ),
                      ),
                    );
                  },
                ),
              },
            ),
          ),
        ],
      ),
    );
  }
}
