enum MealSlot {
  breakfast('breakfast'),
  lunch('lunch'),
  dinner('dinner'),
  snack('snack'),
  other('other');

  const MealSlot(this.storageKey);
  final String storageKey;

  static MealSlot fromKey(String? raw) => MealSlot.values.firstWhere(
    (s) => s.storageKey == raw,
    orElse: () => MealSlot.other,
  );
}

enum ActivityKind {
  walk('walk'),
  run('run'),
  strength('strength'),
  mobility('mobility'),
  cycling('cycling'),
  other('other');

  const ActivityKind(this.storageKey);
  final String storageKey;

  static ActivityKind fromKey(String? raw) => ActivityKind.values.firstWhere(
    (a) => a.storageKey == raw,
    orElse: () => ActivityKind.walk,
  );
}

final class NutritionEntry {
  const NutritionEntry({
    required this.id,
    required this.journeyId,
    required this.loggedAt,
    required this.mealSlot,
    this.calories,
    this.proteinTenthsG,
    this.note,
  });

  final String id;
  final String journeyId;
  final DateTime loggedAt;
  final MealSlot mealSlot;
  final int? calories;
  final int? proteinTenthsG;
  final String? note;

  static NutritionEntry fromMap(Map<Object?, Object?> raw) => NutritionEntry(
    id: raw['id']! as String,
    journeyId: raw['journeyId']! as String,
    loggedAt: DateTime.fromMillisecondsSinceEpoch(
      (raw['loggedAt']! as num).toInt(),
    ),
    mealSlot: MealSlot.fromKey(raw['mealSlot'] as String?),
    calories: (raw['calories'] as num?)?.toInt(),
    proteinTenthsG: (raw['proteinTenthsG'] as num?)?.toInt(),
    note: raw['note'] as String?,
  );
}

final class SleepEntry {
  const SleepEntry({
    required this.id,
    required this.journeyId,
    required this.sleepDate,
    required this.durationMinutes,
    required this.quality,
    this.note,
  });

  final String id;
  final String journeyId;
  final DateTime sleepDate;
  final int durationMinutes;
  final int quality;
  final String? note;

  static SleepEntry fromMap(Map<Object?, Object?> raw) => SleepEntry(
    id: raw['id']! as String,
    journeyId: raw['journeyId']! as String,
    sleepDate: DateTime.fromMillisecondsSinceEpoch(
      (raw['sleepDate']! as num).toInt(),
    ),
    durationMinutes: (raw['durationMinutes']! as num).toInt(),
    quality: (raw['quality']! as num).toInt(),
    note: raw['note'] as String?,
  );
}

final class ActivityEntry {
  const ActivityEntry({
    required this.id,
    required this.journeyId,
    required this.loggedAt,
    required this.activityType,
    required this.durationMinutes,
    this.calories,
    this.note,
  });

  final String id;
  final String journeyId;
  final DateTime loggedAt;
  final ActivityKind activityType;
  final int durationMinutes;
  final int? calories;
  final String? note;

  static ActivityEntry fromMap(Map<Object?, Object?> raw) => ActivityEntry(
    id: raw['id']! as String,
    journeyId: raw['journeyId']! as String,
    loggedAt: DateTime.fromMillisecondsSinceEpoch(
      (raw['loggedAt']! as num).toInt(),
    ),
    activityType: ActivityKind.fromKey(raw['activityType'] as String?),
    durationMinutes: (raw['durationMinutes']! as num).toInt(),
    calories: (raw['calories'] as num?)?.toInt(),
    note: raw['note'] as String?,
  );
}

final class HabitItem {
  const HabitItem({
    required this.id,
    required this.journeyId,
    required this.title,
    required this.targetPerDay,
    required this.completedToday,
    required this.archived,
    required this.createdAt,
  });

  final String id;
  final String journeyId;
  final String title;
  final int targetPerDay;
  final int completedToday;
  final bool archived;
  final DateTime createdAt;

  static HabitItem fromMap(Map<Object?, Object?> raw) => HabitItem(
    id: raw['id']! as String,
    journeyId: raw['journeyId']! as String,
    title: raw['title']! as String,
    targetPerDay: (raw['targetPerDay']! as num).toInt(),
    completedToday: (raw['completedToday'] as num?)?.toInt() ?? 0,
    archived: raw['archived'] == true,
    createdAt: DateTime.fromMillisecondsSinceEpoch(
      (raw['createdAt']! as num).toInt(),
    ),
  );
}

final class LifestyleDayData {
  const LifestyleDayData({
    required this.nutrition,
    required this.sleep,
    required this.activities,
    required this.habits,
  });

  final List<NutritionEntry> nutrition;
  final List<SleepEntry> sleep;
  final List<ActivityEntry> activities;
  final List<HabitItem> habits;

  bool get isEmpty =>
      nutrition.isEmpty && sleep.isEmpty && activities.isEmpty && habits.isEmpty;

  static LifestyleDayData fromMap(Map<Object?, Object?> raw) =>
      LifestyleDayData(
        nutrition: [
          for (final item in raw['nutrition'] as List<Object?>? ?? const [])
            if (item is Map<Object?, Object?>) NutritionEntry.fromMap(item),
        ],
        sleep: [
          for (final item in raw['sleep'] as List<Object?>? ?? const [])
            if (item is Map<Object?, Object?>) SleepEntry.fromMap(item),
        ],
        activities: [
          for (final item in raw['activities'] as List<Object?>? ?? const [])
            if (item is Map<Object?, Object?>) ActivityEntry.fromMap(item),
        ],
        habits: [
          for (final item in raw['habits'] as List<Object?>? ?? const [])
            if (item is Map<Object?, Object?>) HabitItem.fromMap(item),
        ],
      );
}
