import 'dart:async';

import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/theme/motion.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';
import 'package:broget_book/features/bus/data/models/bus_models.dart';
import 'package:broget_book/features/bus/data/repositories/bus_repository.dart';
import 'package:broget_book/features/bus/domain/bus_rules.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:broget_book/features/bus/presentation/pages/bus_search_page.dart';
import 'package:broget_book/core/utils/errors.dart';

class BusPerks extends StatelessWidget {
  const BusPerks({super.key});

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.event_seat_rounded, 'Choose\nyour seat', Color(0xFFF97316)),
      (Icons.place_rounded, 'Boarding\npoints', Color(0xFFE11D48)),
      (Icons.female_rounded, 'Women\nseats shown', Color(0xFFDB2777)),
      (Icons.picture_as_pdf_rounded, 'Instant\ne-ticket', Color(0xFF0066FF)),
    ];
    return Row(
      children: [
        for (final (icon, label, color) in items)
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: bookShadowSoft),
              child: Column(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(11)),
                    child: Icon(icon, size: 17, color: color),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(fontSize: 9.5, fontWeight: FontWeight.w600, color: bookNavy, height: 1.25),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class BusRouteCard extends StatelessWidget {
  const BusRouteCard({super.key, required this.route, required this.onTap});

  final BusRoute route;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final buses = route.buses;
    final cheapest = buses.isEmpty ? 0.0 : buses.map((b) => b.fromPrice).reduce((a, b) => a < b ? a : b);
    final photo = buses.isEmpty ? 'assets/images/buses/coach.jpg' : buses.first.photo;
    final operators = buses.map((b) => b.operatorName).toSet();
    return Pressable(
      onTap: onTap,
      scale: 0.97,
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: bookShadowCard),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            SizedBox(
              height: 112,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(photo, fit: BoxFit.cover),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x10000000), Color(0xD9140A05)]),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 12,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                niceIso(route.date),
                                style: GoogleFonts.poppins(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      route.from.name,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poppins(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 6),
                                    child: Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 16),
                                  ),
                                  Flexible(
                                    child: Text(
                                      route.to.name,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poppins(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Pill('${buses.length} buses', color: bookBus, solid: true),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      operators.take(2).join(', ') + (operators.length > 2 ? ' and more' : ''),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600, color: bookMuted),
                    ),
                  ),
                  Text('from ', style: GoogleFonts.poppins(fontSize: 11, color: bookMuted)),
                  Text(
                    inr(cheapest),
                    style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w800, color: busDeep),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_right_rounded, color: busDeep),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BusRouteSkeleton extends StatelessWidget {
  const BusRouteSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBox(height: 112, radius: 20),
            Padding(
              padding: EdgeInsets.all(14),
              child: Row(children: [SkeletonBox(width: 140), Spacer(), SkeletonBox(width: 60, height: 16)]),
            ),
          ],
        ),
      ),
    );
  }
}

class BusCitySheet extends StatefulWidget {
  const BusCitySheet({super.key, required this.title, this.selected});
  final String title;
  final BusCity? selected;

  @override
  State<BusCitySheet> createState() => BusCitySheetState();
}

class BusCitySheetState extends State<BusCitySheet> {
  final _text = TextEditingController();
  Timer? _debounce;
  List<BusCity>? cities;
  String? error;
  var _seq = 0;

  @override
  void initState() {
    super.initState();
    _load('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    super.dispose();
  }

  Future<void> _load(String q) async {
    final mine = ++_seq;
    try {
      final list = await BusRepository.instance.cities(q);
      if (mounted && mine == _seq) {
        setState(() {
          cities = list;
          error = null;
        });
      }
    } catch (e) {
      if (mounted && mine == _seq) setState(() => error = friendlyError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height * 0.86;
    final list = cities;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        height: height,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4.5,
              decoration: BoxDecoration(color: bookLine, borderRadius: BorderRadius.circular(99)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 18, color: bookNavy),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: bookMuted),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: TextField(
                controller: _text,
                autofocus: true,
                textInputAction: TextInputAction.search,
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14.5, color: bookNavy),
                decoration: InputDecoration(
                  hintText: 'Search city, for example Pune',
                  hintStyle: GoogleFonts.poppins(color: const Color(0xFF94A3B8), fontWeight: FontWeight.w500, fontSize: 14),
                  prefixIcon: const Icon(Icons.search_rounded, color: bookBus),
                  filled: true,
                  fillColor: bookField,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: bookLine),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: bookLine),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: bookBus, width: 1.6),
                  ),
                ),
                onChanged: (v) {
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 250), () => _load(v));
                },
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _text.text.trim().isEmpty ? 'POPULAR CITIES' : 'MATCHING CITIES',
                  style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w700, color: bookMuted, letterSpacing: 0.8),
                ),
              ),
            ),
            Expanded(
              child: error != null && list == null
                  ? EmptyState(
                      icon: Icons.wifi_off_rounded,
                      title: 'Could not load cities',
                      message: error!,
                      color: bookBus,
                      action: 'Retry',
                      onAction: () => _load(_text.text),
                    )
                  : list == null
                  ? const Center(child: CircularProgressIndicator(color: bookBus))
                  : list.isEmpty
                  ? const EmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'No city found',
                      message: 'Check the spelling or try a nearby big city.',
                      color: bookBus,
                    )
                  : ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(10, 0, 10, 20),
                      itemCount: list.length,
                      itemBuilder: (context, i) {
                        final city = list[i];
                        final on = city == widget.selected;
                        return FadeSlideIn(
                          key: ValueKey('${_text.text}-${city.id}'),
                          delay: FadeSlideIn.stagger(i, stepMs: 25),
                          offset: 10,
                          child: ListTile(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            tileColor: on ? bookBus.withValues(alpha: 0.07) : null,
                            leading: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(color: bookBus.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                              child: const Icon(Icons.location_city_rounded, size: 18, color: bookBus),
                            ),
                            title: Text(
                              city.name,
                              style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 14, color: bookNavy),
                            ),
                            trailing: on
                                ? const Icon(Icons.check_circle_rounded, color: bookBus)
                                : const Icon(Icons.north_west_rounded, size: 16, color: Color(0xFFCBD5E1)),
                            onTap: () => Navigator.pop(context, city),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Full-height sheet with a search box. Results come from the server as you type.
Future<BusCity?> showBusCityPicker(BuildContext context, {required String title, BusCity? selected}) {
  return showModalBottomSheet<BusCity>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => BusCitySheet(title: title, selected: selected),
  );
}
