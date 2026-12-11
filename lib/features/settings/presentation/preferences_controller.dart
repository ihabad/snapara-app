import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/preferences_repository.dart';
import '../domain/app_preferences.dart';

final class PreferencesController extends ChangeNotifier {
  PreferencesController(this._repository) {
    unawaited(_load());
  }

  final PreferencesRepository _repository;
  AppPreferences _preferences = const AppPreferences();
  int _generation = 0;
  bool _disposed = false;

  ThemeMode get themeMode => _preferences.themeMode;
  Locale? get locale => _preferences.locale;

  Future<void> _load() async {
    final generation = ++_generation;
    try {
      final loaded = await _repository.load();
      if (_disposed || generation != _generation) return;
      _preferences = loaded;
      notifyListeners();
    } catch (_) {
      // Keep default system appearance and device locale if local read fails.
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_disposed || mode == _preferences.themeMode) return;
    final generation = ++_generation;
    _preferences = _preferences.copyWith(themeMode: mode);
    notifyListeners();
    try {
      await _repository.saveThemeMode(mode);
    } catch (_) {
      if (_disposed || generation != _generation) return;
    }
  }

  Future<void> setLocale(Locale? locale) async {
    if (_disposed || locale == _preferences.locale) return;
    final generation = ++_generation;
    _preferences = _preferences.copyWith(
      locale: locale,
      clearLocale: locale == null,
    );
    notifyListeners();
    try {
      await _repository.saveLocale(locale);
    } catch (_) {
      if (_disposed || generation != _generation) return;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
