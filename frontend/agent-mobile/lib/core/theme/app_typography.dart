import 'package:flutter/material.dart';

import 'package:beroget_agent/core/theme/app_colors.dart';

/// Type scale on the app font (Roboto, the system font). Sizes and line heights follow the design
/// system. Use [AppText.figures] on prices, scores and dates so digits line up and do not jump.
abstract final class AppText {
  static TextStyle _style(double size, double lineHeight, FontWeight weight, Color color) =>
      TextStyle(fontSize: size, height: lineHeight / size, fontWeight: weight, color: color);

  /// 32/40 w700
  static final display = _style(32, 40, FontWeight.w700, AppColors.text);

  /// 24/32 w700
  static final title = _style(24, 32, FontWeight.w700, AppColors.text);

  /// 18/26 w600
  static final heading = _style(18, 26, FontWeight.w600, AppColors.text);

  /// 16/24 w400
  static final body = _style(16, 24, FontWeight.w400, AppColors.text);

  /// 16/24 w600, for button labels and emphasised body text.
  static final bodyStrong = _style(16, 24, FontWeight.w600, AppColors.text);

  /// 14/20 w400
  static final secondary = _style(14, 20, FontWeight.w400, AppColors.textSecondary);

  /// 14/20 w600, for labels that sit next to secondary text.
  static final label = _style(14, 20, FontWeight.w600, AppColors.text);

  /// 12/16 w500
  static final caption = _style(12, 16, FontWeight.w500, AppColors.textSecondary);

  static const _tabular = [FontFeature.tabularFigures()];

  /// The same style with tabular figures, for prices, times and scores.
  static TextStyle figures(TextStyle style) => style.copyWith(fontFeatures: _tabular);
}
