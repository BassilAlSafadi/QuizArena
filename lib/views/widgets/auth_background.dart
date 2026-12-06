import 'package:flutter/material.dart';
import 'package:quiz_arena/core/theme/theme_notifier.dart';
import 'package:quiz_arena/views/widgets/theme_toggle_button.dart';

class AuthBackground extends StatelessWidget {
  final Widget child;

  const AuthBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, currentMode, _) {
        final isDark = currentMode == ThemeMode.dark;
        final scheme = Theme.of(context).colorScheme;

        return Scaffold(
          backgroundColor:
          isDark ? const Color(0xFF101322) : const Color(0xFFF3F1F8),
          body: Stack(
            children: [
              Positioned.fill(
                child: Opacity(
                  opacity: isDark ? 0.13 : 0.07,
                  child: Image.asset(
                    'assets/quiz_arena_logo.jpg',
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return const SizedBox.shrink();
                    },
                  ),
                ),
              ),
              Positioned.fill(
                child: ColoredBox(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.42)
                      : const Color(0xFFF3F1F8).withValues(alpha: 0.72),
                ),
              ),
              SafeArea(
                child: Stack(
                  children: [
                    child,
                    Positioned(
                      top: 4,
                      right: 12,
                      child: Material(
                        color: scheme.surface.withValues(alpha: 0.85),
                        shape: const CircleBorder(),
                        child: const ThemeToggleButton(),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
