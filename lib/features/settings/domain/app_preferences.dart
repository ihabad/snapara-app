import 'package:material_ui/material_ui.dart';

final class AppPreferences {
  const AppPreferences({this.themeMode = ThemeMode.system, this.locale});

  final ThemeMode themeMode;
  final Locale? locale;

  static const supportedLocales = [
    Locale('en'),
    Locale('es'),
    Locale('th'),
    Locale('id'),
    Locale('vi'),
    Locale('pt', 'BR'),
  ];

  AppPreferences copyWith({
    ThemeMode? themeMode,
    Locale? locale,
    bool clearLocale = false,
  }) => AppPreferences(
    themeMode: themeMode ?? this.themeMode,
    locale: clearLocale ? null : (locale ?? this.locale),
  );
}
