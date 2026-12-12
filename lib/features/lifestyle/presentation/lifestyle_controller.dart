import 'package:flutter/foundation.dart';

import '../../private_storage/domain/private_storage.dart';
import '../data/lifestyle_repository.dart';
import '../domain/lifestyle_entry.dart';

typedef DailySleepPoint = ({DateTime day, int totalMinutes});

final class LifestyleController extends ChangeNotifier {
  LifestyleController(this._repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    final now = _clock();
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  final LifestyleRepository _repository;
  final DateTime Function() _clock;
  int _generation = 0;
  bool _disposed = false;
  bool _loading = false;
  bool _mutating = false;
  StorageFailure? _error;
  late DateTime _selectedDate;
  String? _journeyId;
  LifestyleDayData _dayData = const LifestyleDayData(
    nutrition: [],
    sleep: [],
    activities: [],
    habits: [],
  );
  List<DailySleepPoint> _weeklySleep = const [];

  bool get loading => _loading;
  StorageFailure? get error => _error;
  DateTime get selectedDate => _selectedDate;
  LifestyleDayData get dayData => _dayData;
  List<DailySleepPoint> get weeklySleep => _weeklySleep;

  Future<void> load({required String? journeyId, DateTime? day}) async {
    if (_disposed) return;
    if (day != null) {
      _selectedDate = DateTime(day.year, day.month, day.day);
    }
    _journeyId = journeyId;
    if (journeyId == null) {
      clear();
      return;
    }
    final generation = ++_generation;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final weekStart = _selectedDate.subtract(const Duration(days: 6));
      final weekEnd = _selectedDate.add(const Duration(days: 1));
      final loadedDay = await _repository.loadDay(
        journeyId: journeyId,
        day: _selectedDate,
      );
      final sleepList = await _repository.listSleepRange(
        journeyId: journeyId,
        start: weekStart,
        endExclusive: weekEnd,
      );
      if (_disposed || generation != _generation) return;
      _dayData = loadedDay;
      _weeklySleep = _aggregateWeekSleep(weekStart, sleepList);
    } on StorageException catch (e) {
      if (_disposed || generation != _generation) return;
      _error = e.failure;
    } catch (_) {
      if (_disposed || generation != _generation) return;
      _error = StorageFailure.unavailable;
    } finally {
      if (!_disposed && generation == _generation) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<bool> saveNutrition({
    String? id,
    required String journeyId,
    required DateTime loggedAt,
    required MealSlot mealSlot,
    int? calories,
    int? proteinTenthsG,
    String? note,
  }) => _mutate(
    journeyId,
    () => _repository.saveNutrition(
      id: id,
      journeyId: journeyId,
      loggedAt: loggedAt,
      mealSlot: mealSlot,
      calories: calories,
      proteinTenthsG: proteinTenthsG,
      note: note,
    ),
  );

  Future<bool> deleteNutrition(String id) =>
      _mutate(_journeyId, () => _repository.deleteNutrition(id));

  Future<bool> saveSleep({
    String? id,
    required String journeyId,
    required DateTime sleepDate,
    required int durationMinutes,
    required int quality,
    String? note,
  }) => _mutate(
    journeyId,
    () => _repository.saveSleep(
      id: id,
      journeyId: journeyId,
      sleepDate: sleepDate,
      durationMinutes: durationMinutes,
      quality: quality,
      note: note,
    ),
  );

  Future<bool> deleteSleep(String id) =>
      _mutate(_journeyId, () => _repository.deleteSleep(id));

  Future<bool> saveActivity({
    String? id,
    required String journeyId,
    required DateTime loggedAt,
    required ActivityKind activityType,
    required int durationMinutes,
    int? calories,
    String? note,
  }) => _mutate(
    journeyId,
    () => _repository.saveActivity(
      id: id,
      journeyId: journeyId,
      loggedAt: loggedAt,
      activityType: activityType,
      durationMinutes: durationMinutes,
      calories: calories,
      note: note,
    ),
  );

  Future<bool> deleteActivity(String id) =>
      _mutate(_journeyId, () => _repository.deleteActivity(id));

  Future<bool> createHabit({
    required String journeyId,
    required String title,
    int targetPerDay = 1,
  }) => _mutate(
    journeyId,
    () => _repository.createHabit(
      journeyId: journeyId,
      title: title,
      targetPerDay: targetPerDay,
    ),
  );

  Future<bool> archiveHabit(String id) =>
      _mutate(_journeyId, () => _repository.archiveHabit(id));

  Future<bool> setHabitCount({
    required String habitId,
    required int completedCount,
  }) => _mutate(
    _journeyId,
    () => _repository.setHabitCount(
      habitId: habitId,
      day: _selectedDate,
      completedCount: completedCount,
    ),
  );

  Future<bool> _mutate(
    String? journeyId,
    Future<Object?> Function() action,
  ) async {
    if (_disposed || _mutating || journeyId == null) return false;
    _mutating = true;
    final generation = ++_generation;
    _error = null;
    try {
      await action();
      if (_disposed || generation != _generation) return false;
      await load(journeyId: journeyId);
      return _error == null;
    } on StorageException catch (e) {
      if (_disposed || generation != _generation) return false;
      _error = e.failure;
      notifyListeners();
      return false;
    } catch (_) {
      if (_disposed || generation != _generation) return false;
      _error = StorageFailure.unavailable;
      notifyListeners();
      return false;
    } finally {
      _mutating = false;
    }
  }

  List<DailySleepPoint> _aggregateWeekSleep(
    DateTime weekStart,
    List<SleepEntry> entries,
  ) {
    final byDay = <DateTime, int>{};
    for (final entry in entries) {
      final day = DateTime(
        entry.sleepDate.year,
        entry.sleepDate.month,
        entry.sleepDate.day,
      );
      byDay[day] = (byDay[day] ?? 0) + entry.durationMinutes;
    }
    return [
      for (var i = 0; i < 7; i++)
        (
          day: weekStart.add(Duration(days: i)),
          totalMinutes: byDay[weekStart.add(Duration(days: i))] ?? 0,
        ),
    ];
  }

  void clear() {
    if (_disposed) return;
    _generation++;
    _loading = false;
    _mutating = false;
    _error = null;
    _journeyId = null;
    _dayData = const LifestyleDayData(
      nutrition: [],
      sleep: [],
      activities: [],
      habits: [],
    );
    _weeklySleep = const [];
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
