import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Every duration and curve used by the design system. When the phone asks for reduced motion
/// ([MediaQuery.disableAnimationsOf]) the widgets below skip their animation.
abstract final class AppMotion {
  static const press = Duration(milliseconds: 100);
  static const pressScale = 0.98;

  static const small = Duration(milliseconds: 180);
  static const smallCurve = Curves.easeOut;

  static const page = Duration(milliseconds: 280);
  static const pageCurve = Curves.easeOutCubic;

  static const sheet = Duration(milliseconds: 300);
  static const sheetCurve = Curves.easeOutCubic;

  static const entrance = Duration(milliseconds: 280);
  static const entranceCurve = Curves.easeOutCubic;
  static const entranceOffset = 12.0;
  static const stagger = Duration(milliseconds: 40);
  static const staggerItems = 6;

  static bool reduced(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [duration], or zero when the phone asks for reduced motion.
  static Duration of(BuildContext context, Duration duration) => reduced(context) ? Duration.zero : duration;
}

/// Shrinks to 0.98 while pressed (100 ms). Optional light haptic on tap.
class AppPressable extends StatefulWidget {
  const AppPressable({required this.child, required this.onTap, this.haptic = false, this.semanticLabel, super.key});

  final Widget child;
  final VoidCallback? onTap;
  final bool haptic;
  final String? semanticLabel;

  @override
  State<AppPressable> createState() => _AppPressableState();
}

class _AppPressableState extends State<AppPressable> {
  var _down = false;

  void _set(bool value) {
    if (_down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => _set(true) : null,
        onTapCancel: enabled ? () => _set(false) : null,
        onTapUp: enabled ? (_) => _set(false) : null,
        onTap: enabled
            ? () {
                if (widget.haptic) HapticFeedback.lightImpact();
                widget.onTap!();
              }
            : null,
        child: AnimatedScale(
          scale: _down ? AppMotion.pressScale : 1,
          duration: AppMotion.of(context, AppMotion.press),
          curve: AppMotion.smallCurve,
          child: widget.child,
        ),
      ),
    );
  }
}

/// List entrance: fades in and rises 12 px, once. Items after the sixth appear without delay.
class AppEntrance extends StatefulWidget {
  const AppEntrance({required this.child, this.index = 0, super.key});

  final Widget child;
  final int index;

  @override
  State<AppEntrance> createState() => _AppEntranceState();
}

class _AppEntranceState extends State<AppEntrance> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: AppMotion.entrance);
  late final Animation<double> _t = CurvedAnimation(parent: _c, curve: AppMotion.entranceCurve);
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (AppMotion.reduced(context) || widget.index >= AppMotion.staggerItems) {
      _c.value = 1;
      return;
    }
    final wait = AppMotion.stagger * math.max(0, widget.index);
    if (wait == Duration.zero) {
      _c.forward();
    } else {
      Future.delayed(wait, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _t,
      child: AnimatedBuilder(
        animation: _t,
        child: widget.child,
        builder: (context, child) => Transform.translate(offset: Offset(0, AppMotion.entranceOffset * (1 - _t.value)), child: child),
      ),
    );
  }
}
