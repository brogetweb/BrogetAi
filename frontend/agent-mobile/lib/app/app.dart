import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:beroget_agent/features/auth/presentation/pages/login_page.dart';
import 'package:beroget_agent/app/splash/splash_page.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/core/widgets/toast.dart';
import 'package:beroget_agent/core/widgets/ui.dart';

import 'package:beroget_agent/app/shell/desk_shell.dart';

/// Root widget. Shows the splash, then the desk when signed in or the login screen.
/// Wrapped in a [ProviderScope] by `main.dart`.
class BerogetAgentApp extends ConsumerStatefulWidget {
  const BerogetAgentApp({super.key});

  @override
  ConsumerState<BerogetAgentApp> createState() => _BerogetAgentAppState();
}

class _BerogetAgentAppState extends ConsumerState<BerogetAgentApp> {
  var showSplash = true;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 450), () {
      if (mounted) setState(() => showSplash = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = ref.watch(signedInProvider);
    return MaterialApp(
      title: 'CIBIL Broget AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: paper,
        colorScheme: ColorScheme.fromSeed(seedColor: indigo),
        splashFactory: InkRipple.splashFactory,
        visualDensity: VisualDensity.standard,
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {TargetPlatform.android: CupertinoPageTransitionsBuilder(), TargetPlatform.iOS: CupertinoPageTransitionsBuilder()},
        ),
      ),
      scrollBehavior: const _SmoothScroll(),
      builder: (context, child) {
        return ColoredBox(
          color: const Color(0xFFE7E4DE),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Stack(children: [child ?? const SizedBox.shrink(), const AgentToastHost()]),
            ),
          ),
        );
      },
      home: showSplash
          ? const SplashScreen()
          : signedIn
          ? const DeskShell()
          : const LoginScreen(),
    );
  }
}

class _SmoothScroll extends MaterialScrollBehavior {
  const _SmoothScroll();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
  }
}
