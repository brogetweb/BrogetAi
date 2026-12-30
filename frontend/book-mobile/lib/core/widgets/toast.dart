import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:broget_book/core/theme/app_theme.dart';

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
    HapticFeedback.lightImpact();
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
  late final AnimationController motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    reverseDuration: const Duration(milliseconds: 200),
  );
  late final AnimationController life = AnimationController(vsync: this, duration: widget.payload.duration);
  late final Animation<Offset> slide = Tween<Offset>(
    begin: const Offset(0, -1.2),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: motion, curve: Curves.easeOutBack, reverseCurve: Curves.easeInCubic));
  late final Animation<double> fade = CurvedAnimation(parent: motion, curve: Curves.easeOut, reverseCurve: Curves.easeIn);
  var _drag = 0.0;
  var _closing = false;

  @override
  void initState() {
    super.initState();
    motion.forward();
    life.forward().whenComplete(_dismiss);
  }

  Future<void> _dismiss() async {
    if (!mounted || _closing) return;
    _closing = true;
    await motion.reverse();
    if (!mounted) return;
    if (BookToasts.current.value?.id == widget.payload.id) {
      BookToasts.current.value = null;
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
    final (Color accent, Color soft, String title, IconData mark) = switch (widget.payload.kind) {
      BookToastKind.success => (const Color(0xFF059669), const Color(0xFFECFDF5), 'Done', widget.payload.icon ?? Icons.check_circle_rounded),
      BookToastKind.error => (const Color(0xFFDC2626), const Color(0xFFFEF2F2), 'Please check', widget.payload.icon ?? Icons.error_outline_rounded),
      BookToastKind.info => (bookBlueBright, bookSoftBlue, 'Good to know', widget.payload.icon ?? Icons.info_outline_rounded),
    };

    final top = MediaQuery.paddingOf(context).top + 10;

    return Positioned(
      top: top,
      left: 16,
      right: 16,
      child: SlideTransition(
        position: slide,
        child: FadeTransition(
          opacity: fade,
          child: GestureDetector(
            onTap: _dismiss,
            onVerticalDragUpdate: (d) => setState(() => _drag = (_drag + d.delta.dy).clamp(-80.0, 12.0)),
            onVerticalDragEnd: (_) {
              if (_drag < -24) {
                _dismiss();
              } else {
                setState(() => _drag = 0);
              }
            },
            child: Transform.translate(
              offset: Offset(0, _drag),
              child: Semantics(
                liveRegion: true,
                label: '$title. ${widget.payload.message}',
                child: Material(
                  color: Colors.white,
                  elevation: 10,
                  shadowColor: const Color(0x550F172A),
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: accent.withValues(alpha: 0.22)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(color: soft, shape: BoxShape.circle),
                                child: Icon(mark, color: accent, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 13, color: bookNavy, height: 1.2),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      widget.payload.message,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 12, color: bookMuted, height: 1.35),
                                    ),
                                  ],
                                ),
                              ),
                              // Plain tap target: the toast layer sits above the Navigator, so no Tooltip here.
                              Semantics(
                                button: true,
                                label: 'Close',
                                child: InkResponse(
                                  onTap: _dismiss,
                                  radius: 20,
                                  child: const Padding(
                                    padding: EdgeInsets.all(8),
                                    child: Icon(Icons.close_rounded, size: 18, color: Color(0xFF94A3B8)),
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
                              widthFactor: 1 - life.value,
                              child: Container(height: 3, color: accent.withValues(alpha: 0.7)),
                            ),
                          ),
                        ),
                      ],
                    ),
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
