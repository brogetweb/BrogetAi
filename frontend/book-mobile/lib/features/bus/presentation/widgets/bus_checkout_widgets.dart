import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/theme/motion.dart';
import 'package:broget_book/core/widgets/booking_ui.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';
import 'package:broget_book/features/bus/data/models/bus_models.dart';
import 'package:broget_book/features/bus/domain/bus_rules.dart';
import 'package:broget_book/features/bus/presentation/pages/bus_search_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Gradient summary of the chosen bus at the top of checkout.
class BusTripCard extends StatelessWidget {
  const BusTripCard({super.key, required this.bus, required this.from, required this.to, required this.date, required this.seats});
  final BusTrip bus;
  final String from;
  final String to;
  final DateTime date;
  final List<String> seats;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Space.page),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: busGradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: bookBus.withValues(alpha: 0.30), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bus.operatorName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                    Text(
                      bus.type,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.8), fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Space.sm),
              _GlassChip(icon: Icons.calendar_today_rounded, text: shortDate(date)),
            ],
          ),
          const SizedBox(height: Space.lg),
          Row(
            children: [
              Expanded(
                child: BusTripEnd(time: bus.depart, place: from, align: CrossAxisAlignment.start),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.sm),
                child: Column(
                  children: [
                    Text(
                      longTime(bus.durationMinutes),
                      style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.85), fontSize: 10, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        _dot(),
                        Container(width: 22, height: 1.5, color: Colors.white54),
                        const Icon(Icons.directions_bus_rounded, color: Colors.white, size: 16),
                        Container(width: 22, height: 1.5, color: Colors.white54),
                        _dot(),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: BusTripEnd(time: bus.arrive, place: to, align: CrossAxisAlignment.end),
              ),
            ],
          ),
          const SizedBox(height: Space.lg),
          _GlassChip(icon: Icons.event_seat_rounded, text: 'Seat${seats.length > 1 ? 's' : ''} ${seats.join(', ')}'),
        ],
      ),
    );
  }

  Widget _dot() => Container(
    width: 6,
    height: 6,
    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
  );
}

class _GlassChip extends StatelessWidget {
  const _GlassChip({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: Colors.white),
        const SizedBox(width: 6),
        Text(
          text,
          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11.5),
        ),
      ],
    ),
  );
}

class BusTripEnd extends StatelessWidget {
  const BusTripEnd({super.key, required this.time, required this.place, required this.align});
  final String time;
  final String place;
  final CrossAxisAlignment align;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: align,
    children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          time,
          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17, height: 1.2),
        ),
      ),
      Text(
        place,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.85), fontWeight: FontWeight.w600, fontSize: 11.5),
      ),
    ],
  );
}

/// Operator addresses often end with a phone number and repeat the stop name. Keeps the useful part.
String busStopDetail(BusStop s) {
  final parts = <String>[];
  for (final raw in [s.landmark, s.address]) {
    var t = raw.replaceAll(RegExp(r'\s*-?\s*\d{10}\b'), '').replaceAll(RegExp(r'\bN/?A\b,?\s*', caseSensitive: false), '').trim();
    t = t.replaceAll(RegExp(r'^[,\s]+|[,\s]+$'), '');
    if (t.isEmpty || t.toLowerCase() == s.name.toLowerCase() || parts.contains(t)) continue;
    parts.add(t);
  }
  return parts.join(', ');
}

/// Boarding or dropping point. Shows the choice in one row; tapping opens a searchable sheet.
class BusStopPicker extends StatelessWidget {
  const BusStopPicker({super.key, required this.title, required this.icon, required this.stops, required this.value, required this.onChanged});
  final String title;
  final IconData icon;
  final List<BusStop> stops;
  final String? value;
  final ValueChanged<String> onChanged;

  Future<void> _open(BuildContext context) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BusStopSheet(title: title, stops: stops, value: value),
    );
    if (picked != null) {
      HapticFeedback.selectionClick();
      onChanged(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final chosen = stops.where((s) => s.id == value).firstOrNull;
    final detail = chosen == null ? '' : busStopDetail(chosen);
    return Pressable(
      scale: 0.98,
      onTap: stops.length > 1 ? () => _open(context) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.all(Space.md),
        decoration: BoxDecoration(
          color: chosen == null ? const Color(0xFFFFF7ED) : bookField,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: chosen == null ? bookBus.withValues(alpha: 0.35) : bookLine),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: bookBus.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(11)),
              child: Icon(icon, size: 18, color: bookBus),
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w600, color: bookMuted),
                  ),
                  if (chosen == null)
                    Text(
                      'Tap to choose',
                      style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w700, color: busDeep),
                    )
                  else ...[
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '${chosen.time}  ',
                            style: GoogleFonts.poppins(color: busDeep),
                          ),
                          TextSpan(text: chosen.name),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w700, color: bookNavy),
                    ),
                    if (detail.isNotEmpty)
                      Text(
                        detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(fontSize: 10.5, color: bookMuted),
                      ),
                  ],
                ],
              ),
            ),
            if (stops.length > 1) ...[
              const SizedBox(width: Space.sm),
              Text(
                chosen == null ? '${stops.length} stops' : 'Change',
                style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w700, color: bookBus),
              ),
              const Icon(Icons.chevron_right_rounded, size: 18, color: bookBus),
            ],
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet listing every stop with its time. Has a search box when the list is long.
class BusStopSheet extends StatefulWidget {
  const BusStopSheet({super.key, required this.title, required this.stops, required this.value});
  final String title;
  final List<BusStop> stops;
  final String? value;

  @override
  State<BusStopSheet> createState() => _BusStopSheetState();
}

class _BusStopSheetState extends State<BusStopSheet> {
  var query = '';

  @override
  Widget build(BuildContext context) {
    final q = query.trim().toLowerCase();
    final list = q.isEmpty ? widget.stops : widget.stops.where((s) => '${s.name} ${s.landmark} ${s.address}'.toLowerCase().contains(q)).toList();
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: widget.stops.length > 5 ? 0.75 : 0.5,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      builder: (context, scroll) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: bookLine, borderRadius: BorderRadius.circular(99)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.page, Space.md, Space.sm, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 17, color: bookNavy),
                        ),
                        Text(
                          '${widget.stops.length} stops on this bus',
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 11.5, color: bookMuted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: bookMuted),
                  ),
                ],
              ),
            ),
            if (widget.stops.length > 6)
              Padding(
                padding: const EdgeInsets.fromLTRB(Space.page, Space.md, Space.page, 0),
                child: TextField(
                  onChanged: (v) => setState(() => query = v),
                  style: bookInputText,
                  decoration: bookInputDecoration(label: 'Search stop or area', icon: Icons.search_rounded, focus: bookBus),
                ),
              ),
            const SizedBox(height: Space.sm),
            const Divider(height: 1, color: bookLine),
            Expanded(
              child: list.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(Space.xl),
                        child: Text(
                          'No stop matches "$query".',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(color: bookMuted, fontWeight: FontWeight.w600),
                        ),
                      ),
                    )
                  : ListView.separated(
                      controller: scroll,
                      padding: EdgeInsets.fromLTRB(0, Space.xs, 0, Space.lg + MediaQuery.paddingOf(context).bottom),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const Divider(height: 1, indent: Space.page + 72, color: bookLine),
                      itemBuilder: (context, i) {
                        final s = list[i];
                        final on = s.id == widget.value;
                        final detail = busStopDetail(s);
                        return InkWell(
                          onTap: () => Navigator.pop(context, s.id),
                          child: Container(
                            color: on ? const Color(0xFFFFF7ED) : null,
                            padding: const EdgeInsets.symmetric(horizontal: Space.page, vertical: Space.md),
                            child: Row(
                              children: [
                                Container(
                                  width: 60,
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: on ? bookBus : bookField,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: on ? bookBus : bookLine),
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      s.time,
                                      maxLines: 1,
                                      style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 12, color: on ? Colors.white : bookNavy),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: Space.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.name,
                                        style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 13, color: bookNavy),
                                      ),
                                      if (detail.isNotEmpty)
                                        Text(
                                          detail,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.poppins(fontSize: 11, color: bookMuted, height: 1.35),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: Space.sm),
                                Icon(
                                  on ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                                  size: 20,
                                  color: on ? bookBus : const Color(0xFFCBD5E1),
                                ),
                              ],
                            ),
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

/// One traveller's name, age and gender. Sits inside the Passengers section.
class BusPassengerCard extends StatelessWidget {
  const BusPassengerCard({
    super.key,
    required this.index,
    required this.seat,
    required this.person,
    required this.name,
    required this.age,
    required this.onChanged,
  });
  final int index;
  final BusSeat seat;
  final BusPassengerInput person;
  final TextEditingController name;
  final TextEditingController age;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final done = name.text.trim().length >= 2 && (int.tryParse(age.text) ?? 0) > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: done ? const Color(0xFF059669) : bookBus.withValues(alpha: 0.12)),
              child: done
                  ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
                  : Text(
                      '${index + 1}',
                      style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w800, color: busDeep),
                    ),
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Text(
                index == 0 ? 'Passenger 1 (primary)' : 'Passenger ${index + 1}',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 13, color: bookNavy),
              ),
            ),
            Pill('Seat ${seat.number}', color: busDeep, icon: Icons.event_seat_rounded),
            if (seat.ladies)
              const Padding(
                padding: EdgeInsets.only(left: Space.xs),
                child: Pill('Women', color: Color(0xFFDB2777)),
              ),
          ],
        ),
        const SizedBox(height: Space.md),
        BusInput(
          controller: name,
          label: 'Full name',
          hint: 'As on ID proof',
          icon: Icons.person_outline_rounded,
          caps: TextCapitalization.words,
          onChanged: onChanged,
        ),
        const SizedBox(height: Space.md),
        Row(
          children: [
            SizedBox(
              width: 104,
              child: BusInput(
                controller: age,
                label: 'Age',
                hint: 'Years',
                icon: Icons.cake_outlined,
                keyboard: TextInputType.number,
                formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
                onChanged: onChanged,
              ),
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: BusGenderToggle(
                value: person.gender,
                lockFemale: seat.ladies,
                onChanged: (g) {
                  person.gender = g;
                  onChanged();
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class BusGenderToggle extends StatelessWidget {
  const BusGenderToggle({super.key, required this.value, required this.onChanged, this.lockFemale = false});
  final String value;
  final ValueChanged<String> onChanged;
  final bool lockFemale;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      padding: const EdgeInsets.all(Space.xs),
      decoration: BoxDecoration(
        color: bookField,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: bookLine),
      ),
      child: Row(
        children: [
          for (final g in ['male', 'female'])
            Expanded(
              child: GestureDetector(
                onTap: lockFemale && g == 'male' ? null : () => onChanged(g),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: bookEase,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: value == g ? (g == 'female' ? const Color(0xFFDB2777) : bookBlueBright) : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        g == 'male' ? Icons.male_rounded : Icons.female_rounded,
                        size: 16,
                        color: value == g ? Colors.white : (lockFemale && g == 'male' ? const Color(0xFFCBD5E1) : bookMuted),
                      ),
                      const SizedBox(width: Space.xs),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            g == 'male' ? 'Male' : 'Female',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: value == g ? Colors.white : (lockFemale && g == 'male' ? const Color(0xFFCBD5E1) : bookMuted),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class BusInput extends StatelessWidget {
  const BusInput({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    required this.onChanged,
    this.keyboard,
    this.formatters,
    this.caps = TextCapitalization.none,
  });
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final VoidCallback onChanged;
  final TextInputType? keyboard;
  final List<TextInputFormatter>? formatters;
  final TextCapitalization caps;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      inputFormatters: formatters,
      textCapitalization: caps,
      onChanged: (_) => onChanged(),
      style: bookInputText,
      decoration: bookInputDecoration(label: label, hint: hint, icon: icon, focus: bookBus),
    );
  }
}

class BusStatusBadge extends StatelessWidget {
  const BusStatusBadge({super.key, required this.color, required this.ok, required this.bad});
  final Color color;
  final bool ok;
  final bool bad;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.elasticOut,
      builder: (context, t, _) => Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 120 * t.clamp(0, 1.2),
            height: 120 * t.clamp(0, 1.2),
            decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: 0.10)),
          ),
          Container(
            width: 92 * t.clamp(0, 1.2),
            height: 92 * t.clamp(0, 1.2),
            decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: 0.18)),
          ),
          Transform.scale(
            scale: t,
            child: Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                boxShadow: [BoxShadow(color: color.withValues(alpha: 0.45), blurRadius: 20, offset: const Offset(0, 8))],
              ),
              child: ok || bad
                  ? Icon(ok ? Icons.check_rounded : Icons.priority_high_rounded, color: Colors.white, size: 38)
                  : const Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class BusTicketNotch extends StatelessWidget {
  const BusTicketNotch({super.key, required this.left});
  final bool left;

  @override
  Widget build(BuildContext context) => Container(
    width: 10,
    height: 20,
    decoration: BoxDecoration(
      color: bookWash,
      borderRadius: left ? const BorderRadius.horizontal(right: Radius.circular(10)) : const BorderRadius.horizontal(left: Radius.circular(10)),
    ),
  );
}

class BusStopRow extends StatelessWidget {
  const BusStopRow({super.key, required this.time, required this.city, required this.point, required this.align});
  final String time;
  final String city;
  final String point;
  final CrossAxisAlignment align;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: align,
    children: [
      Text(
        time,
        style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 16, color: bookNavy),
      ),
      Text(
        city,
        style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 12, color: bookNavy),
      ),
      if (point.isNotEmpty)
        Text(
          point,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: align == CrossAxisAlignment.end ? TextAlign.end : TextAlign.start,
          style: GoogleFonts.poppins(fontSize: 10.5, color: bookMuted),
        ),
    ],
  );
}

class BusTicketInfo extends StatelessWidget {
  const BusTicketInfo(this.label, this.value, {super.key});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(fontSize: 10, color: bookMuted, fontWeight: FontWeight.w600),
        ),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(fontSize: 12, color: bookNavy, fontWeight: FontWeight.w800),
        ),
      ],
    ),
  );
}
