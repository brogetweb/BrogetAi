import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:broget_book/features/bus/data/repositories/bus_repository.dart';
import 'package:broget_book/features/bus/domain/bus_rules.dart';
import 'package:broget_book/features/bus/data/models/bus_models.dart';
import 'package:broget_book/features/bus/presentation/pages/bus_checkout_page.dart';
import 'package:broget_book/core/theme/motion.dart';
import 'package:broget_book/core/theme/app_colors.dart';
import 'package:broget_book/core/theme/app_motion.dart';
import 'package:broget_book/core/theme/app_radius.dart';
import 'package:broget_book/core/theme/app_spacing.dart';
import 'package:broget_book/core/theme/app_typography.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';
import 'package:broget_book/core/widgets/booking_ui.dart';
import 'package:broget_book/core/widgets/common_widgets.dart';
import 'package:broget_book/features/bus/presentation/widgets/bus_seats_widgets.dart';
import 'package:broget_book/core/utils/errors.dart';

/// Seat picker. Loads the operator's seat layout and draws it front-up, deck by deck.
class BusSeatsPage extends StatefulWidget {
  const BusSeatsPage({required this.searchId, required this.bus, required this.from, required this.to, required this.date, this.preloaded, super.key});

  final String searchId;
  final BusTrip bus;
  final BusCity from;
  final BusCity to;
  final DateTime date;

  /// Seat map already in hand (used by tests); skips the network call.
  final BusSeatMap? preloaded;

  @override
  State<BusSeatsPage> createState() => _BusSeatsPageState();
}

class _BusSeatsPageState extends State<BusSeatsPage> {
  BusSeatMap? map;
  String? error;
  var deck = 'lower';
  final selected = <String>[];
  final _cancel = CancelToken();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _cancel.cancel('seat page closed');
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => error = null);
    try {
      final m = widget.preloaded ?? await BusRepository.instance.seatMap(searchId: widget.searchId, busId: widget.bus.id, cancel: _cancel);
      if (!mounted) return;
      setState(() {
        map = m;
        final decks = m.seats.map((s) => s.deck).toSet();
        deck = decks.contains('lower') ? 'lower' : 'upper';
      });
    } catch (e) {
      if (mounted) setState(() => error = friendlyError(e));
    }
  }

  void _toggle(BusSeat seat) {
    if (!seat.available) return;
    setState(() {
      if (selected.contains(seat.number)) {
        selected.remove(seat.number);
      } else if (selected.length >= maxBusSeats) {
        showBookToast(context, 'You can book up to $maxBusSeats seats at a time.', kind: BookToastKind.info);
      } else {
        HapticFeedback.lightImpact();
        selected.add(seat.number);
      }
    });
  }

  List<BusSeat> get _chosen => (map?.seats ?? const <BusSeat>[]).where((s) => selected.contains(s.number)).toList();

  @override
  Widget build(BuildContext context) {
    final m = map;
    final bus = m?.bus ?? widget.bus;
    final price = priceBusSeats(_chosen.map((s) => s.price));
    final decks = m == null ? const <String>[] : ['lower', 'upper'].where((d) => m.seats.any((s) => s.deck == d)).toList();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        flexibleSpace: const BookAppBarBackground(colors: busHeaderGradient),
        titleSpacing: 0,
        bottom: const BookingSteps(steps: ['Seats', 'Details', 'Ticket'], current: 0, color: AppColors.bus),
        centerTitle: false,
        title: Row(
          children: [
            Hero(
              tag: 'bus-photo-${widget.bus.id}-${widget.bus.depart}',
              child: ClipRRect(
                borderRadius: AppRadius.chipAll,
                child: Image.asset(widget.bus.photo, width: 40, height: 40, cacheWidth: 120, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    bus.operatorName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.label.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '${bus.depart} · ${shortDate(widget.date)} · ${bus.type}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.figures(AppText.caption).copyWith(color: Colors.white.withValues(alpha: 0.85)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: AnimatedSwitcher(
        duration: AppMotion.of(context, AppMotion.page),
        child: error != null
            ? Center(
                key: const ValueKey('e'),
                child: EmptyState(
                  icon: Icons.event_seat_outlined,
                  title: 'Seats could not be loaded',
                  message: error!,
                  color: AppColors.bus,
                  action: 'Try again',
                  onAction: _load,
                ),
              )
            : m == null
            ? const BusSeatSkeleton(key: ValueKey('l'))
            : ListView(
                key: const ValueKey('map'),
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(AppSpace.screen, AppSpace.lg, AppSpace.screen, AppSpace.bottomClearance(context, barHeight: BusSeatBar.height)),
                children: [
                  if (m.isTest) ...[const BookNotice('Test mode. No money is taken.', kind: NoticeKind.test), const SizedBox(height: AppSpace.md)],
                  if (decks.length > 1) ...[
                    BusDeckSwitch(
                      value: deck,
                      onChanged: (d) => setState(() => deck = d),
                      counts: {for (final d in decks) d: m.seats.where((s) => s.deck == d && s.available).length},
                    ),
                    const SizedBox(height: AppSpace.md),
                  ],
                  const BusLegend(),
                  const SizedBox(height: AppSpace.lg),
                  AnimatedSwitcher(
                    duration: AppMotion.of(context, AppMotion.page),
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(
                        position: Tween(begin: const Offset(0.06, 0), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: AppMotion.pageCurve)),
                        child: child,
                      ),
                    ),
                    child: AppEntrance(
                      key: ValueKey(deck),
                      index: 1,
                      child: BusDeckView(
                        seats: m.seats.where((s) => s.deck == deck).toList(),
                        alongIsColumn: m.seats.map((s) => s.column).fold(0, math.max) >= m.seats.map((s) => s.row).fold(0, math.max),
                        front: deck == 'lower',
                        selected: selected,
                        onToggle: _toggle,
                      ),
                    ),
                  ),
                  if (bus.policy.isNotEmpty) ...[const SizedBox(height: AppSpace.section), BusPolicy(text: bus.policy)],
                ],
              ),
      ),
      bottomSheet: BusSeatBar(
        visible: selected.isNotEmpty,
        seats: selected,
        total: price.total,
        onContinue: () {
          final mm = map;
          if (mm == null) return;
          Navigator.of(context)
              .push(bookRoute(BusCheckoutPage(searchId: widget.searchId, map: mm, seats: _chosen, from: widget.from, to: widget.to, date: widget.date)));
        },
      ),
    );
  }
}
