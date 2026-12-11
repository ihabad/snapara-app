import '../../private_storage/data/android_private_vault.dart';
import '../../timeline/domain/timeline_event.dart';
import '../domain/lifestyle_entry.dart';

abstract interface class LifestyleRepository {
  Future<LifestyleDayData> loadDay({
    required String journeyId,
    required DateTime day,
  });
  Future<List<SleepEntry>> listSleepRange({
    required String journeyId,
    required DateTime start,
    required DateTime endExclusive,
  });
  Future<String> saveNutrition({
    String? id,
    required String journeyId,
    required DateTime loggedAt,
    required MealSlot mealSlot,
    int? calories,
    int? proteinTenthsG,
    String? note,
  });
  Future<void> deleteNutrition(String id);
  Future<String> saveSleep({
    String? id,
    required String journeyId,
    required DateTime sleepDate,
    required int durationMinutes,
    required int quality,
    String? note,
  });
  Future<void> deleteSleep(String id);
  Future<String> saveActivity({
    String? id,
    required String journeyId,
    required DateTime loggedAt,
    required ActivityKind activityType,
    required int durationMinutes,
    int? calories,
    String? note,
  });
  Future<void> deleteActivity(String id);
  Future<String> createHabit({
    required String journeyId,
    required String title,
    required int targetPerDay,
  });
  Future<void> archiveHabit(String id);
  Future<void> setHabitCount({
    required String habitId,
    required DateTime day,
    required int completedCount,
  });
}

final class VaultLifestyleRepository implements LifestyleRepository {
  const VaultLifestyleRepository(this._gateway);

  final PrivateCatalogGateway _gateway;

  @override
  Future<LifestyleDayData> loadDay({
    required String journeyId,
    required DateTime day,
  }) async {
    final (startMs, endMs) = dayBoundsMs(day);
    final raw = await _gateway.invokeCatalog<Map<Object?, Object?>>(
      'listLifestyleDay',
      {
        'journeyId': journeyId,
        'dayStartMs': startMs,
        'dayEndMs': endMs,
      },
    );
    if (raw == null) {
      return const LifestyleDayData(
        nutrition: [],
        sleep: [],
        activities: [],
        habits: [],
      );
    }
    return LifestyleDayData.fromMap(raw);
  }

  @override
  Future<List<SleepEntry>> listSleepRange({
    required String journeyId,
    required DateTime start,
    required DateTime endExclusive,
  }) async {
    final raw = await _gateway.invokeCatalog<List<Object?>>('listSleepRange', {
      'journeyId': journeyId,
      'rangeStartMs': start.millisecondsSinceEpoch,
      'rangeEndMs': endExclusive.millisecondsSinceEpoch,
    });
    if (raw == null) return const [];
    return [
      for (final item in raw)
        if (item is Map<Object?, Object?>) SleepEntry.fromMap(item),
    ];
  }

  @override
  Future<String> saveNutrition({
    String? id,
    required String journeyId,
    required DateTime loggedAt,
    required MealSlot mealSlot,
    int? calories,
    int? proteinTenthsG,
    String? note,
  }) async =>
      (await _gateway.invokeCatalog<String>('upsertNutrition', {
        'id': id,
        'journeyId': journeyId,
        'loggedAt': loggedAt.millisecondsSinceEpoch,
        'mealSlot': mealSlot.storageKey,
        'calories': calories,
        'proteinTenthsG': proteinTenthsG,
        'note': note,
      }))!;

  @override
  Future<void> deleteNutrition(String id) =>
      _gateway.invokeCatalog<void>('deleteNutrition', {'id': id});

  @override
  Future<String> saveSleep({
    String? id,
    required String journeyId,
    required DateTime sleepDate,
    required int durationMinutes,
    required int quality,
    String? note,
  }) async =>
      (await _gateway.invokeCatalog<String>('upsertSleep', {
        'id': id,
        'journeyId': journeyId,
        'sleepDate': sleepDate.millisecondsSinceEpoch,
        'durationMinutes': durationMinutes,
        'quality': quality,
        'note': note,
      }))!;

  @override
  Future<void> deleteSleep(String id) =>
      _gateway.invokeCatalog<void>('deleteSleep', {'id': id});

  @override
  Future<String> saveActivity({
    String? id,
    required String journeyId,
    required DateTime loggedAt,
    required ActivityKind activityType,
    required int durationMinutes,
    int? calories,
    String? note,
  }) async =>
      (await _gateway.invokeCatalog<String>('upsertActivity', {
        'id': id,
        'journeyId': journeyId,
        'loggedAt': loggedAt.millisecondsSinceEpoch,
        'activityType': activityType.storageKey,
        'durationMinutes': durationMinutes,
        'calories': calories,
        'note': note,
      }))!;

  @override
  Future<void> deleteActivity(String id) =>
      _gateway.invokeCatalog<void>('deleteActivity', {'id': id});

  @override
  Future<String> createHabit({
    required String journeyId,
    required String title,
    required int targetPerDay,
  }) async =>
      (await _gateway.invokeCatalog<String>('createHabit', {
        'journeyId': journeyId,
        'title': title,
        'targetPerDay': targetPerDay,
      }))!;

  @override
  Future<void> archiveHabit(String id) =>
      _gateway.invokeCatalog<void>('archiveHabit', {'id': id});

  @override
  Future<void> setHabitCount({
    required String habitId,
    required DateTime day,
    required int completedCount,
  }) {
    final (startMs, _) = dayBoundsMs(day);
    return _gateway.invokeCatalog<void>('upsertHabitLog', {
      'habitId': habitId,
      'loggedDate': startMs,
      'completedCount': completedCount,
    });
  }
}
