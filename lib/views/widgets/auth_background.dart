import 'package:flutter/material.dart';
import 'package:quiz_arena/views/widgets/theme_toggle_button.dart';

class AuthBackground extends StatelessWidget {
  final Widget child;

  const AuthBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final background = theme.scaffoldBackgroundColor;

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: isDark ? 0.13 : 0.07,
              child: Image.asset(
                'assets/quiz_arena_logo.jpg',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.shrink(),
              ),
            ),
          ),
          Positioned.fill(
            child: ColoredBox(
              color: background.withValues(alpha: isDark ? 0.42 : 0.72),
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
                    color: theme.colorScheme.surface.withValues(alpha: 0.85),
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
  }
}
