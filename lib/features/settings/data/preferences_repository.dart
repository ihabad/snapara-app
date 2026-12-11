import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/app_preferences.dart';

abstract interface class PreferencesRepository {
  Future<AppPreferences> load();
  Future<void> saveThemeMode(ThemeMode mode);
  Future<void> saveLocale(Locale? locale);
  Future<void> saveWeightUnit(WeightUnit unit);
  Future<void> saveLengthUnit(LengthUnit unit);
  Future<void> saveHideWeightTracking(bool hidden);
}

/// Device-local persistent adapter via `app.snapara/preferences`.
/// Keeps non-sensitive theme, language, and display unit settings on-device.
final class AndroidPreferencesRepository implements PreferencesRepository {
  AndroidPreferencesRepository({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('app.snapara/preferences');

  final MethodChannel _channel;

  @override
  Future<AppPreferences> load() async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('load');
      if (raw == null) return const AppPreferences();
      return AppPreferences(
        themeMode: _parseThemeMode(raw['themeMode'] as String?),
        locale: _parseLocale(raw['locale'] as String?),
        weightUnit: WeightUnit.fromStorageKey(raw['weightUnit'] as String?),
        lengthUnit: LengthUnit.fromStorageKey(raw['lengthUnit'] as String?),
        hideWeightTracking: raw['hideWeightTracking'] as bool? ?? false,
      );
    } on MissingPluginException {
      return const AppPreferences();
    } on PlatformException {
      return const AppPreferences();
    }
  }

  @override
  Future<void> saveThemeMode(ThemeMode mode) =>
      _invokeIgnoreMissing('saveThemeMode', {'mode': mode.name});

  @override
  Future<void> saveLocale(Locale? locale) =>
      _invokeIgnoreMissing('saveLocale', {'locale': _encodeLocale(locale)});

  @override
  Future<void> saveWeightUnit(WeightUnit unit) =>
      _invokeIgnoreMissing('saveWeightUnit', {'unit': unit.storageKey});

  @override
  Future<void> saveLengthUnit(LengthUnit unit) =>
      _invokeIgnoreMissing('saveLengthUnit', {'unit': unit.storageKey});

  @override
  Future<void> saveHideWeightTracking(bool hidden) =>
      _invokeIgnoreMissing('saveHideWeightTracking', {'hidden': hidden});

  Future<void> _invokeIgnoreMissing(
    String method,
    Map<String, Object?> arguments,
  ) async {
    try {
      await _channel.invokeMethod<void>(method, arguments);
    } on MissingPluginException {
      // Safe no-op in headless widget tests without platform channels.
    }
  }

  static ThemeMode _parseThemeMode(String? raw) => switch (raw) {
    'dark' => ThemeMode.dark,
    'light' => ThemeMode.light,
    _ => ThemeMode.system,
  };

  static String _encodeLocale(Locale? locale) {
    if (locale == null) return '';
    final country = locale.countryCode;
    return country != null && country.isNotEmpty
        ? '${locale.languageCode}_$country'
        : locale.languageCode;
  }

  static Locale? _parseLocale(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    if (raw == 'pt_BR') return const Locale('pt', 'BR');
    const supportedSingle = {'en', 'es', 'th', 'id', 'vi'};
    if (supportedSingle.contains(raw)) return Locale(raw);
    return null;
  }
}

/// In-memory adapter for unit/widget tests that do not supply a mock channel.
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

  @override
  Future<void> saveWeightUnit(WeightUnit unit) async {
    _current = _current.copyWith(weightUnit: unit);
  }

  @override
  Future<void> saveLengthUnit(LengthUnit unit) async {
    _current = _current.copyWith(lengthUnit: unit);
  }

  @override
  Future<void> saveHideWeightTracking(bool hidden) async {
    _current = _current.copyWith(hideWeightTracking: hidden);
  }
}
