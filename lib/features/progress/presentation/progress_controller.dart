import 'package:flutter/foundation.dart';

import '../../private_storage/domain/private_storage.dart';
import '../data/progress_repository.dart';
import '../domain/progress_records.dart';
import '../domain/unit_converter.dart';

final class ProgressController extends ChangeNotifier {
  ProgressController(this._repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final ProgressRepository _repository;
  final DateTime Function() _clock;
  int _generation = 0;
  bool _disposed = false;
  bool _loading = false;
  bool _mutating = false;
  StorageFailure? _error;
  String? _journeyId;
  ProgressRange _range = ProgressRange.all;
  bool _percentageMode = false;
  List<WeightRecord> _allWeights = const [];
  List<MeasurementRecord> _allMeasurements = const [];

  bool get loading => _loading;
  StorageFailure? get error => _error;
  ProgressRange get range => _range;
  bool get percentageMode => _percentageMode;
  List<WeightRecord> get allWeights => _allWeights;
  List<MeasurementRecord> get allMeasurements => _allMeasurements;

  List<WeightRecord> get rangedWeights {
    final span = _range.span;
    if (span == null || _allWeights.isEmpty) return _allWeights;
    final cutoff = _clock().subtract(span);
    return _allWeights
        .where((r) => !r.recordedAt.isBefore(cutoff))
        .toList(growable: false);
  }

  WeightHistorySummary? get weightSummary =>
      UnitConverter.summarizeWeightHistory(rangedWeights);

  Map<String, List<MeasurementRecord>> get measurementsByMetric {
    final grouped = <String, List<MeasurementRecord>>{};
    for (final m in _allMeasurements) {
      grouped.putIfAbsent(m.metricKey, () => []).add(m);
    }
    return grouped;
  }

  void setRange(ProgressRange range) {
    if (_disposed || _range == range) return;
    _range = range;
    notifyListeners();
  }

  void togglePercentageMode() {
    if (_disposed) return;
    _percentageMode = !_percentageMode;
    notifyListeners();
  }

  Future<void> load({required String? journeyId}) async {
    if (_disposed) return;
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
      final weights = await _repository.listWeights(journeyId: journeyId);
      final measurements = await _repository.listMeasurements(
        journeyId: journeyId,
      );
      if (_disposed || generation != _generation) return;
      _allWeights = List.unmodifiable(weights);
      _allMeasurements = List.unmodifiable(measurements);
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

  Future<bool> saveWeight({
    String? id,
    required String journeyId,
    required DateTime recordedAt,
    required int weightGrams,
    String? note,
  }) => _mutate(
    journeyId,
    () => _repository.saveWeight(
      id: id,
      journeyId: journeyId,
      recordedAt: recordedAt,
      weightGrams: weightGrams,
      note: note,
    ),
  );

  Future<bool> deleteWeight(String id) =>
      _mutate(_journeyId, () => _repository.deleteWeight(id));

  Future<bool> saveMeasurement({
    String? id,
    required String journeyId,
    required DateTime recordedAt,
    required String metricKey,
    required int valueMillimeters,
    String? note,
  }) => _mutate(
    journeyId,
    () => _repository.saveMeasurement(
      id: id,
      journeyId: journeyId,
      recordedAt: recordedAt,
      metricKey: metricKey,
      valueMillimeters: valueMillimeters,
      note: note,
    ),
  );

  Future<bool> deleteMeasurement(String id) =>
      _mutate(_journeyId, () => _repository.deleteMeasurement(id));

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

  void clear() {
    if (_disposed) return;
    _generation++;
    _loading = false;
    _mutating = false;
    _error = null;
    _journeyId = null;
    _allWeights = const [];
    _allMeasurements = const [];
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
