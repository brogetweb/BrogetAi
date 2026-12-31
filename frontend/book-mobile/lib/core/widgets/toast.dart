import 'dart:async';

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:broget_book/core/theme/app_colors.dart';
import 'package:broget_book/core/theme/app_motion.dart';
import 'package:broget_book/core/theme/app_radius.dart';
import 'package:broget_book/core/theme/app_spacing.dart';
import 'package:broget_book/core/theme/app_theme.dart' show AppGlass;
import 'package:broget_book/core/theme/app_typography.dart';

enum BookToastKind { success, error, info }

class ToastPayload {
  const ToastPayload({required this.id, required this.message, required this.kind, required this.icon, required this.duration});

  final int id;
  final String message;
  final BookToastKind kind;
  final IconData? icon;
  final Duration duration;
}

/// App-wide toast bus. Toasts show above every route and survive navigation.
class BookToasts {
  BookToasts._();

  static final ValueNotifier<ToastPayload?> current = ValueNotifier(null);
  static int _seq = 0;

  static void show(String message, {BookToastKind kind = BookToastKind.info, IconData? icon, Duration? duration}) {
    final text = message.trim();
    if (text.isEmpty) return;
    // Errors stay a little longer, and long messages get more time to read.
    final wait = duration ?? Duration(milliseconds: (kind == BookToastKind.error ? 3600 : 2800) + (text.length > 70 ? 1200 : 0));
    // Light haptic on success only; errors and tips stay quiet.
    if (kind == BookToastKind.success) HapticFeedback.lightImpact();
    current.value = ToastPayload(id: ++_seq, message: text, kind: kind, icon: icon, duration: wait);
  }

  static void success(String message, {IconData? icon}) => show(message, kind: BookToastKind.success, icon: icon ?? Icons.check_circle_rounded);

  static void error(String message, {IconData? icon}) => show(message, kind: BookToastKind.error, icon: icon ?? Icons.error_outline_rounded);

  static void info(String message, {IconData? icon}) => show(message, kind: BookToastKind.info, icon: icon ?? Icons.info_outline_rounded);
}

void showBookToast(BuildContext context, String message, {BookToastKind kind = BookToastKind.info, IconData? icon, Duration? duration}) {
  BookToasts.show(message, kind: kind, icon: icon, duration: duration);
}

void showLoginSuccessToast(BuildContext context, {String? name}) {
  final who = (name ?? '').trim();
  final text = who.isEmpty ? 'Logged in successfully' : 'Welcome back, $who';
  WidgetsBinding.instance.addPostFrameCallback((_) {
    BookToasts.success(text, icon: Icons.login_rounded);
  });
}

void showLogoutSuccessToast(BuildContext context) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    BookToasts.success('Logged out successfully', icon: Icons.logout_rounded);
  });
}

/// Place inside MaterialApp.builder so toasts survive navigation.
class BookToastLayer extends StatelessWidget {
  const BookToastLayer({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ToastPayload?>(
      valueListenable: BookToasts.current,
      builder: (context, payload, _) {
        if (payload == null) return const SizedBox.shrink();
        return _ToastBanner(key: ValueKey(payload.id), payload: payload);
      },
    );
  }
}

class _ToastBanner extends StatefulWidget {
  const _ToastBanner({required this.payload, super.key});

  final ToastPayload payload;

  @override
  State<_ToastBanner> createState() => _ToastBannerState();
}

class _ToastBannerState extends State<_ToastBanner> with TickerProviderStateMixin {
  late final AnimationController motion = AnimationController(vsync: this, duration: AppMotion.page, reverseDuration: AppMotion.small);
  late final AnimationController life = AnimationController(vsync: this, duration: widget.payload.duration);
  late final Animation<Offset> slide = Tween<Offset>(
    begin: const Offset(0, -0.6),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: motion, curve: AppMotion.pageCurve, reverseCurve: Curves.easeInCubic));
  late final Animation<double> fade = CurvedAnimation(parent: motion, curve: AppMotion.smallCurve, reverseCurve: Curves.easeIn);
  var _drag = 0.0;
  var _closing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (motion.status != AnimationStatus.dismissed) return;
    if (AppMotion.reduced(context)) {
      motion.value = 1;
    } else {
      motion.forward();
    }
    life.forward().whenComplete(_dismiss);
  }

  Future<void> _dismiss() async {
    if (!mounted || _closing) return;
    _closing = true;
    if (AppMotion.reduced(context)) {
      motion.value = 0;
    } else {
      await motion.reverse();
    }
    if (!mounted) return;
    if (BookToasts.current.value?.id == widget.payload.id) {
      BookToasts.current.value = null;
    }
  }

  // Holding the toast pauses its timer, so a long message can be read in full.
  void _hold(bool down) {
    if (_closing) return;
    if (down) {
      life.stop();
    } else if (!life.isCompleted) {
      life.forward().whenComplete(_dismiss);
    }
  }

  @override
  void dispose() {
    life.dispose();
    motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (Color accent, Color wash, String title, IconData mark) = switch (widget.payload.kind) {
      BookToastKind.success => (AppColors.success, AppColors.successWash, 'Done', widget.payload.icon ?? Icons.check_circle_rounded),
      BookToastKind.error => (AppColors.error, AppColors.errorWash, 'Please check', widget.payload.icon ?? Icons.error_rounded),
      BookToastKind.info => (AppColors.primary, AppColors.primaryWash, 'Good to know', widget.payload.icon ?? Icons.info_rounded),
    };
    return Positioned(
      top: MediaQuery.paddingOf(context).top + AppSpace.sm,
      left: AppSpace.screen,
      right: AppSpace.screen,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SlideTransition(
            position: slide,
            child: FadeTransition(
              opacity: fade,
              child: GestureDetector(
                onTap: _dismiss,
                onTapDown: (_) => _hold(true),
                onTapCancel: () => _hold(false),
                onVerticalDragStart: (_) => _hold(true),
                onVerticalDragUpdate: (d) => setState(() => _drag = (_drag + d.delta.dy).clamp(-80.0, 8.0)),
                onVerticalDragEnd: (_) {
                  if (_drag < -24) {
                    _dismiss();
                  } else {
                    setState(() => _drag = 0);
                    _hold(false);
                  }
                },
                child: Transform.translate(
                  offset: Offset(0, _drag),
                  child: Semantics(
                    liveRegion: true,
                    label: '$title. ${widget.payload.message}',
                    child: ToastSurface(accent: accent, wash: wash, icon: mark, title: title, message: widget.payload.message, life: life, onClose: _dismiss),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The toast card: frosted glass, status icon, title, message, close button and a time line.
class ToastSurface extends StatelessWidget {
  const ToastSurface({
    required this.accent,
    required this.wash,
    required this.icon,
    required this.title,
    required this.message,
    required this.life,
    required this.onClose,
    super.key,
  });

  final Color accent;
  final Color wash;
  final IconData icon;
  final String title;
  final String message;
  final Animation<double> life;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final glass = AppGlass.of(context);
    return DecoratedBox(
      decoration: const BoxDecoration(borderRadius: AppRadius.cardAll, boxShadow: AppColors.shadow),
      child: ClipRRect(
        borderRadius: AppRadius.cardAll,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: glass.blur, sigmaY: glass.blur),
          child: ColoredBox(
            color: AppColors.surface.withValues(alpha: 0.9),
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpace.md, AppSpace.md, AppSpace.xs, AppSpace.md),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(color: wash, shape: BoxShape.circle),
                          child: Icon(icon, color: accent, size: 20),
                        ),
                        const SizedBox(width: AppSpace.md),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: AppSpace.xs - 2),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(title, style: AppText.label),
                                const SizedBox(height: 2),
                                Text(message, maxLines: 4, overflow: TextOverflow.ellipsis, style: AppText.secondary),
                              ],
                            ),
                          ),
                        ),
                        // Plain tap target: the toast layer sits above the Navigator, so no Tooltip here.
                        Semantics(
                          button: true,
                          label: 'Close',
                          child: InkResponse(
                            onTap: onClose,
                            radius: 22,
                            child: const SizedBox(
                              width: AppSpace.touch,
                              height: AppSpace.touch - AppSpace.sm,
                              child: Icon(Icons.close_rounded, size: 18, color: AppColors.textSecondary),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedBuilder(
                    animation: life,
                    builder: (context, _) => Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: (1 - life.value).clamp(0.0, 1.0),
                        child: Container(height: 3, color: accent),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
