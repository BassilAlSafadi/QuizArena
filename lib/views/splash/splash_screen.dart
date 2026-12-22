import 'package:flutter/material.dart';
import 'package:quiz_arena/core/theme/app_colors.dart';
import 'package:quiz_arena/core/theme/app_spacing.dart';

/// Logo with a loading animation, shown while the app starts up.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScaleTransition(
                scale: Tween<double>(begin: 0.92, end: 1.05).animate(
                  CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusL),
                  child: Image.asset(
                    'assets/quiz_arena_logo.jpg',
                    height: 160,
                    errorBuilder: (context, error, stackTrace) =>
                        Icon(Icons.quiz, size: 120, color: context.scheme.primary),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text('QUIZ ARENA', style: context.text.headlineSmall),
              const SizedBox(height: AppSpacing.l),
              const CircularProgressIndicator(),
            ],
          ),
        ),
      ),
    );
  }
}
