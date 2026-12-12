enum ProgressRange {
  w1('1W', Duration(days: 7)),
  m1('1M', Duration(days: 30)),
  m3('3M', Duration(days: 90)),
  m6('6M', Duration(days: 180)),
  y1('1Y', Duration(days: 365)),
  all('ALL', null);

  const ProgressRange(this.label, this.span);
  final String label;
  final Duration? span;
}

enum MeasurementMetric {
  height('height'),
  waist('waist'),
  chest('chest'),
  hips('hips'),
  shoulders('shoulders'),
  upperArmLeft('upper_arm_left'),
  upperArmRight('upper_arm_right'),
  forearmLeft('forearm_left'),
  forearmRight('forearm_right'),
  thighLeft('thigh_left'),
  thighRight('thigh_right'),
  calfLeft('calf_left'),
  calfRight('calf_right'),
  neck('neck');

  const MeasurementMetric(this.storageKey);
  final String storageKey;

  static MeasurementMetric? tryFromKey(String raw) {
    for (final m in MeasurementMetric.values) {
      if (m.storageKey == raw) return m;
    }
    return null;
  }
}

final class WeightRecord {
  const WeightRecord({
    required this.id,
    required this.journeyId,
    required this.recordedAt,
    required this.weightGrams,
    this.note,
  });

  final String id;
  final String journeyId;
  final DateTime recordedAt;
  final int weightGrams;
  final String? note;

  static WeightRecord fromMap(Map<Object?, Object?> raw) => WeightRecord(
    id: raw['id']! as String,
    journeyId: raw['journeyId']! as String,
    recordedAt: DateTime.fromMillisecondsSinceEpoch(
      (raw['recordedAt']! as num).toInt(),
    ),
    weightGrams: (raw['weightGrams']! as num).toInt(),
    note: raw['note'] as String?,
  );
}

final class MeasurementRecord {
  const MeasurementRecord({
    required this.id,
    required this.journeyId,
    required this.recordedAt,
    required this.metricKey,
    required this.valueMillimeters,
    this.note,
  });

  final String id;
  final String journeyId;
  final DateTime recordedAt;
  final String metricKey;
  final int valueMillimeters;
  final String? note;

  static MeasurementRecord fromMap(Map<Object?, Object?> raw) =>
      MeasurementRecord(
        id: raw['id']! as String,
        journeyId: raw['journeyId']! as String,
        recordedAt: DateTime.fromMillisecondsSinceEpoch(
          (raw['recordedAt']! as num).toInt(),
        ),
        metricKey: raw['metric']! as String,
        valueMillimeters: (raw['valueMillimeters']! as num).toInt(),
        note: raw['note'] as String?,
      );
}
