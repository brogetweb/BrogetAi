import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// App-wide safety net. Call once in `main()` before `runApp`.
///
/// * Framework errors (build, layout, paint) are printed in debug and logged in release.
/// * Errors from futures and platform callbacks that nobody caught are logged and do not crash the app.
/// * A widget that fails to build shows [AppErrorPanel] instead of a grey or red screen.
///
/// Release logs carry only the error type, never the message, so customer data cannot leak into logs.
void installErrorBoundary() {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    _log('flutter', details.exception);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    _log('async', error);
    return true;
  };
  ErrorWidget.builder = (details) => AppErrorPanel(details: details);
}

void _log(String where, Object error) {
  debugPrint(kReleaseMode ? '[app error] $where: ${error.runtimeType}' : '[app error] $where: $error');
}

/// Shown in place of a widget that threw while building. Works without a Theme or Directionality
/// above it, because it can appear anywhere in the tree.
class AppErrorPanel extends StatelessWidget {
  const AppErrorPanel({required this.details, super.key});

  final FlutterErrorDetails details;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: const Color(0xFFF7F8FA),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(color: Color(0x1A0066FF), shape: BoxShape.circle),
                  child: const Icon(Icons.error_outline_rounded, color: Color(0xFF0066FF), size: 28),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Something went wrong here',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, height: 1.5, fontWeight: FontWeight.w600, color: Color(0xFF14171F), decoration: TextDecoration.none),
                ),
                const SizedBox(height: 8),
                Text(
                  kReleaseMode ? 'Please go back and try again.' : details.exceptionAsString(),
                  textAlign: TextAlign.center,
                  maxLines: 6,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, height: 1.43, fontWeight: FontWeight.w400, color: Color(0xFF5B6270), decoration: TextDecoration.none),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
