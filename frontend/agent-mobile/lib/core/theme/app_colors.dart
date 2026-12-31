import 'package:flutter/material.dart';

/// The only colours screens should use. Brand blue stays the primary colour; the neutrals and
/// status colours follow the design system (text contrast at least 4.5:1 on white).
abstract final class AppColors {
  // Brand
  static const primary = Color(0xFF2F6BFF);
  static const primaryDeep = Color(0xFF1E3A8A);
  static const primaryWash = Color(0xFFEEF3FF);
  static const navy = Color(0xFF12182B);

  // Neutrals
  static const background = Color(0xFFF7F8FA);
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFE6E8EC);
  static const text = Color(0xFF14171F);
  static const textSecondary = Color(0xFF5B6270);
  static const disabled = Color(0xFFEEF0F3);
  static const disabledText = Color(0xFF8A919D);

  // Score bands (Excellent, Good, Fair, Poor)
  static const scoreExcellent = Color(0xFF15803D);
  static const scoreGood = Color(0xFF4D7C0F);
  static const scoreFair = Color(0xFFB45309);
  static const scorePoor = Color(0xFFB91C1C);
  static const gaugeTrack = Color(0xFFE9EDF3);

  // Status
  static const success = Color(0xFF15803D);
  static const successWash = Color(0xFFEAF7EE);
  static const warning = Color(0xFFB45309);
  static const warningWash = Color(0xFFFFF6E6);
  static const error = Color(0xFFB91C1C);
  static const errorWash = Color(0xFFFDECEC);

  // Glass surfaces (frosted bars over scrolling content)
  static const glassTint = Color(0xB8FFFFFF);
  static const glassEdge = Color(0x99FFFFFF);

  /// The one soft shadow allowed (blur 16, y 4, black 5%). Never combine with a border.
  static const shadow = [BoxShadow(color: Color(0x0D000000), blurRadius: 16, offset: Offset(0, 4))];
}
