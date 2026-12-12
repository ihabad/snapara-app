import 'package:material_ui/material_ui.dart';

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
    this.weeklyProgressEnabled = true,
    this.milestoneAlertsEnabled = true,
    this.securityNotificationsEnabled = true,
    this.lockVaultOnAppOpen = false,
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
  final bool weeklyProgressEnabled;
  final bool milestoneAlertsEnabled;
  final bool securityNotificationsEnabled;
  final bool lockVaultOnAppOpen;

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
    bool? weeklyProgressEnabled,
    bool? milestoneAlertsEnabled,
    bool? securityNotificationsEnabled,
    bool? lockVaultOnAppOpen,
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
    weeklyProgressEnabled: weeklyProgressEnabled ?? this.weeklyProgressEnabled,
    milestoneAlertsEnabled:
        milestoneAlertsEnabled ?? this.milestoneAlertsEnabled,
    securityNotificationsEnabled:
        securityNotificationsEnabled ?? this.securityNotificationsEnabled,
    lockVaultOnAppOpen: lockVaultOnAppOpen ?? this.lockVaultOnAppOpen,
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
          weeklyProgressEnabled == other.weeklyProgressEnabled &&
          milestoneAlertsEnabled == other.milestoneAlertsEnabled &&
          securityNotificationsEnabled == other.securityNotificationsEnabled &&
          lockVaultOnAppOpen == other.lockVaultOnAppOpen;

  @override
  int get hashCode => Object.hash(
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
    weeklyProgressEnabled,
    milestoneAlertsEnabled,
    securityNotificationsEnabled,
    lockVaultOnAppOpen,
  );
}
