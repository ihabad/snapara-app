import '../../private_storage/data/android_private_vault.dart';
import '../domain/progress_records.dart';

abstract interface class ProgressRepository {
  Future<List<WeightRecord>> listWeights({
    required String journeyId,
    DateTime? from,
    DateTime? toExclusive,
  });
  Future<String> saveWeight({
    String? id,
    required String journeyId,
    required DateTime recordedAt,
    required int weightGrams,
    String? note,
  });
  Future<void> deleteWeight(String id);

  Future<List<MeasurementRecord>> listMeasurements({
    required String journeyId,
    String? metricKey,
    DateTime? from,
    DateTime? toExclusive,
  });
  Future<String> saveMeasurement({
    String? id,
    required String journeyId,
    required DateTime recordedAt,
    required String metricKey,
    required int valueMillimeters,
    String? note,
  });
  Future<void> deleteMeasurement(String id);
}

final class VaultProgressRepository implements ProgressRepository {
  const VaultProgressRepository(this._gateway);

  final PrivateCatalogGateway _gateway;

  @override
  Future<List<WeightRecord>> listWeights({
    required String journeyId,
    DateTime? from,
    DateTime? toExclusive,
  }) async {
    final raw = await _gateway.invokeCatalog<List<Object?>>(
      'listWeightRecords',
      {
        'journeyId': journeyId,
        'fromMs': from?.millisecondsSinceEpoch,
        'toMs': toExclusive?.millisecondsSinceEpoch,
      },
    );
    if (raw == null) return const [];
    return [
      for (final item in raw)
        if (item is Map<Object?, Object?>) WeightRecord.fromMap(item),
    ];
  }

  @override
  Future<String> saveWeight({
    String? id,
    required String journeyId,
    required DateTime recordedAt,
    required int weightGrams,
    String? note,
  }) async =>
      (await _gateway.invokeCatalog<String>('upsertWeightRecord', {
        'id': id,
        'journeyId': journeyId,
        'recordedAt': recordedAt.millisecondsSinceEpoch,
        'weightGrams': weightGrams,
        'note': note,
      }))!;

  @override
  Future<void> deleteWeight(String id) =>
      _gateway.invokeCatalog<void>('deleteWeightRecord', {'id': id});

  @override
  Future<List<MeasurementRecord>> listMeasurements({
    required String journeyId,
    String? metricKey,
    DateTime? from,
    DateTime? toExclusive,
  }) async {
    final raw = await _gateway.invokeCatalog<List<Object?>>(
      'listMeasurementRecords',
      {
        'journeyId': journeyId,
        'metric': metricKey,
        'fromMs': from?.millisecondsSinceEpoch,
        'toMs': toExclusive?.millisecondsSinceEpoch,
      },
    );
    if (raw == null) return const [];
    return [
      for (final item in raw)
        if (item is Map<Object?, Object?>) MeasurementRecord.fromMap(item),
    ];
  }

  @override
  Future<String> saveMeasurement({
    String? id,
    required String journeyId,
    required DateTime recordedAt,
    required String metricKey,
    required int valueMillimeters,
    String? note,
  }) async =>
      (await _gateway.invokeCatalog<String>('upsertMeasurementRecord', {
        'id': id,
        'journeyId': journeyId,
        'recordedAt': recordedAt.millisecondsSinceEpoch,
        'metric': metricKey,
        'valueMillimeters': valueMillimeters,
        'note': note,
      }))!;

  @override
  Future<void> deleteMeasurement(String id) =>
      _gateway.invokeCatalog<void>('deleteMeasurementRecord', {'id': id});
}
