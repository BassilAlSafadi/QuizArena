import 'package:flutter/material.dart';
import 'package:quiz_arena/core/theme/app_theme.dart';
import 'package:quiz_arena/core/theme/theme_notifier.dart';
import 'package:quiz_arena/data/local/app_storage.dart';
import 'package:quiz_arena/views/auth/login_screen.dart';
import 'package:quiz_arena/views/home/main_navigation_screen.dart';
import 'package:quiz_arena/views/navigation.dart';
import 'package:quiz_arena/views/splash/splash_screen.dart';

class MyApp extends StatelessWidget {
  /// False while the app is still starting up: the splash screen is shown.
  final bool ready;

  const MyApp({super.key, this.ready = true});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, currentMode, child) {
        return MaterialApp(
          // A new navigator once start-up is done replaces the splash screen.
          key: ValueKey(ready),
          navigatorKey: ready ? navigatorKey : null,
          debugShowCheckedModeBanner: false,
          title: 'Quiz Arena',
          themeMode: currentMode,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeAnimationDuration: const Duration(milliseconds: 350),
          themeAnimationCurve: Curves.easeInOut,
          // Signed-in players and guests skip the login screen.
          home: !ready
              ? const SplashScreen()
              : AppStorage.hasSession
                  ? const MainNavigationScreen()
                  : const LoginScreen(),
        );
      },
    );
  }
}
