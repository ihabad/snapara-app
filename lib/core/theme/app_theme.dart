import 'package:material_ui/material_ui.dart';

abstract final class AppTheme {
  static const brandAccent = Color(0xFFCBF547);
  static const pureBlack = Color(0xFF000000);
  static const pureWhite = Color(0xFFFFFFFF);

  static const _darkBackground = pureBlack;
  static const _darkSurfaceLow = Color(0xFF121214);
  static const _darkSurface = Color(0xFF1C1C1E);
  static const _darkRaisedSurface = Color(0xFF2C2C2E);
  static const _darkHighestSurface = Color(0xFF3A3A3C);
  static const _darkDivider = Color(0xFF38383A);
  static const _darkText = pureWhite;
  static const _darkMutedText = Color(0xFFA1A1AA);
  static const _darkError = Color(0xFFFF453A);

  static const _lightBackground = Color(0xFFF5F5F7);
  static const _lightSurface = pureWhite;
  static const _lightRaisedSurface = Color(0xFFEFEFF4);
  static const _lightHighestSurface = Color(0xFFE5E5EA);
  static const _lightDivider = Color(0xFFD1D1D6);
  static const _lightText = pureBlack;
  static const _lightMutedText = Color(0xFF52525B);
  static const _lightError = Color(0xFFD70015);

  static TextTheme _buildTextTheme(Color primaryText, Color secondaryText) =>
      TextTheme(
        displayLarge: TextStyle(
          color: primaryText,
          fontSize: 34,
          height: 1.12,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.8,
        ),
        headlineMedium: TextStyle(
          color: primaryText,
          fontSize: 26,
          height: 1.18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        titleLarge: TextStyle(
          color: primaryText,
          fontSize: 20,
          height: 1.25,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
        titleMedium: TextStyle(
          color: primaryText,
          fontSize: 17,
          height: 1.3,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.15,
        ),
        bodyLarge: TextStyle(
          color: primaryText,
          fontSize: 16,
          height: 1.38,
          fontWeight: FontWeight.w400,
          letterSpacing: -0.1,
        ),
        bodyMedium: TextStyle(
          color: secondaryText,
          fontSize: 14,
          height: 1.4,
          fontWeight: FontWeight.w400,
        ),
        labelLarge: TextStyle(
          color: primaryText,
          fontSize: 16,
          height: 1.25,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.1,
        ),
        labelSmall: TextStyle(
          color: secondaryText,
          fontSize: 12,
          height: 1.33,
          fontWeight: FontWeight.w500,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      );

  static final light = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: _lightBackground,
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: brandAccent,
          brightness: Brightness.light,
        ).copyWith(
          primary: brandAccent,
          onPrimary: pureBlack,
          surface: _lightBackground,
          surfaceContainerLowest: _lightSurface,
          surfaceContainerLow: _lightSurface,
          surfaceContainer: _lightSurface,
          surfaceContainerHigh: _lightRaisedSurface,
          surfaceContainerHighest: _lightHighestSurface,
          onSurface: _lightText,
          onSurfaceVariant: _lightMutedText,
          outlineVariant: _lightDivider,
          error: _lightError,
          onError: pureWhite,
        ),
    textTheme: _buildTextTheme(_lightText, _lightMutedText),
    dividerTheme: const DividerThemeData(
      color: _lightDivider,
      thickness: 0.5,
      space: 1,
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: brandAccent,
      foregroundColor: pureBlack,
    ),
  );

  static final dark = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: _darkBackground,
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: brandAccent,
          brightness: Brightness.dark,
        ).copyWith(
          primary: brandAccent,
          onPrimary: pureBlack,
          surface: _darkBackground,
          surfaceContainerLowest: _darkBackground,
          surfaceContainerLow: _darkSurfaceLow,
          surfaceContainer: _darkSurface,
          surfaceContainerHigh: _darkRaisedSurface,
          surfaceContainerHighest: _darkHighestSurface,
          onSurface: _darkText,
          onSurfaceVariant: _darkMutedText,
          outlineVariant: _darkDivider,
          error: _darkError,
          onError: pureBlack,
        ),
    textTheme: _buildTextTheme(_darkText, _darkMutedText),
    dividerTheme: const DividerThemeData(
      color: _darkDivider,
      thickness: 0.5,
      space: 1,
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: brandAccent,
      foregroundColor: pureBlack,
    ),
  );
}
