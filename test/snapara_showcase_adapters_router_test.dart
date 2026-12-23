import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/features/premium_showcase/data/snapara_showcase_adapters.dart';
import 'package:snapara_app/features/settings/data/preferences_repository.dart';
import 'package:snapara_app/features/settings/domain/app_preferences.dart';
import 'package:snapara_app/features/settings/presentation/preferences_controller.dart';

class _InMemoryPreferencesRepository implements PreferencesRepository {
  AppPreferences _prefs = const AppPreferences();

  @override
  Future<AppPreferences> load() async => _prefs;

  @override
  Future<void> saveHideWeightTracking(bool hidden) async {
    _prefs = _prefs.copyWith(hideWeightTracking: hidden);
  }

  @override
  Future<void> saveLengthUnit(LengthUnit unit) async {
    _prefs = _prefs.copyWith(lengthUnit: unit);
  }

  @override
  Future<void> saveLocale(Locale? locale) async {
    _prefs = _prefs.copyWith(locale: locale, clearLocale: locale == null);
  }

  @override
  Future<void> saveLockVaultOnAppOpen(bool enabled) async {
    _prefs = _prefs.copyWith(lockVaultOnAppOpen: enabled);
  }

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    _prefs = _prefs.copyWith(themeMode: mode);
  }

  @override
  Future<void> saveWeightUnit(WeightUnit unit) async {
    _prefs = _prefs.copyWith(weightUnit: unit);
  }
}

void main() {
  test(
    'VaultLockControllerAdapter blocks enabling vault lock when device lock is unavailable and persists when available',
    () async {
      final prefs = PreferencesController(_InMemoryPreferencesRepository());
      await Future<void>.delayed(Duration.zero);

      final blockedAdapter = VaultLockControllerAdapter(
        preferences: prefs,
        checkDeviceLockAvailable: () async => false,
        readLocalMediaCount: () => 5,
      );

      final blockedResult = await blockedAdapter.setLockOnOpen(true);
      expect(blockedResult, isFalse);
      expect(prefs.lockVaultOnAppOpen, isFalse);

      final allowedAdapter = VaultLockControllerAdapter(
        preferences: prefs,
        checkDeviceLockAvailable: () async => true,
        readLocalMediaCount: () => 5,
      );

      final allowedResult = await allowedAdapter.setLockOnOpen(true);
      expect(allowedResult, isTrue);
      expect(prefs.lockVaultOnAppOpen, isTrue);

      final state = await allowedAdapter.readVaultState();
      expect(state.lockOnOpenEnabled, isTrue);
      expect(state.deviceLockAvailable, isTrue);
      expect(state.localMediaCount, 5);

      prefs.dispose();
    },
  );

  test(
    'ProgressNutritionControllerAdapter returns zeroed summary safely when optional controllers are null',
    () async {
      const adapter = ProgressNutritionControllerAdapter();
      final summary = await adapter.loadSummary();
      expect(summary.totalCheckIns, 0);
      expect(summary.mealsLoggedToday, 0);
      expect(summary.estimatedDailyKcal, 0);
      expect(summary.habitStreakDays, 0);
    },
  );
}
