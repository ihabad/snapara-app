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

final class AppPreferences {
  const AppPreferences({
    this.themeMode = ThemeMode.system,
    this.locale,
    this.weightUnit = WeightUnit.kg,
    this.lengthUnit = LengthUnit.cm,
    this.hideWeightTracking = false,
  });

  final ThemeMode themeMode;
  final Locale? locale;
  final WeightUnit weightUnit;
  final LengthUnit lengthUnit;
  final bool hideWeightTracking;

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
  }) => AppPreferences(
    themeMode: themeMode ?? this.themeMode,
    locale: clearLocale ? null : (locale ?? this.locale),
    weightUnit: weightUnit ?? this.weightUnit,
    lengthUnit: lengthUnit ?? this.lengthUnit,
    hideWeightTracking: hideWeightTracking ?? this.hideWeightTracking,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppPreferences &&
          themeMode == other.themeMode &&
          locale == other.locale &&
          weightUnit == other.weightUnit &&
          lengthUnit == other.lengthUnit &&
          hideWeightTracking == other.hideWeightTracking;

  @override
  int get hashCode => Object.hash(
    themeMode,
    locale,
    weightUnit,
    lengthUnit,
    hideWeightTracking,
  );
}
