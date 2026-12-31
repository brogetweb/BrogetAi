import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'package:beroget_agent/core/theme/app_colors.dart';
import 'package:beroget_agent/core/theme/app_motion.dart';
import 'package:beroget_agent/core/theme/app_radius.dart';
import 'package:beroget_agent/core/theme/app_spacing.dart';
import 'package:beroget_agent/core/theme/app_theme.dart';
import 'package:beroget_agent/core/theme/app_typography.dart';

// Design system widgets. None of them has an outer margin: the parent sets the gaps.

enum AppButtonKind { primary, secondary, text, danger }

/// 52 px button. While [loading] it shows a spinner but keeps its width, and ignores taps.
class AppButton extends StatelessWidget {
  const AppButton({
    required this.label,
    required this.onPressed,
    this.kind = AppButtonKind.primary,
    this.loading = false,
    this.icon,
    this.color = AppColors.primary,
    this.expand = true,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonKind kind;
  final bool loading;
  final IconData? icon;

  /// Fill colour of a primary button (brand blue by default, product colour on product screens).
  final Color color;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final (Color fill, Color ink, BorderSide side) = switch (kind) {
      AppButtonKind.primary => (color, Colors.white, BorderSide.none),
      AppButtonKind.danger => (AppColors.error, Colors.white, BorderSide.none),
      AppButtonKind.secondary => (AppColors.surface, AppColors.text, const BorderSide(color: AppColors.border)),
      AppButtonKind.text => (Colors.transparent, color, BorderSide.none),
    };
    final disabledFill = kind == AppButtonKind.text ? Colors.transparent : AppColors.disabled;
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.bodyStrong.copyWith(color: onPressed == null ? AppColors.disabledText : ink),
          ),
        ),
        if (icon != null) ...[const SizedBox(width: AppSpace.iconToText), Icon(icon, size: 20, color: onPressed == null ? AppColors.disabledText : ink)],
      ],
    );
    return AppPressable(
      onTap: enabled ? onPressed : null,
      semanticLabel: label,
      child: AnimatedContainer(
        duration: AppMotion.of(context, AppMotion.small),
        curve: AppMotion.smallCurve,
        height: 52,
        width: expand ? double.infinity : null,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.xl),
        decoration: BoxDecoration(
          color: onPressed == null ? disabledFill : fill,
          borderRadius: AppRadius.buttonAll,
          border: side == BorderSide.none ? null : Border.fromBorderSide(side),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // The label stays in the layout while loading, so the width never changes.
            Opacity(opacity: loading ? 0 : 1, child: content),
            if (loading) SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: ink)),
          ],
        ),
      ),
    );
  }
}

/// Text field with label, hint, helper, error, prefix and suffix. Label sits 8 px above the box.
class AppTextField extends StatelessWidget {
  const AppTextField({
    required this.label,
    this.controller,
    this.hint,
    this.helper,
    this.error,
    this.prefix,
    this.suffix,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.onChanged,
    this.enabled = true,
    this.focusNode,
    this.textInputAction,
    super.key,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? helper;
  final String? error;
  final Widget? prefix;
  final Widget? suffix;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final ValueChanged<String>? onChanged;
  final bool enabled;
  final FocusNode? focusNode;
  final TextInputAction? textInputAction;

  OutlineInputBorder _border(Color color, [double width = 1]) => OutlineInputBorder(
    borderRadius: AppRadius.inputAll,
    borderSide: BorderSide(color: color, width: width),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: AppText.label),
        const SizedBox(height: AppSpace.labelToInput),
        TextField(
          controller: controller,
          focusNode: focusNode,
          enabled: enabled,
          onChanged: onChanged,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          textInputAction: textInputAction,
          style: AppText.body,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppText.body.copyWith(color: AppColors.disabledText),
            helperText: error == null ? helper : null,
            helperStyle: AppText.caption,
            errorText: error,
            errorStyle: AppText.caption.copyWith(color: AppColors.error),
            prefixIcon: prefix,
            suffixIcon: suffix,
            filled: true,
            fillColor: enabled ? AppColors.surface : AppColors.disabled,
            contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.md + 2),
            border: _border(AppColors.border),
            enabledBorder: _border(AppColors.border),
            disabledBorder: _border(AppColors.border),
            focusedBorder: _border(AppColors.primary, 1.5),
            errorBorder: _border(AppColors.error),
            focusedErrorBorder: _border(AppColors.error, 1.5),
          ),
        ),
      ],
    );
  }
}

enum AppCardStyle { border, shadow }

/// White card, 16 radius, 16 padding. A 1 px border or one soft shadow, never both.
class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.card),
    this.style = AppCardStyle.border,
    this.onTap,
    this.radius = AppRadius.cardAll,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final AppCardStyle style;
  final VoidCallback? onTap;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: radius,
        border: style == AppCardStyle.border ? Border.all(color: AppColors.border) : null,
        boxShadow: style == AppCardStyle.shadow ? AppColors.shadow : null,
      ),
      child: child,
    );
    return onTap == null ? card : AppPressable(onTap: onTap, child: card);
  }
}

/// Frosted glass panel. Blurs whatever scrolls behind it, so keep it small (bars, chips, headers).
class GlassPanel extends StatelessWidget {
  const GlassPanel({required this.child, this.padding = const EdgeInsets.all(AppSpace.lg), this.radius = AppRadius.cardAll, super.key});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) {
    final glass = AppGlass.of(context);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: glass.blur, sigmaY: glass.blur),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: glass.tint,
            borderRadius: radius,
            border: Border.all(color: glass.edge),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Sticky bottom bar on frosted glass. Adds the safe area under its content.
class AppBottomBar extends StatelessWidget {
  const AppBottomBar({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      radius: AppRadius.sheetTop,
      padding: EdgeInsets.fromLTRB(AppSpace.screen, AppSpace.md, AppSpace.screen, AppSpace.md + MediaQuery.paddingOf(context).bottom),
      child: child,
    );
  }
}

/// Opens a bottom sheet with the design system shape, handle and motion.
Future<T?> showAppSheet<T>(BuildContext context, {required String title, required Widget child}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheetTop),
    sheetAnimationStyle: AnimationStyle(duration: AppMotion.of(context, AppMotion.sheet), curve: AppMotion.sheetCurve),
    builder: (context) => Padding(
      padding: EdgeInsets.fromLTRB(AppSpace.screen, AppSpace.sm, AppSpace.screen, AppSpace.xl + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: const BoxDecoration(color: AppColors.border, borderRadius: AppRadius.pill),
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          Text(title, style: AppText.heading),
          const SizedBox(height: AppSpace.titleToContent),
          Flexible(child: child),
        ],
      ),
    ),
  );
}

/// Filter or choice chip. Visual height 36, touch area 48.
class AppChip extends StatelessWidget {
  const AppChip({required this.label, required this.selected, required this.onTap, this.icon, this.color = AppColors.primary, super.key});

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppPressable(
      onTap: onTap,
      semanticLabel: label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpace.touch),
        child: Center(
          widthFactor: 1,
          child: AnimatedContainer(
            duration: AppMotion.of(context, AppMotion.small),
            curve: AppMotion.smallCurve,
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
            decoration: BoxDecoration(
              color: selected ? color : AppColors.surface,
              borderRadius: AppRadius.chipAll,
              border: Border.all(color: selected ? color : AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected) ...[const Icon(Icons.check_rounded, size: 16, color: Colors.white), const SizedBox(width: AppSpace.xs)],
                if (!selected && icon != null) ...[Icon(icon, size: 16, color: AppColors.textSecondary), const SizedBox(width: AppSpace.xs)],
                Text(
                  label,
                  style: AppText.caption.copyWith(color: selected ? Colors.white : AppColors.text, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum StatusTone { success, warning, error, info, neutral }

/// Small status label with an icon, so meaning never depends on colour alone.
class StatusBadge extends StatelessWidget {
  const StatusBadge({required this.label, required this.tone, super.key});

  final String label;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final (Color ink, Color wash, IconData icon) = switch (tone) {
      StatusTone.success => (AppColors.success, AppColors.successWash, Icons.check_circle_rounded),
      StatusTone.warning => (AppColors.warning, AppColors.warningWash, Icons.schedule_rounded),
      StatusTone.error => (AppColors.error, AppColors.errorWash, Icons.error_rounded),
      StatusTone.info => (AppColors.primary, AppColors.primaryWash, Icons.info_rounded),
      StatusTone.neutral => (AppColors.textSecondary, AppColors.disabled, Icons.remove_circle_rounded),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm, vertical: AppSpace.xs),
      decoration: BoxDecoration(color: wash, borderRadius: AppRadius.chipAll),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: ink),
          const SizedBox(width: AppSpace.xs),
          Text(
            label,
            style: AppText.caption.copyWith(color: ink, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// Grey block for skeletons. Wrap a whole skeleton layout in one [AppSkeleton.shimmer].
class AppSkeleton extends StatelessWidget {
  const AppSkeleton({this.width, this.height = 12, this.radius = AppRadius.chip, super.key});

  final double? width;
  final double height;
  final double radius;

  static Widget shimmer({required Widget child}) => _Shimmer(child: child);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(color: AppColors.disabled, borderRadius: BorderRadius.circular(radius)),
    );
  }
}

/// Error message with a Retry button.
class ErrorState extends StatelessWidget {
  const ErrorState({
    required this.message,
    required this.onRetry,
    this.title = 'Could not load this',
    this.offline = false,
    this.color = AppColors.primary,
    super.key,
  });

  final String message;
  final VoidCallback onRetry;
  final String title;
  final bool offline;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpace.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: Icon(offline ? Icons.wifi_off_rounded : Icons.cloud_off_rounded, color: color, size: 32),
          ),
          const SizedBox(height: AppSpace.lg),
          Text(offline ? 'You are offline' : title, textAlign: TextAlign.center, style: AppText.heading),
          const SizedBox(height: AppSpace.sm),
          Text(message, textAlign: TextAlign.center, style: AppText.secondary),
          const SizedBox(height: AppSpace.xl),
          AppButton(label: 'Try again', onPressed: onRetry, color: color, icon: Icons.refresh_rounded, expand: false),
        ],
      ),
    );
  }
}

/// A soft shine moving over skeleton blocks while data loads.
class _Shimmer extends StatefulWidget {
  const _Shimmer({required this.child});

  final Widget child;

  @override
  State<_Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<_Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final x = _c.value * 3 - 1;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (rect) => LinearGradient(
            begin: Alignment(x - 1, -0.3),
            end: Alignment(x + 1, 0.3),
            colors: const [AppColors.disabled, AppColors.background, AppColors.disabled],
            stops: const [0.25, 0.5, 0.75],
          ).createShader(rect),
          child: child,
        );
      },
    );
  }
}
