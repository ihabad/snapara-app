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
  Future<void> saveLockVaultOnAppOpen(bool enabled);
}

abstract interface class BackupAndPrivacyPreferencesStore
    implements PreferencesRepository {
  Future<void> saveLastBackupAt(DateTime? timestamp);
  Future<void> saveBackupReminderEnabled(bool enabled);
  Future<void> saveExportPrivacyDefaults({
    required FacePrivacyMode facePrivacyMode,
    required bool hideIdentityOnExport,
    required bool hideDatesOnExport,
  });
}

abstract interface class NotificationPreferencesStore
    implements PreferencesRepository {
  Future<void> saveDailyCheckInReminder({
    required bool enabled,
    required int hour,
    required int minute,
  });

  Future<void> saveNotificationSettings({
    required bool dailyCheckInEnabled,
    required int dailyCheckInHour,
    required int dailyCheckInMinute,
    required bool backupReminderEnabled,
    required bool weeklyProgressEnabled,
    required bool milestoneAlertsEnabled,
    required bool securityNotificationsEnabled,
  });
}

/// Device-local persistent adapter via `app.snapara/preferences`.
/// Keeps non-sensitive theme, language, and display unit settings on-device.
final class AndroidPreferencesRepository
    implements
        PreferencesRepository,
        BackupAndPrivacyPreferencesStore,
        NotificationPreferencesStore {
  AndroidPreferencesRepository({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('app.snapara/preferences');

  final MethodChannel _channel;

  @override
  Future<AppPreferences> load() async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('load');
      if (raw == null) return const AppPreferences();
      final lastBackupMs = (raw['lastBackupAtMs'] as num?)?.toInt();
      return AppPreferences(
        themeMode: _parseThemeMode(raw['themeMode'] as String?),
        locale: _parseLocale(raw['locale'] as String?),
        weightUnit: WeightUnit.fromStorageKey(raw['weightUnit'] as String?),
        lengthUnit: LengthUnit.fromStorageKey(raw['lengthUnit'] as String?),
        hideWeightTracking: raw['hideWeightTracking'] as bool? ?? false,
        lastBackupAt: lastBackupMs == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(lastBackupMs, isUtc: true),
        backupReminderEnabled: raw['backupReminderEnabled'] as bool? ?? true,
        facePrivacyMode: FacePrivacyMode.fromStorageKey(
          raw['facePrivacyMode'] as String?,
        ),
        hideIdentityOnExport: raw['hideIdentityOnExport'] as bool? ?? false,
        hideDatesOnExport: raw['hideDatesOnExport'] as bool? ?? false,
        dailyCheckInEnabled: raw['dailyCheckInEnabled'] as bool? ?? true,
        dailyCheckInHour: ((raw['dailyCheckInHour'] as num?)?.toInt() ?? 8)
            .clamp(0, 23),
        dailyCheckInMinute: ((raw['dailyCheckInMinute'] as num?)?.toInt() ?? 0)
            .clamp(0, 59),
        weeklyProgressEnabled: raw['weeklyProgressEnabled'] as bool? ?? true,
        milestoneAlertsEnabled: raw['milestoneAlertsEnabled'] as bool? ?? true,
        securityNotificationsEnabled:
            raw['securityNotificationsEnabled'] as bool? ?? true,
        lockVaultOnAppOpen: raw['lockVaultOnAppOpen'] as bool? ?? false,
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

  @override
  Future<void> saveLockVaultOnAppOpen(bool enabled) =>
      _invokeIgnoreMissing('saveLockVaultOnAppOpen', {'enabled': enabled});

  @override
  Future<void> saveLastBackupAt(DateTime? timestamp) =>
      _invokeIgnoreMissing('saveLastBackupAtMs', {
        'timestampMs': timestamp?.toUtc().millisecondsSinceEpoch,
      });

  @override
  Future<void> saveBackupReminderEnabled(bool enabled) =>
      _invokeIgnoreMissing('saveBackupReminderEnabled', {'enabled': enabled});

  @override
  Future<void> saveExportPrivacyDefaults({
    required FacePrivacyMode facePrivacyMode,
    required bool hideIdentityOnExport,
    required bool hideDatesOnExport,
  }) => _invokeIgnoreMissing('saveExportPrivacyDefaults', {
    'facePrivacyMode': facePrivacyMode.storageKey,
    'hideIdentityOnExport': hideIdentityOnExport,
    'hideDatesOnExport': hideDatesOnExport,
  });

  @override
  Future<void> saveDailyCheckInReminder({
    required bool enabled,
    required int hour,
    required int minute,
  }) => _invokeIgnoreMissing('saveDailyCheckInReminder', {
    'enabled': enabled,
    'hour': hour.clamp(0, 23),
    'minute': minute.clamp(0, 59),
  });

  @override
  Future<void> saveNotificationSettings({
    required bool dailyCheckInEnabled,
    required int dailyCheckInHour,
    required int dailyCheckInMinute,
    required bool backupReminderEnabled,
    required bool weeklyProgressEnabled,
    required bool milestoneAlertsEnabled,
    required bool securityNotificationsEnabled,
  }) => _invokeIgnoreMissing('saveNotificationSettings', {
    'dailyCheckInEnabled': dailyCheckInEnabled,
    'dailyCheckInHour': dailyCheckInHour.clamp(0, 23),
    'dailyCheckInMinute': dailyCheckInMinute.clamp(0, 59),
    'backupReminderEnabled': backupReminderEnabled,
    'weeklyProgressEnabled': weeklyProgressEnabled,
    'milestoneAlertsEnabled': milestoneAlertsEnabled,
    'securityNotificationsEnabled': securityNotificationsEnabled,
  });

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
final class LocalMemoryPreferencesRepository
    implements
        PreferencesRepository,
        BackupAndPrivacyPreferencesStore,
        NotificationPreferencesStore {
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

  @override
  Future<void> saveLockVaultOnAppOpen(bool enabled) async {
    _current = _current.copyWith(lockVaultOnAppOpen: enabled);
  }

  @override
  Future<void> saveLastBackupAt(DateTime? timestamp) async {
    _current = _current.copyWith(
      lastBackupAt: timestamp,
      clearLastBackupAt: timestamp == null,
    );
  }

  @override
  Future<void> saveBackupReminderEnabled(bool enabled) async {
    _current = _current.copyWith(backupReminderEnabled: enabled);
  }

  @override
  Future<void> saveExportPrivacyDefaults({
    required FacePrivacyMode facePrivacyMode,
    required bool hideIdentityOnExport,
    required bool hideDatesOnExport,
  }) async {
    _current = _current.copyWith(
      facePrivacyMode: facePrivacyMode,
      hideIdentityOnExport: hideIdentityOnExport,
      hideDatesOnExport: hideDatesOnExport,
    );
  }

  @override
  Future<void> saveDailyCheckInReminder({
    required bool enabled,
    required int hour,
    required int minute,
  }) async {
    _current = _current.copyWith(
      dailyCheckInEnabled: enabled,
      dailyCheckInHour: hour.clamp(0, 23),
      dailyCheckInMinute: minute.clamp(0, 59),
    );
  }

  @override
  Future<void> saveNotificationSettings({
    required bool dailyCheckInEnabled,
    required int dailyCheckInHour,
    required int dailyCheckInMinute,
    required bool backupReminderEnabled,
    required bool weeklyProgressEnabled,
    required bool milestoneAlertsEnabled,
    required bool securityNotificationsEnabled,
  }) async {
    _current = _current.copyWith(
      dailyCheckInEnabled: dailyCheckInEnabled,
      dailyCheckInHour: dailyCheckInHour.clamp(0, 23),
      dailyCheckInMinute: dailyCheckInMinute.clamp(0, 59),
      backupReminderEnabled: backupReminderEnabled,
      weeklyProgressEnabled: weeklyProgressEnabled,
      milestoneAlertsEnabled: milestoneAlertsEnabled,
      securityNotificationsEnabled: securityNotificationsEnabled,
    );
  }
}
