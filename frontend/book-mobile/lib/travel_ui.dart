import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'motion.dart';
import 'theme.dart';

/// Building blocks shared by the bus and hotel screens: a photo header with a curved edge,
/// a floating search card, tap fields, a date strip, and small badges.

String shortDate(DateTime d) {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${days[d.weekday - 1]}, ${d.day} ${months[d.month - 1]}';
}

String monthOf(DateTime d) => const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][d.month - 1];

String isoDay(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Date picker themed in the section colour.
Future<DateTime?> pickDay(BuildContext context, {required DateTime initial, required DateTime first, required Color color, String help = 'Select date', int days = 180}) {
  return showDatePicker(
    context: context,
    initialDate: initial.isBefore(first) ? first : initial,
    firstDate: first,
    lastDate: first.add(Duration(days: days)),
    helpText: help,
    confirmText: 'Done',
    builder: (context, child) => Theme(
      data: Theme.of(context).copyWith(
        colorScheme: ColorScheme.light(primary: color, onPrimary: Colors.white, surface: Colors.white, onSurface: bookNavy),
        datePickerTheme: DatePickerThemeData(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          headerBackgroundColor: color,
          headerForegroundColor: Colors.white,
        ),
      ),
      child: child!,
    ),
  );
}

/// Photo header with a colour wash and a curved bottom edge. The search card overlaps it.
class ServiceHero extends StatelessWidget {
  const ServiceHero({
    required this.image,
    required this.colors,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.badge,
    this.height = 210,
    super.key,
  });

  final String image;
  final List<Color> colors;
  final String title;
  final String subtitle;
  final IconData icon;
  final String? badge;
  final double height;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return ClipPath(
      clipper: _CurveClipper(),
      child: SizedBox(
        height: height + top,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(image, fit: BoxFit.cover),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
              ),
            ),
            // Soft light circles add depth to the wash.
            Positioned(right: -40, top: -30 + top, child: _Glow(size: 170, color: Colors.white.withValues(alpha: 0.10))),
            Positioned(left: -30, bottom: 10, child: _Glow(size: 120, color: Colors.white.withValues(alpha: 0.07))),
            Padding(
              padding: EdgeInsets.fromLTRB(18, top + 14, 18, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FadeSlideIn(
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                          ),
                          child: Icon(icon, color: Colors.white, size: 20),
                        ),
                        const Spacer(),
                        if (badge != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                            ),
                            child: Text(badge!, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 10, letterSpacing: 0.3)),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 80),
                    child: Text(title, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 24, height: 1.1, letterSpacing: -0.4)),
                  ),
                  const SizedBox(height: 4),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 140),
                    child: Text(subtitle, style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.85), fontWeight: FontWeight.w500, fontSize: 12.5)),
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

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, color: color));
}

class _CurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    return Path()
      ..lineTo(0, size.height - 34)
      ..quadraticBezierTo(size.width * 0.5, size.height + 18, size.width, size.height - 34)
      ..lineTo(size.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// White card with a layered shadow, used for the floating search box.
class FloatCard extends StatelessWidget {
  const FloatCard({required this.child, this.padding = const EdgeInsets.all(14), this.tint = bookBlueBright, super.key});

  final Widget child;
  final EdgeInsets padding;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          const BoxShadow(color: Color(0x140F172A), blurRadius: 30, offset: Offset(0, 14)),
          BoxShadow(color: tint.withValues(alpha: 0.10), blurRadius: 22, offset: const Offset(0, 6)),
        ],
      ),
      child: child,
    );
  }
}

/// A tappable field: small label on top, bold value below, coloured icon on the left.
class TapField extends StatelessWidget {
  const TapField({required this.label, required this.value, required this.icon, required this.color, required this.onTap, this.hint, this.dense = false, super.key});

  final String label;
  final String value;
  final String? hint;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.98,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: dense ? 9 : 11),
        decoration: BoxDecoration(
          color: bookField,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: bookLine),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(11)),
              child: Icon(icon, size: 17, color: color),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.w600, color: bookMuted, height: 1.1)),
                  const SizedBox(height: 2),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(position: Tween(begin: const Offset(0, 0.3), end: Offset.zero).animate(a), child: child),
                    ),
                    layoutBuilder: (current, previous) => Stack(alignment: Alignment.centerLeft, children: [...previous, ?current]),
                    child: Text(
                      value.isEmpty ? (hint ?? 'Select') : value,
                      key: ValueKey(value),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700, color: value.isEmpty ? const Color(0xFF94A3B8) : bookNavy, height: 1.2),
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

/// Today, Tomorrow and the next days as chips, plus a calendar button. Common on Indian bus apps.
class DateStrip extends StatelessWidget {
  const DateStrip({required this.value, required this.onChanged, required this.color, required this.onCalendar, this.count = 7, super.key});

  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final VoidCallback onCalendar;
  final Color color;
  final int count;

  @override
  Widget build(BuildContext context) {
    final today = dayOnly(DateTime.now());
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return SizedBox(
      height: 62,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: count + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 7),
        itemBuilder: (context, i) {
          if (i == count) {
            return Pressable(
              onTap: onCalendar,
              child: Container(
                width: 56,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(14), border: Border.all(color: color.withValues(alpha: 0.25))),
                child: Icon(Icons.calendar_month_rounded, color: color, size: 20),
              ),
            );
          }
          final d = today.add(Duration(days: i));
          final on = dayOnly(value) == d;
          final top = i == 0 ? 'Today' : (i == 1 ? 'Tmrw' : days[d.weekday - 1]);
          return Pressable(
            onTap: () => onChanged(d),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              curve: bookEase,
              width: 56,
              decoration: BoxDecoration(
                gradient: on ? LinearGradient(colors: [color, Color.lerp(color, Colors.black, 0.18)!], begin: Alignment.topLeft, end: Alignment.bottomRight) : null,
                color: on ? null : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: on ? Colors.transparent : bookLine),
                boxShadow: on ? [BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 5))] : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(top, style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.w600, color: on ? Colors.white70 : bookMuted)),
                  Text('${d.day}', style: GoogleFonts.poppins(fontSize: 17, fontWeight: FontWeight.w800, color: on ? Colors.white : bookNavy, height: 1.1)),
                  Text(monthOf(d), style: GoogleFonts.poppins(fontSize: 9.5, fontWeight: FontWeight.w600, color: on ? Colors.white70 : bookMuted)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Big gradient call-to-action with a glow and press animation.
class GradientCta extends StatelessWidget {
  const GradientCta({required this.label, required this.colors, required this.onTap, this.icon = Icons.arrow_forward_rounded, this.busy = false, this.height = 52, super.key});

  final String label;
  final List<Color> colors;
  final VoidCallback? onTap;
  final IconData icon;
  final bool busy;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !busy;
    return Pressable(
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: onTap == null ? 0.5 : 1,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: colors),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: colors.first.withValues(alpha: 0.4), blurRadius: 18, offset: const Offset(0, 8))],
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: busy
                ? const SizedBox(key: ValueKey('busy'), width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                : Row(
                    key: const ValueKey('label'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(label, maxLines: 1, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(icon, color: Colors.white, size: 19),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Section heading with an optional action on the right.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {this.action, this.onAction, this.color = bookBlueBright, super.key});

  final String title;
  final String? action;
  final VoidCallback? onAction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 15, color: bookNavy, letterSpacing: -0.2))),
        if (action != null)
          GestureDetector(
            onTap: onAction,
            child: Text(action!, style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 12, color: color)),
          ),
      ],
    );
  }
}

/// Small rounded label, for example "AC", "Free cancellation", "4.5".
class Pill extends StatelessWidget {
  const Pill(this.text, {this.color = bookBlueBright, this.icon, this.solid = false, super.key});

  final String text;
  final Color color;
  final IconData? icon;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: solid ? color : color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 11, color: solid ? Colors.white : color), const SizedBox(width: 3)],
          Text(text, style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.w700, color: solid ? Colors.white : color)),
        ],
      ),
    );
  }
}

/// Filter chip that fills with colour when on.
class ToggleChip extends StatelessWidget {
  const ToggleChip({required this.label, required this.on, required this.onTap, required this.color, this.icon, super.key});

  final String label;
  final bool on;
  final VoidCallback onTap;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: bookEase,
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            color: on ? color : Colors.white,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: on ? color : bookLine),
            boxShadow: on ? [BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4))] : bookShadowSoft,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 14, color: on ? Colors.white : bookNavy), const SizedBox(width: 5)],
              Text(label, style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w700, color: on ? Colors.white : bookNavy)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Friendly empty or error state with an optional retry.
class EmptyState extends StatelessWidget {
  const EmptyState({required this.icon, required this.title, required this.message, required this.color, this.action, this.onAction, super.key});

  final IconData icon;
  final String title;
  final String message;
  final Color color;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return FadeSlideIn(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.6, end: 1),
              duration: const Duration(milliseconds: 600),
              curve: Curves.elasticOut,
              builder: (context, s, child) => Transform.scale(scale: s, child: child),
              child: Container(
                width: 74,
                height: 74,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: Icon(icon, size: 34, color: color),
              ),
            ),
            const SizedBox(height: 14),
            Text(title, textAlign: TextAlign.center, style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 16, color: bookNavy)),
            const SizedBox(height: 4),
            Text(message, textAlign: TextAlign.center, style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 12.5, color: bookMuted, height: 1.4)),
            if (action != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: color,
                  side: BorderSide(color: color.withValues(alpha: 0.4)),
                  minimumSize: const Size(150, 42),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: onAction,
                child: Text(action!, style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Plain round back button that sits on top of photos.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({required this.icon, required this.onTap, this.light = true, super.key});

  final IconData icon;
  final VoidCallback onTap;
  final bool light;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: light ? Colors.white.withValues(alpha: 0.92) : bookField,
          shape: BoxShape.circle,
          boxShadow: light ? const [BoxShadow(color: Color(0x22000000), blurRadius: 10, offset: Offset(0, 3))] : null,
        ),
        child: Icon(icon, size: 20, color: bookNavy),
      ),
    );
  }
}
