import 'package:flutter/services.dart';

import '../domain/private_storage.dart';

/// Adapter for the opt-in Android synthetic probe. No app route constructs it.
final class AndroidPrivateStorageProbe implements PrivateStorage {
  AndroidPrivateStorageProbe([
    this._channel = const MethodChannel('app.snapara/private_storage_probe'),
  ]);

  final MethodChannel _channel;
  int _generation = 0;
  String? _lease;

  @override
  Future<void> open(StorageIdentity identity) async {
    final generation = ++_generation;
    _lease = null;
    final String lease;
    try {
      lease = await _invoke<String>('open', {
        'account': identity.account,
        'environment': identity.environment.name,
      });
    } finally {
      _requireCurrent(generation);
    }
    _lease = lease;
  }

  @override
  Future<void> close() async {
    ++_generation;
    _lease = null;
    await _invoke<void>('close', const {});
  }

  @override
  Future<StoredMedia> saveOriginal(Uint8List bytes) =>
      _save('saveOriginal', {'bytes': bytes});

  @override
  Future<StoredMedia> saveThumbnail(String originalId, Uint8List bytes) =>
      _save('saveThumbnail', {'parent': originalId, 'bytes': bytes});

  Future<StoredMedia> _save(String method, Map<String, Object> values) async {
    final data = await _access<Map<Object?, Object?>>(method, values);
    return StoredMedia(
      id: data['id']! as String,
      sha256: data['sha256']! as String,
      byteCount: data['byteCount']! as int,
    );
  }

  @override
  Future<Uint8List> readMedia(String id) =>
      _access<Uint8List>('readMedia', {'id': id});

  Future<Map<Object?, Object?>> importCaptureFixture({
    required int slot,
    required String journey,
    required DateTime takenAt,
    required String pose,
  }) => _access<Map<Object?, Object?>>('importSyntheticCapture', {
    'slot': slot,
    'journey': journey,
    'takenAt': takenAt.millisecondsSinceEpoch,
    'pose': pose,
  });

  Future<List<Object?>> listCaptureFixtures(String? journey, int offset) =>
      _access<List<Object?>>('listSyntheticCaptures', {
        'journey': ?journey,
        'offset': offset,
      });

  Future<String> stagePickedPhoto(String token) =>
      _access<String>('stagePickedCapture', {'token': token});

  Future<Uint8List> readStagedPhoto(String id) =>
      _access<Uint8List>('readStagedCapture', {'id': id});

  Future<Map<Object?, Object?>> saveStagedPhoto({
    required String id,
    required String journey,
    required DateTime takenAt,
    required String pose,
  }) => _access<Map<Object?, Object?>>('saveStagedCapture', {
    'id': id,
    'journey': journey,
    'takenAt': takenAt.millisecondsSinceEpoch,
    'pose': pose,
  });

  Future<void> discardStagedPhoto(String id) async {
    await _access<Object?>('discardStagedCapture', {'id': id});
  }

  Future<Uint8List> readArchiveThumbnail(String original) =>
      _access<Uint8List>('readArchiveThumbnail', {'id': original});

  Future<T> _access<T>(String method, Map<String, Object> values) async {
    final lease = _lease;
    if (lease == null) throw const StorageException(StorageFailure.locked);
    final generation = _generation;
    try {
      return await _invoke<T>(method, {...values, 'lease': lease});
    } finally {
      _requireCurrent(generation);
    }
  }

  void _requireCurrent(int generation) {
    if (generation != _generation) {
      throw const StorageException(StorageFailure.locked);
    }
  }

  Future<T> _invoke<T>(String method, Map<String, Object> values) async {
    try {
      return await _channel.invokeMethod<T>(method, values) as T;
    } on MissingPluginException {
      throw const StorageException(StorageFailure.unavailable);
    } on PlatformException catch (error) {
      final failure = StorageFailure.values.asNameMap()[error.code];
      throw StorageException(failure ?? StorageFailure.unavailable);
    }
  }
}
