import '../../journeys/domain/journey.dart';

enum TimelineEventType {
  journeyStarted('journey_started'),
  photo('photo'),
  nutrition('nutrition'),
  sleep('sleep'),
  activity('activity'),
  habit('habit'),
  weight('weight'),
  measurement('measurement');

  const TimelineEventType(this.storageKey);
  final String storageKey;

  static TimelineEventType fromKey(String? raw) =>
      TimelineEventType.values.firstWhere(
        (e) => e.storageKey == raw,
        orElse: () => TimelineEventType.journeyStarted,
      );
}

final class TimelineEvent {
  const TimelineEvent({
    required this.id,
    required this.journeyId,
    required this.type,
    required this.occurredAt,
    required this.createdAt,
    this.mediaId,
    this.referenceId,
    this.summary,
  });

  final String id;
  final String journeyId;
  final TimelineEventType type;
  final DateTime occurredAt;
  final DateTime createdAt;
  final String? mediaId;
  final String? referenceId;
  final String? summary;

  static TimelineEvent fromMap(Map<Object?, Object?> raw) => TimelineEvent(
    id: raw['id']! as String,
    journeyId: raw['journeyId']! as String,
    type: TimelineEventType.fromKey(raw['eventType'] as String?),
    occurredAt: DateTime.fromMillisecondsSinceEpoch(
      (raw['occurredAt']! as num).toInt(),
    ),
    createdAt: DateTime.fromMillisecondsSinceEpoch(
      (raw['createdAt']! as num).toInt(),
    ),
    mediaId: raw['mediaId'] as String?,
    referenceId: raw['referenceId'] as String?,
    summary: raw['summary'] as String?,
  );
}

final class TodaySummary {
  const TodaySummary({
    required this.journey,
    required this.events,
    required this.photoCount,
    required this.activeDays,
    this.streakDays,
  });

  final Journey? journey;
  final List<TimelineEvent> events;
  final int photoCount;
  final int activeDays;
  final int? streakDays;

  static TodaySummary fromMap(Map<Object?, Object?> raw) {
    final journeyRaw = raw['journey'] as Map<Object?, Object?>?;
    final eventsRaw = raw['events'] as List<Object?>? ?? const [];
    return TodaySummary(
      journey: journeyRaw == null ? null : Journey.fromMap(journeyRaw),
      events: [
        for (final item in eventsRaw)
          if (item is Map<Object?, Object?>) TimelineEvent.fromMap(item),
      ],
      photoCount: (raw['photoCount'] as num?)?.toInt() ?? 0,
      activeDays: (raw['activeDays'] as num?)?.toInt() ?? 0,
      streakDays: (raw['streakDays'] as num?)?.toInt(),
    );
  }
}

(int startMs, int endMs) dayBoundsMs(DateTime date) {
  final start = DateTime(date.year, date.month, date.day);
  final end = start.add(const Duration(days: 1));
  return (start.millisecondsSinceEpoch, end.millisecondsSinceEpoch);
}
