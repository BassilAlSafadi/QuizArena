import 'package:flutter/material.dart';

/// Colours the Material [ColorScheme] has no slot for (right/wrong answers,
/// medals, the purple hero cards). Read them with `context.colors`.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  final Color success;
  final Color warning;
  final Color danger;
  final Color gold;
  final Color silver;
  final Color bronze;
  final Color info;
  final Color accent;
  final Color heroStart;
  final Color heroEnd;
  final Color onHero;

  const AppColors({
    required this.success,
    required this.warning,
    required this.danger,
    required this.gold,
    required this.silver,
    required this.bronze,
    required this.info,
    required this.accent,
    required this.heroStart,
    required this.heroEnd,
    required this.onHero,
  });

  static const light = AppColors(
    success: Color(0xFF2E7D32),
    warning: Color(0xFFD97706),
    danger: Color(0xFFC62828),
    gold: Color(0xFFE0A100),
    silver: Color(0xFF8A93A3),
    bronze: Color(0xFFB0702C),
    info: Color(0xFF2563EB),
    accent: Color(0xFFC2185B),
    heroStart: Color(0xFF7028E4),
    heroEnd: Color(0xFF3F1D8B),
    onHero: Color(0xFFFFFFFF),
  );

  static const dark = AppColors(
    success: Color(0xFF66BB6A),
    warning: Color(0xFFFFB74D),
    danger: Color(0xFFEF5350),
    gold: Color(0xFFFFC107),
    silver: Color(0xFFB0B7C3),
    bronze: Color(0xFFCD7F32),
    info: Color(0xFF60A5FA),
    accent: Color(0xFFF472B6),
    heroStart: Color(0xFF7028E4),
    heroEnd: Color(0xFF3F1D8B),
    onHero: Color(0xFFFFFFFF),
  );

  LinearGradient get hero => LinearGradient(
    colors: [heroStart, heroEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      success: mix(success, other.success),
      warning: mix(warning, other.warning),
      danger: mix(danger, other.danger),
      gold: mix(gold, other.gold),
      silver: mix(silver, other.silver),
      bronze: mix(bronze, other.bronze),
      info: mix(info, other.info),
      accent: mix(accent, other.accent),
      heroStart: mix(heroStart, other.heroStart),
      heroEnd: mix(heroEnd, other.heroEnd),
      onHero: mix(onHero, other.onHero),
    );
  }
}

extension AppThemeContext on BuildContext {
  AppColors get colors {
    final theme = Theme.of(this);
    return theme.extension<AppColors>() ??
        (theme.brightness == Brightness.dark ? AppColors.dark : AppColors.light);
  }

  ColorScheme get scheme => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
}
