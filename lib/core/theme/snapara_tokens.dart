import 'package:material_ui/material_ui.dart';

abstract final class SnaparaSpace {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const gutter = 20.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const pageMaxWidth = 560.0;
  static const minTarget = 48.0;
}

abstract final class SnaparaShape {
  static const control = BorderRadius.all(Radius.circular(12));
  static const surface = BorderRadius.all(Radius.circular(16));
  static const media = BorderRadius.all(Radius.circular(8));
  static const sheet = BorderRadius.vertical(top: Radius.circular(24));
}

extension SnaparaTheme on BuildContext {
  ColorScheme get palette => Theme.of(this).colorScheme;

  Color get accentInk =>
      palette.brightness == Brightness.dark
          ? palette.primary
          : const Color(0xFF3E5900);

  TextStyle get pageTitle => TextStyle(
    color: palette.onSurface,
    fontSize: 34,
    height: 1.12,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.8,
  );

  TextStyle get sectionTitle => TextStyle(
    color: palette.onSurface,
    fontSize: 20,
    height: 1.25,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.15,
  );

  TextStyle get readingText =>
      TextStyle(color: palette.onSurface, fontSize: 16, height: 1.35);

  TextStyle get secondaryText =>
      readingText.copyWith(color: palette.onSurfaceVariant, fontSize: 14);

  TextStyle get metadata => secondaryText.copyWith(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  bool get expandedText => MediaQuery.textScalerOf(this).scale(13) > 19;
}
