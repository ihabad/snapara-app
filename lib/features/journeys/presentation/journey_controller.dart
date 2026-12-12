import 'package:flutter/foundation.dart';

import '../../private_storage/domain/private_storage.dart';
import '../data/journey_repository.dart';
import '../domain/journey.dart';

final class JourneyController extends ChangeNotifier {
  JourneyController(this._repository);

  final JourneyRepository _repository;
  int _generation = 0;
  bool _disposed = false;
  bool _loading = false;
  bool _mutating = false;
  StorageFailure? _error;
  List<Journey> _journeys = const [];
  String? _selectedJourneyId;

  bool get loading => _loading;
  StorageFailure? get error => _error;
  List<Journey> get allJourneys => _journeys;
  List<Journey> get activeJourneys =>
      _journeys.where((j) => !j.archived).toList(growable: false);
  List<Journey> get archivedJourneys =>
      _journeys.where((j) => j.archived).toList(growable: false);

  Journey? get activeJourney {
    final active = activeJourneys;
    if (active.isEmpty) return null;
    for (final journey in active) {
      if (journey.id == _selectedJourneyId) return journey;
    }
    return active.first;
  }

  Future<void> load() async {
    if (_disposed) return;
    final generation = ++_generation;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final list = await _repository.listJourneys(includeArchived: true);
      if (_disposed || generation != _generation) return;
      _journeys = List.unmodifiable(list);
      _reconcileSelection();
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

  void selectJourney(String id) {
    if (_disposed || _selectedJourneyId == id) return;
    _selectedJourneyId = id;
    notifyListeners();
  }

  Future<Journey?> createJourney({
    required String title,
    required JourneyGoalType goalType,
    required DateTime startedAt,
    required int? durationDays,
    required bool isPro,
  }) async {
    if (_disposed || _mutating) return null;
    _mutating = true;
    final generation = ++_generation;
    _error = null;
    try {
      final created = await _repository.createJourney(
        title: title,
        goalType: goalType,
        startedAt: startedAt,
        durationDays: durationDays,
        enforceSingleActive: !isPro,
      );
      if (_disposed || generation != _generation) return null;
      final refreshed = await _repository.listJourneys(includeArchived: true);
      if (_disposed || generation != _generation) return null;
      _journeys = List.unmodifiable(refreshed);
      _selectedJourneyId = created.id;
      notifyListeners();
      return created;
    } on StorageException catch (e) {
      if (_disposed || generation != _generation) return null;
      _error = e.failure;
      notifyListeners();
      return null;
    } catch (_) {
      if (_disposed || generation != _generation) return null;
      _error = StorageFailure.unavailable;
      notifyListeners();
      return null;
    } finally {
      _mutating = false;
    }
  }

  Future<bool> updateJourney({
    required String id,
    required String title,
    required JourneyGoalType goalType,
    required int? durationDays,
  }) async {
    if (_disposed || _mutating) return false;
    _mutating = true;
    final generation = ++_generation;
    _error = null;
    try {
      await _repository.updateJourney(
        id: id,
        title: title,
        goalType: goalType,
        durationDays: durationDays,
      );
      if (_disposed || generation != _generation) return false;
      final refreshed = await _repository.listJourneys(includeArchived: true);
      if (_disposed || generation != _generation) return false;
      _journeys = List.unmodifiable(refreshed);
      _reconcileSelection();
      notifyListeners();
      return true;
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

  Future<bool> setArchived({
    required String id,
    required bool archived,
    required bool isPro,
  }) async {
    if (_disposed || _mutating) return false;
    _mutating = true;
    final generation = ++_generation;
    _error = null;
    try {
      await _repository.setArchived(
        id: id,
        archived: archived,
        enforceSingleActive: !isPro,
      );
      if (_disposed || generation != _generation) return false;
      final refreshed = await _repository.listJourneys(includeArchived: true);
      if (_disposed || generation != _generation) return false;
      _journeys = List.unmodifiable(refreshed);
      if (!archived) _selectedJourneyId = id;
      _reconcileSelection();
      notifyListeners();
      return true;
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

  void clearError() {
    if (_error == null || _disposed) return;
    _error = null;
    notifyListeners();
  }

  void clear() {
    if (_disposed) return;
    _generation++;
    _loading = false;
    _mutating = false;
    _error = null;
    _journeys = const [];
    _selectedJourneyId = null;
    notifyListeners();
  }

  void _reconcileSelection() {
    final active = activeJourneys;
    if (active.isEmpty) {
      _selectedJourneyId = null;
      return;
    }
    if (!active.any((j) => j.id == _selectedJourneyId)) {
      _selectedJourneyId = active.first.id;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
