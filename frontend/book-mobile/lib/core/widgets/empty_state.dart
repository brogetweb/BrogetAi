import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/theme/motion.dart';
import 'package:broget_book/core/utils/errors.dart';

/// Friendly full-screen message for "nothing here", "no results" and "something failed".
///
/// A soft animated picture, a clear title, one line of help and up to two actions.
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.icon,
    required this.title,
    required this.message,
    required this.color,
    this.action,
    this.onAction,
    this.secondaryAction,
    this.onSecondary,
    this.compact = false,
    super.key,
  });

  /// Ready-made error state: offline picture for network problems, a readable message, and Try again.
  factory EmptyState.error(
    Object error, {
    required Color color,
    required VoidCallback onRetry,
    String title = 'Could not load this',
    bool compact = false,
    Key? key,
  }) {
    final offline = isOfflineError(error);
    return EmptyState(
      key: key,
      icon: offline ? Icons.wifi_off_rounded : Icons.cloud_off_rounded,
      title: offline ? 'You are offline' : title,
      message: friendlyError(error),
      color: color,
      action: 'Try again',
      onAction: onRetry,
      compact: compact,
    );
  }

  final IconData icon;
  final String title;
  final String message;
  final Color color;
  final String? action;
  final VoidCallback? onAction;
  final String? secondaryAction;
  final VoidCallback? onSecondary;

  /// Smaller picture and spacing, for use inside a card or a short section.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 92.0 : 132.0;
    return FadeSlideIn(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 28, vertical: compact ? 16 : 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Picture(icon: icon, color: color, size: size),
            SizedBox(height: compact ? 12 : 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: compact ? 15 : 18, color: bookNavy, height: 1.25),
            ),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 13, color: bookMuted, height: 1.45),
              ),
            ),
            if (action != null) ...[
              SizedBox(height: compact ? 14 : 22),
              Pressable(
                onTap: onAction,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 170),
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [color, Color.lerp(color, Colors.black, 0.18)!]),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [BoxShadow(color: color.withValues(alpha: 0.32), blurRadius: 18, offset: const Offset(0, 8))],
                  ),
                  child: Text(
                    action!,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 14, color: Colors.white),
                  ),
                ),
              ),
            ],
            if (secondaryAction != null) ...[
              const SizedBox(height: 6),
              TextButton(
                onPressed: onSecondary,
                style: TextButton.styleFrom(foregroundColor: color),
                child: Text(secondaryAction!, style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 13)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Icon in a gradient disc, with a slow breathing halo and two floating dots.
class _Picture extends StatefulWidget {
  const _Picture({required this.icon, required this.color, required this.size});

  final IconData icon;
  final Color color;
  final double size;

  @override
  State<_Picture> createState() => _PictureState();
}

class _PictureState extends State<_Picture> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Respect "reduce motion" and stay still in tests.
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(count: 4);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final color = widget.color;
    return SizedBox(
      width: s,
      height: s,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          final wave = math.sin(t * 2 * math.pi);
          return Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: s * (0.92 + 0.08 * wave),
                height: s * (0.92 + 0.08 * wave),
                decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: 0.07)),
              ),
              Container(
                width: s * 0.72,
                height: s * 0.72,
                decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: 0.10)),
              ),
              Transform.translate(
                offset: Offset(0, -3 * wave),
                child: Container(
                  width: s * 0.5,
                  height: s * 0.5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color.withValues(alpha: 0.85), color]),
                    boxShadow: [BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 18, offset: const Offset(0, 8))],
                  ),
                  child: Icon(widget.icon, size: s * 0.24, color: Colors.white),
                ),
              ),
              Positioned(top: s * 0.14, right: s * (0.16 + 0.02 * wave), child: _dot(color, s * 0.07, 0.55)),
              Positioned(bottom: s * (0.18 - 0.02 * wave), left: s * 0.12, child: _dot(bookOrange, s * 0.05, 0.7)),
            ],
          );
        },
      ),
    );
  }

  Widget _dot(Color c, double d, double a) => Container(
    width: d,
    height: d,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: c.withValues(alpha: a),
    ),
  );
}
