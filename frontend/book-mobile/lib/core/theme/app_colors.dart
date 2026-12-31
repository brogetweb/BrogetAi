import 'package:flutter/material.dart';

/// The only colours screens should use. Brand blue stays the primary colour; the neutrals and
/// status colours follow the design system (text contrast at least 4.5:1 on white).
abstract final class AppColors {
  // Brand
  static const primary = Color(0xFF0066FF);
  static const primaryDeep = Color(0xFF0052CC);
  static const primaryWash = Color(0xFFEAF1FF);
  static const navy = Color(0xFF0B1F3A);

  // Products
  static const bus = Color(0xFFEA580C);
  static const busDeep = Color(0xFFC2410C);
  static const busWash = Color(0xFFFFF4ED);
  static const hotel = Color(0xFFE11D48);

  // Neutrals
  static const background = Color(0xFFF7F8FA);
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFE6E8EC);
  static const text = Color(0xFF14171F);
  static const textSecondary = Color(0xFF5B6270);
  static const disabled = Color(0xFFEEF0F3);
  static const disabledText = Color(0xFF8A919D);

  // Status
  static const success = Color(0xFF15803D);
  static const successWash = Color(0xFFEAF7EE);
  static const warning = Color(0xFFB45309);
  static const warningWash = Color(0xFFFFF6E6);
  static const error = Color(0xFFB91C1C);
  static const errorWash = Color(0xFFFDECEC);

  // Seats reserved for women
  static const ladies = Color(0xFFBE185D);
  static const ladiesWash = Color(0xFFFDF2F8);
  static const ladiesBorder = Color(0xFFF472B6);

  // Glass surfaces (frosted bars over scrolling content)
  static const glassTint = Color(0xB8FFFFFF);
  static const glassEdge = Color(0x99FFFFFF);

  /// The one soft shadow allowed (blur 16, y 4, black 5%). Never combine with a border.
  static const shadow = [BoxShadow(color: Color(0x0D000000), blurRadius: 16, offset: Offset(0, 4))];
}
