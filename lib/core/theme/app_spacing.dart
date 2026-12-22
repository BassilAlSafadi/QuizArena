/// Spacing and corner-radius scale of the app. Widgets take paddings, gaps and
/// radii from here instead of writing their own numbers.
class AppSpacing {
  AppSpacing._();

  static const double xxs = 4;
  static const double xs = 8;
  static const double s = 12;
  static const double m = 16;
  static const double l = 20;
  static const double xl = 24;
  static const double xxl = 32;

  static const double radiusS = 12;
  static const double radiusM = 16;
  static const double radiusL = 22;

  /// Screens at least this wide use the tablet / landscape layout.
  static const double wideBreakpoint = 600;

  /// Content is not stretched beyond this width on large screens.
  static const double contentMaxWidth = 760;
}
