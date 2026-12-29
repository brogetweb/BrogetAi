import 'package:flutter/material.dart';
import 'package:broget_book/core/theme/motion.dart';

import 'package:broget_book/app/splash/splash_page.dart';
import 'package:broget_book/core/layout/responsive.dart';
import 'package:broget_book/core/navigation/app_nav.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/widgets/toast.dart';

/// Root widget: theme, navigator, text scaling and the toast layer over every screen.
class BrogetBookApp extends StatelessWidget {
  const BrogetBookApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Book by Broget AI',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const BookScrollBehavior(),
      navigatorKey: bookNavigatorKey,
      theme: bookTheme(),
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(textScaler: BookLayout.clampedTextScaler(context)),
          child: Stack(fit: StackFit.expand, children: [child ?? const SizedBox.shrink(), const BookToastLayer()]),
        );
      },
      home: const SplashPage(),
    );
  }
}
