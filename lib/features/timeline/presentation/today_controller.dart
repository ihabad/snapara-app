import 'package:flutter/foundation.dart';

import '../../private_storage/domain/private_storage.dart';
import '../data/timeline_repository.dart';
import '../domain/timeline_event.dart';

final class TodayController extends ChangeNotifier {
  TodayController(this._repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    final now = _clock();
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  final TimelineRepository _repository;
  final DateTime Function() _clock;
  int _generation = 0;
  bool _disposed = false;
  bool _loading = false;
  StorageFailure? _error;
  late DateTime _selectedDate;
  TodaySummary? _summary;
  String? _lastJourneyId;

  bool get loading => _loading;
  StorageFailure? get error => _error;
  DateTime get selectedDate => _selectedDate;
  TodaySummary? get summary => _summary;

  Future<void> selectDate(DateTime date, {required String? journeyId}) {
    final normalized = DateTime(date.year, date.month, date.day);
    _selectedDate = normalized;
    return load(journeyId: journeyId);
  }

  Future<void> load({required String? journeyId}) async {
    if (_disposed) return;
    _lastJourneyId = journeyId;
    final generation = ++_generation;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final result = await _repository.loadTodaySummary(
        journeyId: journeyId,
        day: _selectedDate,
      );
      if (_disposed || generation != _generation) return;
      _summary = result;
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

  Future<void> refresh() => load(journeyId: _lastJourneyId);

  void clear() {
    if (_disposed) return;
    _generation++;
    _loading = false;
    _error = null;
    _summary = null;
    _lastJourneyId = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
