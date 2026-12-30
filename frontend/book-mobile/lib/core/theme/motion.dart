import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Shared motion for the app: page routes, staggered entry, press feedback and loading skeletons.
/// Durations stay short (180 to 450 ms) so screens feel quick, not slow.

const bookEase = Curves.easeOutCubic;
const bookEaseBack = Curves.easeOutBack;

/// Push with a soft slide and fade. Used for every new screen in the bus and hotel flows.
Route<T> bookRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 380),
    reverseTransitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (_, _, _) => page,
    transitionsBuilder: (context, animation, secondary, child) {
      final curved = CurvedAnimation(parent: animation, curve: bookEase, reverseCurve: Curves.easeInCubic);
      final out = CurvedAnimation(parent: secondary, curve: bookEase);
      return SlideTransition(
        position: Tween(begin: Offset.zero, end: const Offset(-0.08, 0)).animate(out),
        child: FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween(begin: const Offset(0.12, 0), end: Offset.zero).animate(curved),
            child: child,
          ),
        ),
      );
    },
  );
}

/// The app-wide transition for MaterialPageRoute pushes (flights, profile and the rest).
class BookPageTransitionsBuilder extends PageTransitionsBuilder {
  const BookPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    final curved = CurvedAnimation(parent: animation, curve: bookEase, reverseCurve: Curves.easeInCubic);
    final out = CurvedAnimation(parent: secondaryAnimation, curve: bookEase);
    return SlideTransition(
      position: Tween(begin: Offset.zero, end: const Offset(-0.06, 0)).animate(out),
      child: FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween(begin: const Offset(0.1, 0), end: Offset.zero).animate(curved),
          child: child,
        ),
      ),
    );
  }
}

/// Fades and lifts its child in once, after [delay]. Give list items rising delays for a stagger.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({required this.child, this.delay = Duration.zero, this.offset = 18, this.duration = const Duration(milliseconds: 460), super.key});

  /// Delay for item [index] in a list, capped so long lists do not wait.
  static Duration stagger(int index, {int stepMs = 55, int maxSteps = 8}) => Duration(milliseconds: stepMs * math.min(index, maxSteps));

  final Widget child;
  final Duration delay;
  final double offset;
  final Duration duration;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.duration);
  late final Animation<double> _t = CurvedAnimation(parent: _c, curve: bookEase);

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _c.forward();
    } else {
      Future.delayed(widget.delay, () {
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
    return AnimatedBuilder(
      animation: _t,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _t.value,
        child: Transform.translate(offset: Offset(0, widget.offset * (1 - _t.value)), child: child),
      ),
    );
  }
}

/// Shrinks a little while pressed and springs back, with a light haptic tap.
class Pressable extends StatefulWidget {
  const Pressable({required this.child, required this.onTap, this.scale = 0.96, this.haptic = true, super.key});

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final bool haptic;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  var _down = false;

  void _set(bool value) {
    if (_down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => _set(true) : null,
      onTapCancel: enabled ? () => _set(false) : null,
      onTapUp: enabled ? (_) => _set(false) : null,
      onTap: enabled
          ? () {
              if (widget.haptic) HapticFeedback.selectionClick();
              widget.onTap!();
            }
          : null,
      child: AnimatedScale(scale: _down ? widget.scale : 1, duration: const Duration(milliseconds: 140), curve: Curves.easeOut, child: widget.child),
    );
  }
}

/// A moving shine over grey blocks while data loads.
class Shimmer extends StatefulWidget {
  const Shimmer({required this.child, super.key});

  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))..repeat();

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
            colors: const [Color(0xFFE8EDF5), Color(0xFFF7F9FC), Color(0xFFE8EDF5)],
            stops: const [0.25, 0.5, 0.75],
          ).createShader(rect),
          child: child,
        );
      },
    );
  }
}

/// A grey rounded block for skeleton layouts.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({this.width, this.height = 12, this.radius = 8, super.key});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(color: const Color(0xFFE8EDF5), borderRadius: BorderRadius.circular(radius)),
    );
  }
}

/// Counts a number up or down smoothly when it changes (prices, totals).
class AnimatedCount extends StatelessWidget {
  const AnimatedCount({required this.value, required this.format, required this.style, super.key});

  final num value;
  final String Function(num) format;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value.toDouble()),
      duration: const Duration(milliseconds: 420),
      curve: bookEase,
      builder: (context, v, _) => Text(format(v), style: style),
    );
  }
}

/// App-wide scrolling: iOS style bounce on every list, no Android glow, so scrolling feels smooth.
class BookScrollBehavior extends MaterialScrollBehavior {
  const BookScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) => const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => child;
}
