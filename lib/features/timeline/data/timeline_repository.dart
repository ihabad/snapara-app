import '../../private_storage/data/android_private_vault.dart';
import '../domain/timeline_event.dart';

abstract interface class TimelineRepository {
  Future<TodaySummary> loadTodaySummary({
    required String? journeyId,
    required DateTime day,
  });
}

final class VaultTimelineRepository implements TimelineRepository {
  const VaultTimelineRepository(this._gateway);

  final PrivateCatalogGateway _gateway;

  @override
  Future<TodaySummary> loadTodaySummary({
    required String? journeyId,
    required DateTime day,
  }) async {
    final (startMs, endMs) = dayBoundsMs(day);
    final raw = await _gateway.invokeCatalog<Map<Object?, Object?>>(
      'loadTodaySummary',
      {
        'journeyId': journeyId,
        'dayStartMs': startMs,
        'dayEndMs': endMs,
      },
    );
    if (raw == null) {
      return const TodaySummary(
        journey: null,
        events: [],
        photoCount: 0,
        activeDays: 0,
      );
    }
    return TodaySummary.fromMap(raw);
  }
}
