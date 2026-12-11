enum JourneyGoalType {
  strength('strength'),
  endurance('endurance'),
  wellness('wellness'),
  fitness('fitness'),
  recovery('recovery'),
  custom('custom');

  const JourneyGoalType(this.storageKey);
  final String storageKey;

  static const primarySetupChoices = [strength, endurance, wellness];

  static JourneyGoalType fromKey(String? raw) => switch (raw) {
    'strength' => JourneyGoalType.strength,
    'endurance' => JourneyGoalType.endurance,
    'wellness' => JourneyGoalType.wellness,
    'recovery' => JourneyGoalType.recovery,
    'custom' => JourneyGoalType.custom,
    _ => JourneyGoalType.fitness,
  };
}

final class Journey {
  const Journey({
    required this.id,
    required this.title,
    required this.goalType,
    required this.startedAt,
    required this.durationDays,
    required this.createdAt,
    required this.updatedAt,
    required this.archived,
  });

  final String id;
  final String title;
  final JourneyGoalType goalType;
  final DateTime startedAt;
  final int? durationDays;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool archived;

  int dayNumberOn(DateTime date) {
    final startDay = DateTime(startedAt.year, startedAt.month, startedAt.day);
    final targetDay = DateTime(date.year, date.month, date.day);
    final diff = targetDay.difference(startDay).inDays + 1;
    return diff < 1 ? 1 : diff;
  }

  static Journey fromMap(Map<Object?, Object?> raw) => Journey(
    id: raw['id']! as String,
    title: raw['title']! as String,
    goalType: JourneyGoalType.fromKey(raw['goalType'] as String?),
    startedAt: DateTime.fromMillisecondsSinceEpoch(
      (raw['startedAt']! as num).toInt(),
    ),
    durationDays: (raw['durationDays'] as num?)?.toInt(),
    createdAt: DateTime.fromMillisecondsSinceEpoch(
      (raw['createdAt']! as num).toInt(),
    ),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(
      (raw['updatedAt']! as num).toInt(),
    ),
    archived: raw['archived'] == true,
  );
}
