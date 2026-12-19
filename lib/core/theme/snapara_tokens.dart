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
  static const card = BorderRadius.all(Radius.circular(20));
  static const media = BorderRadius.all(Radius.circular(8));
  static const sheet = BorderRadius.vertical(top: Radius.circular(24));
  static const pill = BorderRadius.all(Radius.circular(999));
}

extension SnaparaTheme on BuildContext {
  ColorScheme get palette => Theme.of(this).colorScheme;

  bool get isDark => palette.brightness == Brightness.dark;

  Color get accentInk => isDark ? palette.primary : const Color(0xFF3A5400);

  Color get successInk =>
      isDark ? const Color(0xFF30D158) : const Color(0xFF1F7A36);

  Color get warningInk =>
      isDark ? const Color(0xFFFFD60A) : const Color(0xFF9A5B00);

  Color get hairlineColor =>
      palette.outlineVariant.withValues(alpha: isDark ? 0.65 : 0.85);

  List<BoxShadow> get subtleCardShadow => isDark
      ? const []
      : const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ];

  TextStyle get displayTitle => TextStyle(
    color: palette.onSurface,
    fontSize: 34,
    height: 1.12,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.8,
  );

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
    letterSpacing: -0.2,
  );

  TextStyle get cardTitle => TextStyle(
    color: palette.onSurface,
    fontSize: 17,
    height: 1.3,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.15,
  );

  TextStyle get readingText => TextStyle(
    color: palette.onSurface,
    fontSize: 16,
    height: 1.38,
    letterSpacing: -0.1,
  );

  TextStyle get secondaryText =>
      readingText.copyWith(color: palette.onSurfaceVariant, fontSize: 14);

  TextStyle get buttonLabel => TextStyle(
    color: palette.onSurface,
    fontSize: 16,
    height: 1.25,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
  );

  TextStyle get metadata => secondaryText.copyWith(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  bool get expandedText => MediaQuery.textScalerOf(this).scale(13) > 19;
}
