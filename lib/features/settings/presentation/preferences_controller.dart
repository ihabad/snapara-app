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
  bool _loaded = false;

  bool get loaded => _loaded;
  ThemeMode get themeMode => _preferences.themeMode;
  Locale? get locale => _preferences.locale;
  WeightUnit get weightUnit => _preferences.weightUnit;
  LengthUnit get lengthUnit => _preferences.lengthUnit;
  MeasurementSystem get measurementSystem => _preferences.measurementSystem;
  bool get hideWeightTracking => _preferences.hideWeightTracking;
  DateTime? get lastBackupAt => _preferences.lastBackupAt;
  bool get backupReminderEnabled => _preferences.backupReminderEnabled;
  FacePrivacyMode get facePrivacyMode => _preferences.facePrivacyMode;
  bool get hideIdentityOnExport => _preferences.hideIdentityOnExport;
  bool get hideDatesOnExport => _preferences.hideDatesOnExport;
  bool get dailyCheckInEnabled => _preferences.dailyCheckInEnabled;
  int get dailyCheckInHour => _preferences.dailyCheckInHour;
  int get dailyCheckInMinute => _preferences.dailyCheckInMinute;
  bool get progressPhotoReminderEnabled =>
      _preferences.progressPhotoReminderEnabled;
  bool get dailyHabitReminderEnabled => _preferences.dailyHabitReminderEnabled;
  bool get nutritionReminderEnabled => _preferences.nutritionReminderEnabled;
  bool get waterReminderEnabled => _preferences.waterReminderEnabled;
  bool get weeklyProgressEnabled => _preferences.weeklyProgressEnabled;
  bool get monthlyRecapReminderEnabled =>
      _preferences.monthlyRecapReminderEnabled;
  bool get milestoneAlertsEnabled => _preferences.milestoneAlertsEnabled;
  bool get securityNotificationsEnabled =>
      _preferences.securityNotificationsEnabled;
  bool get lockVaultOnAppOpen => _preferences.lockVaultOnAppOpen;
  MirrorExperienceMode get mirrorExperienceMode =>
      _preferences.mirrorExperienceMode;
  bool get bodyProfileCompleted => _preferences.bodyProfileCompleted;
  bool get cameraPrivacyAcknowledged => _preferences.cameraPrivacyAcknowledged;
  bool get externalAiConsentGranted => _preferences.externalAiConsentGranted;

  Future<void> _load() async {
    final generation = ++_generation;
    try {
      final loaded = await _repository.load();
      if (_disposed || generation != _generation) return;
      _preferences = loaded;
    } catch (_) {
      // Keep default appearance and display settings if local read fails.
    } finally {
      if (!_disposed) {
        _loaded = true;
        notifyListeners();
      }
    }
  }

  Future<void> setThemeMode(ThemeMode mode) => _update(
    changed: mode != _preferences.themeMode,
    next: () => _preferences.copyWith(themeMode: mode),
    persist: () => _repository.saveThemeMode(mode),
  );

  Future<void> setLocale(Locale? locale) => _update(
    changed: locale != _preferences.locale,
    next: () => _preferences.copyWith(
      locale: locale,
      clearLocale: locale == null,
    ),
    persist: () => _repository.saveLocale(locale),
  );

  Future<void> setWeightUnit(WeightUnit unit) => _update(
    changed: unit != _preferences.weightUnit,
    next: () => _preferences.copyWith(weightUnit: unit),
    persist: () => _repository.saveWeightUnit(unit),
  );

  Future<void> setLengthUnit(LengthUnit unit) => _update(
    changed: unit != _preferences.lengthUnit,
    next: () => _preferences.copyWith(lengthUnit: unit),
    persist: () => _repository.saveLengthUnit(unit),
  );

  /// Switches display units between Metric (kg, cm, km, L) and Imperial
  /// (lb, ft/in, mi, fl oz) without modifying any recorded vault data.
  Future<void> setMeasurementSystem(MeasurementSystem system) async {
    final targetWeight =
        system == MeasurementSystem.metric ? WeightUnit.kg : WeightUnit.lb;
    final targetLength =
        system == MeasurementSystem.metric ? LengthUnit.cm : LengthUnit.ftIn;
    await _update(
      changed:
          targetWeight != _preferences.weightUnit ||
          targetLength != _preferences.lengthUnit,
      next: () => _preferences.copyWith(
        weightUnit: targetWeight,
        lengthUnit: targetLength,
      ),
      persist: () async {
        await _repository.saveWeightUnit(targetWeight);
        await _repository.saveLengthUnit(targetLength);
      },
    );
  }

  Future<void> setHideWeightTracking(bool hidden) => _update(
    changed: hidden != _preferences.hideWeightTracking,
    next: () => _preferences.copyWith(hideWeightTracking: hidden),
    persist: () => _repository.saveHideWeightTracking(hidden),
  );

  Future<void> setLockVaultOnAppOpen(bool enabled) => _update(
    changed: enabled != _preferences.lockVaultOnAppOpen,
    next: () => _preferences.copyWith(lockVaultOnAppOpen: enabled),
    persist: () => _repository.saveLockVaultOnAppOpen(enabled),
  );

  Future<void> setMirrorExperienceMode(MirrorExperienceMode mode) => _update(
    changed: mode != _preferences.mirrorExperienceMode,
    next: () => _preferences.copyWith(mirrorExperienceMode: mode),
    persist: () {
      final repo = _repository;
      if (repo is OnboardingPreferencesStore) {
        return repo.saveMirrorExperienceMode(mode);
      }
      return Future.value();
    },
  );

  Future<void> setBodyProfileCompleted(bool completed) => _update(
    changed: completed != _preferences.bodyProfileCompleted,
    next: () => _preferences.copyWith(bodyProfileCompleted: completed),
    persist: () {
      final repo = _repository;
      if (repo is OnboardingPreferencesStore) {
        return repo.saveBodyProfileCompleted(completed);
      }
      return Future.value();
    },
  );

  Future<void> saveCameraConsent({
    required bool privacyAcknowledged,
    required bool externalAiConsentGranted,
  }) => _update(
    changed:
        privacyAcknowledged != _preferences.cameraPrivacyAcknowledged ||
        externalAiConsentGranted != _preferences.externalAiConsentGranted,
    next: () => _preferences.copyWith(
      cameraPrivacyAcknowledged: privacyAcknowledged,
      externalAiConsentGranted: externalAiConsentGranted,
    ),
    persist: () {
      final repo = _repository;
      if (repo is OnboardingPreferencesStore) {
        return repo.saveCameraConsent(
          privacyAcknowledged: privacyAcknowledged,
          externalAiConsentGranted: externalAiConsentGranted,
        );
      }
      return Future.value();
    },
  );

  Future<void> setLastBackupAt(DateTime? timestamp) => _update(
    changed: timestamp != _preferences.lastBackupAt,
    next: () => _preferences.copyWith(
      lastBackupAt: timestamp,
      clearLastBackupAt: timestamp == null,
    ),
    persist: () {
      final repo = _repository;
      if (repo is BackupAndPrivacyPreferencesStore) {
        return repo.saveLastBackupAt(timestamp);
      }
      return Future.value();
    },
  );

  Future<void> setBackupReminderEnabled(bool enabled) => _update(
    changed: enabled != _preferences.backupReminderEnabled,
    next: () => _preferences.copyWith(backupReminderEnabled: enabled),
    persist: () {
      final repo = _repository;
      if (repo is BackupAndPrivacyPreferencesStore) {
        return repo.saveBackupReminderEnabled(enabled);
      }
      return Future.value();
    },
  );

  Future<void> setExportPrivacyDefaults({
    required FacePrivacyMode facePrivacyMode,
    required bool hideIdentityOnExport,
    required bool hideDatesOnExport,
  }) => _update(
    changed:
        facePrivacyMode != _preferences.facePrivacyMode ||
        hideIdentityOnExport != _preferences.hideIdentityOnExport ||
        hideDatesOnExport != _preferences.hideDatesOnExport,
    next: () => _preferences.copyWith(
      facePrivacyMode: facePrivacyMode,
      hideIdentityOnExport: hideIdentityOnExport,
      hideDatesOnExport: hideDatesOnExport,
    ),
    persist: () {
      final repo = _repository;
      if (repo is BackupAndPrivacyPreferencesStore) {
        return repo.saveExportPrivacyDefaults(
          facePrivacyMode: facePrivacyMode,
          hideIdentityOnExport: hideIdentityOnExport,
          hideDatesOnExport: hideDatesOnExport,
        );
      }
      return Future.value();
    },
  );

  Future<void> setDailyCheckInReminder({
    required bool enabled,
    required int hour,
    required int minute,
  }) {
    final safeHour = hour.clamp(0, 23);
    final safeMinute = minute.clamp(0, 59);
    return _update(
      changed:
          enabled != _preferences.dailyCheckInEnabled ||
          safeHour != _preferences.dailyCheckInHour ||
          safeMinute != _preferences.dailyCheckInMinute,
      next: () => _preferences.copyWith(
        dailyCheckInEnabled: enabled,
        dailyCheckInHour: safeHour,
        dailyCheckInMinute: safeMinute,
      ),
      persist: () {
        final repo = _repository;
        if (repo is NotificationPreferencesStore) {
          return repo.saveDailyCheckInReminder(
            enabled: enabled,
            hour: safeHour,
            minute: safeMinute,
          );
        }
        return Future.value();
      },
    );
  }

  Future<void> saveNotificationSettings({
    required bool dailyCheckInEnabled,
    required int dailyCheckInHour,
    required int dailyCheckInMinute,
    required bool backupReminderEnabled,
    required bool weeklyProgressEnabled,
    required bool milestoneAlertsEnabled,
    required bool securityNotificationsEnabled,
    bool? progressPhotoReminderEnabled,
    bool? dailyHabitReminderEnabled,
    bool? nutritionReminderEnabled,
    bool? waterReminderEnabled,
    bool? monthlyRecapReminderEnabled,
  }) {
    final safeHour = dailyCheckInHour.clamp(0, 23);
    final safeMinute = dailyCheckInMinute.clamp(0, 59);
    final nextProgressPhoto =
        progressPhotoReminderEnabled ??
        _preferences.progressPhotoReminderEnabled;
    final nextDailyHabit =
        dailyHabitReminderEnabled ?? _preferences.dailyHabitReminderEnabled;
    final nextNutrition =
        nutritionReminderEnabled ?? _preferences.nutritionReminderEnabled;
    final nextWater = waterReminderEnabled ?? _preferences.waterReminderEnabled;
    final nextMonthlyRecap =
        monthlyRecapReminderEnabled ?? _preferences.monthlyRecapReminderEnabled;
    final changed =
        dailyCheckInEnabled != _preferences.dailyCheckInEnabled ||
        safeHour != _preferences.dailyCheckInHour ||
        safeMinute != _preferences.dailyCheckInMinute ||
        backupReminderEnabled != _preferences.backupReminderEnabled ||
        weeklyProgressEnabled != _preferences.weeklyProgressEnabled ||
        milestoneAlertsEnabled != _preferences.milestoneAlertsEnabled ||
        securityNotificationsEnabled !=
            _preferences.securityNotificationsEnabled ||
        nextProgressPhoto != _preferences.progressPhotoReminderEnabled ||
        nextDailyHabit != _preferences.dailyHabitReminderEnabled ||
        nextNutrition != _preferences.nutritionReminderEnabled ||
        nextWater != _preferences.waterReminderEnabled ||
        nextMonthlyRecap != _preferences.monthlyRecapReminderEnabled;
    return _update(
      changed: changed,
      next: () => _preferences.copyWith(
        dailyCheckInEnabled: dailyCheckInEnabled,
        dailyCheckInHour: safeHour,
        dailyCheckInMinute: safeMinute,
        backupReminderEnabled: backupReminderEnabled,
        weeklyProgressEnabled: weeklyProgressEnabled,
        milestoneAlertsEnabled: milestoneAlertsEnabled,
        securityNotificationsEnabled: securityNotificationsEnabled,
        progressPhotoReminderEnabled: nextProgressPhoto,
        dailyHabitReminderEnabled: nextDailyHabit,
        nutritionReminderEnabled: nextNutrition,
        waterReminderEnabled: nextWater,
        monthlyRecapReminderEnabled: nextMonthlyRecap,
      ),
      persist: () {
        final repo = _repository;
        if (repo is NotificationPreferencesStore) {
          return repo.saveNotificationSettings(
            dailyCheckInEnabled: dailyCheckInEnabled,
            dailyCheckInHour: safeHour,
            dailyCheckInMinute: safeMinute,
            backupReminderEnabled: backupReminderEnabled,
            weeklyProgressEnabled: weeklyProgressEnabled,
            milestoneAlertsEnabled: milestoneAlertsEnabled,
            securityNotificationsEnabled: securityNotificationsEnabled,
            progressPhotoReminderEnabled: nextProgressPhoto,
            dailyHabitReminderEnabled: nextDailyHabit,
            nutritionReminderEnabled: nextNutrition,
            waterReminderEnabled: nextWater,
            monthlyRecapReminderEnabled: nextMonthlyRecap,
          );
        }
        if (repo is BackupAndPrivacyPreferencesStore) {
          return repo.saveBackupReminderEnabled(backupReminderEnabled);
        }
        return Future.value();
      },
    );
  }

  Future<void> _update({
    required bool changed,
    required AppPreferences Function() next,
    required Future<void> Function() persist,
  }) async {
    if (_disposed || !changed) return;
    final generation = ++_generation;
    _preferences = next();
    notifyListeners();
    try {
      await persist();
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
