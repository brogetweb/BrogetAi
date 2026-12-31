import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:broget_book/core/theme/app_colors.dart';
import 'package:broget_book/core/theme/motion.dart';

const bookBlue = Color(0xFF0052CC);
const bookBlueBright = Color(0xFF0066FF);
const bookNavy = Color(0xFF0B1F3A);
const bookWash = Color(0xFFF3F6FB);
const bookMuted = Color(0xFF6B7A90);
const bookLine = Color(0xFFE6ECF5);
const bookOrange = Color(0xFFFF7A00);
const bookBus = Color(0xFFEA580C);
const bookHotel = Color(0xFFE11D48);
const bookField = Color(0xFFF7F9FC);
const bookSoftBlue = Color(0xFFEAF1FF);

/// Two-layer shadows: a tight contact shadow plus a wide soft one, so cards lift off the page.
List<BoxShadow> get bookShadowSoft => const [
  BoxShadow(color: Color(0x0A0F172A), blurRadius: 3, offset: Offset(0, 1)),
  BoxShadow(color: Color(0x140B1F3A), blurRadius: 24, spreadRadius: -4, offset: Offset(0, 10)),
];

List<BoxShadow> get bookShadowCard => const [
  BoxShadow(color: Color(0x0D0F172A), blurRadius: 4, offset: Offset(0, 2)),
  BoxShadow(color: Color(0x1F0B1F3A), blurRadius: 32, spreadRadius: -6, offset: Offset(0, 16)),
];

List<BoxShadow> get bookShadowBlue => const [BoxShadow(color: Color(0x330066FF), blurRadius: 18, offset: Offset(0, 8))];

/// Frosted glass used by bottom bars and floating panels. Read it with `Theme.of(context).extension<AppGlass>()`.
@immutable
class AppGlass extends ThemeExtension<AppGlass> {
  const AppGlass({required this.blur, required this.tint, required this.edge});

  static const standard = AppGlass(blur: 18, tint: AppColors.glassTint, edge: AppColors.glassEdge);

  static AppGlass of(BuildContext context) => Theme.of(context).extension<AppGlass>() ?? standard;

  final double blur;
  final Color tint;
  final Color edge;

  @override
  AppGlass copyWith({double? blur, Color? tint, Color? edge}) => AppGlass(blur: blur ?? this.blur, tint: tint ?? this.tint, edge: edge ?? this.edge);

  @override
  AppGlass lerp(covariant AppGlass? other, double t) {
    if (other == null) return this;
    return AppGlass(
      blur: lerpDouble(blur, other.blur, t) ?? blur,
      tint: Color.lerp(tint, other.tint, t) ?? tint,
      edge: Color.lerp(edge, other.edge, t) ?? edge,
    );
  }
}

ThemeData bookTheme() {
  final poppins = GoogleFonts.poppins();
  return ThemeData(
    useMaterial3: true,
    extensions: const [AppGlass.standard],
    fontFamily: poppins.fontFamily,
    scaffoldBackgroundColor: bookWash,
    visualDensity: VisualDensity.compact,
    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    colorScheme: ColorScheme.fromSeed(
      seedColor: bookBlue,
      brightness: Brightness.light,
    ).copyWith(primary: bookBlueBright, secondary: bookOrange, surface: Colors.white),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: BookPageTransitionsBuilder(), TargetPlatform.iOS: BookPageTransitionsBuilder()},
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: bookBlue,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      iconTheme: const IconThemeData(color: Colors.white),
      actionsIconTheme: const IconThemeData(color: Colors.white),
      titleTextStyle: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 16, color: Colors.white),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: bookNavy,
      contentTextStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: bookBlueBright,
        foregroundColor: Colors.white,
        elevation: 0,
        shadowColor: const Color(0x440066FF),
        minimumSize: const Size.fromHeight(44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 14),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: bookBlueBright,
        textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 13),
      ),
    ),
  );
}

String inr(num value) {
  final n = value.round();
  final s = n.toString();
  if (s.length <= 3) return '₹$s';
  final last3 = s.substring(s.length - 3);
  var rest = s.substring(0, s.length - 3);
  final parts = <String>[];
  while (rest.length > 2) {
    parts.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) parts.insert(0, rest);
  return '₹${parts.join(',')},$last3';
}
