import 'package:flutter/material.dart';
import 'package:quiz_arena/core/theme/app_theme.dart';
import 'package:quiz_arena/core/theme/theme_notifier.dart';
import 'package:quiz_arena/data/local/app_storage.dart';
import 'package:quiz_arena/views/auth/login_screen.dart';
import 'package:quiz_arena/views/home/main_navigation_screen.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, currentMode, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Quiz Arena',
          themeMode: currentMode,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeAnimationDuration: const Duration(milliseconds: 350),
          themeAnimationCurve: Curves.easeInOut,
          // CHANGED: skip the login screen when a user is already saved.
          home: AppStorage.currentEmail != null
              ? const MainNavigationScreen()
              : const LoginScreen(),
        );
      },
    );
  }
}
