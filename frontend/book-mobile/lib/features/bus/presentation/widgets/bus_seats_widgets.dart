import 'dart:math' as math;

import 'package:broget_book/core/theme/app_colors.dart';
import 'package:broget_book/core/theme/app_motion.dart';
import 'package:broget_book/core/theme/app_radius.dart';
import 'package:broget_book/core/theme/app_spacing.dart';
import 'package:broget_book/core/theme/app_theme.dart' show inr;
import 'package:broget_book/core/theme/app_typography.dart';
import 'package:broget_book/core/theme/motion.dart' show AnimatedCount;
import 'package:broget_book/core/widgets/app_ui.dart';
import 'package:broget_book/features/bus/data/models/bus_models.dart';
import 'package:flutter/material.dart';

/// Lower and upper deck switch: a sliding orange pill behind two equal halves.
class BusDeckSwitch extends StatelessWidget {
  const BusDeckSwitch({super.key, required this.value, required this.onChanged, required this.counts});
  final String value;
  final ValueChanged<String> onChanged;
  final Map<String, int> counts;

  @override
  Widget build(BuildContext context) {
    final move = AppMotion.of(context, AppMotion.page);
    return LayoutBuilder(
      builder: (context, c) {
        final half = (c.maxWidth - AppSpace.sm) / 2;
        return MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: Container(
            height: 60,
            padding: const EdgeInsets.all(AppSpace.xs),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppRadius.cardAll,
              border: Border.all(color: AppColors.border),
            ),
            child: Stack(
              children: [
                AnimatedPositioned(
                  duration: move,
                  curve: AppMotion.pageCurve,
                  left: value == 'lower' ? 0 : half,
                  top: 0,
                  bottom: 0,
                  width: half,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.bus, AppColors.busDeep]),
                      borderRadius: AppRadius.buttonAll,
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (final d in ['lower', 'upper'])
                      Expanded(
                        child: Semantics(
                          selected: value == d,
                          button: true,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => onChanged(d),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                AnimatedDefaultTextStyle(
                                  duration: AppMotion.of(context, AppMotion.small),
                                  style: AppText.label.copyWith(color: value == d ? Colors.white : AppColors.text),
                                  child: Text(d == 'lower' ? 'Lower deck' : 'Upper deck'),
                                ),
                                AnimatedDefaultTextStyle(
                                  duration: AppMotion.of(context, AppMotion.small),
                                  style: AppText.figures(AppText.caption).copyWith(color: value == d ? Colors.white : AppColors.textSecondary),
                                  child: Text('${counts[d] ?? 0} free'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The four seat states, each with its own mark so they differ without relying on colour.
enum BusSeatLook { available, selected, ladies, booked }

class _SeatColors {
  const _SeatColors(this.fill, this.border, this.ink);
  final Color fill;
  final Color border;
  final Color ink;

  static _SeatColors of(BusSeatLook look) => switch (look) {
    BusSeatLook.available => const _SeatColors(AppColors.surface, Color(0xFFB9C3D3), AppColors.text),
    BusSeatLook.selected => const _SeatColors(AppColors.bus, AppColors.bus, Colors.white),
    BusSeatLook.ladies => const _SeatColors(AppColors.ladiesWash, AppColors.ladiesBorder, AppColors.ladies),
    BusSeatLook.booked => const _SeatColors(AppColors.disabled, AppColors.disabled, AppColors.disabledText),
  };
}

IconData? _markOf(BusSeatLook look) => switch (look) {
  BusSeatLook.available => null,
  BusSeatLook.selected => Icons.check_rounded,
  BusSeatLook.ladies => Icons.female_rounded,
  BusSeatLook.booked => Icons.close_rounded,
};

class BusLegend extends StatelessWidget {
  const BusLegend({super.key});

  @override
  Widget build(BuildContext context) {
    Widget item(String label, BusSeatLook look) {
      final c = _SeatColors.of(look);
      final mark = _markOf(look);
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: c.fill,
              borderRadius: const BorderRadius.all(Radius.circular(6)),
              border: Border.all(color: c.border, width: 1.5),
            ),
            child: mark == null ? null : Icon(mark, size: 12, color: c.ink),
          ),
          const SizedBox(width: AppSpace.sm),
          Text(label, style: AppText.caption),
        ],
      );
    }

    Widget pair(Widget a, Widget b) => Row(
      children: [
        Expanded(child: Center(child: a)),
        Expanded(child: Center(child: b)),
      ],
    );

    return Column(
      children: [
        pair(item('Available', BusSeatLook.available), item('Selected', BusSeatLook.selected)),
        const SizedBox(height: AppSpace.sm),
        pair(item('For women', BusSeatLook.ladies), item('Booked', BusSeatLook.booked)),
      ],
    );
  }
}

class BusPlacedSeat {
  BusPlacedSeat(this.seat, this.along, this.across, this.alongSpan, this.acrossSpan);
  final BusSeat seat;
  final int along;
  final int across;
  final int alongSpan;
  final int acrossSpan;
}

/// One deck. Positions come from the operator's grid; columns with no seat become the aisle.
class BusDeckView extends StatelessWidget {
  const BusDeckView({required this.seats, required this.alongIsColumn, required this.front, required this.selected, required this.onToggle, super.key});

  final List<BusSeat> seats;
  final bool alongIsColumn;
  final bool front;
  final List<String> selected;
  final ValueChanged<BusSeat> onToggle;

  /// Equal seat cells (48 px touch target) with 8 px gaps.
  static const cell = 48.0;
  static const aisle = 24.0;
  static const gap = AppSpace.sm;

  @override
  Widget build(BuildContext context) {
    if (seats.isEmpty) return const SizedBox.shrink();
    final placed = seats
        .map((s) => alongIsColumn ? BusPlacedSeat(s, s.column, s.row, s.length, s.width) : BusPlacedSeat(s, s.row, s.column, s.width, s.length))
        .toList();
    final taken = <String>{};
    var clash = false;
    for (final p in placed) {
      for (var a = 0; a < p.alongSpan; a++) {
        for (var c = 0; c < p.acrossSpan; c++) {
          if (!taken.add('${p.along + a}:${p.across + c}')) clash = true;
        }
      }
    }

    Widget body;
    if (clash) {
      // The operator sent overlapping positions, so show a simple grid instead of a wrong picture.
      body = Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final p in placed)
            SizedBox(
              width: cell,
              height: cell,
              child: BusSeatTile(seat: p.seat, on: selected.contains(p.seat.number), long: false, onTap: () => onToggle(p.seat)),
            ),
        ],
      );
    } else {
      final firstAlong = placed.map((p) => p.along).reduce(math.min);
      final lastAlong = placed.map((p) => p.along + p.alongSpan - 1).reduce(math.max);
      final firstAcross = placed.map((p) => p.across).reduce(math.min);
      final lastAcross = placed.map((p) => p.across + p.acrossSpan - 1).reduce(math.max);
      final used = <int>{
        for (final p in placed)
          for (var i = 0; i < p.acrossSpan; i++) p.across + i,
      };
      final laneX = <int, double>{};
      var x = 0.0;
      for (var lane = firstAcross; lane <= lastAcross; lane++) {
        laneX[lane] = x;
        x += (used.contains(lane) ? cell : aisle) + gap;
      }
      final width = x - gap;
      final height = (lastAlong - firstAlong + 1) * (cell + gap) - gap;
      body = SizedBox(
        width: width,
        height: height,
        child: Stack(
          children: [
            for (final p in placed)
              Positioned(
                left: laneX[p.across],
                top: (p.along - firstAlong) * (cell + gap),
                width: (laneX[p.across + p.acrossSpan - 1]! + cell) - laneX[p.across]!,
                height: p.alongSpan * cell + (p.alongSpan - 1) * gap,
                child: BusSeatTile(seat: p.seat, on: selected.contains(p.seat.number), long: p.alongSpan > 1, onTap: () => onToggle(p.seat)),
              ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.md, AppSpace.lg, AppSpace.xl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.sheet * 1.5), bottom: Radius.circular(AppRadius.card)),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 32,
            child: Row(
              children: [
                Text(front ? 'FRONT' : 'UPPER DECK', style: AppText.caption.copyWith(letterSpacing: 1.2, fontWeight: FontWeight.w600)),
                const Spacer(),
                if (front)
                  Semantics(
                    label: 'Driver',
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Icon(Icons.trip_origin_rounded, size: 18, color: AppColors.textSecondary),
                    ),
                  ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpace.md),
            child: Divider(color: AppColors.border, height: 1),
          ),
          FittedBox(fit: BoxFit.scaleDown, child: body),
        ],
      ),
    );
  }
}

class BusSeatTile extends StatelessWidget {
  const BusSeatTile({super.key, required this.seat, required this.on, required this.long, required this.onTap});
  final BusSeat seat;
  final bool on;
  final bool long;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final free = seat.available;
    final look = !free
        ? BusSeatLook.booked
        : on
        ? BusSeatLook.selected
        : seat.ladies
        ? BusSeatLook.ladies
        : BusSeatLook.available;
    final c = _SeatColors.of(look);
    final mark = _markOf(look);
    final state = switch (look) {
      BusSeatLook.booked => 'booked',
      BusSeatLook.selected => 'selected',
      BusSeatLook.ladies => 'for women, ${inr(seat.price)}',
      BusSeatLook.available => 'available, ${inr(seat.price)}',
    };
    // Seats are fixed 48 px cells, so very large system text is capped here (the seat is also read
    // out in full by the screen reader label below).
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: Semantics(
        label: 'Seat ${seat.number}, $state',
        button: free,
        selected: on,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: free ? onTap : null,
          child: AnimatedScale(
            scale: on ? 1.04 : 1,
            duration: AppMotion.of(context, AppMotion.small),
            curve: AppMotion.smallCurve,
            child: AnimatedContainer(
              duration: AppMotion.of(context, AppMotion.small),
              curve: AppMotion.smallCurve,
              decoration: BoxDecoration(
                color: c.fill,
                borderRadius: AppRadius.chipAll,
                border: Border.all(color: c.border, width: 1.5),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        seat.number,
                        style: AppText.figures(AppText.caption).copyWith(color: c.ink, fontWeight: FontWeight.w700, height: 1.1),
                      ),
                      if (free) Text('₹${seat.price.round()}', style: AppText.figures(AppText.caption).copyWith(color: c.ink, fontSize: 10, height: 1.2)),
                    ],
                  ),
                  if (mark != null) Positioned(top: 3, right: 3, child: Icon(mark, size: 12, color: c.ink)),
                  Positioned(
                    bottom: 4,
                    child: Container(
                      width: long ? 24 : 20,
                      height: 3,
                      decoration: BoxDecoration(
                        color: c.ink.withValues(alpha: look == BusSeatLook.selected ? 0.6 : 0.25),
                        borderRadius: AppRadius.pill,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class BusPolicy extends StatelessWidget {
  const BusPolicy({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final rows = text.split(';').map((r) => r.trim()).where((r) => r.isNotEmpty).toList();
    return AppCard(
      padding: EdgeInsets.zero,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.cardAll),
          collapsedShape: const RoundedRectangleBorder(borderRadius: AppRadius.cardAll),
          tilePadding: const EdgeInsets.symmetric(horizontal: AppSpace.card),
          leading: Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(color: AppColors.busWash, borderRadius: AppRadius.chipAll),
            child: const Icon(Icons.policy_outlined, color: AppColors.busDeep, size: 20),
          ),
          title: Text('Cancellation charges', style: AppText.label),
          childrenPadding: const EdgeInsets.fromLTRB(AppSpace.card, 0, AppSpace.card, AppSpace.card),
          children: [
            for (final r in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.sm),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 7),
                      child: Icon(Icons.circle, size: 5, color: AppColors.textSecondary),
                    ),
                    const SizedBox(width: AppSpace.iconToText),
                    Expanded(child: Text(r, style: AppText.secondary)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Frosted bottom bar with the chosen seats, the total and Continue. Slides in after the first pick.
class BusSeatBar extends StatelessWidget {
  const BusSeatBar({super.key, required this.visible, required this.seats, required this.total, required this.onContinue});
  final bool visible;
  final List<String> seats;
  final double total;
  final VoidCallback onContinue;

  /// Height of the bar above the safe area, for the page's bottom padding.
  static const height = 80.0;

  @override
  Widget build(BuildContext context) {
    return AnimatedSlide(
      offset: visible ? Offset.zero : const Offset(0, 1.2),
      duration: AppMotion.of(context, AppMotion.sheet),
      curve: AppMotion.sheetCurve,
      child: IgnorePointer(
        ignoring: !visible,
        child: AppBottomBar(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      seats.isEmpty ? '' : 'Seat${seats.length > 1 ? 's' : ''} ${seats.join(', ')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption,
                    ),
                    AnimatedCount(value: total, format: (v) => inr(v), style: AppText.figures(AppText.title)),
                    Text('incl. fee and GST', style: AppText.caption),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.md),
              SizedBox(
                width: 156,
                child: AppButton(label: 'Continue', onPressed: onContinue, color: AppColors.bus, icon: Icons.arrow_forward_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Loading layout that matches the real page: deck switch, legend and a seat grid.
class BusSeatSkeleton extends StatelessWidget {
  const BusSeatSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    const tile = AppSkeleton(width: BusDeckView.cell, height: BusDeckView.cell);
    return AppSkeleton.shimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(AppSpace.screen, AppSpace.lg, AppSpace.screen, AppSpace.lg),
        children: [
          const AppSkeleton(height: 60, radius: AppRadius.card),
          const SizedBox(height: AppSpace.md),
          const Center(child: AppSkeleton(width: 280, height: 20)),
          const SizedBox(height: AppSpace.md),
          Container(
            padding: const EdgeInsets.all(AppSpace.lg),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppRadius.cardAll,
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: List.generate(
                7,
                (_) => const Padding(
                  padding: EdgeInsets.only(bottom: BusDeckView.gap),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      tile,
                      SizedBox(width: BusDeckView.gap),
                      tile,
                      SizedBox(width: BusDeckView.aisle + BusDeckView.gap * 2),
                      tile,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
