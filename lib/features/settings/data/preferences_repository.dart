import 'package:material_ui/material_ui.dart';

import '../domain/app_preferences.dart';

abstract interface class PreferencesRepository {
  Future<AppPreferences> load();
  Future<void> saveThemeMode(ThemeMode mode);
  Future<void> saveLocale(Locale? locale);
}

/// Device-local in-memory adapter for Step 2. Preferences never leave the device.
final class LocalMemoryPreferencesRepository implements PreferencesRepository {
  AppPreferences _current = const AppPreferences();

  @override
  Future<AppPreferences> load() async => _current;

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    _current = _current.copyWith(themeMode: mode);
  }

  @override
  Future<void> saveLocale(Locale? locale) async {
    _current = _current.copyWith(locale: locale, clearLocale: locale == null);
  }
}
