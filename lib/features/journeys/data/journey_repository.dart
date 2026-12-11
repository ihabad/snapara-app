import '../../private_storage/data/android_private_vault.dart';
import '../domain/journey.dart';

abstract interface class JourneyRepository {
  Future<List<Journey>> listJourneys({bool includeArchived = true});
  Future<Journey> createJourney({
    required String title,
    required JourneyGoalType goalType,
    required DateTime startedAt,
    required int? durationDays,
    required bool enforceSingleActive,
  });
  Future<Journey> updateJourney({
    required String id,
    required String title,
    required JourneyGoalType goalType,
    required int? durationDays,
  });
  Future<Journey> setArchived({
    required String id,
    required bool archived,
    required bool enforceSingleActive,
  });
}

final class VaultJourneyRepository implements JourneyRepository {
  const VaultJourneyRepository(this._gateway);

  final PrivateCatalogGateway _gateway;

  @override
  Future<List<Journey>> listJourneys({bool includeArchived = true}) async {
    final raw = await _gateway.invokeCatalog<List<Object?>>('listJourneys', {
      'includeArchived': includeArchived,
    });
    if (raw == null) return const [];
    return [
      for (final item in raw)
        if (item is Map<Object?, Object?>) Journey.fromMap(item),
    ];
  }

  @override
  Future<Journey> createJourney({
    required String title,
    required JourneyGoalType goalType,
    required DateTime startedAt,
    required int? durationDays,
    required bool enforceSingleActive,
  }) async {
    final raw = await _gateway.invokeCatalog<Map<Object?, Object?>>(
      'createJourney',
      {
        'title': title,
        'goalType': goalType.storageKey,
        'startedAt': startedAt.millisecondsSinceEpoch,
        'durationDays': durationDays,
        'enforceSingleActive': enforceSingleActive,
      },
    );
    return Journey.fromMap(raw!);
  }

  @override
  Future<Journey> updateJourney({
    required String id,
    required String title,
    required JourneyGoalType goalType,
    required int? durationDays,
  }) async {
    final raw = await _gateway.invokeCatalog<Map<Object?, Object?>>(
      'updateJourney',
      {
        'id': id,
        'title': title,
        'goalType': goalType.storageKey,
        'durationDays': durationDays,
      },
    );
    return Journey.fromMap(raw!);
  }

  @override
  Future<Journey> setArchived({
    required String id,
    required bool archived,
    required bool enforceSingleActive,
  }) async {
    final raw = await _gateway.invokeCatalog<Map<Object?, Object?>>(
      'setJourneyArchived',
      {
        'id': id,
        'archived': archived,
        'enforceSingleActive': enforceSingleActive,
      },
    );
    return Journey.fromMap(raw!);
  }
}
