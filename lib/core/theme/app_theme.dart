import 'package:material_ui/material_ui.dart';

abstract final class AppTheme {
  static const brandAccent = Color(0xFFCBF547);
  static const _darkBackground = Color(0xFF000000);
  static const _darkSurface = Color(0xFF1C1C1E);
  static const _darkRaisedSurface = Color(0xFF2C2C2E);
  static const _darkDivider = Color(0xFF38383A);
  static const _darkText = Color(0xFFF5F5F7);
  static const _darkMutedText = Color(0xFFA1A1AA);

  static const _lightBackground = Color(0xFFF5F5F7);
  static const _lightSurface = Color(0xFFFFFFFF);
  static const _lightRaisedSurface = Color(0xFFE5E5EA);
  static const _lightDivider = Color(0xFFD1D1D6);
  static const _lightText = Color(0xFF111113);
  static const _lightMutedText = Color(0xFF52525B);

  static final light = ThemeData(
    useMaterial3: true,
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: brandAccent,
          brightness: Brightness.light,
        ).copyWith(
          primary: brandAccent,
          onPrimary: _darkBackground,
          surface: _lightBackground,
          surfaceContainerLowest: _lightSurface,
          surfaceContainerLow: _lightSurface,
          surfaceContainer: _lightSurface,
          surfaceContainerHigh: _lightRaisedSurface,
          surfaceContainerHighest: _lightRaisedSurface,
          onSurface: _lightText,
          onSurfaceVariant: _lightMutedText,
          outlineVariant: _lightDivider,
        ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: brandAccent,
      foregroundColor: _darkBackground,
    ),
  );

  static final dark = ThemeData(
    useMaterial3: true,
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: brandAccent,
          brightness: Brightness.dark,
        ).copyWith(
          primary: brandAccent,
          onPrimary: _darkBackground,
          surface: _darkBackground,
          surfaceContainerLowest: _darkBackground,
          surfaceContainerLow: _darkSurface,
          surfaceContainer: _darkSurface,
          surfaceContainerHigh: _darkRaisedSurface,
          surfaceContainerHighest: _darkRaisedSurface,
          onSurface: _darkText,
          onSurfaceVariant: _darkMutedText,
          outlineVariant: _darkDivider,
        ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: brandAccent,
      foregroundColor: _darkBackground,
    ),
  );
}
