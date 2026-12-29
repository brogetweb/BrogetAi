import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/theme/motion.dart';

/// One spacing scale for every booking screen, so gaps look equal everywhere.
abstract final class Space {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;

  /// Side padding of a page and inner padding of a card.
  static const double page = 16;

  /// Room left under scrolling content so the sticky bottom bar never covers it.
  static const double barClearance = 120;

  static const EdgeInsets pageInsets = EdgeInsets.fromLTRB(page, lg, page, barClearance);
}

const _danger = Color(0xFFDC2626);

/// Main button colours for the flight steps.
const flightGradient = [Color(0xFF1A7BFF), Color(0xFF0052CC)];

/// Header colours: blue for flights and the app, warm orange for the bus flow.
const headerGradient = [Color(0xFF0B1F3A), Color(0xFF0047B3), Color(0xFF0066FF)];
const busHeaderGradient = [Color(0xFF7C2D12), Color(0xFFC2410C), Color(0xFFEA580C)];

/// Carries the header gradient a little way into the page, so the first card sits on it.
/// The content scrolls over the band. Use it as the Scaffold body on screens without step bars.
class HeaderBackdrop extends StatelessWidget {
  const HeaderBackdrop({required this.child, this.height = 64, this.colors = headerGradient, super.key});

  final Widget child;
  final double height;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: colors),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
          ),
        ),
        Positioned.fill(child: child),
      ],
    );
  }
}

/// Gradient behind every AppBar (pass as `flexibleSpace`), with two faint rings for depth.
class BookAppBarBackground extends StatelessWidget {
  const BookAppBarBackground({this.colors = headerGradient, super.key});

  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: colors),
      ),
      child: ClipRect(
        child: Stack(
          children: [
            Positioned(right: -36, top: -80, child: _ring(140)),
            Positioned(right: 70, top: -50, child: _ring(70)),
          ],
        ),
      ),
    );
  }

  Widget _ring(double size) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.06)),
  );
}

/// Labels of the flight booking steps, shared by every flight screen.
const flightSteps = ['Flight', 'Travellers', 'Review', 'Pay'];
const _success = Color(0xFF059669);

/// Formats `2027-01-12` as `Tue, 12 Jan 2027`. Anything else is returned unchanged.
String prettyDate(String iso) {
  final d = DateTime.tryParse(iso.trim());
  if (d == null) return iso;
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${days[d.weekday - 1]}, ${d.day} ${months[d.month - 1]} ${d.year}';
}

/// Step bar that sits under the app bar: Flight, Travellers, Review, Pay.
class BookingSteps extends StatelessWidget implements PreferredSizeWidget {
  const BookingSteps({required this.steps, required this.current, this.color = bookBlueBright, super.key});

  final List<String> steps;
  final int current;
  final Color color;

  @override
  Size get preferredSize => const Size.fromHeight(46);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: Space.page),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: bookLine)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            if (i > 0)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    height: 2,
                    decoration: BoxDecoration(color: i <= current ? color : bookLine, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
              ),
            _StepDot(index: i, label: steps[i], done: i < current, active: i == current, color: color),
          ],
        ],
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({required this.index, required this.label, required this.done, required this.active, required this.color});

  final int index;
  final String label;
  final bool done;
  final bool active;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final on = done || active;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 20,
          height: 20,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: on ? color : Colors.white,
            border: Border.all(color: on ? color : const Color(0xFFCBD5E1), width: 1.5),
          ),
          child: done
              ? const Icon(Icons.check_rounded, size: 13, color: Colors.white)
              : Text(
                  '${index + 1}',
                  style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.w800, color: on ? Colors.white : bookMuted, height: 1),
                ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: GoogleFonts.poppins(fontSize: 11, fontWeight: active ? FontWeight.w800 : FontWeight.w600, color: on ? bookNavy : bookMuted),
        ),
      ],
    );
  }
}

/// White card with an optional icon heading. Every section on the booking screens uses it,
/// so padding, corners and gaps stay the same.
class BookSection extends StatelessWidget {
  const BookSection({required this.child, this.title, this.subtitle, this.icon, this.color = bookBlueBright, this.trailing, this.padding, super.key});

  final Widget child;
  final String? title;
  final String? subtitle;
  final IconData? icon;
  final Color color;
  final Widget? trailing;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(Space.page),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: bookLine),
        boxShadow: bookShadowSoft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Row(
              children: [
                if (icon != null) ...[
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(10)),
                    child: Icon(icon, size: 17, color: color),
                  ),
                  const SizedBox(width: Space.md),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title!,
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 14, color: bookNavy, height: 1.25),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 11, color: bookMuted, height: 1.3),
                        ),
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: Space.lg),
          ],
          child,
        ],
      ),
    );
  }
}

/// One line of a price break-up.
class FareLine extends StatelessWidget {
  const FareLine(this.label, this.value, {this.strong = false, this.accent = bookNavy, this.hint, super.key});

  final String label;
  final String value;
  final bool strong;
  final Color accent;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontWeight: strong ? FontWeight.w800 : FontWeight.w500,
                    fontSize: strong ? 14 : 12.5,
                    color: strong ? bookNavy : bookMuted,
                  ),
                ),
                if (hint != null) Text(hint!, style: GoogleFonts.poppins(fontSize: 10.5, color: const Color(0xFF94A3B8))),
              ],
            ),
          ),
          const SizedBox(width: Space.md),
          Text(
            value,
            style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: strong ? 16 : 13, color: strong ? accent : bookNavy),
          ),
        ],
      ),
    );
  }
}

/// Thin divider used inside sections.
class SectionDivider extends StatelessWidget {
  const SectionDivider({this.vertical = Space.md, super.key});
  final double vertical;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(vertical: vertical),
    child: const Divider(height: 1, color: bookLine),
  );
}

enum NoticeKind { info, warning, success, test }

/// Coloured strip for short notes: test mode, passport rules, errors with a retry.
class BookNotice extends StatelessWidget {
  const BookNotice(this.text, {this.kind = NoticeKind.info, this.action, this.onAction, super.key});

  final String text;
  final NoticeKind kind;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final (Color fg, Color bg, IconData icon) = switch (kind) {
      NoticeKind.info => (bookBlue, bookSoftBlue, Icons.info_outline_rounded),
      NoticeKind.warning => (const Color(0xFFB45309), const Color(0xFFFFF7ED), Icons.error_outline_rounded),
      NoticeKind.success => (_success, const Color(0xFFECFDF5), Icons.verified_user_outlined),
      NoticeKind.test => (const Color(0xFFC2410C), const Color(0xFFFFF7ED), Icons.science_outlined),
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: fg.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600, color: fg, height: 1.35),
            ),
          ),
          if (action != null) ...[
            const SizedBox(width: Space.sm),
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: fg,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                minimumSize: const Size(0, 32),
                visualDensity: VisualDensity.compact,
              ),
              child: Text(action!, style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 12)),
            ),
          ],
        ],
      ),
    );
  }
}

/// Sticky bar at the bottom of a booking step: amount on the left, main button on the right.
class BookBottomBar extends StatelessWidget {
  const BookBottomBar({required this.action, this.caption = 'Total', this.amount, this.note, super.key});

  final Widget action;
  final String caption;
  final String? amount;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(Space.page, Space.md, Space.page, Space.md + MediaQuery.paddingOf(context).bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: [BoxShadow(color: Color(0x140F172A), blurRadius: 20, offset: Offset(0, -6))],
      ),
      child: Row(
        children: [
          if (amount != null) ...[
            Expanded(
              flex: 9,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(fontSize: 11, color: bookMuted, fontWeight: FontWeight.w600),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      amount!,
                      style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w800, color: bookNavy, height: 1.2),
                    ),
                  ),
                  if (note != null)
                    Text(
                      note!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(fontSize: 10, color: bookMuted, fontWeight: FontWeight.w500),
                    ),
                ],
              ),
            ),
            const SizedBox(width: Space.md),
          ],
          Expanded(flex: 11, child: action),
        ],
      ),
    );
  }
}

/// Origin and destination with a small arrow icon between them (no arrow characters in text).
class RouteLabel extends StatelessWidget {
  const RouteLabel(this.from, this.to, {this.color = bookNavy, this.size = 12, this.weight = FontWeight.w700, this.trailing, super.key});

  final String from;
  final String to;
  final Color color;
  final double size;
  final FontWeight weight;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final style = GoogleFonts.poppins(fontSize: size, fontWeight: weight, color: color);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(from, style: style),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: Icon(Icons.arrow_forward_rounded, size: size + 2, color: color),
        ),
        Text(to, style: style),
        if (trailing != null)
          Flexible(
            child: Text(
              '  ·  $trailing',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
      ],
    );
  }
}

/// Initials in a soft circle, for passenger rows.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar(this.name, {this.color = bookBlueBright, this.size = 38, super.key});

  final String name;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty && !const {'Mr', 'Mrs', 'Ms', 'Mstr'}.contains(p)).toList();
    final initials = parts.isEmpty ? '?' : parts.take(2).map((p) => p[0].toUpperCase()).join();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: 0.12)),
      child: Text(
        initials,
        style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: size * 0.36, color: color),
      ),
    );
  }
}

/// Text field style shared by every form in the app.
InputDecoration bookInputDecoration({required String label, String? hint, IconData? icon, Color focus = bookBlueBright}) {
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: c, width: w),
  );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    labelStyle: GoogleFonts.poppins(color: bookMuted, fontSize: 12.5, fontWeight: FontWeight.w500),
    floatingLabelStyle: GoogleFonts.poppins(color: focus, fontSize: 12.5, fontWeight: FontWeight.w700),
    hintStyle: GoogleFonts.poppins(color: const Color(0xFF94A3B8), fontSize: 13),
    errorStyle: GoogleFonts.poppins(color: _danger, fontSize: 10.5, fontWeight: FontWeight.w600),
    prefixIcon: icon == null ? null : Icon(icon, size: 18, color: bookMuted),
    filled: true,
    fillColor: bookField,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 14),
    border: border(bookLine),
    enabledBorder: border(bookLine),
    focusedBorder: border(focus, 1.6),
    errorBorder: border(_danger.withValues(alpha: 0.6)),
    focusedErrorBorder: border(_danger, 1.6),
  );
}

TextStyle get bookInputText => GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14, color: bookNavy);

/// Small grey label above a group of chips.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.sm),
    child: Text(
      text,
      style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600, color: bookMuted),
    ),
  );
}

/// Outlined secondary button with the same height and corners as the main one.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({required this.label, required this.onPressed, this.icon, super.key});

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        foregroundColor: bookNavy,
        backgroundColor: Colors.white,
        side: const BorderSide(color: bookLine, width: 1.2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      onPressed: onPressed == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onPressed!();
            },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: Space.sm)],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}

/// Fades and slides a column of sections in, one after another.
class StaggeredColumn extends StatelessWidget {
  const StaggeredColumn({required this.children, this.gap = Space.lg, super.key});

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[if (i > 0) SizedBox(height: gap), FadeSlideIn(delay: FadeSlideIn.stagger(i), child: children[i])],
      ],
    );
  }
}
