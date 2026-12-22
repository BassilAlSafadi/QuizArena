import 'package:flutter/material.dart';
import 'package:quiz_arena/core/theme/app_colors.dart';
import 'package:quiz_arena/core/theme/app_spacing.dart';

/// Light and dark Material 3 themes. All colours and text styles come from here.
class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(
    brightness: Brightness.light,
    seed: const Color(0xFF7040C8),
    surface: const Color(0xFFF7F5FC),
    background: const Color(0xFFF3F1F8),
    appBar: const Color(0xFFF3F1F8),
    field: Colors.white,
    colors: AppColors.light,
  );

  static ThemeData dark() => _build(
    brightness: Brightness.dark,
    seed: const Color(0xFF9B72F2),
    surface: const Color(0xFF1B1E30),
    background: const Color(0xFF101322),
    appBar: const Color(0xFF1B1E30),
    field: const Color(0xFF292D42),
    colors: AppColors.dark,
  );

  static ThemeData _build({
    required Brightness brightness,
    required Color seed,
    required Color surface,
    required Color background,
    required Color appBar,
    required Color field,
    required AppColors colors,
  }) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      surface: surface,
    );

    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusS),
          borderSide: BorderSide(color: color, width: width),
        );

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusS),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      extensions: [colors],
      scaffoldBackgroundColor: background,
      cardColor: surface,
      textTheme: _textTheme(scheme),
      appBarTheme: AppBarTheme(
        backgroundColor: appBar,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: AppSpacing.s),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusM),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size(64, 50),
          shape: buttonShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: buttonShape,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: field,
        hintStyle: TextStyle(color: scheme.onSurfaceVariant),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.m,
          vertical: AppSpacing.m,
        ),
        border: border(scheme.outlineVariant),
        enabledBorder: border(scheme.outlineVariant),
        focusedBorder: border(scheme.primary, 1.6),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      // Five tabs share a phone's width, so their labels need tight spacing
      // to stay on one line.
      navigationBarTheme: NavigationBarThemeData(
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
            color: scheme.onSurface,
          ),
        ),
      ),
    );
  }

  static TextTheme _textTheme(ColorScheme scheme) {
    TextStyle style(double size, [FontWeight weight = FontWeight.normal]) =>
        TextStyle(fontSize: size, fontWeight: weight, color: scheme.onSurface);

    return TextTheme(
      displaySmall: style(46, FontWeight.bold),
      headlineMedium: style(26, FontWeight.bold),
      headlineSmall: style(23, FontWeight.bold),
      titleLarge: style(20, FontWeight.bold),
      titleMedium: style(16, FontWeight.bold),
      titleSmall: style(14, FontWeight.bold),
      bodyLarge: style(16),
      bodyMedium: style(14),
      bodySmall: style(12).copyWith(color: scheme.onSurfaceVariant),
      labelLarge: style(14, FontWeight.bold),
      labelMedium: style(
        13,
        FontWeight.bold,
      ).copyWith(color: scheme.primary, letterSpacing: 1.2),
      labelSmall: style(11).copyWith(color: scheme.onSurfaceVariant),
    );
  }
}
