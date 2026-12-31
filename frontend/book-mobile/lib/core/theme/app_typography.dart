import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:broget_book/core/theme/app_colors.dart';

/// Type scale (Poppins, the brand font). Sizes and line heights follow the design system.
/// Use [AppText.figures] on prices, times and counts so digits line up and do not jump.
abstract final class AppText {
  static TextStyle _poppins(double size, double lineHeight, FontWeight weight, Color color) =>
      GoogleFonts.poppins(fontSize: size, height: lineHeight / size, fontWeight: weight, color: color);

  /// 32/40 w700
  static final display = _poppins(32, 40, FontWeight.w700, AppColors.text);

  /// 24/32 w700
  static final title = _poppins(24, 32, FontWeight.w700, AppColors.text);

  /// 18/26 w600
  static final heading = _poppins(18, 26, FontWeight.w600, AppColors.text);

  /// 16/24 w400
  static final body = _poppins(16, 24, FontWeight.w400, AppColors.text);

  /// 16/24 w600, for button labels and emphasised body text.
  static final bodyStrong = _poppins(16, 24, FontWeight.w600, AppColors.text);

  /// 14/20 w400
  static final secondary = _poppins(14, 20, FontWeight.w400, AppColors.textSecondary);

  /// 14/20 w600, for labels that sit next to secondary text.
  static final label = _poppins(14, 20, FontWeight.w600, AppColors.text);

  /// 12/16 w500
  static final caption = _poppins(12, 16, FontWeight.w500, AppColors.textSecondary);

  static const _tabular = [FontFeature.tabularFigures()];

  /// The same style with tabular figures, for prices, times and scores.
  static TextStyle figures(TextStyle style) => style.copyWith(fontFeatures: _tabular);
}
