import 'dart:typed_data';

import '../../private_storage/data/android_private_storage_probe.dart';
import '../../private_storage/domain/private_storage.dart';
import '../domain/capture_media.dart';

/// Every operation is scoped to a synthetic native vault lease.
final class AndroidCaptureLibrary implements CaptureLibrary {
  AndroidCaptureLibrary(this._store, this._identity);

  final AndroidPrivateStorageProbe _store;
  final StorageIdentity _identity;
  Future<void>? _opening;
  int _generation = 0;

  Future<T> _withSession<T>(Future<T> Function() action) async {
    final generation = _generation;
    final opening = _opening ??= _store.open(_identity);
    try {
      await opening;
    } catch (_) {
      if (identical(_opening, opening)) _opening = null;
      rethrow;
    }
    if (generation != _generation) {
      throw const StorageException(StorageFailure.locked);
    }
    try {
      final result = await action();
      if (generation != _generation) {
        throw const StorageException(StorageFailure.locked);
      }
      return result;
    } on StorageException catch (error) {
      if (identical(_opening, opening) &&
          (error.failure == StorageFailure.locked ||
              error.failure == StorageFailure.recovery ||
              error.failure == StorageFailure.integrity ||
              error.failure == StorageFailure.unavailable)) {
        _opening = null;
      }
      rethrow;
    }
  }

  @override
  Future<CapturedPhoto> saveSample(CaptureRequest request) =>
      _withSession(() async {
        final response = await _store.importCaptureFixture(
          slot: request.photo.slot,
          journey: request.journey,
          takenAt: request.takenAt,
          pose: request.pose.name,
        );
        return _parse(response);
      });

  @override
  Future<List<CapturedPhoto>> list(String? journey, {int offset = 0}) =>
      _withSession(() async {
        final response = await _store.listCaptureFixtures(journey, offset);
        return response
            .cast<Map<Object?, Object?>>()
            .map(_parse)
            .toList(growable: false);
      });

  @override
  Future<Uint8List> read(String id) => _withSession(() => _store.readMedia(id));

  @override
  Future<void> close() {
    _generation++;
    _opening = null;
    return _store.close();
  }

  static CapturedPhoto _parse(Map<Object?, Object?> data) => CapturedPhoto(
    id: data['id']! as String,
    sha256: data['sha256']! as String,
    byteCount: data['byteCount']! as int,
    takenAt: DateTime.fromMillisecondsSinceEpoch(
      data['takenAt']! as int,
      isUtc: true,
    ),
    pose: CapturePose.values.byName(data['pose']! as String),
    orientation: data['orientation']! as int,
    exifDate: data['exifDate'] as String?,
    thumbnail: data['thumbnail'] as String?,
    duplicate: data['duplicate'] == true,
  );
}
