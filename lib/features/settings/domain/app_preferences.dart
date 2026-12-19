import 'package:material_ui/material_ui.dart';

enum MeasurementSystem {
  metric,
  imperial;
}

enum WeightUnit {
  kg('kg'),
  lb('lb'),
  stLb('st_lb'),
  lbOz('lb_oz');

  const WeightUnit(this.storageKey);
  final String storageKey;

  static WeightUnit fromStorageKey(String? raw) => switch (raw) {
    'lb' => WeightUnit.lb,
    'st_lb' => WeightUnit.stLb,
    'lb_oz' => WeightUnit.lbOz,
    _ => WeightUnit.kg,
  };
}

enum LengthUnit {
  cm('cm'),
  inch('in'),
  ftIn('ft_in');

  const LengthUnit(this.storageKey);
  final String storageKey;

  static LengthUnit fromStorageKey(String? raw) => switch (raw) {
    'in' => LengthUnit.inch,
    'ft_in' => LengthUnit.ftIn,
    _ => LengthUnit.cm,
  };
}

enum FacePrivacyMode {
  none('none'),
  blur('blur'),
  pixelate('pixelate'),
  mask('mask');

  const FacePrivacyMode(this.storageKey);
  final String storageKey;

  static FacePrivacyMode fromStorageKey(String? raw) => switch (raw) {
    'blur' => FacePrivacyMode.blur,
    'pixelate' => FacePrivacyMode.pixelate,
    'mask' => FacePrivacyMode.mask,
    _ => FacePrivacyMode.none,
  };
}

enum MirrorExperienceMode {
  avatar('avatar'),
  livePreview('live_preview');

  const MirrorExperienceMode(this.storageKey);
  final String storageKey;

  static MirrorExperienceMode fromStorageKey(String? raw) => switch (raw) {
    'avatar' => MirrorExperienceMode.avatar,
    _ => MirrorExperienceMode.livePreview,
  };
}

final class SnaparaLanguageOption {
  const SnaparaLanguageOption({
    required this.locale,
    required this.nativeName,
    required this.storageCode,
  });

  final Locale locale;
  final String nativeName;
  final String storageCode;
}

final class AppPreferences {
  const AppPreferences({
    this.themeMode = ThemeMode.system,
    this.locale,
    this.weightUnit = WeightUnit.kg,
    this.lengthUnit = LengthUnit.cm,
    this.hideWeightTracking = false,
    this.lastBackupAt,
    this.backupReminderEnabled = true,
    this.facePrivacyMode = FacePrivacyMode.none,
    this.hideIdentityOnExport = false,
    this.hideDatesOnExport = false,
    this.dailyCheckInEnabled = true,
    this.dailyCheckInHour = 8,
    this.dailyCheckInMinute = 0,
    this.progressPhotoReminderEnabled = true,
    this.dailyHabitReminderEnabled = true,
    this.nutritionReminderEnabled = false,
    this.waterReminderEnabled = false,
    this.weeklyProgressEnabled = true,
    this.monthlyRecapReminderEnabled = true,
    this.milestoneAlertsEnabled = true,
    this.securityNotificationsEnabled = true,
    this.lockVaultOnAppOpen = false,
    this.mirrorExperienceMode = MirrorExperienceMode.livePreview,
    this.bodyProfileCompleted = false,
    this.cameraPrivacyAcknowledged = false,
    this.externalAiConsentGranted = false,
  });

  final ThemeMode themeMode;
  final Locale? locale;
  final WeightUnit weightUnit;
  final LengthUnit lengthUnit;
  final bool hideWeightTracking;
  final DateTime? lastBackupAt;
  final bool backupReminderEnabled;
  final FacePrivacyMode facePrivacyMode;
  final bool hideIdentityOnExport;
  final bool hideDatesOnExport;
  final bool dailyCheckInEnabled;
  final int dailyCheckInHour;
  final int dailyCheckInMinute;
  final bool progressPhotoReminderEnabled;
  final bool dailyHabitReminderEnabled;
  final bool nutritionReminderEnabled;
  final bool waterReminderEnabled;
  final bool weeklyProgressEnabled;
  final bool monthlyRecapReminderEnabled;
  final bool milestoneAlertsEnabled;
  final bool securityNotificationsEnabled;

  MeasurementSystem get measurementSystem =>
      (weightUnit == WeightUnit.kg && lengthUnit == LengthUnit.cm)
      ? MeasurementSystem.metric
      : MeasurementSystem.imperial;
  final bool lockVaultOnAppOpen;
  final MirrorExperienceMode mirrorExperienceMode;
  final bool bodyProfileCompleted;
  final bool cameraPrivacyAcknowledged;
  final bool externalAiConsentGranted;

  /// Exact 10 LTR supported languages in native script (Arabic excluded).
  static const languageOptions = <SnaparaLanguageOption>[
    SnaparaLanguageOption(
      locale: Locale('en'),
      nativeName: 'English',
      storageCode: 'en',
    ),
    SnaparaLanguageOption(
      locale: Locale('es'),
      nativeName: 'Español',
      storageCode: 'es',
    ),
    SnaparaLanguageOption(
      locale: Locale('pt'),
      nativeName: 'Português',
      storageCode: 'pt',
    ),
    SnaparaLanguageOption(
      locale: Locale('de'),
      nativeName: 'Deutsch',
      storageCode: 'de',
    ),
    SnaparaLanguageOption(
      locale: Locale('zh'),
      nativeName: '简体中文',
      storageCode: 'zh',
    ),
    SnaparaLanguageOption(
      locale: Locale('vi'),
      nativeName: 'Tiếng Việt',
      storageCode: 'vi',
    ),
    SnaparaLanguageOption(
      locale: Locale('id'),
      nativeName: 'Bahasa Indonesia',
      storageCode: 'id',
    ),
    SnaparaLanguageOption(
      locale: Locale('th'),
      nativeName: 'ภาษาไทย',
      storageCode: 'th',
    ),
    SnaparaLanguageOption(
      locale: Locale('hi'),
      nativeName: 'हिन्दी',
      storageCode: 'hi',
    ),
    SnaparaLanguageOption(
      locale: Locale('fr'),
      nativeName: 'Français',
      storageCode: 'fr',
    ),
  ];

  static const supportedLocales = [
    Locale('en'),
    Locale('es'),
    Locale('pt'),
    Locale('de'),
    Locale('zh'),
    Locale('vi'),
    Locale('id'),
    Locale('th'),
    Locale('hi'),
    Locale('fr'),
  ];

  static const Set<String> supportedLanguageCodes = {
    'en',
    'es',
    'pt',
    'de',
    'zh',
    'vi',
    'id',
    'th',
    'hi',
    'fr',
  };

  /// Auto-detects the first supported LTR device language or falls back to
  /// English (`Locale('en')`). Unsupported languages such as Arabic resolve
  /// deterministically to English.
  static Locale resolveDeviceLocale(List<Locale>? deviceLocales) {
    if (deviceLocales != null) {
      for (final candidate in deviceLocales) {
        final code = candidate.languageCode.toLowerCase();
        if (supportedLanguageCodes.contains(code)) {
          return Locale(code);
        }
      }
    }
    return const Locale('en');
  }

  static String nativeNameForLocale(Locale locale) {
    final code = locale.languageCode.toLowerCase();
    for (final option in languageOptions) {
      if (option.locale.languageCode == code) {
        return option.nativeName;
      }
    }
    return 'English';
  }

  AppPreferences copyWith({
    ThemeMode? themeMode,
    Locale? locale,
    bool clearLocale = false,
    WeightUnit? weightUnit,
    LengthUnit? lengthUnit,
    bool? hideWeightTracking,
    DateTime? lastBackupAt,
    bool clearLastBackupAt = false,
    bool? backupReminderEnabled,
    FacePrivacyMode? facePrivacyMode,
    bool? hideIdentityOnExport,
    bool? hideDatesOnExport,
    bool? dailyCheckInEnabled,
    int? dailyCheckInHour,
    int? dailyCheckInMinute,
    bool? progressPhotoReminderEnabled,
    bool? dailyHabitReminderEnabled,
    bool? nutritionReminderEnabled,
    bool? waterReminderEnabled,
    bool? weeklyProgressEnabled,
    bool? monthlyRecapReminderEnabled,
    bool? milestoneAlertsEnabled,
    bool? securityNotificationsEnabled,
    bool? lockVaultOnAppOpen,
    MirrorExperienceMode? mirrorExperienceMode,
    bool? bodyProfileCompleted,
    bool? cameraPrivacyAcknowledged,
    bool? externalAiConsentGranted,
  }) => AppPreferences(
    themeMode: themeMode ?? this.themeMode,
    locale: clearLocale ? null : (locale ?? this.locale),
    weightUnit: weightUnit ?? this.weightUnit,
    lengthUnit: lengthUnit ?? this.lengthUnit,
    hideWeightTracking: hideWeightTracking ?? this.hideWeightTracking,
    lastBackupAt: clearLastBackupAt ? null : (lastBackupAt ?? this.lastBackupAt),
    backupReminderEnabled: backupReminderEnabled ?? this.backupReminderEnabled,
    facePrivacyMode: facePrivacyMode ?? this.facePrivacyMode,
    hideIdentityOnExport: hideIdentityOnExport ?? this.hideIdentityOnExport,
    hideDatesOnExport: hideDatesOnExport ?? this.hideDatesOnExport,
    dailyCheckInEnabled: dailyCheckInEnabled ?? this.dailyCheckInEnabled,
    dailyCheckInHour: dailyCheckInHour ?? this.dailyCheckInHour,
    dailyCheckInMinute: dailyCheckInMinute ?? this.dailyCheckInMinute,
    progressPhotoReminderEnabled:
        progressPhotoReminderEnabled ?? this.progressPhotoReminderEnabled,
    dailyHabitReminderEnabled:
        dailyHabitReminderEnabled ?? this.dailyHabitReminderEnabled,
    nutritionReminderEnabled:
        nutritionReminderEnabled ?? this.nutritionReminderEnabled,
    waterReminderEnabled: waterReminderEnabled ?? this.waterReminderEnabled,
    weeklyProgressEnabled: weeklyProgressEnabled ?? this.weeklyProgressEnabled,
    monthlyRecapReminderEnabled:
        monthlyRecapReminderEnabled ?? this.monthlyRecapReminderEnabled,
    milestoneAlertsEnabled:
        milestoneAlertsEnabled ?? this.milestoneAlertsEnabled,
    securityNotificationsEnabled:
        securityNotificationsEnabled ?? this.securityNotificationsEnabled,
    lockVaultOnAppOpen: lockVaultOnAppOpen ?? this.lockVaultOnAppOpen,
    mirrorExperienceMode: mirrorExperienceMode ?? this.mirrorExperienceMode,
    bodyProfileCompleted: bodyProfileCompleted ?? this.bodyProfileCompleted,
    cameraPrivacyAcknowledged:
        cameraPrivacyAcknowledged ?? this.cameraPrivacyAcknowledged,
    externalAiConsentGranted:
        externalAiConsentGranted ?? this.externalAiConsentGranted,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppPreferences &&
          themeMode == other.themeMode &&
          locale == other.locale &&
          weightUnit == other.weightUnit &&
          lengthUnit == other.lengthUnit &&
          hideWeightTracking == other.hideWeightTracking &&
          lastBackupAt == other.lastBackupAt &&
          backupReminderEnabled == other.backupReminderEnabled &&
          facePrivacyMode == other.facePrivacyMode &&
          hideIdentityOnExport == other.hideIdentityOnExport &&
          hideDatesOnExport == other.hideDatesOnExport &&
          dailyCheckInEnabled == other.dailyCheckInEnabled &&
          dailyCheckInHour == other.dailyCheckInHour &&
          dailyCheckInMinute == other.dailyCheckInMinute &&
          progressPhotoReminderEnabled == other.progressPhotoReminderEnabled &&
          dailyHabitReminderEnabled == other.dailyHabitReminderEnabled &&
          nutritionReminderEnabled == other.nutritionReminderEnabled &&
          waterReminderEnabled == other.waterReminderEnabled &&
          weeklyProgressEnabled == other.weeklyProgressEnabled &&
          monthlyRecapReminderEnabled == other.monthlyRecapReminderEnabled &&
          milestoneAlertsEnabled == other.milestoneAlertsEnabled &&
          securityNotificationsEnabled == other.securityNotificationsEnabled &&
          lockVaultOnAppOpen == other.lockVaultOnAppOpen &&
          mirrorExperienceMode == other.mirrorExperienceMode &&
          bodyProfileCompleted == other.bodyProfileCompleted &&
          cameraPrivacyAcknowledged == other.cameraPrivacyAcknowledged &&
          externalAiConsentGranted == other.externalAiConsentGranted;

  @override
  int get hashCode => Object.hashAll([
    themeMode,
    locale,
    weightUnit,
    lengthUnit,
    hideWeightTracking,
    lastBackupAt,
    backupReminderEnabled,
    facePrivacyMode,
    hideIdentityOnExport,
    hideDatesOnExport,
    dailyCheckInEnabled,
    dailyCheckInHour,
    dailyCheckInMinute,
    progressPhotoReminderEnabled,
    dailyHabitReminderEnabled,
    nutritionReminderEnabled,
    waterReminderEnabled,
    weeklyProgressEnabled,
    monthlyRecapReminderEnabled,
    milestoneAlertsEnabled,
    securityNotificationsEnabled,
    lockVaultOnAppOpen,
    mirrorExperienceMode,
    bodyProfileCompleted,
    cameraPrivacyAcknowledged,
    externalAiConsentGranted,
  ]);
}
