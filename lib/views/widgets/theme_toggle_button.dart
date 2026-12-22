import 'package:flutter/material.dart';
import 'package:quiz_arena/core/theme/app_colors.dart';
import 'package:quiz_arena/core/theme/theme_notifier.dart';

class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, currentMode, child) {
        final isDark = currentMode == ThemeMode.system
            ? Theme.of(context).brightness == Brightness.dark
            : currentMode == ThemeMode.dark;

        return IconButton(
          tooltip: isDark ? 'Bright Mode' : 'Dark Mode',
          icon: Icon(
            isDark ? Icons.light_mode : Icons.dark_mode,
            color: isDark ? context.colors.gold : context.scheme.primary,
          ),
          // AppStorage saves the choice, so it survives a restart.
          onPressed: () {
            themeNotifier.value = isDark ? ThemeMode.light : ThemeMode.dark;
          },
        );
      },
    );
  }
}
