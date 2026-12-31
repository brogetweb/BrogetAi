import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import 'package:beroget_agent/core/theme/app_colors.dart';
import 'package:beroget_agent/core/theme/app_radius.dart';
import 'package:beroget_agent/core/theme/app_typography.dart';

/// Frosted glass used by bottom bars and floating panels. Read it with [AppGlass.of].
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
    return AppGlass(blur: blur + (other.blur - blur) * t, tint: Color.lerp(tint, other.tint, t) ?? tint, edge: Color.lerp(edge, other.edge, t) ?? edge);
  }
}

/// The app theme. Brand blue as primary, design system neutrals, and the same page transition as before.
ThemeData agentTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.primary)
      .copyWith(primary: AppColors.primary, surface: AppColors.surface, error: AppColors.error, outline: AppColors.border);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    splashFactory: InkRipple.splashFactory,
    visualDensity: VisualDensity.standard,
    extensions: const [AppGlass.standard],
    dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1, space: 1),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: CupertinoPageTransitionsBuilder(), TargetPlatform.iOS: CupertinoPageTransitionsBuilder()},
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(64, 52),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonAll),
        textStyle: AppText.bodyStrong,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.border),
        minimumSize: const Size(64, 52),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonAll),
        textStyle: AppText.bodyStrong,
      ),
    ),
  );
}
