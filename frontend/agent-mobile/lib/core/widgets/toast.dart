import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/core/theme/app_colors.dart';
import 'package:beroget_agent/core/theme/app_motion.dart';
import 'package:beroget_agent/core/theme/app_radius.dart';
import 'package:beroget_agent/core/theme/app_spacing.dart';
import 'package:beroget_agent/core/theme/app_theme.dart' show AppGlass;
import 'package:beroget_agent/core/theme/app_typography.dart';

/// How long a toast stays. Keep in step with the timer in `AgentStore.showToast`.
const toastLife = Duration(milliseconds: 4500);

/// Shows the store's current toast at the top of every screen. Place it in `MaterialApp.builder`.
/// Toasts slide in and out, can be tapped or swiped up to close, and are read out by screen readers.
class AgentToastHost extends ConsumerWidget {
  const AgentToastHost({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final toast = ref.watch(agentStoreProvider.select((store) => store.toast));
    final reduced = AppMotion.reduced(context);
    return Positioned(
      top: MediaQuery.paddingOf(context).top + AppSpace.sm,
      left: AppSpace.screen,
      right: AppSpace.screen,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: AnimatedSwitcher(
            duration: reduced ? Duration.zero : AppMotion.page,
            reverseDuration: reduced ? Duration.zero : AppMotion.small,
            switchInCurve: AppMotion.pageCurve,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(position: Tween(begin: const Offset(0, -0.6), end: Offset.zero).animate(animation), child: child),
            ),
            layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
            child: toast == null
                ? const SizedBox.shrink(key: ValueKey('none'))
                : _ToastCard(key: ValueKey(toast.id), toast: toast, onClose: () => ref.read(agentStoreProvider).dismissToast()),
          ),
        ),
      ),
    );
  }
}

class _ToastCard extends StatefulWidget {
  const _ToastCard({required this.toast, required this.onClose, super.key});

  final DeskToast toast;
  final VoidCallback onClose;

  @override
  State<_ToastCard> createState() => _ToastCardState();
}

class _ToastCardState extends State<_ToastCard> with SingleTickerProviderStateMixin {
  late final AnimationController life = AnimationController(vsync: this, duration: toastLife)..forward();
  var _drag = 0.0;

  @override
  void initState() {
    super.initState();
    // Light haptic on success only; errors stay quiet.
    if (widget.toast.ok) HapticFeedback.lightImpact();
  }

  @override
  void dispose() {
    life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ok = widget.toast.ok;
    final accent = ok ? AppColors.success : AppColors.error;
    final wash = ok ? AppColors.successWash : AppColors.errorWash;
    final detail = widget.toast.detail;
    final glass = AppGlass.of(context);
    return GestureDetector(
      onTap: widget.onClose,
      onVerticalDragUpdate: (d) => setState(() => _drag = (_drag + d.delta.dy).clamp(-80.0, 8.0)),
      onVerticalDragEnd: (_) {
        if (_drag < -24) {
          widget.onClose();
        } else {
          setState(() => _drag = 0);
        }
      },
      child: Transform.translate(
        offset: Offset(0, _drag),
        child: Semantics(
          liveRegion: true,
          label: detail == null ? widget.toast.title : '${widget.toast.title}. $detail',
          child: DecoratedBox(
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
                                child: Icon(ok ? Icons.check_circle_rounded : Icons.error_rounded, color: accent, size: 20),
                              ),
                              const SizedBox(width: AppSpace.md),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(widget.toast.title, style: AppText.label),
                                      if (detail != null && detail.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(detail, maxLines: 4, overflow: TextOverflow.ellipsis, style: AppText.secondary),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                              Semantics(
                                button: true,
                                label: 'Close',
                                child: InkResponse(
                                  onTap: widget.onClose,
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
          ),
        ),
      ),
    );
  }
}
