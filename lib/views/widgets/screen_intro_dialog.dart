import 'package:flutter/material.dart';

/// Animated introduction popup with a waving character, shown the first time
/// a screen is visited. The whole dialog slides up, scales and fades in.
class ScreenIntroDialog extends StatelessWidget {
  final String title;
  final String description;
  final IconData screenIcon;
  final Color accent;

  const ScreenIntroDialog({
    super.key,
    required this.title,
    required this.description,
    required this.screenIcon,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 750),
      curve: Curves.easeOutBack,
      builder: (context, value, child) {
        return Opacity(
          opacity: value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 100 * (1 - value)),
            child: Transform.scale(
              scale: 0.85 + (0.15 * value),
              child: child,
            ),
          ),
        );
      },
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          padding: const EdgeInsets.all(25),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(25),
            border: Border.all(
              color: accent.withValues(alpha: 0.5),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.18),
                blurRadius: 25,
                spreadRadius: 3,
              ),
            ],
          ),
          // Scrolls instead of overflowing on short (landscape) screens.
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _WavingCharacter(accent: accent),
                const SizedBox(height: 22),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.6,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(screenIcon, color: accent, size: 35),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    child: const Text(
                      'LET\'S GO!',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A person icon that tilts while a waving hand bounces in beside it.
class _WavingCharacter extends StatelessWidget {
  final Color accent;

  const _WavingCharacter({required this.accent});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: -0.15, end: 0.15),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeInOut,
      builder: (context, rotation, child) {
        return Transform.rotate(angle: rotation, child: child);
      },
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 115,
            height: 115,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.13),
              shape: BoxShape.circle,
            ),
          ),
          Icon(Icons.person_rounded, size: 85, color: accent),
          Positioned(
            top: 8,
            right: 0,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.5, end: 1.0),
              duration: const Duration(milliseconds: 700),
              curve: Curves.elasticOut,
              builder: (context, scale, child) {
                return Transform.scale(scale: scale, child: child);
              },
              child: const Icon(
                Icons.waving_hand_rounded,
                color: Colors.orange,
                size: 35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
